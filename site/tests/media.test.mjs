import test from 'node:test'
import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { readFileSync } from 'node:fs'
import { execFileSync } from 'node:child_process'

// Parse the static payload without executing any JavaScript from the bundle.
const source = readFileSync(new URL('../assets/library.js', import.meta.url), 'utf8')
const { recipes, sizes, sha256, bank } = JSON.parse(
  source.replace(/^\s*const\s+library\s*=\s*/, '').replace(/;\s*$/, '')
)
const ids = ['24', '24b', '29', '29b']
const chunks = Object.fromEntries(Object.entries(bank).map(([id, b64]) => [id, Buffer.from(b64, 'base64')]))

test('each referenced chunk has one nonempty, intact, correctly sized payload', () => {
  assert.deepEqual(Object.keys(recipes).sort(), ids)
  const keys = [...new Set(Object.values(recipes).flat())].sort()
  for (const map of [chunks, sizes, sha256]) assert.deepEqual(Object.keys(map).sort(), keys)
  for (const id of keys) {
    assert.ok(sizes[id] > 0, id)
    assert.equal(chunks[id].length, sizes[id], id)
    assert.equal(createHash('sha256').update(chunks[id]).digest('hex'), sha256[id], id)
  }
})

test('every cut reuses shots 1, 2 and 4, and a caption change also reuses shot 5', () => {
  for (const id of ids) {
    const price = id.slice(0, 2)
    assert.deepEqual(recipes[id], ['h'+id, '1', '2', '3-'+id, '4', '5-'+price, 'a'+id])
  }
  for (const [a, b, changed] of [['29','24',[3,5]], ['29b','24b',[3,5]], ['29','29b',[3]], ['24','24b',[3]]]) {
    const diff = [1,2,3,4,5].filter(i => sha256[recipes[a][i]] !== sha256[recipes[b][i]])
    assert.deepEqual(diff, changed)
    assert.notEqual(sha256['a'+a], sha256['a'+b])
  }
})

for (const id of ids) test('assembled '+id+' has five independently decodable scenes and synced AAC', () => {
  const recipe = recipes[id]
  const input = Buffer.concat(recipe.map(key => chunks[key]))
  const args = ['-v','error','-count_frames','-show_packets','-show_streams','-of','json','-show_entries',
    'stream=codec_name,width,height,pix_fmt,avg_frame_rate,sample_rate,channels,start_time,duration,nb_read_frames:packet=stream_index,pos,size,pts_time,duration_time,flags',
    '-i','pipe:0']
  const { streams, packets } = JSON.parse(execFileSync('ffprobe', args, { input, encoding:'utf8', maxBuffer:2**21 }))
  const [video, audio] = streams
  assert.deepEqual(streams.map(s => s.codec_name), ['h264','aac'])
  for (const s of streams) {
    assert.equal(Number(s.start_time), 0)
    assert.equal(Number(s.duration), 15)
  }
  assert.deepEqual([video.width, video.height, video.pix_fmt, video.avg_frame_rate, +video.nb_read_frames],
    [960,540,'yuv420p','24/1',360])
  assert.deepEqual([+audio.sample_rate, audio.channels], [48000,2])
  assert.ok(+audio.nb_read_frames > 0)
  const frames = packets.filter(p => p.stream_index === 0)
  assert.equal(frames.length, 360)
  let offset = sizes[recipe[0]]
  for (const [i, frame] of frames.entries()) {
    assert.equal(frame.flags.includes('K'), i % 72 === 0)
    assert.ok(Math.abs(+frame.pts_time - i/24) < 1e-6)
    if (i % 72 === 0) {
      assert.equal(+frame.pos, offset, 'keyframe at the exact start of each scene chunk')
      offset += sizes[recipe[1+i/72]]
    }
  }
  const sound = packets.filter(p => p.stream_index === 1)
  assert.equal(+sound[0].pos, offset)
  const last = sound.at(-1)
  assert.equal(+last.pos + Number(last.size), input.length)
  assert.ok(Math.abs(+last.pts_time + Number(last.duration_time) - 15) < 1e-6)
})
