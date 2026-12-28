"""Stage 0.3.0 while preserving all prior Yutopia and Bowl Pop downloads and the existing relay."""
from pathlib import Path
from hashlib import sha256
from shutil import copyfile
import json

root = Path(__file__).resolve().parents[1]
old = root / ".source/yutopia-cities"
dest = root / ".source/yutopia-market"
site = dest / "site"
release = root / "builds/Yutopia-debug.apk"
manifest = json.loads((old / "manifest.json").read_text(encoding="utf-8"))
name = "yutopia-android-v0.3.0-20261227-r3.apk"


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def inventory(folder):
    return {f.relative_to(folder).as_posix(): digest(f) for f in folder.rglob("*") if f.is_file()}


assert inventory(old / "site") == manifest["inventory"]
assert digest(old / "before3.html") == manifest["inventory"]["index.html"]
active = json.loads((old / "preflight3.json").read_text(encoding="utf-8-sig"))[0]
assert active["Branch"] == "main" and active["Deployment"] == "https://38240429.linkpia-bowl-pop.pages.dev"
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
    "0.2.0 · 방문 컨텐츠 추가", "0.3.0 · AI 자동 진행, 윷 배수, 신수 꾸미기와 상점 추가"
).replace("전주 한옥마을부터 부산항까지, 우리나라 여덟 도시를 키워 보세요. 기존 앱은 삭제하지 말고 업데이트해 주세요.",
    "결제와 광고는 모두 모의 체험이며 실제 요금은 청구되지 않아요. 기존 앱을 삭제하지 말고 업데이트해 주세요.")
assert "0.3.0 · AI 자동 진행" in html and "실제 요금" in html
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
