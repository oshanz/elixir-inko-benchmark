defmodule Bench.Largemsg do
  def main do
    [row_count, column_count, hop_count] =
      Enum.map(:init.get_plain_arguments(), &List.to_integer/1)

    matrix = for row <- 1..row_count, do: for(column <- 1..column_count, do: row * column)
    first_relay = spawn(fn -> relay_matrix() end)
    second_relay = spawn(fn -> relay_matrix() end)
    started_at = System.monotonic_time(:nanosecond)
    send(first_relay, {:matrix, matrix, hop_count, second_relay, self()})

    receive do
      {:done, total} ->
        elapsed_ns = System.monotonic_time(:nanosecond) - started_at
        IO.puts("#{total} #{div(hop_count * 1_000_000_000, elapsed_ns)}")
    end

    :erlang.halt()
  end

  # Two processes pass the matrix back and forth. Each send copies it.
  defp relay_matrix do
    receive do
      {:matrix, matrix, 0, _peer, parent} ->
        send(parent, {:done, matrix |> Enum.map(&Enum.sum/1) |> Enum.sum()})

      {:matrix, matrix, hops_left, peer, parent} ->
        send(peer, {:matrix, matrix, hops_left - 1, self(), parent})
    end

    relay_matrix()
  end
end
