"""Install the exact disposable CI fixture, independent of Ollama's manifest rewriting."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys

REGISTRY = "https://registry.ollama.ai/v2/library/qwen3/"
DIGEST = "7df6b6e09427a769808717c0a93cadc4ae99ed4eb8bf5ca557c90846becea435"


def download(suffix, path, expected):
    subprocess.run(["curl.exe" if os.name == "nt" else "curl", "--fail", "--location",
                    "--silent", "--show-error", "--proto", "=https", "--retry", "2",
                    "--max-time", "300", REGISTRY + suffix, "-o", str(path)], check=True)
    with path.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != expected:
            raise RuntimeError(f"Unexpected SHA-256 for {suffix}")


def install(root):
    root.mkdir(exist_ok=True, parents=True)
    if any(root.iterdir()):
        raise RuntimeError("Use an empty disposable model directory")
    blobs = root / "blobs"
    blobs.mkdir()
    manifest = root / "verified-manifest"
    raw = Path(__file__).with_name("qwen3-0.6b.json").read_bytes()
    if hashlib.sha256(raw).hexdigest() != DIGEST:
        raise RuntimeError("Unexpected fixture manifest")
    manifest.write_bytes(raw)
    model = json.loads(manifest.read_bytes())
    for layer in [model["config"], *model["layers"]]:
        digest = layer["digest"]
        path = blobs / digest.replace(":", "-")
        download("blobs/" + digest, path, digest.removeprefix("sha256:"))
    target = root / "manifests/registry.ollama.ai/library/qwen3/0.6b"
    target.parent.mkdir(parents=True)
    manifest.rename(target)


if __name__ == "__main__":
    if os.environ.get("GITHUB_ACTIONS") != "true" or len(sys.argv) != 2:
        raise SystemExit("This download is only for an opted-in hosted CI job")
    install(Path(sys.argv[1]))
