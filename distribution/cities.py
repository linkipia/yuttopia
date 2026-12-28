"""Stage 0.2.0 while preserving all v0.1.0 and Bowl Pop downloads and the existing relay."""
from pathlib import Path
from hashlib import sha256
from shutil import copyfile
import json

root = Path(__file__).resolve().parents[1]
old = root / ".source/yutopia-public"
dest = root / ".source/yutopia-cities"
site = dest / "site"
release = root / "builds/Yutopia-debug.apk"
manifest = json.loads((old / "yutopia-manifest.json").read_text(encoding="utf-8"))
name = "yutopia-android-v0.2.0-20261227-r2.apk"


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def inventory(folder):
    return {f.relative_to(folder).as_posix(): digest(f) for f in folder.rglob("*") if f.is_file()}


assert inventory(old / "site") == manifest["inventory"]
assert digest(root / ".source/site-now.html") == manifest["inventory"]["index.html"]
active = json.loads((old / "preflight2.json").read_text(encoding="utf-8-sig"))[0]
assert active["Branch"] == "main" and active["Deployment"] == "https://e4cc1b1a.linkpia-bowl-pop.pages.dev"
for key in manifest["inventory"]:
    target = site / key
    target.parent.mkdir(parents=True, exist_ok=True)
    copyfile(old / "site" / key, target)

parts = []
with release.open("rb") as source:
    while chunk := source.read(24 * 1024 * 1024):
        path = "files/" + name[:-4] + f".part{len(parts)+1}.bin"
        (site / path).write_bytes(chunk)
        parts.append("/" + path)

worker = (site / "_worker.js").read_text(encoding="utf-8")
key = "const releases = {"
assert worker.count(key) == 1
record = json.dumps({name: {"size":release.stat().st_size, "parts":parts}}, indent=2)[1:-2]
worker = worker.replace(key, key + record + ",")
(site / "_worker.js").write_text(worker, encoding="utf-8", newline="\n")
html = (site / "index.html").read_text(encoding="utf-8")
assert html.count(manifest["name"]) == 2
html = html.replace(manifest["name"],name).replace(
    "호리와 함께 윷을 던지고, 같은 색 땅을 모아 나만의 마을을 키워 보세요.",
    "전주 한옥마을부터 부산항까지, 우리나라 여덟 도시를 키워 보세요. 기존 앱은 삭제하지 말고 업데이트해 주세요."
).replace("오프라인 플레이 · 한국어와 영어 지원", "0.2.0 · 방문 컨텐츠 추가")
(site / "index.html").write_text(html,encoding="utf-8",newline="\n")
new = inventory(site)
assert set(new) == set(manifest["inventory"]) | {x[1:] for x in parts}
assert all(new[k] == v for k,v in manifest["inventory"].items() if k not in ["index.html","_worker.js"])
entries = json.loads(worker.split("const releases = ",1)[1].split(";",1)[0])
for apk, data in entries.items():
    total = sha256()
    length = 0
    for url in data["parts"]:
        blob = (site / url[1:]).read_bytes()
        length += len(blob)
        total.update(blob)
    expected = digest(release) if apk==name else digest(old / apk)
    assert length == data["size"] and total.hexdigest() == expected
    print(apk,length,total.hexdigest())
(dest / "manifest.json").write_text(json.dumps({
    "name":name,"size":release.stat().st_size,"sha256":digest(release),"inventory":new
},indent=2),encoding="utf-8")
