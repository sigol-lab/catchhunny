"""Game IPC + QUIC integration. Set CATCH_TEST_INTERNET=1 to use a real public relay."""
import asyncio
import gc
import os
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from net.room import HOST, Invite, RoomError, Room, frame, read_frame, RELAYS, U32, valid_game, valid_reliable


class Invitations(unittest.TestCase):
    def test_invite(self):
        for host in [Invite(os.urandom(12), r) for r in RELAYS] + [Invite(os.urandom(12), ip="127.0.0.1")]:
            text = host.code().lower().replace("-", " ")
            self.assertEqual(host, Invite.parse(text))
            for bad in [text[:-1], "a" + text[1:], "ab", text + "9", "", "%"]:
                with self.assertRaises(RoomError):
                    Invite.parse(bad)

    def test_separate_practice_codes(self):
        for host in (Invite(os.urandom(12), RELAYS[0]), Invite(os.urandom(12), ip="127.0.0.1")):
            live = host.code()
            with patch("net.room.PRACTICE", True):
                copy = host.code()
                self.assertTrue(copy.startswith("DUO-"))
                self.assertEqual(Invite.parse(copy.lower().replace("-", " ")), host)
                with self.assertRaisesRegex(RoomError, "mode"):
                    Invite.parse(live)
            with self.assertRaisesRegex(RoomError, "mode"):
                Invite.parse(copy)
            self.assertEqual(Invite.parse(live), host)

    def test_old_room_reports_version(self):
        for machine in (Invite(os.urandom(12), RELAYS[0]), Invite(os.urandom(12), ip="127.0.0.1")):
            for previous in range(0x10, 0x100, 0x10):
                if previous == HOST:
                    continue
                with patch("net.room.HOST", previous), patch("net.room.DIRECT", previous+15):
                    legacy = machine.code()
                with self.assertRaisesRegex(RoomError, "version"):
                    Invite.parse(legacy)

    def test_ticket_envelopes(self):
        for host in (True, False):
            self.assertTrue(valid_reliable(b"V"+bytes(8)+bytes([7])+bytes(21600), host))
            self.assertFalse(valid_reliable(b"V"+bytes(8)+bytes([8])+bytes(21600), host))
            self.assertFalse(valid_reliable(b"V"+bytes(21608), host))
            self.assertFalse(valid_reliable(b"A"+bytes(128), host))
            self.assertTrue(valid_reliable(b"UC"+b"1"*64,host))
            self.assertTrue(valid_reliable(b"UOK",host))
            for bad in (b"X",b"U",b"U"+b"5"*100):
                self.assertFalse(valid_reliable(bad,host))
                self.assertFalse(valid_game(bad,host))

    def test_reports(self):
        self.assertTrue(valid_game(b"M" + bytes(16), False))
        self.assertTrue(valid_game(b"M" + bytes(20), False))
        self.assertFalse(valid_game(b"M" + bytes(19), False))
        self.assertFalse(valid_game(b"M" + bytes(20), True))
        self.assertFalse(valid_game(b"M" + bytes(12), False))
        self.assertFalse(valid_game(b"M" + bytes(16), True))
        self.assertTrue(valid_game(b"F" + bytes(1079), True))
        self.assertFalse(valid_game(b"F" + bytes(1080), True))
        self.assertFalse(valid_game(b"F" + bytes(248), False))
        self.assertTrue(valid_game(b"Y" + bytes(244), True))
        self.assertFalse(valid_game(b"Y" + bytes(244), False))
        self.assertFalse(valid_game(b"Y" + bytes(243), True))
        self.assertFalse(valid_game(b"Y" + bytes(245), True))
        self.assertTrue(valid_game(b"Z" + bytes(17 * 12), True))
        for n in (15 * 12, 203, 205):
            self.assertFalse(valid_game(b"Z" + bytes(n), True))
        self.assertFalse(valid_game(b"Z" + bytes(204), False))
        self.assertTrue(valid_game(b"T" + bytes(860), True))
        self.assertFalse(valid_game(b"T" + bytes(860), False))
        self.assertFalse(valid_game(b"T" + bytes(861), True))
        self.assertFalse(valid_game(b"T" + bytes(859), True))

    def test_invalid_address(self):
        for ip in ("224.0.0.1", "0.0.0.0", "255.255.255.255", "bad address"):
            with self.assertRaises(RoomError):
                Invite(os.urandom(12), ip=ip).code()


class InputRace(unittest.IsolatedAsyncioTestCase):
    async def test_town_and_work_arrive_independently(self):
        """Accept a fresh work update even if faster street traffic passed it."""
        town = b"T" + bytes(860)
        job = b"F" + bytes(224)
        frames = [(4, town), (3, job), (2, town), (3, job), (7, job), (6, town)]
        received = []

        class Link:
            async def read_datagram(self):
                if not frames:
                    raise EOFError
                number, data = frames.pop(0)
                return U32.pack(number) + data

        class Writer:
            def write(self, data):
                received.append(data)

            async def drain(self):
                pass

        with self.assertRaises(EOFError):
            await Room(None, Writer()).recv_game(Link())
        self.assertEqual(received, [frame(town), frame(job), frame(job), frame(town)])

    async def test_datagram_rollover_per_channel(self):
        frames = [(0xFFFFFFFE, b"Fold"), (0xFFFFFFFF, b"B"+bytes(224)),
                  (1, b"Ffresh"), (0, b"Fstale"), (0xFFFFFFFF, b"Fold"),
                  (0, b"B"+bytes(224)), (1, b"Fduplicate"), (2, b"Fnext")]
        received = []

        class Link:
            async def read_datagram(self):
                if not frames:
                    raise EOFError
                number, data = frames.pop(0)
                return U32.pack(number) + data

        class Writer:
            def write(self, data):
                received.append(data)

            async def drain(self):
                pass

        with self.assertRaises(EOFError):
            await Room(None, Writer()).recv_game(Link())
        self.assertEqual(received, [frame(data) for data in (
            b"Fold", b"B"+bytes(224), b"Ffresh", b"B"+bytes(224), b"Fnext")])

    async def test_last_frame_does_not_end_room(self):
        """A disconnected guest can disappear between a game tick and send."""
        class Lost(Exception):
            pass

        class Peer:
            closed = False

            def send_datagram(self, data):
                raise Lost()

            def close(self, code, reason):
                self.closed = True

        source = asyncio.StreamReader()
        room = Room(source, None)
        room.host = True
        room.peer = peer = Peer()
        with patch("net.room.iroh.IrohError", Lost):
            consumer = asyncio.create_task(room.local_inputs())
            # Before admission the reliable queue is still missing.
            source.feed_data(frame(b"Lold ledger"))
            await asyncio.sleep(0)
            self.assertFalse(consumer.done())
            room.reliable = asyncio.Queue(maxsize=32)
            source.feed_data(frame(b"Ffinal position"))
            await asyncio.sleep(0)
            self.assertTrue(peer.closed)
            self.assertFalse(consumer.done())
            room.peer = Peer()
            room.reliable = asyncio.Queue(maxsize=32)
            source.feed_data(frame(b"Lnew ledger"))
            self.assertEqual(await asyncio.wait_for(room.reliable.get(), 1), b"Lnew ledger")
            source.feed_eof()
            with self.assertRaises(asyncio.IncompleteReadError):
                await consumer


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
                if msg.startswith(b"!") and prefix != b"!":
                    raise RoomError(msg[1:].decode("ascii", errors="replace"))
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
        # The game starts a new helper process for every new room. Here
        # back-to-back cases share an interpreter, so release the native
        # endpoint handles retained by cancelled tasks and their tracebacks.
        self.tasks.clear()
        self.clients.clear()
        gc.collect()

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
        await guest.send(b"M12345678123456789012")
        self.assertEqual(await host.read(b"M"), b"12345678123456789012")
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

    async def test_rejoin_while_host_is_moving(self):
        host = await self.client(b"H127.0.0.1")
        code = await host.read(b"C")
        # The default is a fast smoke test. Opt in to 100 full guest
        # reconnects to the same host, with a fresh endpoint each time.
        reconnects = 100 if os.environ.get("CATCH_REJOIN_100") == "1" else 5
        for turn in range(reconnects + 1):
            guest = await self.client(b"J" + code)
            await host.read(b"+")
            await guest.read(b"+")
            value = b"Fposition" + bytes([turn])
            await host.send(value)
            self.assertEqual(await guest.read(b"F"), value[1:])
            await guest.stop()
            # The game is still running while its local helper processes
            # the guest's close. Freeze the world once '-' arrives.
            for _ in range(8):
                await host.send(value)
                await asyncio.sleep(.002)
            await host.read(b"-")
        print("Room joins", reconnects + 1, "rejoins", reconnects, flush=True)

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
