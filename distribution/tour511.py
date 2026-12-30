"""Stage only verified public files for the 0.5.11 Linkpia release. No credentials or network access."""
import hashlib
import json
from pathlib import Path
import re
import shutil
import sys

root = Path(__file__).resolve().parents[1]
work = root / ".source/play-0511-r17"
site = work / "site"
old = root / ".source/yutopia-live/site"
base = Path(sys.argv[1]).resolve()
source = Path(__file__).parent
builds = {
    "apk": ("Yutopia-0.5.11-Tour-arm64.apk", "0858ab24e89c32bf460b9bcf02671e6740b19ef671be0019c5b595ce2d8055a0"),
    "aab": ("Yuttopia-0.5.11-r17-Play.aab", "0b056b3b278b807ebba33b9e47daeb3e641fce9b765941f91bdc5ee4b400ae93")
}

def read(path):
    return path.read_text(encoding="utf-8")

def write(path, text):
    path.write_text(text, encoding="utf-8", newline="\n")

def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def inventory(folder):
    return {p.relative_to(folder).as_posix():digest(p) for p in folder.rglob('*') if p.is_file()}

def releases(folder):
    raw = read(folder / "_worker.js").split("const releases = ",1)[1].split(";",1)[0]
    return raw, json.loads(raw)

if not __debug__:
    raise RuntimeError("Run with validation enabled")
bowl = json.loads(read(base.parent / "r47-manifest.json"))
assert inventory(base) == bowl["inventory"]
assert digest(base/"index.html") == digest(work/"active.html") == "a7d90d69a693feae84b9a8ecf2eccf2b15748f27b9fc839bec2469eec7867a61"
assert digest(base/"style.css") == digest(work/"active.css")
previous = json.loads(read(old.parent/"manifest.json"))
assert inventory(old) == previous["inventory"]
(site/"files").mkdir(parents=True,exist_ok=True)
raw, items = releases(base)
routes = json.loads(read(base/"_routes.json"))
assert routes['include'] == ["/bowlpop-android-*","/game/*"]
routes['include'].append("/yutopia-android-*")
write(site/"_routes.json",json.dumps(routes,indent=2)+"\n")
for name, record in releases(old)[1].items():
    if name.startswith("yutopia-android-"):
        items[name] = record
for name, record in items.items():
    folder = old if name.startswith("yutopia-") else base
    for chunk in record["parts"]:
        assert re.fullmatch(r"/files/[\w.-]+\.bin",chunk)
        if not (site/chunk[1:]).exists() or digest(site/chunk[1:]) != digest(folder/chunk[1:]):
            shutil.copyfile(folder/chunk[1:],site/chunk[1:])

section = read(source/"tour511.html")
published = {}
for ext,(filename,expected) in builds.items():
    file = root/"builds"/filename
    assert digest(file) == expected
    name = "yutopia-android-v0.5.11-r17" + ("-play.aab" if ext=="aab" else ".apk")
    size = file.stat().st_size
    chunks = []
    with file.open("rb") as f:
        while chunk := f.read(24*1024*1024):
            part = f"/files/{name}.part{len(chunks)+1}.bin"
            chunks.append(part)
            (site/part[1:]).write_bytes(chunk)
    items[name] = {"size":size, "parts":chunks}
    published[ext] = {"name":name,"size":size,"sha256":expected}
    section = section.replace(f"@{ext.upper()}@",name).replace(f"@{ext.upper()}_SIZE@",f"{size/1e6:.2f}")

worker = read(base/"_worker.js").replace(raw,json.dumps(items,indent=2))
# Forward the earlier download URL to the corrected Google Play package.
lookup = "const apkName = url.pathname.slice(1);"
assert worker.count(lookup) == 1
worker = worker.replace(lookup, '''const apkName = url.pathname === "/yutopia-android-v0.5.11-r17.aab"
      ? "yutopia-android-v0.5.11-r17-play.aab" : url.pathname.slice(1);''')
# Fetch large bundles in order. Don't block on all seven response streams at once.
marker = "    const parts = await Promise.all(release.parts.map"
assert worker.count(marker) == 1 and 'apkName.endsWith(".aab")' in worker
worker = worker.replace(marker, '''    if (release.parts.length > 6) {
      const { readable, writable } = new FixedLengthStream(release.size);
      const streamBundle = async () => {
        for (const [i, path] of release.parts.entries()) {
          const part = await env.ASSETS.fetch(new Request(new URL(path, url)));
          if (part.status !== 200 || !part.body || part.headers.get("Content-Type")?.startsWith("text/html")) {
            await part.body?.cancel();
            throw new Error("Missing bundle part");
          }
          await part.body.pipeTo(writable, { preventClose: i + 1 < release.parts.length });
        }
      };
      context.waitUntil(streamBundle().catch(async (error) => {
        await writable.abort(error).catch(() => {});
        console.error("Bundle download interrupted", error);
      }));
      return new Response(readable, { headers });
    }

''' + marker)
write(site/"_worker.js",worker)
html = read(base/"index.html")
html = html.replace("Linkpia의 Bowl Pop Android","Linkpia의 Bowl Pop과 윷토피아 Android").replace("<title>Bowl Pop Android","<title>Bowl Pop · 윷토피아 Android")
html = html.replace("style.css?v=r47","style.css?v=r47-yut17").replace("Android 다운로드 다운로드", "Android 다운로드")
html = html.replace('    <a class="guide-link" href="#install">설치 안내</a>', '''    <nav class="game-nav" aria-label="바로 가기">
      <a class="guide-link" href="#yutopia">윷토피아</a>
      <a class="guide-link" href="#install">설치 안내</a>
    </nav>''')
html = html.replace('    <section class="install"',section+'\n    <section class="install"')
html = html.replace('Android 기기에서 위 버튼을 눌러 파일을 받으세요.','원하는 게임의 ‘APK 다운로드’를 누르세요. AAB는 Google Play에 제출할 때 쓰는 파일입니다.')
html = re.sub(r'다운로드 알림 또는 파일 앱에서 <span class="filename">[^<]+</span>를 여세요\.', '다운로드 알림이나 파일 앱에서 방금 받은 .apk 파일을 여세요.',html)
html = html.replace('<strong>Bowl Pop 설치</strong>','<strong>게임 설치</strong>')
assert html.count('id="yutopia"')==1 and html.count(' download=')==4 and 'href="#yutopia"' in html
write(site/"index.html",html)
write(site/"style.css",read(base/"style.css")+"\n"+read(source/"tour511.css"))
shutil.copyfile(root/"art/cover.png",site/"yutopia-tour-17.png")
public = {"_worker.js","_routes.json","index.html","style.css","yutopia-tour-17.png"}
known = {v["name"]:v["sha256"] for v in [bowl,bowl["bundle"],previous,*published.values()]}
for name, record in items.items():
    hasher,size = hashlib.sha256(),0
    for chunk in record["parts"]:
        data = (site/chunk[1:]).read_bytes()
        hasher.update(data)
        public.add(chunk[1:])
        size += len(data)
    assert size == record["size"] and hasher.hexdigest() == known.get(name,hasher.hexdigest())
all_files = inventory(site)
assert set(all_files)==public
manifest = dict(published=published, inventory=all_files, bowl=[{k:v[k] for k in ('name','size','sha256')} for v in [bowl,bowl["bundle"]]])
write(work/"manifest.json",json.dumps(manifest,indent=2))
print(f"{len(items)} downloads, {len(all_files)} public files checked.",published)

