"""Build Guild Panel or Tank Tools (--tank). Publishing requires GitHub Actions."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time
import zipfile

REPO = "AlohaG0/Guild-Panel"
TANK = "--tank" in sys.argv[1:]
if TANK:
    VERSION = "1.1.6"
    FOLDER = "TankAlertsForever"
    TAG = "tank-tools-v" + VERSION
    TITLE = f"Tank Tools Forever {VERSION}"
    LUA = ("Locale.lua", "Bootstrap.lua", "Style.lua", "Chat.lua", "TankAlertsForever.lua",
           "Shout.lua", "Ready.lua", "SettingsWindow.lua")
    MEDIA = ("BattleShout", "BattleShoutVariant1", "BattleShoutVariant2", "BattleShoutVariant3",
             "RoundedFrame", "RoundedMask")
    ASSETS = tuple(f"Media/{icon}.tga" for icon in MEDIA) + tuple(
        f"Sounds/{voice}_{level:03d}.wav"
        for voice in ("krik", "shout_en") for level in range(10, 101, 10))
else:
    VERSION = "0.7.6"
    FOLDER = "GuildPanel"
    TAG = "v" + VERSION
    TITLE = f"Guild Panel {VERSION} — Head Hunters"
    LUA = ("Model.lua", "Client.lua", "Members.lua", "UI.lua", "Chat.lua", "Core.lua")
    ASSETS = ("HeadHunters.tga", "BloodIron.tga")

NAME = f"{FOLDER}-{VERSION}"
NOTES = Path("releases") / (f"TankTools-{VERSION}.md" if TANK else NAME + ".md")
FILES = (FOLDER + ".toc", *LUA, "README.md", *ASSETS)


def build():
    paths = [Path(FOLDER) / name for name in FILES]
    sources = {}
    for path in paths:
        data = path.read_bytes()
        if path.suffix in {".toc", ".lua", ".md"}:
            data = data.replace(b"\r\n", b"\n")
        sources[path.as_posix()] = data
    toc = sources[f"{FOLDER}/{FOLDER}.toc"].decode("utf-8").splitlines()
    if ("## Version: " + VERSION not in toc or
            [line for line in toc if line.endswith(".lua")] != list(LUA)):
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
    title = TITLE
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
    gh("release", "edit", TAG, "--draft=false", "--latest=false" if TANK else "--latest=true")
    print("Published", draft["html_url"], digest)


if __name__ == "__main__":
    package = build()
    if sys.argv[1:] in (["--publish"], ["--tank", "--publish"]):
        publish(*package)
