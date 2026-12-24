# Case 10: Fairness (approved 2026-12-25)

**Why:** fill the blank README row: p99 and p99.9 latency of small requests while other processes hog the CPU.
**Goals:** equivalent Elixir and Inko programs, run by `./run.sh fairness`. **Non-goals:** tuning either scheduler, other cases.

**Design**
- 100 hog processes doing integer arithmetic in an endless loop, no sleeping or messaging.
- One client, one echo process. 10,000 requests, one due every 1 ms, sent without waiting for earlier replies.
- Latency runs from when a request was due to when it was answered.
- Output: `<checksum> <p99> <p99.9> <max> <send lateness>`; 5 runs in `results/fairness.csv`; sizes overridable.

**Approaches**
- One request at a time: simple, but a long stall counts as one slow request.
- Fixed send rate (picked): more realistic, stalls count fully; more code, and timer differences show up, hence the send lateness figure.

**Left to the builder:** how replies are collected, the hog loop body.
**Risk:** Inko preemption of busy loops is unchecked; starvation is a result to report and record in `docs/inko-limitations.md`.
