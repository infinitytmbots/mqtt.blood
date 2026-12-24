"""A TCP proxy in front of a broker that loses one chosen packet and cuts the connection there.

The client id says which: `cut-c6-1-anything` loses the first (1) PUBREL (packet type 6) the client
(c) sends, `cut-s4-2-..` the second PUBACK the broker (s) sends. Only the first connection of an id
is cut, so the client can come back and finish. Both ends see the connection end without a word.

Usage: faults.py LISTEN_PORT BROKER_PORT
"""
import re
import socket
import sys
import threading

seen = set()
lock = threading.Lock()


def packets(sock):
    """Yields (type, bytes) for each MQTT packet that arrives."""
    data = b""
    while True:
        while True:
            length, shift, at = 0, 0, 1
            while at < len(data) and data[at] & 0x80:
                length |= (data[at] & 0x7F) << shift
                shift, at = shift + 7, at + 1
            if at >= len(data):
                break
            total = at + 1 + (length | data[at] << shift)
            if len(data) < total:
                break
            yield data[0] >> 4, data[:total]
            data = data[total:]
        more = sock.recv(65536)
        if not more:
            return
        data += more


def client_id(connect):
    at = 1
    while connect[at] & 0x80:
        at += 1
    at += 1 + 6 + 1 + 1 + 2  # length, "MQTT", version, flags, keep-alive
    if connect[at - 4] == 5:
        at += 1 + connect[at]  # properties, short in these tests
    size = int.from_bytes(connect[at : at + 2], "big")
    return connect[at + 2 : at + 2 + size].decode()


def close(*socks):
    for s in socks:
        try:
            s.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass


def forward(source, target, side, plan):
    count = 0
    try:
        for kind, raw in source:
            if side == "c" and kind == 1:
                name = client_id(raw)
                with lock:
                    fresh = name not in seen
                    seen.add(name)
                match = re.match(r"cut-([cs])(\d+)-(\d+)-", name)
                if match and fresh:
                    plan["cut"] = (match[1], int(match[2]), int(match[3]))
            if plan.get("cut", ("", 0, 0))[:2] == (side, kind):
                count += 1
                if count == plan["cut"][2]:
                    return
            target.sendall(raw)
    except OSError:
        pass
    finally:
        close(*plan["socks"])


def main():
    listener = socket.create_server(("127.0.0.1", int(sys.argv[1])))
    while True:
        client, _ = listener.accept()
        broker = socket.create_connection(("127.0.0.1", int(sys.argv[2])))
        for s in (client, broker):
            s.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        plan = {"socks": (client, broker)}
        for args in ((packets(client), broker, "c", plan), (packets(broker), client, "s", plan)):
            threading.Thread(target=forward, args=args, daemon=True).start()


main()
