defmodule Bench.Faults do
  def main do
    [workers, requests, every] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    start = System.monotonic_time(:nanosecond)

    for id <- 1..workers, do: request(start_worker(every), id, requests)
    {sum, failures} = dispatch(requests, every, workers + 1, 0, 0, 0)

    elapsed = System.monotonic_time(:nanosecond) - start
    IO.puts("#{sum}-#{failures} #{div(requests * 1_000_000_000, elapsed)}")
    :erlang.halt()
  end

  # Each worker has at most one request at a time.
  defp dispatch(requests, _every, _next, requests, sum, failures), do: {sum, failures}

  defp dispatch(requests, every, next, done, sum, failures) do
    receive do
      {:ok, worker, result} ->
        request(worker, next, requests)
        dispatch(requests, every, next + 1, done + 1, sum + result, failures)

      # Only the injected crash: any other exit is a bug and leaves this waiting.
      {:DOWN, _ref, :process, _worker, :injected} ->
        request(start_worker(every), next, requests)
        dispatch(requests, every, next + 1, done + 1, sum, failures + 1)
    end
  end

  defp request(worker, id, requests) when id <= requests, do: send(worker, {:request, id})
  defp request(_worker, _id, _requests), do: :ok

  defp start_worker(every) do
    dispatcher = self()
    {pid, _ref} = spawn_monitor(fn -> serve(dispatcher, every, :lists.seq(1, 100)) end)
    pid
  end

  defp serve(dispatcher, every, state) do
    receive do
      {:request, id} ->
        # exit/1 writes no error log, unlike raise.
        if every > 0 and rem(id, every) == 0, do: exit(:injected)
        result = Enum.reduce(state, id, fn v, acc -> rem(acc * 31 + v, 1_000_003) end)
        send(dispatcher, {:ok, self(), result})
        serve(dispatcher, every, state)
    end
  end
end
