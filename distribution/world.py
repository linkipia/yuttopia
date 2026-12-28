"""Stage 0.4.0 while preserving all prior Yutopia and Bowl Pop downloads and the existing relay."""
from pathlib import Path
from hashlib import sha256
from shutil import copyfile
import json

root = Path(__file__).resolve().parents[1]
old = root / ".source/yutopia-market"
dest = root / ".source/yutopia-world"
site = dest / "site"
release = root / "builds/Yutopia-arm64.apk"
manifest = json.loads((old / "manifest.json").read_text(encoding="utf-8"))
name = "yutopia-android-v0.4.0-20261227-r4.apk"


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def inventory(folder):
    return {f.relative_to(folder).as_posix(): digest(f) for f in folder.rglob("*") if f.is_file()}


assert inventory(old / "site") == manifest["inventory"]
assert digest(old / "before4.html") == manifest["inventory"]["index.html"]
active = json.loads((old / "preflight4.json").read_text(encoding="utf-8-sig"))[0]
assert active["Branch"] == "main" and active["Deployment"] == "https://dc2fdb6c.linkpia-bowl-pop.pages.dev"
for key in manifest["inventory"]:
    target = site / key
    target.parent.mkdir(parents=True, exist_ok=True)
    copyfile(old / "site" / key, target)

variants = {name:release}
for arch in ["armv7","x86_64"]:
    variants[name[:-4]+"-"+arch+".apk"]=root/("builds/Yutopia-"+arch+".apk")
records={}
parts=[]
for fn,file in variants.items():
    urls=[]
    with file.open("rb") as source:
        while chunk := source.read(24 * 1024 * 1024):
            path="files/"+fn[:-4]+f".part{len(urls)+1}.bin"
            (site / path).write_bytes(chunk)
            urls.append("/"+path)
    records[fn]={"size":file.stat().st_size,"parts":urls}
    parts.extend(urls)
worker = (site / "_worker.js").read_text(encoding="utf-8")
key = "const releases = {"
assert worker.count(key) == 1
record=json.dumps(records,indent=2)[1:-2]
worker=worker.replace(key,key+record+",")
(site / "_worker.js").write_text(worker, encoding="utf-8", newline="\n")
html = (site / "index.html").read_text(encoding="utf-8")
assert html.count(manifest["name"]) == 2
note='<p class="release-note">0.3.0 · AI 자동 진행, 윷 배수, 신수 꾸미기와 상점 추가</p>'
assert html.count(note)==1
_,v7,x86=variants
def mb(fn):
    return format(records[fn]["size"]/1e6,".2f")+" MB"
html=html.replace(manifest["name"],name).replace('>윷토피아 APK 다운로드</a>',f'>윷토피아 APK 다운로드 · {mb(name)}</a>')
html=html.replace(note,f"""<p class="release-note">0.4.0 · 최종본</p>
        <details class="release-note">
          <summary style="cursor:pointer">다른 기기용 APK</summary>
          <p>기본 다운로드는 64비트 ARM용입니다. 32비트 기기나 PC 에뮬레이터는 아래에서 선택하세요.</p>
          <p><a href="{v7}" download>32비트 ARM · {mb(v7)}</a></p>
          <p><a href="{x86}" download>x86-64 · {mb(x86)}</a></p>
        </details>""")
assert html.count("0.4.0 · 최종본")==1 and html.count(name)==2
assert all(html.count(fn)>=1 for fn in variants)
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
    expected = digest(variants[apk]) if apk in variants else digest(old / apk)
    assert length == data["size"] and total.hexdigest() == expected
    print(apk,length,total.hexdigest())
(dest / "manifest.json").write_text(json.dumps({
    "name":name,"size":release.stat().st_size,"sha256":digest(release),"inventory":new, "downloads":{k:digest(v) for k,v in variants.items()}
},indent=2),encoding="utf-8")
