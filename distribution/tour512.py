"""Build the 0.5.12 test download from the verified combined Linkpia site."""
from pathlib import Path
from hashlib import file_digest, sha256
from zipfile import ZipFile
import json
import re
import shutil
import subprocess

root = Path(__file__).resolve().parents[1]
out = root / ".source/art-0512-r18"
dst = out / "site"
base = root / ".source/play-0511-r17"
src = base / "site"
binary = root / "builds/Yutopia-0.5.12-WorldTour-arm64.apk"
previous = root / "builds/Yutopia-0.5.11-Tour-arm64.apk"
name = "yutopia-android-v0.5.12-r18.apk"
expected = "4ccfa91ed1d9f356d447e877e9e8b5d283bfe995a02f983f39d5ca8526a85d51"

def hash_file(file):
    with file.open("rb") as f:
        return file_digest(f, "sha256").hexdigest()

def inventory(folder):
    return {f.relative_to(folder).as_posix():hash_file(f) for f in folder.rglob("*") if f.is_file()}

def read(f):
    return f.read_text(encoding="utf8")

def write(f, s):
    f.write_text(s, encoding="utf8", newline="\n")

if not __debug__:
    raise RuntimeError("Validation required")
old = json.loads(read(base / "manifest.json"))
assert inventory(src) == old["inventory"]
assert hash_file(binary) == expected and hash_file(previous) == old["published"]["apk"]["sha256"]
assert hash_file(out / "active.html") == hash_file(base / "active.html")
assert hash_file(out / "active.css") == hash_file(base / "active.css")
assert json.loads(read(out / "live.json"))[0]["Deployment"] == "https://88943aad.linkpia-bowl-pop.pages.dev"
with ZipFile(binary) as z:
    assert z.testzip() is None
    files = z.namelist()
    assert not any(n.startswith(("assets/tests/", "assets/review/", "assets/.source/", "assets/tools/", "assets/distribution/")) for n in files)
    assert len(files)==len(set(files))
    gd = z.read("assets/game/main.gdc")
    assert gd[:4] == b"GDSC"
    if int.from_bytes(gd[8:12],"little"):
        decode = "process.stdout.write(require('node:zlib').zstdDecompressSync(require('node:fs').readFileSync(0)))"
        gd = subprocess.run(["node","-e",decode],input=gd[12:],capture_output=True,check=True).stdout
    assert b"PRESS ANY KEY" in gd and b"TitlePrompt" in gd
    assert all(any(key in path for path in files) for key in ("tour_dawn.png-", "tour_nav.png-", "yut_ribbon.png-", "VoyageRound.ttf-", "VoyageHangul.ttf-"))
    assert not any("tour_ui.png-" in f or "cover.png-" in f for f in files)
for key, digest in old["inventory"].items():
    target = dst / key
    target.parent.mkdir(exist_ok=True,parents=True)
    if not target.is_file() or hash_file(target) != digest:
        shutil.copyfile(src/key, target)

parts = []
with binary.open("rb") as f:
    while chunk := f.read(24*1024*1024):
        part = f"files/{name}.part{len(parts)+1}.bin"
        (dst/part).write_bytes(chunk)
        parts.append("/"+part)
size = binary.stat().st_size
worker = read(src / "_worker.js")
raw = worker.split("const releases = ",1)[1].split(";",1)[0]
releases = json.loads(raw)
assert name not in releases and "release.parts.length > 6" in worker
releases[name] = {"size":size,"parts":parts}
write(dst / "_worker.js",worker.replace(raw,json.dumps(releases,indent=2),1))
cover = "yutopia-tour-18.png"
shutil.copyfile(root / "art/tour_dawn.png", dst / cover)
html = read(src / "index.html")
start = html.index('<section class="hero yutopia"')
end = html.index("</section>",start)
block = html[start:end]
assert block.count(old["published"]["apk"]["name"]) == 2
block = block.replace(old["published"]["apk"]["name"],name).replace("WORLD TOUR &nbsp;·&nbsp; v0.5.11","WORLD TOUR &nbsp;·&nbsp; v0.5.12")
block = block.replace("125.33 MB",f"{size/1e6:.2f} MB").replace("안드로이드 설치용 · ARM64","v0.5.12 · ARM64")
block = block.replace("Google Play 제출용 · 빌드 17","Google Play · v0.5.11 (17)")
block = block.replace('yutopia-tour-17.png" width="941" height="1672"',cover+'" width="887" height="1774"')
block = block.replace('신수와 함께 윷을 던져 12개국을 여행해 보세요.','새로워진 윷판에서 신수와 함께 12개국을 여행해 보세요.')
block = block.replace("진행도를 유지하려면 기존 앱을 지우지 않고 APK로 업데이트해 주세요.", "기존 진행도를 이어가려면 앱을 지우지 말고 업데이트한 뒤 ‘게스트로 시작’을 선택하세요.")
html = html[:start]+block+html[end:]
assert html.count('id="yutopia"')==1 and html.count(' download=')==4 and html.count(name)==2
for x in old["bowl"]+[old["published"]["aab"]]:
    assert html.count(x["name"])==2
write(dst / "index.html", html)
allowed = set(old["inventory"]) | {path[1:] for path in parts} | {cover}
index = inventory(dst)
assert set(index) == allowed
assert all(index[k]==v for k,v in old["inventory"].items() if k not in ("index.html","_worker.js"))
for fn,record in releases.items():
    length=0
    check=sha256()
    for p in record["parts"]:
        assert re.fullmatch(r"/files/[\w.-]+\.bin",p)
        data=(dst/p[1:]).read_bytes()
        length+=len(data)
        check.update(data)
    assert length==record["size"]
    if fn==name:
        assert check.hexdigest()==expected
published = dict(apk=dict(name=name,size=size,sha256=expected),aab=old["published"]["aab"])
write(out / "manifest.json", json.dumps(dict(published=published,inventory=index,bowl=old["bowl"],previous=old["published"]["apk"]),indent=2))
print(len(releases),"downloads preserved including new APK;",len(index),"public files verified.",published["apk"])

