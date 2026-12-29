defmodule Bench.Ring do
  # A token travels round a ring of processes until it has no hops left:
  #
  #   node 0 -> node 1 -> ... -> node N-1 -> node 0
  def main do
    [node_count, total_hops] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)

    first_node = spawn(&await_ring_closure/0)
    second_node = spawn_remaining_nodes(node_count, first_node)
    send(first_node, {:close_ring, second_node})

    {final_node_id, elapsed_ns} = time_token_round(first_node, total_hops)
    IO.puts("#{final_node_id} #{div(total_hops * 1_000_000_000, elapsed_ns)}")
    :erlang.halt()
  end

  # Spawns nodes N-1 down to 1, each pointing at the one spawned before it.
  # Returns node 1, which node 0 sends to.
  defp spawn_remaining_nodes(node_count, first_node) do
    Enum.reduce((node_count - 1)..1//-1, first_node, fn node_id, next_node ->
      spawn(fn -> forward_tokens(node_id, next_node) end)
    end)
  end

  # Node 0 exists before node 1, so it has to be told its neighbour later.
  defp await_ring_closure do
    receive do
      {:close_ring, next_node} -> forward_tokens(0, next_node)
    end
  end

  defp forward_tokens(node_id, next_node) do
    receive do
      {:token, 0, reply_to} ->
        send(reply_to, {:done, node_id})

      {:token, hops_left, reply_to} ->
        send(next_node, {:token, hops_left - 1, reply_to})
    end

    forward_tokens(node_id, next_node)
  end

  # Sends the token in and measures how long until it stops.
  defp time_token_round(first_node, total_hops) do
    start = System.monotonic_time(:nanosecond)
    send(first_node, {:token, total_hops, self()})

    receive do
      {:done, final_node_id} ->
        {final_node_id, System.monotonic_time(:nanosecond) - start}
    end
  end
end
