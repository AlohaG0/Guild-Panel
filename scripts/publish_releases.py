"""Build Guild Panel from the release commit. Publishing requires GitHub Actions."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time
import zipfile

REPO = "AlohaG0/Guild-Panel"
VERSION = "0.7.1"
TAG = "v" + VERSION
NAME = "GuildPanel-" + VERSION
NOTES = Path("releases") / (NAME + ".md")
FILES = ("GuildPanel.toc", "Model.lua", "Client.lua", "Members.lua", "UI.lua",
         "Chat.lua", "Core.lua", "README.md", "HeadHunters.tga", "BloodIron.tga")


def build():
    paths = [Path("GuildPanel") / name for name in FILES]
    sources = {}
    for path in paths:
        data = path.read_bytes()
        if path.suffix != ".tga":
            data = data.replace(b"\r\n", b"\n")
        sources[path.as_posix()] = data
    toc = sources["GuildPanel/GuildPanel.toc"].decode("utf-8").splitlines()
    if ("## Version: " + VERSION not in toc or
            [line for line in toc if line.endswith(".lua")] != list(FILES[1:7])):
        raise ValueError("Check the package version and Lua load order")
    artifact = Path("dist") / (NAME + ".zip")
    artifact.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(artifact, "w") as archive:
        for name, data in sources.items():
            info = zipfile.ZipInfo(name, (2026, 12, 19, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(artifact) as archive:
        if archive.namelist() != list(sources) or archive.testzip() is not None:
            raise ValueError("Invalid archive manifest or CRC")
        for name, data in sources.items():
            if archive.read(name) != data:
                raise ValueError(name)
    digest = "sha256:" + hashlib.sha256(artifact.read_bytes()).hexdigest()
    print(artifact, digest, flush=True)
    return artifact, digest


def gh(*args):
    return subprocess.check_output(["gh", *args, "--repo", REPO], text=True)


def publish(artifact, digest):
    if (os.environ.get("GITHUB_REPOSITORY") != REPO or
            os.environ.get("GITHUB_REF") != "refs/heads/main" or
            os.environ.get("GITHUB_ACTIONS") != "true"):
        raise SystemExit("Publish from the main branch workflow only")
    source = os.environ["GITHUB_SHA"]
    if subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip() != source:
        raise SystemExit("Unexpected checkout")
    title = f"Guild Panel {VERSION} — Head Hunters"
    def lookup():
        response = subprocess.check_output(
            ["gh", "api", f"repos/{REPO}/releases?per_page=100"], text=True)
        return next((item for item in json.loads(response) if item["tag_name"] == TAG), None)

    release = lookup()
    if release is None:
        gh("release", "create", TAG, "--draft", "--target", source, "--title", title,
           "--notes-file", str(NOTES))
    elif not release["draft"]:
        print(TAG, "is already public. No changes made.")
        return

    # The release list can lag behind creation and asset uploads. Retry reads only.
    def read_draft(require_upload=False):
        for delay in (0, 1, 2, 4, 8, 10):
            if delay:
                time.sleep(delay)
            item = lookup()
            if item is None:
                continue
            if (not item["draft"] or item["target_commitish"] != source or
                    item["name"] != title or
                    (item["body"] or "").replace("\r\n", "\n").strip() != NOTES.read_text(encoding="utf-8").strip()):
                raise SystemExit("Unexpected draft, leaving it untouched")
            if not require_upload or any(a.get("digest") for a in item["assets"]):
                return item
        raise SystemExit("Draft or asset not visible yet. Check before retrying.")

    draft = read_draft()
    if not draft["assets"]:
        gh("release", "upload", TAG, str(artifact))
    assets = read_draft(require_upload=True)["assets"]
    if (len(assets) != 1 or assets[0]["name"] != artifact.name or
            assets[0]["state"] != "uploaded" or assets[0]["digest"] != digest):
        raise SystemExit("Release asset verification failed")
    gh("release", "edit", TAG, "--draft=false", "--latest=true")
    print("Published", draft["html_url"], digest)


if __name__ == "__main__":
    package = build()
    if sys.argv[1:] == ["--publish"]:
        publish(*package)
