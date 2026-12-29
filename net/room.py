"""Catch hunny's two-player room. One local Godot process, one QUIC peer.

The game owns its simulation and saves. This process has no save-file API,
does not publish a game directory, and exits when its local client goes away.
"""
import asyncio
import base64
import binascii
import contextlib
import hmac
import ipaddress
import secrets
import struct
import sys
import time
from dataclasses import dataclass

import iroh

# Both peers need town snapshots, stable contract IDs and the new interactions.
ALPN = b"sigol-lab/catch-hunny/36"
DIRECT_PORT = 27561
MAX_FRAME = 262144
MAX_GAME = 1080
# These slots are part of the invitation format. Never renumber a region.
REGIONS = ("aps1-1", "euc1-1", "use1-1", "usw1-1")
RELAYS = tuple("https://" + region + ".relay.n0.iroh.link./" for region in REGIONS)
U32 = struct.Struct("!I")
HOST = 0xC0
DIRECT = 0xCF
PRACTICE = False


class RoomError(Exception):
    """A short error code meant for the local UI."""


def address(value):
    try:
        ip = ipaddress.IPv4Address(value)
    except ValueError as exc:
        raise RoomError("address") from exc
    if ip.is_multicast or ip.is_reserved or ip.is_unspecified or ip.is_link_local:
        raise RoomError("address")
    return ip


@dataclass(frozen=True)
class Invite:
    secret: bytes
    relay: str = ""
    ip: str = ""

    def code(self):
        if self.ip:
            raw = bytes([DIRECT]) + address(self.ip).packed + self.secret + b"\0"
        else:
            if self.relay not in RELAYS:
                raise RoomError("region")
            raw = bytes([HOST + RELAYS.index(self.relay)]) + self.secret
        raw += binascii.crc_hqx(raw, 0xFFFF).to_bytes(2, "big")
        chars = base64.b32encode(raw).decode("ascii")
        code = "-".join(chars[i:i+4] for i in range(0, len(chars), 4))
        return "DUO-" + code if PRACTICE else code

    @classmethod
    def parse(cls, text):
        compact = "".join(text.upper().split()).replace("-", "")
        duo = len(compact) in (27, 35) and compact.startswith("DUO")
        if duo != PRACTICE:
            raise RoomError("mode")
        if duo:
            compact = compact[3:]
        if len(compact) not in (24, 32):
            raise RoomError("code")
        try:
            raw = base64.b32decode(compact)
        except (ValueError, binascii.Error) as exc:
            raise RoomError("code") from exc
        if binascii.crc_hqx(raw[:-2], 0xFFFF) != int.from_bytes(raw[-2:], "big"):
            raise RoomError("code")
        if raw[0] == DIRECT and len(raw) == 20 and raw[-3] == 0:
            return cls(raw[5:17], ip=str(address(raw[1:5])))
        if HOST <= raw[0] < HOST + len(RELAYS) and len(raw) == 15:
            return cls(raw[1:13], relay=RELAYS[raw[0] - HOST])
        raise RoomError("version")

    def host_key(self):
        # A fresh high-entropy invitation per room. Nothing persistent on disk.
        return hmac.digest(self.secret, ALPN + b"/host", "sha256")

    def guest_pass(self):
        return hmac.digest(self.secret, ALPN + b"/guest", "sha256")

    def target(self):
        public = iroh.SecretKey.from_bytes(self.host_key()).public()
        addresses = [f"{self.ip}:{DIRECT_PORT}"] if self.ip else []
        return iroh.EndpointAddr(public, self.relay or None, addresses)


async def bind(host, invitation):
    opts = iroh.EndpointOptions(
        preset=iroh.preset_minimal(), alpns=[ALPN],
        secret_key=invitation.host_key() if host else None,
        bind_addr=f"0.0.0.0:{DIRECT_PORT}" if host and invitation.ip else None,
        relay_mode=(iroh.RelayMode.disabled() if invitation.ip else
                    iroh.RelayMode.default_mode()))
    return await iroh.Endpoint.bind(opts)


def frame(data):
    return U32.pack(len(data)) + data


async def read_frame(read_exact, limit=MAX_FRAME):
    length, = U32.unpack(await read_exact(4))
    if not 1 <= length <= limit:
        raise RoomError("packet")
    return await read_exact(length)


async def until_one(*coroutines):
    tasks = [asyncio.create_task(c) for c in coroutines]
    try:
        done, _ = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
        for t in done:
            t.result()
    finally:
        for t in tasks:
            t.cancel()
        await asyncio.gather(*tasks, return_exceptions=True)


def valid_game(data, from_host):
    if from_host:
        return ((data.startswith(b"F") and 2 <= len(data) <= MAX_GAME)
                or (data.startswith(b"Z") and len(data) == 1 + 17 * 12)
                or (data.startswith(b"Y") and len(data) == 245)
                or (data.startswith(b"B") and 225 <= len(data) <= 1077 and len(data) % 4 == 1)
                or (data[:1] in (b"T", b"S") and len(data) == 861))
    return data.startswith(b"M") and len(data) in (17, 21)


def valid_reliable(data, from_host):
    if data[:1] == b"V":
        # One of eight RGB strips. No paths, account identifiers or notes.
        return len(data) == 21610 and data[9] < 8
    if data[:1] == b"U":
        return 1 < len(data) <= 100
    if from_host:
        return data[:1] in (b"L", b"W") and 1 < len(data) <= MAX_FRAME
    return data[:1] == b"A" and 1 < len(data) <= 128


class Room:
    def __init__(self, reader, writer):
        self.reader, self.writer = reader, writer
        self.host = False
        self.peer = None
        self.pending = set()
        self.reliable = None
        self.sequence = 0
        self.ep = None
        self.ticket = None

    async def tell(self, data):
        self.writer.write(frame(data))
        await self.writer.drain()

    async def local_inputs(self):
        while True:
            msg = await read_frame(self.reader.readexactly)
            peer = self.peer
            if peer is None or self.reliable is None:
                # Reservation is not admission. Wait for play() to create the stream queue.
                continue
            if self.host and msg == b"X":
                # Local IPC only. Keep the listener available after a denied ticket.
                peer.close(0, b"denied")
            elif valid_game(msg, self.host):
                self.sequence = (self.sequence + 1) & 0xFFFFFFFF
                try:
                    peer.send_datagram(U32.pack(self.sequence) + msg)
                except iroh.IrohError:
                    # A final physics frame can race with conn.closed(). End
                    # this connection only. The host must keep listening with
                    # its existing invitation for the next guest.
                    with contextlib.suppress(iroh.IrohError):
                        peer.close(0, b"left")
            elif valid_reliable(msg, self.host):
                if self.reliable.full():
                    peer.close(7, b"busy")
                else:
                    self.reliable.put_nowait(msg)

    async def send_reliable(self, send):
        while True:
            await send.write_all(frame(await self.reliable.get()))

    async def recv_reliable(self, recv):
        start = time.monotonic()
        count = 0
        strips = 0
        while True:
            msg = await read_frame(recv.read_exact, 21610 if self.host else MAX_FRAME)
            if time.monotonic() - start > 1:
                start, count, strips = time.monotonic(), 0, 0
            if msg[:1] == b"V":
                strips += 1
            count += 1
            if count > 80 or strips > 16 or not valid_reliable(msg, not self.host):
                raise RoomError("packet")
            await self.tell(msg)

    async def recv_game(self, conn):
        last = {}
        while True:
            # Admission can include a server round trip and a long ledger.
            packet = await asyncio.wait_for(conn.read_datagram(), 12 if last else 80)
            if len(packet) < 5 or not valid_game(packet[4:], not self.host):
                raise RoomError("packet")
            seq, = U32.unpack_from(packet)
            # Village traffic and work frames are independently replaceable.
            channel = packet[4:5]
            if channel not in last or 0 < ((seq - last[channel]) & 0xFFFFFFFF) < 0x80000000:
                last[channel] = seq
                await self.tell(packet[4:])

    async def latency(self, conn):
        while True:
            for p in conn.paths():
                if p.is_selected:
                    kind = "relay" if p.is_relay else "direct"
                    await self.tell(f"P{kind} {p.rtt_ms}".encode())
                    break
            await asyncio.sleep(1)

    async def play(self, conn, recv, send):
        self.sequence = 0
        self.reliable = asyncio.Queue(maxsize=32)
        self.peer = conn
        try:
            await self.tell(b"+")
            await until_one(self.recv_game(conn), self.send_reliable(send),
                            self.recv_reliable(recv), self.latency(conn),
                            conn.closed())
        finally:
            self.peer = None
            self.reliable = None
            conn.close(0, b"left")

    async def welcome(self, incoming):
        conn = None
        try:
            conn = await asyncio.wait_for((await incoming.accept()).connect(), 6)
            stream = await asyncio.wait_for(conn.accept_bi(), 5)
            recv, send = stream.recv(), stream.send()
            proof = await asyncio.wait_for(recv.read_exact(32), 4)
            if not hmac.compare_digest(proof, self.ticket.guest_pass()):
                return
            if self.peer is not None:
                await send.write_all(b"X")
                await asyncio.sleep(0.25)
                return
            # Reserve the only slot before the first write can yield.
            self.peer = conn
            try:
                await send.write_all(b"Y")
                await self.play(conn, recv, send)
            finally:
                self.peer = None
                await self.tell(b"-")
        except (iroh.IrohError, RoomError, OSError, asyncio.TimeoutError):
            pass
        finally:
            if conn is not None:
                conn.close(0, b"done")

    async def listen(self):
        await self.tell(b"C" + self.ticket.code().encode())
        try:
            while True:
                incoming = await self.ep.accept_next()
                if incoming is None:
                    return
                if len(self.pending) >= 5:
                    await incoming.refuse()
                    continue
                task = asyncio.create_task(self.welcome(incoming))
                self.pending.add(task)
                task.add_done_callback(self.pending.discard)
        finally:
            for task in self.pending:
                task.cancel()
            await asyncio.gather(*self.pending, return_exceptions=True)

    async def visit(self):
        conn = await asyncio.wait_for(self.ep.connect(self.ticket.target(), ALPN), 18)
        try:
            stream = await conn.open_bi()
            recv, send = stream.recv(), stream.send()
            await send.write_all(self.ticket.guest_pass())
            if await asyncio.wait_for(recv.read_exact(1), 6) != b"Y":
                raise RoomError("full")
            try:
                await self.play(conn, recv, send)
            except (iroh.IrohError, asyncio.TimeoutError):
                # A previously admitted guest returns to the rejoin screen.
                return
        finally:
            conn.close(0, b"done")

    async def connect(self, setup):
        self.host = setup.startswith(b"H")
        value = setup[1:].decode("utf8").strip()
        if self.host:
            self.ticket = Invite(secrets.token_bytes(12), ip=str(address(value)) if value else "")
        elif setup.startswith(b"J"):
            self.ticket = Invite.parse(value)
        else:
            raise RoomError("code")
        # When a direct room is immediately reopened, the previous helper
        # may still be shutting down its UDP endpoint. Only that mode binds
        # a fixed port. Keep the normal busy-port message after a short grace.
        retry = iter((.08, .18, .36, .72))
        while True:
            try:
                self.ep = await bind(self.host, self.ticket)
                break
            except iroh.IrohError as exc:
                if not self.host or not self.ticket.ip:
                    raise RoomError("relay" if self.host else "offline") from exc
                delay = next(retry, None)
                if delay is None:
                    raise RoomError("port") from exc
                await asyncio.sleep(delay)
        try:
            if self.host:
                if not self.ticket.ip:
                    await asyncio.wait_for(self.ep.online(), 16)
                    self.ticket = Invite(self.ticket.secret, self.ep.addr().relay_url())
                await self.listen()
            else:
                await self.visit()
        finally:
            try:
                await self.ep.close()
            finally:
                self.ep = None

    async def run(self):
        try:
            setup = await asyncio.wait_for(read_frame(self.reader.readexactly, 256), 8)
            await until_one(self.local_inputs(), self.connect(setup))
        except (EOFError, OSError):
            return
        except RoomError as err:
            await self.tell(b"!" + str(err).encode())
        except (iroh.IrohError, asyncio.TimeoutError):
            await self.tell(b"!relay" if self.host else b"!offline")
        else:
            await self.tell(b"-")


async def main(port, token):
    reader, writer = await asyncio.open_connection("127.0.0.1", port)
    room = Room(reader, writer)
    try:
        await room.tell(b"K" + token.encode("ascii"))
        await room.run()
    finally:
        writer.close()
        with contextlib.suppress(OSError):
            await writer.wait_closed()


if __name__ == "__main__":
    # Practice is a separate, explicitly selected room type. A copied code
    # must never connect a temporary host to a real account or vice versa.
    if sys.argv[3:] == ["--duo-practice"]:
        PRACTICE = True
        ALPN += b"/duo-practice"
    with contextlib.suppress(ConnectionError):
        asyncio.run(main(int(sys.argv[1]), sys.argv[2]))
