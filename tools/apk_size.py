"""python tools/apk_size.py builds/Yutopia-debug.apk"""
import collections, os, sys, zipfile

def group(path):
    if path.startswith("lib/"):
        return path.split('/')[1]
    if path.startswith('assets/models/'):
        name = path.rsplit('/', 1)[1]
        return next((s for s in ('place_', 'park','town','board','spirit','hero') if name.startswith(s)), 'other models')
    if path.endswith('.ctex'):
        return 'textures'
    if 'ogg' in path or 'wav' in path:
        return 'music & fx'
    if 'ttf' in path:
        return 'fonts'
    return 'other assets' if path.startswith('assets/') else 'android'

for file in sys.argv[1:]:
    buckets = collections.Counter()
    contents = collections.Counter()
    with zipfile.ZipFile(file) as archive:
        assert archive.testzip() is None
        for item in archive.infolist():
            buckets[group(item.filename)] += item.compress_size
            contents[group(item.filename)] += item.file_size
    print(file, os.path.getsize(file), 'bytes')
    print('group             packed     raw MiB')
    for k, v in buckets.most_common():
        print(f'{k:16} {v/2**20:7.2f} {contents[k]/2**20:7.2f}')
    print('APK %.2f MiB' % (os.path.getsize(file)/2**20))
