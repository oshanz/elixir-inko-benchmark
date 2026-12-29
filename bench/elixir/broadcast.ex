defmodule Bench.Broadcast do
  # One publisher sends the same payload to every subscriber:
  #
  #   publisher -> each subscriber -> publisher
  #
  # A round ends when every subscriber has replied.
  def main do
    [subscriber_count, payload_bytes, round_count] =
      Enum.map(:init.get_plain_arguments(), &List.to_integer/1)

    subscribers = for _ <- 1..subscriber_count, do: spawn(fn -> hold_payload(<<>>) end)
    payload = :binary.copy("x", payload_bytes)

    # One untimed round, so that first-run setup is not measured.
    broadcast_round(subscribers, subscriber_count, payload, 0)

    started_at = System.monotonic_time(:nanosecond)

    total =
      Enum.reduce(1..round_count//1, 0, fn _round, total ->
        broadcast_round(subscribers, subscriber_count, payload, total)
      end)

    elapsed_ns = System.monotonic_time(:nanosecond) - started_at
    IO.puts("#{total} #{div(elapsed_ns, round_count)}")
    :erlang.halt()
  end

  # Sends the payload to everyone and returns total plus their replies.
  defp broadcast_round(subscribers, subscriber_count, payload, total) do
    Enum.each(subscribers, &send(&1, {:payload, payload, self()}))
    collect_replies(subscriber_count, total)
  end

  defp collect_replies(0, total), do: total

  defp collect_replies(replies_left, total) do
    receive do
      {:reply, value} -> collect_replies(replies_left - 1, total + value)
    end
  end

  # Each subscriber keeps the last payload as its state.
  defp hold_payload(_last_payload) do
    receive do
      {:payload, payload, publisher} ->
        send(publisher, {:reply, byte_size(payload) + :binary.last(payload)})
        hold_payload(payload)
    end
  end
end
