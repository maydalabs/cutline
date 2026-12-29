import assert from 'node:assert/strict'
import test from 'node:test'
import {base, catalog, plan, Queue} from '../engine.mjs'

const cut = {price: 24}
const copy = {line: 'A bright finish.'}

function ticket(queue, id) {
  const pending = queue.ready().find(t => t.id === id)
  assert.ok(pending, id+' should be ready')
  return pending
}

// Recompute the frontier after every delivery. Bound iterations so a broken
// state machine fails the test instead of hanging the test runner.
function finish(queue) {
  const results = []
  for (let i = 0; i < catalog.length && queue.ready().length; i++) {
    results.push(queue.complete(queue.ready()[0]))
  }
  assert.equal(queue.status, 'ready')
  assert.deepEqual(queue.ready(), [])
  assert.deepEqual(results, [...Array(results.length - 1).fill('accepted'), 'published'])
}

test('the full plan is a topologically ordered DAG with no orphan work or hidden credits', () => {
  const visited = new Map()
  for (const job of catalog) {
    assert.ok(!visited.has(job.id))
    assert.ok(job.deps.every(id => visited.has(id)))
    assert.equal(job.start, Math.max(0, ...job.deps.map(id => visited.get(id))))
    assert.equal(job.end, job.start + job.seconds)
    visited.set(job.id, job.end)
  }
  const reach = new Set(['export'])
  for (const job of catalog.slice().reverse()) if (reach.has(job.id)) job.deps.forEach(id => reach.add(id))
  assert.deepEqual(reach, new Set(visited.keys()))
  assert.equal(catalog.length, 14)
  assert.equal(catalog.reduce((sum,job) => sum + job.cost, 0), 100)
  assert.equal(visited.get('export'), 40)
})

test('a price edit keeps all clips, including the clean backdrop under the price card', () => {
  const p = plan(base, cut)
  assert.deepEqual(p.changed, ['voice3','captions3','price5','mix3','mix5','export'])
  assert.deepEqual(p.scenes, [3,5])
  assert.equal(p.cost, 12)
  assert.equal(p.seconds, 12)
  assert.equal(p.fullCost, 100)
  assert.equal(p.fullSeconds, 40)
  assert.deepEqual(p.jobs.map(j => [j.start,j.end]), [[0,5],[5,6],[0,2],[6,8],[2,4],[8,12]])
  assert.deepEqual(p.jobs.find(j => j.id === 'mix5').deps, ['clip5','price5'])
  assert.deepEqual(p.jobs.at(-1).deps, ['mix1','mix2','mix3','mix4','mix5'])
})

test('a line edit affects only scene 3. Two simultaneous changes reuse each shared job once', () => {
  const p = plan(base, copy)
  assert.deepEqual(p.changed, ['voice3','captions3','mix3','export'])
  assert.deepEqual(p.scenes, [3])
  assert.equal(p.cost, 9)
  assert.equal(p.seconds, 12)
  assert.deepEqual(plan(base, {...copy,...cut}), plan(base, cut))
  assert.deepEqual(plan({...base,...cut}, base), plan(base, cut))
})

test('an identical input does no work, even when reapplied after a successful export', () => {
  const q = new Queue()
  assert.equal(q.rev, 1)
  assert.deepEqual(plan(base,base), {
    changed: [], cost: 0, seconds: 0, fullCost: 100, fullSeconds: 40, scenes: [], jobs: []
  })
  assert.equal(q.edit(base), 1)
  assert.equal(q.status, 'idle')
  q.edit(cut)
  assert.equal(q.edit(cut), 2)
  finish(q)
  q.edit(cut)
  assert.equal(q.status, 'idle')
  assert.equal(q.plan.cost, 0)
  assert.deepEqual(q.ready(), [])
})

test('snapshots and graph nodes cannot be changed under an active edit', () => {
  const q = new Queue()
  const input = {...cut}
  q.edit(input)
  input.price = 77
  assert.equal(q.target.price, 24)
  assert.throws(() => { q.target.price = 77 }, TypeError)
  assert.throws(() => { q.live.line = 'Changed' }, TypeError)
  assert.throws(() => q.plan.jobs.pop(), TypeError)
  assert.throws(() => q.plan.jobs.at(-1).deps.pop(), TypeError)
  assert.throws(() => { catalog[0].cost = 100 }, TypeError)
  assert.throws(() => { q.ready()[0].attempt++ }, TypeError)
  finish(q)
  assert.equal(q.live.price, 24)
})

test('the old price remains live until the matching export finishes in every legal delivery order', () => {
  // Interleave two ordered branches in all 10 possible ways.
  function *interleave(a, b) {
    if (!a.length || !b.length) { yield [...a,...b]; return }
    for (const suffix of interleave(a.slice(1), b)) yield [a[0], ...suffix]
    for (const suffix of interleave(a, b.slice(1))) yield [b[0], ...suffix]
  }
  let count = 0
  for (const order of interleave(['voice3','captions3','mix3'], ['price5','mix5'])) {
    count++
    const q = new Queue()
    const rev = q.edit(cut)
    assert.equal(q.state('clip5'), 'kept')
    for (const id of order) {
      assert.equal(q.state('export'), 'waiting')
      assert.equal(q.complete({rev,id:'export',attempt:1}), 'blocked')
      const task = ticket(q,id)
      assert.equal(q.complete(task), 'accepted')
      assert.equal(q.complete(task), 'duplicate')
      assert.equal(q.fail(task), 'duplicate')
      assert.equal(q.status, 'running')
      assert.deepEqual(q.live, base)
    }
    const out = ticket(q,'export')
    assert.equal(q.complete(out), 'published')
    assert.equal(q.complete(out), 'duplicate')
    assert.equal(q.fail(out), 'duplicate')
    assert.equal(q.live.price, 24)
    assert.equal(q.status, 'ready')
  }
  assert.equal(count, 10)
})

test('stale source and export events cannot overwrite the corrected cut', () => {
  const q = new Queue()
  const stale = ['clip5','price5','export'].map(id => ({id,rev:q.rev,attempt:1}))
  q.edit(cut)
  stale.forEach(t => assert.equal(q.complete(t), 'stale'))
  finish(q)
  stale.forEach(t => assert.equal(q.complete(t), 'stale'))
  assert.equal(q.live.price, 24)
})

test('replacing a render starts from live dependencies even if the abandoned price was already mixed', () => {
  const q = new Queue()
  q.edit(cut)
  q.complete(ticket(q,'price5'))
  q.complete(ticket(q,'mix5'))
  const oldVoice = ticket(q,'voice3')
  q.edit(copy)
  assert.equal(q.rev, 3)
  assert.equal(q.plan.cost, 12)
  assert.equal(q.state('price5'), 'ready')
  assert.equal(q.complete(oldVoice), 'stale')
  assert.equal(q.fail(oldVoice), 'stale')
  finish(q)
  assert.deepEqual(q.live, {...copy,...cut})
  q.edit({line:base.line})
  assert.equal(q.plan.cost, 9)
  assert.equal(q.state('price5'), 'kept')
})

test('revert cancels work. Returning to the same price still needs a fresh revision', () => {
  const q = new Queue()
  q.edit(cut)
  const late = ticket(q,'price5')
  q.edit(base)
  assert.equal(q.status, 'idle')
  assert.deepEqual(q.ready(), [])
  q.edit(cut)
  assert.equal(q.complete(late), 'stale')
  assert.equal(q.state('price5'), 'ready')
  finish(q)
})

test('a retry restarts only the failed job, rejects a late success, and retains independent work', () => {
  const q = new Queue()
  q.edit(cut)
  const first = ticket(q,'voice3')
  assert.equal(q.fail(first), 'failed')
  assert.equal(q.fail(first), 'duplicate')
  assert.equal(q.complete(first), 'duplicate')
  assert.equal(q.status, 'failed')
  assert.equal(q.state('captions3'), 'waiting')
  assert.equal(q.retry('captions3'), 'blocked')
  q.complete(ticket(q,'price5'))
  q.complete(ticket(q,'mix5'))
  assert.deepEqual(q.ready(), [])
  assert.equal(q.retry('voice3'), 'retry')
  assert.equal(q.retry('voice3'), 'blocked')
  assert.equal(q.state('mix5'), 'done')
  assert.equal(ticket(q,'voice3').attempt, 2)
  assert.equal(q.status, 'running')
  assert.equal(q.complete(first), 'stale')
  assert.equal(q.fail(first), 'stale')
  finish(q)
})

test('two independent failures keep status failed until both are retried', () => {
  const q = new Queue()
  q.edit(cut)
  for (const token of q.ready()) q.fail(token)
  assert.equal(q.retry('voice3'), 'retry')
  assert.equal(q.status, 'failed')
  assert.equal(q.retry('price5'), 'retry')
  assert.equal(q.status, 'running')
  finish(q)
})

test('failed exports never change live prices. Retry cannot publish the previous export attempt', () => {
  const q = new Queue()
  q.edit(cut)
  for (const id of q.plan.changed.slice(0,-1)) q.complete(ticket(q,id))
  const attempt = ticket(q,'export')
  assert.equal(q.fail(attempt), 'failed')
  assert.deepEqual(q.live, base)
  assert.equal(q.retry('export'), 'retry')
  assert.equal(q.complete(attempt), 'stale')
  assert.equal(q.live.price, 29)
  finish(q)
  assert.equal(q.live.price, 24)
})

test('invalid tickets, skipped jobs, and early delivery cannot advance the graph', () => {
  const q = new Queue()
  q.edit(cut)
  const rev = q.rev
  for (const token of [null, {}, {rev,id:'price5'}, {rev,id:'clip5',attempt:1},
    {rev,id:'unknown',attempt:1}, {rev,id:'captions3',attempt:1}, {rev,id:'mix3',attempt:1}]) {
    assert.equal(q.complete(token), 'blocked')
    assert.equal(q.fail(token), 'blocked')
  }
  assert.equal(q.status, 'running')
  assert.equal(q.retry('unknown'), 'blocked')
  finish(q)
})

test('invalid edits leave the previous revision running. Line limit counts Unicode code points', () => {
  const q = new Queue()
  q.edit(cut)
  const before = q.ready()
  for (const bad of [null, [], {price:9}, {price:100}, {price:NaN}, {price:24.5},
    {price:'24'}, {line:null}, {line:42}, {line:'🍊'.repeat(41)}]) {
    assert.throws(() => q.edit(bad))
  }
  assert.deepEqual(q.ready(), before)
  assert.equal(q.rev, 2)
  finish(q)
  assert.equal(plan({price:10},{price:99}).cost,12)
  assert.equal(plan(base,{line:'🍊'.repeat(40)}).cost,9)
  assert.equal(plan(base,{line:''}).cost,9)
})
