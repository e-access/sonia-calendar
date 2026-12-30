#!/usr/bin/env python3
"""Installs Swift on a Linux machine that cannot reach download.swift.org.

Takes the toolchain layer out of the official Docker image for Ubuntu 24.04 and checks its digest.
Usage: Scripts/install-swift-linux.py [folder]    (default: /opt/swift)
Then:  export PATH=/opt/swift/usr/bin:$PATH && swift test
"""
import hashlib
import json
import pathlib
import platform
import subprocess
import sys
import tempfile
import urllib.request

TAG = "6.3-noble"
REGISTRY = "https://registry-1.docker.io/v2/library/swift"
LOGIN = "https://auth.docker.io/token?service=registry.docker.io&scope=repository:library/swift:pull"


class DropLogin(urllib.request.HTTPRedirectHandler):
    """The registry redirects to a file host that refuses the registry's token."""

    def redirect_request(self, *args):
        request = super().redirect_request(*args)
        request.headers.pop("Authorization", None)
        return request


opener = urllib.request.build_opener(DropLogin)


def fetch(url, **headers):
    return opener.open(urllib.request.Request(url, headers=headers))


def main():
    target = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "/opt/swift")
    if (target / "usr/bin/swift").exists():
        print(f"Swift is already in {target}")
        return
    login = "Bearer " + json.load(fetch(LOGIN))["token"]
    index = json.load(fetch(f"{REGISTRY}/manifests/{TAG}", Authorization=login,
                            Accept="application/vnd.oci.image.index.v1+json"))
    machine = {"x86_64": "amd64", "aarch64": "arm64"}[platform.machine()]
    image = next(m["digest"] for m in index["manifests"] if m["platform"]["architecture"] == machine)
    manifest = json.load(fetch(f"{REGISTRY}/manifests/{image}", Authorization=login,
                               Accept="application/vnd.oci.image.manifest.v1+json"))
    # The toolchain is by far the largest layer.
    layer = max(manifest["layers"], key=lambda item: item["size"])
    print(f"Downloading {layer['size'] // 1_000_000} MB")
    with tempfile.NamedTemporaryFile(suffix=".tgz") as file:
        digest = hashlib.sha256()
        with fetch(f"{REGISTRY}/blobs/{layer['digest']}", Authorization=login) as response:
            while chunk := response.read(1 << 20):
                digest.update(chunk)
                file.write(chunk)
        file.flush()
        if "sha256:" + digest.hexdigest() != layer["digest"]:
            sys.exit("The download is damaged. Try again.")
        target.mkdir(parents=True, exist_ok=True)
        subprocess.run(["tar", "xzf", file.name, "-C", str(target)], check=True)
    print(f"Done. Run: export PATH={target}/usr/bin:$PATH")


main()
