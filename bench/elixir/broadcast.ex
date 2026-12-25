defmodule Bench.Broadcast do
  def main do
    [subs, bytes, rounds] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    pids = for _ <- 1..subs, do: spawn(fn -> subscribe(<<>>) end)
    payload = :binary.copy("x", bytes)
    # One untimed round, so that first-run setup is not measured.
    publish(pids, payload, subs, 1, 0)
    start = System.monotonic_time(:nanosecond)

    sum = publish(pids, payload, subs, rounds, 0)

    ns = System.monotonic_time(:nanosecond) - start
    IO.puts("#{sum} #{div(ns, rounds)}")
    :erlang.halt()
  end

  defp publish(_pids, _payload, _subs, 0, sum), do: sum

  # A round ends when every subscriber has replied.
  defp publish(pids, payload, subs, rounds, sum) do
    Enum.each(pids, &send(&1, {:msg, payload, self()}))
    publish(pids, payload, subs, rounds - 1, collect(subs, sum))
  end

  defp collect(0, sum), do: sum

  defp collect(left, sum) do
    receive do
      {:ok, n} -> collect(left - 1, sum + n)
    end
  end

  # Each subscriber keeps the last payload as its state.
  defp subscribe(_payload) do
    receive do
      {:msg, payload, from} ->
        send(from, {:ok, byte_size(payload) + :binary.last(payload)})
        subscribe(payload)
    end
  end
end
