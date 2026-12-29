// Cutline • deterministic planning and delivery model. No clocks or I/O.
export const base = Object.freeze({price: 29, line: 'Made for golden hour.'})

function cutInputs(patch, fallback) {
  if (!patch || typeof patch !== 'object' || Array.isArray(patch)) {
    throw new TypeError('Expected a price or line edit.')
  }
  const {price, line} = {...fallback, ...patch}
  if (!Number.isInteger(price) || price < 10 || price > 99) {
    throw new RangeError('Price must be a whole number from 10 to 99.')
  }
  if (typeof line !== 'string' || Array.from(line).length > 40) {
    throw new RangeError('Use up to 40 characters for the line.')
  }
  return Object.freeze({price, line})
}

// [id, credits, seconds, upstream jobs, directly referenced fields].
// The voice supplies timing for captions. Clip 5 contains no baked-in price.
const cutScenes = [1, 2, 3, 4, 5]
const cutGraph = [
  ...cutScenes.map(i => ['clip'+i, 17, 34, [], []]),
  ['voice3',    4, 5, [], ['price', 'line']],
  ['captions3', 1, 1, ['voice3'], ['price', 'line']],
  ['price5',    2, 2, [], ['price']],
  ['mix1', 1, 2, ['clip1'], []],
  ['mix2', 1, 2, ['clip2'], []],
  ['mix3', 1, 2, ['clip3', 'voice3', 'captions3'], []],
  ['mix4', 1, 2, ['clip4'], []],
  ['mix5', 1, 2, ['clip5', 'price5'], []],
  ['export', 3, 4, cutScenes.map(i => 'mix'+i), []]
]

// Each dirty job starts when its slowest dirty dependency finishes.
// A clean dependency is already available from the last published cut.
function scheduleCut(inputs = null) {
  const scheduled = new Map()
  for (const [id, cost, seconds, deps, reads] of cutGraph) {
    if (inputs && !reads.some(k => inputs.has(k)) && !deps.some(k => scheduled.has(k))) continue
    const start = Math.max(0, ...deps.map(k => scheduled.get(k)?.end ?? 0))
    const job = {id, cost, seconds, deps: Object.freeze(deps), start, end: start + seconds}
    scheduled.set(id, Object.freeze(job))
  }
  return Object.freeze([...scheduled.values()])
}

export const catalog = scheduleCut()
const cutById = new Map(catalog.map(job => [job.id, job]))
const cutCredits = jobs => jobs.reduce((sum, job) => sum + job.cost, 0)

export function plan(from, to) {
  const before = cutInputs(from, base)
  const after = cutInputs(to, before)
  const fields = new Set(Object.keys(base).filter(k => before[k] !== after[k]))
  const jobs = scheduleCut(fields)
  const changed = jobs.map(job => job.id)
  return Object.freeze({
    changed: Object.freeze(changed),
    cost: cutCredits(jobs),
    seconds: jobs.at(-1)?.end ?? 0,
    fullCost: cutCredits(catalog),
    fullSeconds: cutById.get('export').end,
    scenes: Object.freeze(cutScenes.filter(i => changed.includes('mix'+i))),
    jobs
  })
}

export class Queue {
  #rev = 1
  #live
  #target
  #plan
  #tasks = new Map()

  constructor(initial = base) {
    this.#live = this.#target = cutInputs(initial, base)
    this.#plan = plan(this.#live, this.#target)
  }

  get rev() { return this.#rev }
  get live() { return this.#live }
  get target() { return this.#target }
  get plan() { return this.#plan }
  get status() {
    if (!this.#tasks.size) return 'idle'
    if (this.#tasks.get('export').result === 'done') return 'ready'
    for (const task of this.#tasks.values()) if (task.result === 'failed') return 'failed'
    return 'running'
  }

  edit(patch) {
    const next = cutInputs(patch, this.#target)
    const same = Object.keys(base).every(k => next[k] === this.#target[k])
    if (same && this.status !== 'ready') return this.#rev

    // Never reuse partial results from an abandoned branch, even on A → B → A.
    const pending = plan(this.#live, next)
    this.#tasks = new Map(pending.changed.map(id => [id, {attempt: 1, result: null}]))
    this.#plan = pending
    this.#target = next
    return ++this.#rev
  }

  state(id) {
    const job = cutById.get(id)
    if (!job) return undefined
    const task = this.#tasks.get(id)
    if (!task) return 'kept'
    if (task.result) return task.result
    const valid = job.deps.every(k => !this.#tasks.has(k) || this.#tasks.get(k).result === 'done')
    return valid ? 'ready' : 'waiting'
  }

  ready() {
    const tickets = []
    for (const [id, task] of this.#tasks) {
      if (this.state(id) === 'ready') {
        tickets.push(Object.freeze({id, rev: this.#rev, attempt: task.attempt}))
      }
    }
    return tickets
  }

  complete(token) { return this.#settle(token, 'done') }
  fail(token) { return this.#settle(token, 'failed') }

  #settle(token, result) {
    if (!token || !Number.isSafeInteger(token.rev) || !Number.isSafeInteger(token.attempt)) return 'blocked'
    const {id, rev, attempt} = token
    if (rev !== this.#rev) return 'stale'
    const task = this.#tasks.get(id)
    if (!task) return 'blocked'
    if (attempt !== task.attempt) return 'stale'
    if (task.result) return 'duplicate'
    if (this.state(id) !== 'ready') return 'blocked'

    task.result = result
    if (result === 'failed') return 'failed'
    if (id !== 'export') return 'accepted'
    this.#live = this.#target
    return 'published'
  }

  retry(id) {
    const task = this.#tasks.get(id)
    if (task?.result !== 'failed') return 'blocked'
    task.attempt++
    task.result = null
    return 'retry'
  }
}
