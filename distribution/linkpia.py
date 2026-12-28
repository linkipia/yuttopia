"""Stage an additive Yutopia download on the verified Linkpia Bowl Pop r45 site."""
from hashlib import sha256
from pathlib import Path
import json
import shutil
import sys

project = Path(__file__).resolve().parents[1]
build = project / "builds/Yutopia-debug.apk"
art = project / "art/adaptive.png"
stage = project / ".source/yutopia-public"
site = stage / "site"
previous = Path(sys.argv[1]).resolve()
original = json.loads((previous.parent / "r45-manifest.json").read_text(encoding="utf-8"))
apk = "yutopia-android-v0.1.0-20261227-r1.apk"


def hash_file(path):
    return sha256(path.read_bytes()).hexdigest()


def inventory(folder):
    return {f.relative_to(folder).as_posix(): hash_file(f) for f in folder.rglob("*") if f.is_file()}


if inventory(previous) != original["inventory"] or any(p.is_symlink() for p in previous.rglob("*")):
    raise RuntimeError("Unrecognized Linkpia source")
for local, remote in [("index.html", "live.html"), ("style.css", "live.css")]:
    if hash_file(previous / local) != hash_file(stage / remote):
        raise RuntimeError("Production differs from the r45 source")

site.mkdir(exist_ok=True)
(site / "files").mkdir(exist_ok=True)
for part in (previous / "files").iterdir():
    out = site / "files" / part.name
    if not out.exists() or hash_file(part) != hash_file(out):
        shutil.copyfile(part, out)
shutil.copyfile(art, site / "yutopia-hori.png")

parts = []
with build.open("rb") as source:
    while data := source.read(24 * 1024 * 1024):
        key = "files/" + apk.removesuffix(".apk") + f".part{len(parts) + 1}.bin"
        (site / key).write_bytes(data)
        parts.append("/" + key)

routes = json.loads((previous / "_routes.json").read_text(encoding="utf-8"))
routes["include"].append("/yutopia-android-*")
(site / "_routes.json").write_text(json.dumps(routes, indent=2) + "\n", encoding="utf-8", newline="\n")
worker = (previous / "_worker.js").read_text(encoding="utf-8")
marker = "const releases = {"
assert worker.count(marker) == 1
record = json.dumps({apk: {"size": build.stat().st_size, "parts": parts}}, indent=2)[1:-2]
worker = worker.replace(marker, marker + record + ",")
(site / "_worker.js").write_text(worker, encoding="utf-8", newline="\n")
for filename, expected in [(original["name"], original["sha256"]), (apk, hash_file(build))]:
    entry = json.loads(worker.split("const releases = ", 1)[1].split(";", 1)[0])[filename]
    digest = sha256()
    size = 0
    for url in entry["parts"]:
        chunk = (site / url.lstrip("/")).read_bytes()
        digest.update(chunk)
        size += len(chunk)
    assert digest.hexdigest() == expected and size == entry["size"]

page = (previous / "index.html").read_text(encoding="utf-8")
page = page.replace("Linkpia의 Bowl Pop Android", "Linkpia의 Bowl Pop과 윷토피아 Android")
page = page.replace("Bowl Pop Android 다운로드 | Linkpia", "Bowl Pop · 윷토피아 Android 다운로드 | Linkpia")
page = page.replace("style.css?v=r45", "style.css?v=r45-yutopia1")
page = page.replace('    <a class="guide-link" href="#install">설치 안내</a>', '''    <nav aria-label="바로가기">
      <a class="guide-link" href="#yutopia">윷토피아</a>
      <a class="guide-link" href="#install">설치 안내</a>
    </nav>''')
anchor = '    <section class="install"'
assert page.count(anchor) == 1 and page.count(original["name"]) == 3
page = page.replace(anchor, f'''    <section class="hero yutopia" id="yutopia" aria-labelledby="yutopia-title">
      <div class="hero-copy">
        <p class="kicker">Android 테스트 버전</p>
        <h2 id="yutopia-title">윷토피아</h2>
        <p class="intro">호리와 함께 윷을 던지고, 같은 색 땅을 모아 나만의 마을을 키워 보세요.</p>
        <a class="download" href="{apk}" download="{apk}">윷토피아 APK 다운로드</a>
        <p class="release-note">오프라인 플레이 · 한국어와 영어 지원</p>
      </div>
      <div class="hori" aria-hidden="true">
        <div class="path"><i></i><i></i><i></i><i></i><i></i></div>
        <img src="yutopia-hori.png" width="1254" height="1254" alt="" decoding="async">
      </div>
    </section>

''' + anchor)
page = page.replace("Android 기기에서 위 버튼을 눌러 파일을 받으세요.", "Android 기기에서 원하는 게임의 다운로드 버튼을 누르세요.")
page = page.replace(f'다운로드 알림 또는 파일 앱에서 <span class="filename">{original["name"]}</span>를 여세요.', '다운로드 알림이나 파일 앱에서 방금 받은 APK 파일을 여세요.')
page = page.replace("<strong>Bowl Pop 설치</strong>", "<strong>게임 설치</strong>")
assert page.count(apk) == 2 and page.count(original["name"]) == 2
(site / "index.html").write_text(page, encoding="utf-8", newline="\n")
css = (previous / "style.css").read_text(encoding="utf-8") + """
.site-header nav { display:flex; gap:clamp(.7rem, 3vw, 1.5rem); font-size:clamp(.82rem,3.6vw,1rem); }
.yutopia {
  margin-top:1.5rem;
  scroll-margin-top:1rem;
  color:#113d52;
  background:radial-gradient(ellipse at 85% 24%,#b6f9fa 2%,transparent 58%),linear-gradient(125deg,#e3fbf5,#67d9f4);
}
.yutopia h2 { margin:0; line-height:1.08; letter-spacing:-.08em; font-size:clamp(3rem,7vw,5.8rem); font-weight:900; }
.yutopia .intro { max-width:24rem; color:#183d52; }
.yutopia .kicker, .yutopia .release-note { color:#12586a; }
.yutopia .download { color:#fff; background:#103d54; }
.yutopia .download:hover { background:#075f75; }
.yutopia .download:focus-visible { outline-color:#a33a13; }
.hori { align-self:stretch; position:relative; isolation:isolate; min-height:20rem; }
.hori img { position:absolute; top:44%; left:50%; transform:translate(-50%,-50%) rotate(-7deg); width:min(100%,32rem); height:auto; filter:drop-shadow(0 1.2rem 1rem #15546822); }
.path { display:flex; transform:rotate(-10deg); gap:.36rem; position:absolute; width:122%; bottom:6%; left:9%; z-index:-1; }
.path i { flex:1; background:#fffaf0; border-radius:.6rem; box-shadow:0 .5rem #236c8b32; aspect-ratio:1.15; border-top:solid clamp(.6rem,2vw,1.6rem) #ff6572; }
.path i:nth-child(2){border-color:#30bcd3}
.path i:nth-child(3){border-color:#ffb536}
.path i:nth-child(4){border-color:#9d73ff}
@media(max-width:38rem) {
  .yutopia { margin-top:1rem; }
  .hori { min-height:13rem; }
  .hori img { width:min(90%,19rem); top:45%; }
  .yutopia .intro { margin:1rem 0 1.2rem; }
  .path { left:-8%; width:119%; bottom:-8%; }
}
"""
(site / "style.css").write_text(css, encoding="utf-8", newline="\n")
files = inventory(site)
assert set(files) == set(original["inventory"]) | {v[1:] for v in parts} | {"yutopia-hori.png"}
assert all((site / f).stat().st_size <= 24 * 1024 * 1024 for f in files)
out = {"name": apk, "size": build.stat().st_size, "sha256": hash_file(build), "inventory": files}
(stage / "yutopia-manifest.json").write_text(json.dumps(out, indent=2), encoding="utf-8")
print(f"{apk}  {len(parts)} parts, {len(files)} assets verified")
