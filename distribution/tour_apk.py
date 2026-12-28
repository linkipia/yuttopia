"""Prepare aligned, signed ABI-specific APKs for the existing Yutopia test channel."""
from pathlib import Path
from hashlib import sha256
import os, re, zipfile, subprocess
from collections import defaultdict

root = Path(__file__).resolve().parents[1]
os.chdir(root)
bt = Path(os.environ["LOCALAPPDATA"]) / "Android/Sdk/build-tools/36.0.0"
work = Path(".source/final-tour")
signer = bt / 'apksigner.bat'
themed = "res/mipmap-anydpi-v26/themed_icon.xml"
signature_files = ("META-INF/ANDROIDD.SF","META-INF/ANDROIDD.RSA","META-INF/MANIFEST.MF")

def run(*args):
    p = subprocess.run(list(map(str,args)), check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if p.stderr: print(p.stderr.decode("utf-8","replace")[:350])
    return p.stdout.decode("utf-8","replace")

def verify(file):
    v = run(signer, "verify", "--verbose", "--print-certs", file)
    assert all(f"Verified using v{i} scheme (APK Signature Scheme v{i}): true" in v for i in (2,3))
    return re.search("certificate SHA-256 digest: ([a-f0-9]+)", v)[1]

prior = verify(".source/yutopia-market/yutopia-android-v0.3.0-20261227-r3.apk")
for arch, abi in [("arm64","arm64-v8a"), ("armv7","armeabi-v7a"), ("x86_64","x86_64")]:
    name = "Yutopia-"+arch+".apk"
    release = Path("builds")/name
    tmp = work / (arch+"-rebuilt.apk")
    aligned = work / (arch+"-aligned.apk")
    # This template references both names but the exporter only writes the active icon.
    # Supply the second XML name, preserving every payload byte.
    with zipfile.ZipFile(work/name) as src, zipfile.ZipFile(tmp,"w") as out:
        hashes={}
        for item in src.infolist():
            if item.filename in signature_files: continue
            data=src.read(item)
            hashes[item.filename]=sha256(data).digest()
            out.writestr(item.filename, data, compress_type=item.compress_type, compresslevel=9)
        if themed not in hashes:
            icon = src.read("res/mipmap-anydpi-v26/icon.xml")
            with zipfile.ZipFile(Path(os.environ["APPDATA"])/"Godot/export_templates/4.7.2.stable/android_release.apk") as template:
                assert template.read(themed)==icon
            out.writestr(themed, icon, compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
    run(bt/"zipalign.exe","-P","16","-f","4",tmp,aligned)
    run(signer, "sign", "--ks",Path(os.environ["APPDATA"])/"Godot/keystores/debug.keystore",
        "--ks-pass","env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD",
        "--ks-key-alias",os.environ["GODOT_ANDROID_KEYSTORE_RELEASE_USER"],"--out",release,aligned)
    run(bt/"zipalign.exe","-P","16","-c","4",release)
    assert verify(release)==prior
    tags=run(bt/"aapt2.exe","dump","badging",release)
    assert "name='game.yutopia.blossom' versionCode='4' versionName='0.4.0'" in tags
    assert "native-code: '"+abi+"'" in tags and "screen.portrait" in tags and 'application-debuggable' not in tags
    with zipfile.ZipFile(release) as z:
        assert z.testzip() is None
        assert len(z.namelist())==len(set(z.namelist()))
        assert all(sha256(z.read(n)).digest()==value for n,value in hashes.items())
        assert not any(any(k in n for k in ['.source/', 'distribution/', 'review/', 'assets/tests/', 'assets/tools/','jua-Jua-Regular.ttf','start-options']) for n in z.namelist())
        assert all(any(name in n for n in z.namelist()) for name in ['tour_ui.png-', 'cover.png-', 'TravelKO.ttf-', 'mesh_catalog.gdc'])
        models=[n for n in hashes if n.startswith("assets/models/")]
        assert len(models)==345, len(models)
        assert sum(n.endswith(".oggvorbisstr") for n in hashes)==12
        assert sum(n.endswith(".ctex") for n in hashes)>=19
        media=[h for n,h in hashes.items() if n.endswith((".ctex",".res",".oggvorbisstr",".sample",".fontdata"))]
        assert len(media)==len(set(media)), "Repeated asset"
        print(name,release.stat().st_size,sha256(release.read_bytes()).hexdigest(),len(media),"assets verified",flush=True)
