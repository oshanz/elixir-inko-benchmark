# Many connections (case 12): holding idle WebSocket clients

Raw results: [connections.csv](../results/linux-amd-ryzen-5-4600h-31gb/connections.csv) (Linux, Ryzen 5 4600H).

Measured on 2026-12-25 on Linux 6.18 (Ryzen 5 4600H, 12 threads). Each server echoes WebSocket text messages. One load client, written in Elixir and used against both, opens 1,000, 10,000 or 100,000 connections, leaves them idle for 20 s, then sends 1,000 messages a second for 10 s, spread over the connections. Each figure is the mean of 5 runs. The CPU governor was `schedutil` and the machine was not idle.

- **Elixir:** [Bandit](https://github.com/mtrudel/bandit) 1.16.0 upgrading to WebSocket.
- **Inko:** `std.net.http.server` and `std.net.http.websocket`.

Every run of both servers accepted every connection and echoed every message. 100,000 was the largest step tried, so neither server's maximum is known.

## Memory

Steady memory is the server's resident size after the idle time, just before the messages start.

| Connections | Elixir steady | Inko steady | Elixir peak | Inko peak |
|---|---|---|---|---|
| 1,000 | 109 MiB | **20 MiB** | 153 MiB | **19 MiB** |
| 10,000 | 326 MiB | **161 MiB** | 349 MiB | **161 MiB** |
| 100,000 | 1,747 MiB | **1,576 MiB** | 1,778 MiB | **1,577 MiB** |

- From 1,000 to 100,000, each extra connection added about 17 KiB in Elixir and 16 KiB in Inko. Most of Inko's lead at 1,000 is its smaller starting size.
- Where the memory goes was not profiled. In [memory footprint](memory-footprint.md), an idle Inko process alone costs about 8 KiB.
- Inko's peak reads slightly below its steady size at 1,000. The two come from different tools (GNU `time` and `ps`), and the gap is about 1 MiB.

## Echo latency

Time from when a message was due until its echo arrived, as p50 / p99 / p99.9.

| Connections | Elixir | Inko |
|---|---|---|
| 1,000 | 1.6 / 2.3 / 4.5 ms | 1.5 / 2.2 / **2.4** ms |
| 10,000 | 1.5 / 2.1 / 4.0 ms | 1.4 / 2.1 / **2.6** ms |
| 100,000 | 1.4 / 2.3 / 5.3 ms | 1.5 / 2.1 / **2.7** ms |

p50 and p99 are about the same, with overlapping runs. Inko's p99.9 was lower; Elixir's single runs ranged from 2.5 to 11.7 ms. The times include the client, which shares the CPU with the server, and 1,000 messages a second is a light load.

## Settings that matter

- **Idle timeouts are raised to 10 minutes** in both servers. By default Inko's `Websocket` gives up on a read after 60 s.
- **Bandit hibernates a connection after 15 s idle** by default, which frees memory. It is left on, and memory is read after it has happened.
- **The figures were measured without protocol consolidation**, which `run.sh` now does, as in [HTTP + JSON](http-json.md). Its effect on this case was not measured.
- **The client uses one loopback address per 20,000 connections** (127.0.0.2 and up) so it doesn't run out of ports. macOS only has 127.0.0.1 by default, so the larger steps need extra setup there, and the case has not been run on macOS.

## Design decisions

The goal is what it costs a real-time service to hold many mostly idle clients. Finding the absolute maximum, broadcast ([case 11](broadcast.md)), TLS and network performance are out of scope.

- **WebSocket, not raw TCP.** It is what a real service would run, but it measures the libraries as much as the runtimes. Raw TCP would be closer to the bare cost of a process and a socket, which [memory footprint](memory-footprint.md) already covers for processes.
- **Fixed connection steps, not a ramp until failure.** Steps are repeatable and comparable, but if both pass the top one we only learn "at least". A ramp would give a ceiling set by the kernel or client as much as by the language, and the Linux machine has no swap.
- **A run where some connections fail is recorded**, while a wrong echo fails the run.
