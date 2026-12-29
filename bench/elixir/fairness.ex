defmodule Bench.Fairness do
  # Hogs keep every thread busy while requests take this path:
  #
  #   main -> echo -> collector
  #
  # One request is due every millisecond.
  @interval_ns 1_000_000

  def main do
    [hog_count, request_count] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    parent = self()
    collector = spawn(fn -> collect_requests(0, [], []) end)
    echo = spawn(fn -> forward_messages(collector) end)
    for seed <- 1..hog_count//1, do: spawn(fn -> spin(seed) end)
    Process.sleep(100)
    send_requests(1, request_count, now_ns(), echo)
    send(echo, {:finish, parent})

    receive do
      {:result, line} -> IO.puts(line)
    end

    :erlang.halt()
  end

  defp now_ns, do: System.monotonic_time(:nanosecond)

  # Busy work that never sleeps or messages. x stays within 32 bits.
  defp spin(x), do: spin(rem(x * 31 + 7, 4_294_967_296))

  defp send_requests(id, request_count, _started_at, _echo) when id > request_count, do: :ok

  # Due times are fixed up front, so a late send doesn't move the later ones.
  defp send_requests(id, request_count, started_at, echo) do
    due = started_at + id * @interval_ns
    sleep_until(due)
    send(echo, {:request, id, due, now_ns() - due})
    send_requests(id + 1, request_count, started_at, echo)
  end

  # Process.sleep takes milliseconds, so round up to avoid waking early.
  defp sleep_until(due) do
    remaining_ns = due - now_ns()
    if remaining_ns > 0, do: Process.sleep(div(remaining_ns + 999_999, 1_000_000))
  end

  defp forward_messages(collector) do
    receive do
      message -> send(collector, message)
    end

    forward_messages(collector)
  end

  # Latency runs from when a request was due; lateness is how late it was sent.
  defp collect_requests(id_sum, latencies, send_delays) do
    receive do
      {:request, id, due, send_delay} ->
        collect_requests(id_sum + id, [now_ns() - due | latencies], [send_delay | send_delays])

      {:finish, parent} ->
        send(parent, {:result, summarize(id_sum, latencies, send_delays)})
    end
  end

  # "<id sum> <p99> <p99.9> <max latency> <p99.9 send delay>", times in ns.
  defp summarize(id_sum, latencies, send_delays) do
    latencies = sort_to_tuple(latencies)
    send_delays = sort_to_tuple(send_delays)
    max_latency = elem(latencies, tuple_size(latencies) - 1)

    "#{id_sum} #{percentile(latencies, 990)} #{percentile(latencies, 999)} " <>
      "#{max_latency} #{percentile(send_delays, 999)}"
  end

  defp sort_to_tuple(values), do: values |> Enum.sort() |> List.to_tuple()

  defp percentile(sorted, permille) do
    size = tuple_size(sorted)
    elem(sorted, min(size - 1, div(size * permille, 1000)))
  end
end
