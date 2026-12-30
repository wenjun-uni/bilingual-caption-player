"""Build a self-contained, locally signed macOS video player app from an HTML page."""
from pathlib import Path
import argparse
import hashlib
import plistlib
import subprocess
import tempfile
import shutil

p = argparse.ArgumentParser()
p.add_argument("html", type=Path)
p.add_argument("app", type=Path)
args = p.parse_args()
source = Path(__file__).resolve().parent / "launcher"
app = args.app.resolve()
if app.suffix != ".app":
    p.error("Use a target name ending in .app")
if app.exists():
    p.error("Destination exists. Choose a new name to preserve the current bundle.")
data = args.html.read_bytes()
if not data or not data.decode("utf-8").strip():
    p.error("Expected a nonempty UTF-8 player document")
app.parent.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory(dir=source) as temp:
    # Finder adds attributes to .app folders in synced Documents. Sign first.
    root = Path(temp) / "PlayerBundle"
    contents = root / "Contents"
    binary = contents / "MacOS" / "CaptionPlayer"
    assets = contents / "Resources"
    binary.parent.mkdir(parents=True)
    assets.mkdir()
    subprocess.run(["/usr/bin/clang", "-O2", "-fobjc-arc", "-fblocks",
        "-mmacosx-version-min=12.0", "-Wall", "-Wextra", "-framework", "AppKit",
        "-framework", "Foundation", str(source/"Player.m"), "-o", str(binary)], check=True)
    (assets/"index.html").write_bytes(data)
    info = dict(
        CFBundleName=app.stem, CFBundleDisplayName=app.stem,
        CFBundleIdentifier="local.captionplayer.video" + hashlib.sha256(data).hexdigest()[:16],
        CFBundlePackageType="APPL", CFBundleInfoDictionaryVersion="6.0",
        CFBundleExecutable=binary.name, CFBundleVersion="1", CFBundleShortVersionString="1.0",
        LSMinimumSystemVersion="12.0", LSUIElement=True, NSHighResolutionCapable=True,
        NSPrincipalClass="NSApplication")
    (contents/"Info.plist").write_bytes(plistlib.dumps(info))
    subprocess.run(["/usr/bin/codesign","--force","--sign","-","--timestamp=none", str(root)],check=True)
    subprocess.run(["/usr/bin/codesign","--verify","--strict",str(root)], check=True)
    shutil.move(str(root),str(app))
subprocess.run(["/usr/bin/codesign","--verify",str(app)], check=True)
print(app)
