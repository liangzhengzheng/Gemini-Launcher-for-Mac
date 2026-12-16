"""Reject home and workspace references, including in Finder aliases."""
import getpass
import socket
import sys
from pathlib import Path

root = Path(sys.argv[1]).resolve(strict=True)
identifiers = {"/Users/", ":Users:", str(Path.home()), str(Path.cwd()), socket.gethostname()}
user = getpass.getuser()
if len(user) >= 5 and user != "admin":
    identifiers.add(user)
patterns = [item.encode(codec) for item in identifiers if len(item) >= 4
            for codec in ("utf-8", "utf-16-le", "utf-16-be")]
for path in root.rglob("*"):
    if path.is_symlink():
        if path != root / "Applications" or path.readlink() != Path("/Applications"):
            raise SystemExit("Unexpected symbolic link: " + str(path.relative_to(root)))
    elif path.is_file() and ".fseventsd" not in path.parts:
        contents = path.read_bytes()
        if any(pattern in contents for pattern in patterns):
            raise SystemExit("Local metadata found: " + str(path.relative_to(root)))
print("PASS: no home, workspace, user or host references in payload")
