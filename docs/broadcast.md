# Broadcast (case 11): one payload to 10,000 subscribers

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

A first Inko version had each subscriber reply on a `Channel` directly. It took about 130 ms per broadcast, about 6 times longer, in 5 runs of each size. A `Channel` is itself a process, and each `receive` is a round trip to it.

The sum of the replies (payload size plus last byte) is checked on every run.
