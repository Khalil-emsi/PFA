"""Count the open TCP ports of our own cloud gateway, seen from the internet.

Tests ports 1 to 1024 and 26 common higher ports. "Refused" counts as closed.
"""
import socket
import sys
from concurrent.futures import ThreadPoolExecutor

HIGH = [1433, 1521, 1723, 2049, 2222, 2375, 2376, 3000, 3306, 3389, 5000, 5432, 5601, 5900, 5985,
        6379, 8000, 8080, 8443, 8888, 9000, 9090, 9200, 10000, 27017, 51820]


def is_open(address: tuple[str, int]) -> bool:
    try:
        with socket.create_connection(address, timeout=3):
            return True
    except OSError:
        return False


target = sys.argv[1]
ports = [*range(1, 1025), *HIGH]
# 100 at a time keeps this well below anything resembling a flood
with ThreadPoolExecutor(100) as pool:
    found = [port for port, opened in zip(ports, pool.map(is_open, ((target, p) for p in ports))) if opened]
control = int(is_open(("1.1.1.1", 443)))
print(f"control={control} open={len(found)} tested={len(ports)}" + (f" ports={found}" if found else ""))
