"""Package locally encoded scenes into a small shared library without transcoding them."""
from pathlib import Path
import struct, base64, json, hashlib, subprocess as sp, os, tempfile, re

ROOT = Path(__file__).resolve().parent
os.chdir(ROOT)
dest=Path('site/assets')
Path('review').mkdir(exist_ok=True)
def cmd(*args):
    return sp.check_output(list(map(str,args)),stderr=sp.PIPE)
def ff(*args):
    cmd('ffmpeg','-hide_banner','-nostdin','-v','error','-xerror','-y',*args)
def packets(path):
    return json.loads(cmd('ffprobe','-v','error','-show_entries','packet=stream_index,pos,size,pts,duration,flags','-of','json',path))['packets']
def u32(b,p):return struct.unpack_from('>I',b,p)[0]
def children(b,start,end):
    i=start
    while i<end:
        size=u32(b,i)
        assert 8<=size<=end-i
        yield (b[i+4:i+8],i,i+size)
        i+=size
    assert i==end
def offsets(b,start,end):
    for tag,p,q in children(b,start,end):
        if tag in (b'moov',b'trak',b'mdia',b'minf',b'stbl'):
            yield from offsets(b,p+8,q)
        if tag==b'stco':
            for i in range(u32(b,p+12)):
                yield p+16+4*i
        assert tag!=b'co64'

def split(path):
    # Repack mdat at packet boundaries, grouping the AVC payload by shot.
    # Every chunk still references exactly the original samples by offset.
    raw=path.read_bytes()
    tag,off,end=list(children(raw,0,len(raw)))[-1]
    assert tag==b'mdat'
    head=bytearray(raw[:off+8])
    seq=packets(path)
    vids=[p for p in seq if p['stream_index']==0]
    assert len(vids)==360
    assert [i for i,x in enumerate(vids) if 'K' in x['flags']]==[0,72,144,216,288]
    groups=[vids[i:i+72] for i in range(0,360,72)] + [[p for p in seq if p['stream_index']==1]]
    remap={}; parts=[]; cursor=len(head)
    for samples in groups:
        part=bytearray()
        for p in samples:
            old=int(p['pos']); n=int(p['size']); remap[old]=cursor;cursor+=n
            part+=raw[old:old+n]
        parts.append(bytes(part))
    assert cursor==len(raw)
    for pos in offsets(head,0,off):
        struct.pack_into('>I',head,pos,remap[u32(head,pos)])
    return [bytes(head)]+parts

bank={}; recipes={}; hashes={}; sizes={}
with tempfile.TemporaryDirectory(prefix='cutline-mux-',dir='review') as tmp:
    tmp=Path(tmp)
    for key in ['29','24','29b','24b']:
        scenes=['1','2','3-'+key,'4','5-'+key[:2]]
        path=tmp/'media.mp4'
        listing=tmp/'list.ffconcat'
        listing.write_text(''.join("file '"+str(ROOT/'spot'/(n+'.mp4'))+"'\n" for n in scenes))
        ff('-f','concat','-safe',0,'-i',listing,'-i','audio/'+key+'.m4a','-map','0:v','-map','1:a','-c','copy','-map_metadata',-1,'-metadata','title=KITE Blood Orange | 12-pack $'+key[:2],'-movflags','+faststart',path)
        parts=split(path)
        recipe=['h'+key]+scenes+['a'+key]
        recipes[key]=recipe
        for name,b in zip(recipe,parts):
            assert bank.setdefault(name,b)==b, name
            hashes[name]=hashlib.sha256(b).hexdigest()
            sizes[name]=len(b)
        output=tmp/('KITE-'+key+'.mp4')
        output.write_bytes(b''.join(bank[n] for n in recipe))
        assert output.read_bytes()==b''.join(parts)
        ff('-i',output,'-f','null','-')
        assert abs(float(cmd('ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',output))-15)<.002
        v=packets(output)
        assert len([p for p in v if p['stream_index']==0])==360
        if key=='24': (ROOT/'KITE-24.mp4').write_bytes(output.read_bytes())
        print(key,len(output.read_bytes()),' '.join(hashes[k][:9] for k in scenes))
    assert len(bank)==17
    # Verify the base vs each output instead of assuming which slices changed.
    for k,changed in [('24',[3,5]),('29b',[3]),('24b',[3,5])]:
        assert [i for i in range(1,6) if bank[recipes['29'][i]]!=bank[recipes[k][i]]]==changed
for n,tm in [('1',1.05),('2',1.30),('3-29',2.10),('3-24',2.10),('4',1.44),('5-29',1.54),('5-24',1.54)]:
    ff('-ss',tm,'-i','spot/'+n+'.mp4','-frames:v','1','-vf','scale=416:234:flags=lanczos','-q:v',3,dest/(n+'.jpg'))
ff('-i','film/poster.jpg','-vf','scale=1376:774:flags=lanczos','-q:v',3,dest/'poster.jpg')
out={'recipes':recipes,'sha256':hashes,'sizes':sizes,'bank':{k:base64.b64encode(v).decode() for k,v in bank.items()}}
(dest/'library.js').write_text('const library = '+json.dumps(out,separators=(',',':'))+';\n')
del out['bank']
Path('review/media-checks.json').write_text(json.dumps(out,indent=2)+'\n')
