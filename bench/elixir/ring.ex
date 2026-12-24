defmodule Bench.Ring do
  def main do
    [procs, hops] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    first = spawn(fn -> link() end)
    last = build(procs - 1, first)
    send(first, {:link, last})
    start = System.monotonic_time(:nanosecond)
    send(first, {:token, hops, self()})

    receive do
      {:done, id} ->
        ns = System.monotonic_time(:nanosecond) - start
        IO.puts("#{id} #{div(hops * 1_000_000_000, ns)}")
    end

    :erlang.halt()
  end

  # Each node sends to the one spawned before it; the first links to the last.
  defp build(0, prev), do: prev

  defp build(i, prev) do
    pid = spawn(fn -> node_loop(i, prev) end)
    build(i - 1, pid)
  end

  defp link do
    receive do
      {:link, next} -> node_loop(0, next)
    end
  end

  defp node_loop(id, next) do
    receive do
      {:token, 0, parent} -> send(parent, {:done, id})
      {:token, n, parent} -> send(next, {:token, n - 1, parent})
    end

    node_loop(id, next)
  end
end
