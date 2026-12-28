"""Stage 0.5.5 while preserving all prior Yutopia and Bowl Pop downloads and the existing relay."""
from pathlib import Path
from hashlib import sha256
from shutil import copyfile
import json

root = Path(__file__).resolve().parents[1]
old = root / ".source/yutopia-hq"
dest = root / ".source/yutopia-live"
site = dest / "site"
release = root / "builds/Yutopia-0.5.5-Live-arm64.apk"
manifest = json.loads((old / "manifest.json").read_text(encoding="utf-8"))
name = "yutopia-android-v0.5.5-20261227-r11.apk"


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def inventory(folder):
    return {f.relative_to(folder).as_posix(): digest(f) for f in folder.rglob("*") if f.is_file()}


assert inventory(old / "site") == manifest["inventory"]
assert digest(dest / "before.html") == manifest["inventory"]["index.html"]
active = json.loads((dest / "preflight.json").read_text(encoding="utf-8-sig"))[0]
assert active["Branch"] == "main" and active["Deployment"] == "https://caa2a9bd.linkpia-bowl-pop.pages.dev"
for key in manifest["inventory"]:
    target = site / key
    target.parent.mkdir(parents=True, exist_ok=True)
    copyfile(old / "site" / key, target)

variants = {name:release}
for arch in ["armv7","x86_64"]:
    variants[name[:-4]+"-"+arch+".apk"]=root/("builds/Yutopia-0.5.5-Live-"+arch+".apk")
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
assert all(digest(old / fn)==sha for fn,sha in manifest["downloads"].items())
assert html.count("0.4.1 · 최적화")==1
html=html.replace("0.4.1 · 최적화","0.5.5 · 라이브 버전")
head,content=html.split('id="yutopia"',1)
assert content.count("Android 테스트 버전")==1
html=head+'id="yutopia"'+content.replace("Android 테스트 버전","Android APK",1)
prior_entries=json.loads((old/"site/_worker.js").read_text(encoding="utf-8").split("const releases = ",1)[1].split(";",1)[0])
for fn in variants:
    previous=fn.replace("0.5.5-20261227-r11","0.4.1-20261227-r5")
    assert previous in manifest["downloads"] and previous in html
    before=f'{prior_entries[previous]["size"]/1e6:.2f} MB'
    after=f'{records[fn]["size"]/1e6:.2f} MB'
    assert html.count(before)==1
    html=html.replace(previous,fn).replace(before,after)
assert html.count("0.5.5 · 라이브 버전")==1 and html.count(name)==2 and f"{release.stat().st_size/1e6:.2f} MB" in html
assert all(html.count(fn)>=1 for fn in variants)
(site / "index.html").write_text(html,encoding="utf-8",newline="\n")
new = inventory(site)
assert set(new) == set(manifest["inventory"]) | {x[1:] for x in parts}
assert all(new[k] == v for k,v in manifest["inventory"].items() if k not in ["index.html","_worker.js"])
entries = json.loads(worker.split("const releases = ",1)[1].split(";",1)[0])
assert set(entries)==set(prior_entries)|set(variants)
assert all(entries[k]==data for k,data in prior_entries.items())
for apk, data in entries.items():
    total = sha256()
    length = 0
    for url in data["parts"]:
        blob = (site / url[1:]).read_bytes()
        length += len(blob)
        total.update(blob)
    assert length == data["size"]
    if apk in variants:
        assert total.hexdigest()==digest(variants[apk])
    elif apk in manifest['downloads']:
        assert total.hexdigest()==manifest['downloads'][apk]
    else:
        assert all(url[1:] in manifest['inventory'] for url in data["parts"])
    print(apk,length,total.hexdigest())
(dest / "manifest.json").write_text(json.dumps({
    "name":name,"size":release.stat().st_size,"sha256":digest(release),"inventory":new, "downloads":{k:digest(v) for k,v in variants.items()}
},indent=2),encoding="utf-8")
