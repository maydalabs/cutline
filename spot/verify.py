"""Check all render variants and their suitability for ordered assembly."""
import json
import pathlib
import subprocess
def probe(*args):
    result = subprocess.run(['ffprobe', '-v', 'error', '-of', 'json', *args], check=True, capture_output=True)
    return json.loads(result.stdout)
def check(stem):
    file = str(pathlib.Path(__file__).parent / (stem+'.mp4'))
    streams = probe('-show_streams', '-show_data_hash', 'sha256', file)['streams']
    assert len(streams)==1
    v = streams[0]
    expected={'codec_name':'h264','has_b_frames':0,'width':960,'height':540,'pix_fmt':'yuv420p','avg_frame_rate':'24/1','nb_frames':'72','duration':'3.000000','color_space':'bt709'}
    for k,want in expected.items():
        assert v[k] == want, (stem,k,v[k],want)
    frames = probe('-show_packets','-show_entries','packet=pts,dts,duration,flags',file)['packets']
    assert len(frames)==72 and 'K' in frames[0]['flags'] and all('K' not in f['flags'] for f in frames[1:])
    dt = frames[0]['duration']
    assert all(q['pts']==q['dts']==i*dt and q['duration']==dt for i,q in enumerate(frames))
    print(stem, 'ok', pathlib.Path(file).stat().st_size)
    return v['extradata_hash'], v['time_base']
clips=['1','2','3-29','3-24','3-29b','3-24b','4','5-29','5-24']
def verify():
    encoders={check(c) for c in clips}
    assert len(encoders)==1, encoders
    print('Matching H.264 headers and time base.',encoders)

# Compare pixels at the compositing stage, before lossy H.264 encoding.
# A small digest per frame checks the temporal and spatial scope of both edits.
def source():
    import hashlib, sys
    stream = sys.stdin.buffer
    def frame(shot):
        buf=memoryview(stream.read(960*540*4))
        assert len(buf)==960*540*4
        full=hashlib.sha256(buf).digest()
        outside=hashlib.sha256()
        x,y,r,b = (270,434,690,503) if shot==3 else (25,108,399,409)
        outside.update(buf[:y*960*4])
        for row in range(y,b):
            start=row*960*4
            outside.update(buf[start:start+x*4])
            outside.update(buf[start+r*4:start+960*4])
        outside.update(buf[b*960*4:])
        return (full, outside.digest())
    def shot(n):
        return [frame(n) for _ in range(72)]
    plain,reprice,alternate,both = [shot(3) for _ in range(4)]
    for i in range(72):
        a,b,c,d = [seq[i] for seq in (plain,reprice,alternate,both)]
        assert a[1]==b[1]==c[1]==d[1], ('Unexpected motion in caption background',i)
        if i<34: assert a==b and c==d and a!=c, ('Wrong opener',i)
        else: assert a==c and b==d and a!=b, ('Wrong price cue',i)
    print('Source check passed for all four caption variants, cue at frame 34.')
    for i,(a,b) in enumerate(zip(shot(5),shot(5))):
        assert a[0]!=b[0] and a[1]==b[1], ('Wrong end card',i)
    assert not stream.read(1)
    print('Source check passed for both end cards. Only price area changed.')

if __name__ == '__main__':
    import sys
    if '--source' in sys.argv:
        source()
    else:
        verify()
