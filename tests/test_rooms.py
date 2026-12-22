"""Game IPC + QUIC integration. Set CATCH_TEST_INTERNET=1 to use a real public relay."""
import asyncio
import os
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from net.room import Invite, RoomError, Room, frame, read_frame, RELAYS, valid_game


class Invitations(unittest.TestCase):
    def test_invite(self):
        for host in [Invite(os.urandom(12), r) for r in RELAYS] + [Invite(os.urandom(12), ip="127.0.0.1")]:
            text = host.code().lower().replace("-", " ")
            self.assertEqual(host, Invite.parse(text))
            for bad in [text[:-1], "a" + text[1:], "ab", text + "9", "", "%"]:
                with self.assertRaises(RoomError):
                    Invite.parse(bad)

    def test_reports(self):
        self.assertTrue(valid_game(b"M" + bytes(16), False))
        self.assertFalse(valid_game(b"M" + bytes(12), False))
        self.assertFalse(valid_game(b"M" + bytes(16), True))
        self.assertTrue(valid_game(b"F" + bytes(1079), True))
        self.assertFalse(valid_game(b"F" + bytes(1080), True))
        self.assertFalse(valid_game(b"F" + bytes(248), False))

    def test_invalid_address(self):
        for ip in ("224.0.0.1", "0.0.0.0", "255.255.255.255", "bad address"):
            with self.assertRaises(RoomError):
                Invite(os.urandom(12), ip=ip).code()


class FakeGame:
    def __init__(self, reader, writer):
        self.reader = reader
        self.writer = writer
        self.path = None

    async def send(self, msg):
        self.writer.write(frame(msg))
        await self.writer.drain()

    async def read(self, prefix, timeout=8):
        if os.environ.get("TRACE_ROOMS"):
            print("Waiting",prefix,flush=True)
        async def read_next():
            while True:
                msg = await read_frame(self.reader.readexactly)
                if msg.startswith(b"P"):
                    self.path = msg[1:].decode()
                    if prefix != b"P":
                        continue
                if not msg.startswith(prefix):
                    raise ValueError(f"Expected {prefix!r}, got {msg[:1]!r}")
                return msg[1:]
        return await asyncio.wait_for(read_next(), timeout)

    async def stop(self):
        self.writer.close()
        await self.writer.wait_closed()


class TwoPC(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        if os.environ.get("TRACE_ROOMS"):
            async def monitor():
                await asyncio.sleep(6)
                for task in asyncio.all_tasks():
                    coro = task.get_coro()
                    stack = []
                    while coro is not None and hasattr(coro,'cr_frame') and coro.cr_frame:
                        stack.append((coro.cr_frame.f_code.co_name,coro.cr_frame.f_lineno))
                        coro = coro.cr_await
                    print(stack, flush=True)
            self.mon = asyncio.create_task(monitor())
        self.clients = []
        self.tasks = []
        self.queue = asyncio.Queue()

        def game_side(r, w):
            self.queue.put_nowait(FakeGame(r, w))

        self.listener = await asyncio.start_server(game_side, "127.0.0.1", 0)

    async def client(self, setup):
        reader, writer = await asyncio.open_connection(*self.listener.sockets[0].getsockname())
        game = await self.queue.get()
        self.clients.append(game)
        async def run_room():
            try:
                await Room(reader, writer).run()
            except Exception:
                import traceback
                traceback.print_exc()
                raise
            finally:
                writer.close()
                await writer.wait_closed()
        self.tasks.append(asyncio.create_task(run_room()))
        await game.send(setup)
        return game

    async def asyncTearDown(self):
        self.listener.close()
        for game in self.clients:
            await game.stop()
        await self.listener.wait_closed()
        await asyncio.wait_for(asyncio.gather(*self.tasks), timeout=8)

    async def test_typo(self):
        guest = await self.client(b"Jwrong-code")
        self.assertEqual(await guest.read(b"!"), b"code")

    async def play(self, setup):
        host = await self.client(setup)
        code = await host.read(b"C", 24)
        guest = await self.client(b"J" + code)
        await host.read(b"+", 24)
        await guest.read(b"+")
        await host.send(b"Fpositions")
        await guest.send(b"M1234567812345678")
        self.assertEqual(await host.read(b"M"), b"1234567812345678")
        self.assertEqual(await guest.read(b"F"), b"positions")
        print("Selected paths", host.path, guest.path, flush=True)
        await host.send(b"Lledger")
        await guest.send(b"Agrab")
        self.assertEqual(await host.read(b"A"), b"grab")
        self.assertEqual(await guest.read(b"L"), b"ledger")
        other = await self.client(b"J" + code)
        self.assertEqual(await other.read(b"!", 24), b"full")
        await guest.send(b"Abuy0")
        self.assertEqual(await host.read(b"A"), b"buy0")
        await guest.stop()
        await host.read(b"-")
        rejoin = await self.client(b"J" + code)
        await host.read(b"+", 24)
        await rejoin.read(b"+")
        await host.send(b"Lresync")
        self.assertEqual(await rejoin.read(b"L"), b"resync")
        await host.stop()
        await rejoin.read(b"-")

    async def test_direct(self):
        await self.play(b"H127.0.0.1")

    @unittest.skipUnless(os.environ.get("CATCH_TEST_INTERNET"), "internet opt-in")
    async def test_automatic(self):
        await self.play(b"H")


if __name__ == "__main__":
    if os.environ.get("TRACE_ROOMS"):
        import faulthandler
        faulthandler.dump_traceback_later(16, exit=True)
    unittest.main(verbosity=2)
