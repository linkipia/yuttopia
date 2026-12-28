"""Audit localized UI pairs, font coverage and stale translation entries."""
import json, re
from pathlib import Path
from fontTools.ttLib import TTFont

root=Path(__file__).resolve().parents[1]
sources={p.stem:p.read_text(encoding='utf-8') for p in (root/'game').glob('*.gd')}
def pack(name):
    return json.loads(sources[name].split('const PACK=',1)[1])
words,extra=pack('words'),pack('spirit_words')
messages={**words,**extra}
print(len(words),len(extra),'keys; overlapping',words.keys() & extra.keys())
assert not words.keys() & extra.keys()
def fmt(s):return re.findall(r'%(?:%|[0-9.]*[dsf])',s)
for k,l in messages.items():
    assert len(l)==9 and all(s.strip() and fmt(k)==fmt(s) for s in l),(k,l)
q=r'"(?:[^"\\\n]|\\.)*"'
pairs={}
for name,source in sources.items():
    if name in ('words','spirit_words','locale','regions'):continue
    for a,b in re.findall(r'(?:\bt\(|\[)\s*('+q+r')\s*,\s*('+q+r')\s*[\])]',source):
        ko,en=json.loads(a),json.loads(b)
        if not re.search('[가-힣]',ko):continue
        assert fmt(ko)==fmt(en),(ko,en)
        pairs[en]=ko
print('UI pairs',len(pairs),'without pack entry',sorted(set(pairs)-messages.keys()))
assert set(pairs)<=messages.keys()
code='\n'.join(v for n,v in sources.items() if n not in ('words','spirit_words'))
strings={json.loads(s) for s in re.findall(q,code)}
print('No literal references:',sorted(messages.keys()-strings))
assert messages.keys()<=strings
for i,tag in enumerate('ko en ja zh fr de pt id es th fil'.split()):
    fname={'ko':'TravelKO','ja':'TravelJP','zh':'TravelSC','th':'TravelThai'}.get(tag,'lilitaone-LilitaOne-Regular')
    font=TTFont(root/'fonts'/(fname+'.ttf'))
    glyphs=set(map(chr,font.getBestCmap()))
    if tag=='ko':
        assert "korean.fallbacks=[LATIN]" in sources['skin']
        glyphs.update(map(chr,TTFont(root/'fonts/lilitaone-LilitaOne-Regular.ttf').getBestCmap()))
    text=''.join(pairs.values()) if i==0 else ''.join(messages) if i==1 else ''.join(x[i-2] for x in messages.values())
    absent={ch for ch in text if not ch.isspace() and ch not in glyphs}
    print(tag,'distinct characters',len(set(text)),'missing',sorted(absent))
    assert '\ufffd' not in text and not absent
