defmodule Bench.Fairness do
  # One request is due every millisecond.
  @interval_ns 1_000_000

  def main do
    [hogs, requests] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    main = self()
    collector = spawn(fn -> collect(0, [], []) end)
    echo = spawn(fn -> echo(collector) end)
    for i <- 1..hogs//1, do: spawn(fn -> spin(i) end)
    Process.sleep(100)
    send_requests(1, requests, now(), echo)
    send(echo, {:finish, main})

    receive do
      {:result, line} -> IO.puts(line)
    end

    :erlang.halt()
  end

  defp now, do: System.monotonic_time(:nanosecond)

  # Busy work that never sleeps or messages. x stays within 32 bits.
  defp spin(x), do: spin(rem(x * 31 + 7, 4_294_967_296))

  defp send_requests(i, n, _start, _echo) when i > n, do: :ok

  # Due times are fixed up front, so a late send doesn't move the later ones.
  defp send_requests(i, n, start, echo) do
    due = start + i * @interval_ns
    early = due - now()
    if early > 0, do: Process.sleep(div(early + 999_999, 1_000_000))
    send(echo, {:request, i, due, now() - due})
    send_requests(i + 1, n, start, echo)
  end

  defp echo(collector) do
    receive do
      message -> send(collector, message)
    end

    echo(collector)
  end

  defp collect(sum, lats, lates) do
    receive do
      {:request, id, due, late} ->
        collect(sum + id, [now() - due | lats], [late | lates])

      {:finish, main} ->
        lats = lats |> Enum.sort() |> List.to_tuple()
        lates = lates |> Enum.sort() |> List.to_tuple()
        max = elem(lats, tuple_size(lats) - 1)
        line = "#{sum} #{at(lats, 990)} #{at(lats, 999)} #{max} #{at(lates, 999)}"
        send(main, {:result, line})
    end
  end

  defp at(sorted, permille) do
    n = tuple_size(sorted)
    elem(sorted, min(n - 1, div(n * permille, 1000)))
  end
end
