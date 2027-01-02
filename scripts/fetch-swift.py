#!/usr/bin/env python3
"""Unpacks the Swift 6.4.4 toolchain for Ubuntu 24.04 into a folder. Another version there is replaced.

usage: fetch-swift.py <folder> [6.3.3]   (the older one builds the compiler for Objective-C, which is based on it)

It comes from the official `swift` image on Docker Hub, which holds swift.org's own build, because
cloud machines can often reach Docker Hub but not download.swift.org. Docker itself is not needed.
The image is pinned by its hash, and every download is checked against it.
"""
import hashlib, json, pathlib, platform, shutil, socket, subprocess, sys, tempfile, time, urllib.request

VERSION = sys.argv[2] if len(sys.argv) > 2 else "6.4.4"
IMAGE = {
    "6.4.4": {  # swift:6.4.4-noble
        "x86_64": "sha256:3fbe72cab3c132f3e441b6298f8626d11ff13eb363dcb23dea40871f9c5a4407",
        "aarch64": "sha256:90723937539c8b5df0bf8ce6b38b39b9e5225718d402715e4085974135365c32",
    },
    "6.3.3": {  # swift:6.3.3-noble
        "x86_64": "sha256:bceddd2bdca3bbe8380556b0243c8eaa472d8a77861de97bd3d24263f881513b",
        "aarch64": "sha256:c6a247eee4793ce770f28e90aaabbccf90aa980ff7fe8f4694682250c5c2526f",
    },
}[VERSION]
REGISTRY = "https://registry-1.docker.io/v2/library/swift"

target = pathlib.Path(sys.argv[1])
if (target / "usr/bin/swiftc").exists():
    found = subprocess.run([target / "usr/bin/swiftc", "--version"], capture_output=True, text=True)
    if f"Swift version {VERSION} " in found.stdout + found.stderr: sys.exit()
    print(f"Replacing another version of Swift with {VERSION}", flush=True)

socket.setdefaulttimeout(60)  # for each read, so a download that stands still ends

with urllib.request.urlopen("https://auth.docker.io/token?service=registry.docker.io&scope=repository:library/swift:pull") as r:
    token = json.load(r)["token"]

class KeepTokenHome(urllib.request.HTTPRedirectHandler):
    """Downloads redirect to storage on another host, which must not get the token."""
    def redirect_request(self, *args):
        request = super().redirect_request(*args)
        request.headers.pop("Authorization", None)
        return request

opener = urllib.request.build_opener(KeepTokenHome)

def get(kind, digest, file):
    for left in (2, 1, 0):
        try:
            return get_once(kind, digest, file)
        except OSError as error:
            if not left: raise
            print(f"Trying again, because the download stopped: {error}", flush=True)
            file.seek(0); file.truncate(); time.sleep(5)

def get_once(kind, digest, file):
    request = urllib.request.Request(f"{REGISTRY}/{kind}/{digest}", headers={
        "Authorization": f"Bearer {token}", "Accept": "application/vnd.oci.image.manifest.v1+json"})
    check = hashlib.sha256()
    with opener.open(request) as response:
        while block := response.read(1 << 20):
            check.update(block)
            file.write(block)
    if "sha256:" + check.hexdigest() != digest:
        sys.exit(f"{digest}: the download does not match its hash")
    file.seek(0)

with tempfile.TemporaryFile() as file:
    get("manifests", IMAGE[platform.machine()], file)
    layers = json.load(file)["layers"]
target.parent.mkdir(parents=True, exist_ok=True)
partial = pathlib.Path(tempfile.mkdtemp(dir=target.parent))
partial.chmod(0o755)
try:
    # The toolchain is the largest layer by far.
    with tempfile.NamedTemporaryFile(dir=target.parent) as file:
        get("blobs", max(layers, key=lambda layer: layer["size"])["digest"], file)
        subprocess.run(["tar", "-xzf", file.name, "-C", partial, "--no-same-owner", "usr"], check=True)
    if not (partial / "usr/bin/swiftc").exists():
        sys.exit("The image does not have the expected contents")
    # The old one goes only once the new one is complete.
    if target.exists(): target.rename(partial.with_suffix(".old"))
    partial.rename(target)
finally:
    shutil.rmtree(partial.with_suffix(".old"), ignore_errors=True)
    shutil.rmtree(partial, ignore_errors=True)
