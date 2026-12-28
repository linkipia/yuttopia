"""Build runtime subsets from the full OFL Jua and Noto Sans sources."""
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools import configLogger
configLogger(level="ERROR")
chars = "".join(f.read_text(encoding='utf8') for f in Path('game').glob('*.gd'))
for lang in ["KO","JP","SC","Thai"]:
    font=TTFont('fonts/jua-Jua-Regular.ttf' if lang=="KO" else '.source/NotoSans'+lang+'.ttf')
    sub=subset.Subsetter()
    extra=range(0xe00,0xe80) if lang=='Thai' else range(0x3000,0x3100)
    sub.populate(unicodes=set(range(0x20,0x251))|set(extra)|set(ord(c) for c in chars))
    original=set(font.getBestCmap())
    sub.subset(font)
    if lang!="KO":
        instantiateVariableFont(font,{"wght":700,**({"wdth":100} if lang=="Thai" else {})},inplace=True)
    name="Travel "+lang
    for k,v in [(1,name),(2,"Bold"),(4,name+" Bold"),(6,"Travel"+lang+"-Bold"),(16,name)]:
        font["name"].setName(v,k,3,1,0x409)
    out="fonts/Travel"+lang+".ttf"
    font.save(out)
    required=original.intersection(map(ord,chars))
    assert required.issubset(TTFont(out).getBestCmap())
    print(lang, len(required), "used codepoints retained")
