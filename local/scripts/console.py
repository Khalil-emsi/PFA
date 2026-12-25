"""Run a command on a VM's serial console, for when SSH is unavailable.

First: VBoxManage controlvm <vm> changeuartmode1 tcpserver <port>
"""
import re
import socket
import sys
import time

port, command = int(sys.argv[1]), sys.argv[2]
MARK = "PFA-END"
with socket.create_connection(("127.0.0.1", port), timeout=5) as link:
    link.settimeout(1)
    # The mark is split so that the echoed command line does not match it
    link.sendall(f"\n{command}; echo PFA-'END'\n".encode())
    output, deadline = b"", time.time() + 25
    while time.time() < deadline and output.count(MARK.encode()) < 1:
        try:
            output += link.recv(4096)
        except socket.timeout:
            pass
text = re.sub(r"\x1b\[[0-9;?]*[A-Za-z]|\x1b\([A-Z]|[\r\x08]", "", output.decode(errors="replace"))
sys.stdout.buffer.write(text.encode("utf-8"))
