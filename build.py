"""Generate the portable Cutline HTML and its relative-asset counterpart."""
import os,re,base64,json
from pathlib import Path
os.chdir(Path(__file__).resolve().parent/'site')
def txt(name): return Path(name).read_text()
def inline(file,typ): return 'data:'+typ+';base64,'+base64.b64encode(Path(file).read_bytes()).decode()
def build(portable):
    def asset(name,typ):
        p='assets/'+name
        return inline(p,typ) if portable else p
    data={'CSS':txt('style.css').replace('%%FONT%%',asset('manrope.woff2','font/woff2')),
          'POSTER':asset('poster.jpg','image/jpeg'),'FEATURE':asset('Cutline.mp4','video/mp4'),
          'LIBRARY':'<script>'+txt('assets/library.js')+'</script>' if portable else '<script src="assets/library.js"></script>',
          'THUMBS':json.dumps({f.stem:asset(f.name,'image/jpeg') for f in sorted(Path('assets').glob('[1-5]*.jpg'))}),
          'VTT':json.dumps(txt('assets/Cutline.vtt')),
          'ENGINE':re.sub(r'^export ','',txt('engine.mjs'),flags=re.M),'APP':txt('app.js')}
    rendered=re.sub('%%([A-Z]+)%%',lambda m:data[m[1]],txt('template.html'))
    rendered=rendered.replace('</style>','/*\n'+txt('assets/Manrope-license.txt')+'\n*/\n</style>')
    assert '%%' not in rendered
    out=Path('Cutline.html' if portable else 'index.html')
    out.write_text(rendered)
    print(out,out.stat().st_size)
build(False)
build(True)

# Keep the published directory limited to the viewer and its assets.
from shutil import copyfile
docs = Path('../docs')
(docs / 'assets').mkdir(parents=True, exist_ok=True)
(docs / '.nojekyll').touch()
copyfile('index.html', docs / 'index.html')
for filename in ('Cutline.vtt', 'Cutline.mp4', 'library.js', 'Manrope-license.txt',
                 'manrope.woff2', 'poster.jpg', '1.jpg', '2.jpg', '3-24.jpg',
                 '3-29.jpg', '4.jpg', '5-24.jpg', '5-29.jpg'):
    copyfile(Path('assets') / filename, docs / 'assets' / filename)
