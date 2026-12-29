# Cutline rendering model

KITE is a fictional 15-second ad. Each scene uses a clean, three-second source clip. The offer is spoken and captioned in scene 3 and printed on a separate layer in scene 5. The footage contains no price. Under that assumption, changing the price keeps all five clips, including the final backdrop.

This is an in-memory simulator. The numbers are illustrative estimates. They describe no provider's prices, performance, product behavior or customer data.

## What runs

| Job | Inputs | Credits per job | Seconds per job |
| --- | --- | ---: | ---: |
| 5 source clips | Locked footage | 17 | 34 |
| Voice in scene 3 | Line and price | 4 | 5 |
| Captions in scene 3 | Line, price and voice timing | 1 | 1 |
| Price graphic in scene 5 | Price | 2 | 2 |
| 5 scene composites | Each scene's clip and its layers | 1 | 2 |
| Final export | All five composites | 3 | 4 |

The full job list is ordered by dependency. An edit marks the jobs that read a changed field, then marks each dependent job once. Unchanged dependencies are available at time zero. Credits add across jobs. Independent work runs in parallel without a worker limit, so the finish time of each job is the latest finish of its dependencies plus its own duration.

- **Full rebuild** uses 100 credits. Five simultaneous clips finish at 34 seconds, the composites at 36 and export at 40.
- **Price edit** uses 12 credits. The price graphic and scene 5 finish at 4 seconds. Voice, captions and scene 3 finish at 8. Export waits for both and finishes at 12.
- **Line edit** uses 9 credits and finishes at 12 seconds. Scene 5 remains unchanged. Editing both fields costs the same as editing price alone.
- **No change** uses zero credits and takes zero seconds. A change always requires a new final export.

These estimates cover one successful pass. They exclude queue delays, failed attempts, superseded work, cache lookups and transfer time. In a real system, a price baked into pixels or narration that no longer fits the three-second window would require a different plan.

## Run the model

From this directory with Node.js 22, run `node --test tests/engine.test.mjs`. No packages or network calls are required.

```js
import {base, plan, Queue} from './engine.mjs'

const quote = plan(base, {price: 24})
const queue = new Queue()
const before = {id: 'export', rev: queue.rev, attempt: 1}
queue.edit({price: 24})

while (queue.status === 'running') {
  for (const token of queue.ready()) queue.complete(token)
}

console.log(quote.cost, quote.seconds, queue.live.price) // 12 12 24
console.log(queue.complete(before)) // stale
```

## Delivery rules

- Input patches accept an integer price from 10 to 99 and an optional line of at most 40 Unicode code points. Omitted fields keep their previous values. Invalid values throw before changing the queue.
- `catalog` contains the full schedule. `plan(from, to).jobs` includes only affected jobs in dependency order. Each job has an ID, credits, seconds, dependencies, start and end. For timed playback sort a **copy** by end time. Snapshots are frozen.
- `edit(patch)` merges into the current target and plans against the last published cut. A changed target abandons the previous attempt and increments the revision, even on a revert. Repeating an in-flight edit leaves its progress intact. Reverting to the live cut cancels outstanding work.
- `ready()` reports dependency-ready tickets. It does not dispatch work. Keep each original ticket with its callback. A UI should dispatch once per revision, job and attempt and keep callbacks associated with the same queue instance.
- `complete(ticket)` accepts a ready result. `fail(ticket)` marks that job failed while independent branches can finish. `retry(id)` advances only a currently failed job's attempt. Old revisions and attempts return `stale`. Repeated deliveries return `duplicate`. Early, unknown or reused jobs return `blocked`.
- Only an accepted final export replaces `live` with `target`. Every affected ancestor must already be complete on the current branch. There is no public upload, storage mutation, actual generation or billing. Revision checks here are local. A distributed renderer would need durable revision and attempt checks in the same transaction as its output update.
