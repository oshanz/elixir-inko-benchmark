# Broadcast (case 11): one payload to 10,000 subscribers

Raw results: [broadcast.csv](../results/linux-amd-ryzen-5-4600h-31gb/broadcast.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-25 on Linux 6.18 (Ryzen 5 4600H, 12 threads). One publisher sends the same payload to 10,000 subscriber processes and waits for every reply, 100 times. Each figure is the mean of 5 runs. The CPU governor was `schedutil` and the machine was not idle.

Two payload sizes are used. 1 MB is a stress test, closer to pushing config or media. 1 KB stands for a chat message or a live feed update.

| Payload | Elixir time per broadcast | Inko time per broadcast | Elixir peak memory | Inko peak memory |
|---|---|---|---|---|
| 1 KB | **9.8 ms** | 20 ms | 215 MiB | **84 MiB** |
| 1 MB | **10 ms** | 20 ms | 156 MiB | **85 MiB** |

- **The time is from the first send until the last reply**, so it includes the replies. It is about 1 µs per subscriber in Elixir and 2 µs in Inko. Why they differ was not profiled.
- **Neither language copies the payload.** Every subscriber keeps it, so 10,000 copies of 1 MB would need about 10 GB. Erlang reference counts binaries over 64 bytes and Inko reference counts `String`. This is why the two sizes take the same time, unlike [large messages](large-messages.md), where Erlang copies.
- **Elixir used more memory at 1 KB than at 1 MB** in every run. Why was not checked.

## How the replies are collected

- **Elixir:** each subscriber sends its reply to the publisher's mailbox.
- **Inko:** an async process has no mailbox it can read from, so subscribers call a collector process, which wakes the publisher through a `Channel` once per round.

A first Inko version had each subscriber reply on a `Channel` directly. It took about 130 ms per broadcast, about 6 times longer, in 5 runs of each size. That was with the publisher receiving in `Main`: from an ordinary process it took about 56 to 58 ms (one run 75 ms), about 3 times longer. A `Channel` is itself a process, and each `receive` is a round trip to it.

The sum of the replies (payload size plus last byte) is checked on every run.

## Review findings

A review on 2026-12-25 found no critical problems, and Elixir stayed about 2 times faster. Its timings were for diagnosis: they are not in `results/`.

**Important**

1. **The table's Inko time includes some setup.** A process's stack is created when it first runs, so Inko created 10,000 stacks inside the timed section, which Elixir mostly avoids. At 1 KB, Inko took about 180 ms per broadcast over 1 round, 35 ms over 10 and 20 ms over 100. With one untimed round first it averaged 18.9 ms against 20.7 ms (8 runs each), so the table's Inko time is about 9% high. Both programs now run an untimed warm-up round, but the figures above were measured before that and still need measuring again.

**Minor**

2. Elixir's peak memory grows with the number of rounds: about 107 MiB after 1, 219 MiB after 100 and 246 MiB after 500. Inko stayed at about 85 MiB.
3. The first Inko version's figures were measured by hand: they are not in `results/`. The review reproduced them at 1 KB only.
4. A lost reply hangs the run instead of failing it, as neither the programs nor `run.sh` has a timeout.

Not checked by the review: macOS, bash 3.2, why the two languages differ in speed, and the effect of the CPU governor and background load.

## Design decisions

The goal is what it costs each language to send one payload to many processes. Network delivery and pub/sub libraries are out of scope.

- **The payload is shared and immutable** (an Elixir binary, an Inko `String`), which is what a real program in either language would use. So the case does not show a copying difference.
- **Rejected: a copy per subscriber** (Inko `ByteArray`). It would show the cost of copying, but needs about 10 GB at 1 MB and is not how one would write it.
- **Every subscriber keeps the payload in its state**, so that any copying would show up in memory.
- **The clock starts after setup** (subscribers spawned, payload built, one untimed warm-up round), and a round starts only when every reply to the previous one is in.
