# Broadcast (case 11): design

## Intent

Compare what it costs each language to send one payload to 10,000 subscriber processes: delivery time and memory.

1 MB is the headline size, a stress test close to pushing config or media. 1 KB stands for a chat message or live feed update.

Not a goal: network delivery, or pub/sub libraries.

## Approaches

| Approach | Gain | Cost |
|---|---|---|
| **Shared immutable payload (picked)**: Elixir binary, Inko `String` | What each language would really use; both reference count it | Does not show a copying difference |
| Copy per subscriber (Inko `ByteArray`) | Shows the cost of copying | About 10 GB at 1 MB; not how one would write it |

## Design

- `bench/elixir/broadcast.ex` and `bench/inko/broadcast.inko` take `<subscribers> <bytes> <rounds>`.
- Start the subscribers, then build the payload once.
- Each round, send the payload to every subscriber and wait for every reply.
- Each subscriber keeps the payload in its state, so memory would show any copying.
- A reply carries the payload size plus its last byte. The check is the sum of all replies.
- Output: `<check> <ns_per_broadcast>`, the mean over the rounds, excluding setup.
- `run.sh broadcast`: sizes `BCAST_BYTES="1024 1048576"`, `BCAST_SUBS=10000`, `BCAST_ROUNDS=100`, `BCAST_RUNS=5`. Fails if the check differs between any runs of the same size.
- `results/broadcast.csv`: `language,bytes,run,check,ns_per_broadcast,peak_rss_kb`.
- Docs: `docs/broadcast.md`, README row 11, `run.sh` usage, `CLAUDE.md`, any new Inko limitation. Numbers come from the Linux machine.
