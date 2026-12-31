#!/usr/bin/env python3
"""Runs commands inside the lab. `serve <run-dir>` listens there, `call <socket>` sends
its stdin and prints the answer. A call ends when its command does, whatever it left running."""
import socket, subprocess, sys, threading, pathlib

def everything(sock):
    parts = []
    while part := sock.recv(65536): parts.append(part)
    return b"".join(parts)

def answer(conn, run):
    child = subprocess.Popen(["bash", str(pathlib.Path(__file__).with_name("ctl.sh")), run], stdin=subprocess.PIPE, stdout=conn.fileno(), stderr=subprocess.STDOUT)
    child.communicate(everything(conn))
    conn.shutdown(socket.SHUT_RDWR); conn.close()

sock = socket.socket(socket.AF_UNIX)
if sys.argv[1] == "serve":
    sock.bind(sys.argv[2] + "/ctl.sock"); sock.listen(16)
    while True: threading.Thread(target=answer, args=(sock.accept()[0], sys.argv[2]), daemon=True).start()
sock.connect(sys.argv[2]); sock.sendall(sys.stdin.buffer.read()); sock.shutdown(socket.SHUT_WR)
while part := sock.recv(65536): sys.stdout.buffer.write(part); sys.stdout.buffer.flush()
