# The load client for the connections case, used against both servers.
defmodule Bench.Connclient do
  import Bitwise

  # Below Linux's default range of about 28k client ports per address.
  @per_address 20_000
  # Connections opened at once, to stay under the listen backlog.
  @batch 200
  @timeout_ms 10_000
  @mask <<0x1D, 0x2C, 0x3B, 0x4A>>

  def main do
    [port, count, settle, rate, secs] =
      Enum.map(:init.get_plain_arguments(), &List.to_integer/1)

    clients = open(Enum.to_list(0..(count - 1)), port, [])
    IO.puts("ready")
    Process.sleep(settle * 1000)

    {check, lats, failed} = load(List.to_tuple(clients), rate, rate * secs)
    lats = lats |> Enum.sort() |> List.to_tuple()

    IO.puts(
      "#{check} #{length(clients)} #{at(lats, 500)} #{at(lats, 990)} #{at(lats, 999)} #{failed}"
    )

    :erlang.halt()
  end

  defp open([], _port, clients), do: clients

  defp open(ids, port, clients) do
    {batch, rest} = Enum.split(ids, @batch)
    main = self()
    pids = Enum.map(batch, fn id -> spawn(fn -> client(main, id, port) end) end)

    opened =
      Enum.filter(pids, fn pid ->
        receive do
          {^pid, result} -> result == :ok
        end
      end)

    # A whole batch failing means the server takes no more.
    if opened == [], do: clients, else: open(rest, port, opened ++ clients)
  end

  defp client(main, id, port) do
    # macOS only has 127.0.0.1 on the loopback interface by default.
    address =
      case :os.type() do
        {:unix, :darwin} -> {127, 0, 0, 1}
        _ -> {127, 0, 0, 2 + div(id, @per_address)}
      end

    # A zero linger resets the connection on exit, so the ports don't stay in
    # TIME_WAIT and run out in the next run.
    opts = [:binary, active: false, nodelay: true, linger: {true, 0}, ip: address]

    with {:ok, socket} <- :gen_tcp.connect({127, 0, 0, 1}, port, opts, @timeout_ms),
         :ok <- handshake(socket, port) do
      send(main, {self(), :ok})
      serve(socket)
    else
      _ -> send(main, {self(), :error})
    end
  end

  defp handshake(socket, port) do
    request = [
      "GET / HTTP/1.1\r\nHost: 127.0.0.1:#{port}\r\n",
      "Upgrade: websocket\r\nConnection: Upgrade\r\n",
      "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\nSec-WebSocket-Version: 13\r\n\r\n"
    ]

    with :ok <- :gen_tcp.send(socket, request), do: response(socket, "")
  end

  defp response(socket, read) do
    with {:ok, data} <- :gen_tcp.recv(socket, 0, @timeout_ms) do
      read = read <> data

      cond do
        not String.ends_with?(read, "\r\n\r\n") -> response(socket, read)
        String.starts_with?(read, "HTTP/1.1 101") -> :ok
        true -> :error
      end
    end
  end

  defp serve(socket) do
    receive do
      {:echo, main, seq, due} ->
        text = Integer.to_string(seq)
        size = byte_size(text)
        frame = [<<0x81, 1::1, size::7>>, @mask, mask(text)]

        with :ok <- :gen_tcp.send(socket, frame),
             {:ok, reply} <- :gen_tcp.recv(socket, size + 2, @timeout_ms) do
          # A wrong echo ends the run rather than counting as a failure. Raising
          # would only end this client, so halt the whole VM.
          if reply != <<0x81, size, text::binary>> do
            IO.puts(:stderr, "connclient: wrong echo for #{text}: #{inspect(reply)}")
            :erlang.halt(1)
          end

          send(main, {:echoed, seq, now() - due})
        else
          _ ->
            # A late reply would be read as the next message's echo.
            :gen_tcp.close(socket)
            send(main, :failed)
        end
    end

    serve(socket)
  end

  defp mask(text) do
    for {byte, i} <- Enum.with_index(:binary.bin_to_list(text)),
        into: <<>>,
        do: <<bxor(byte, :binary.at(@mask, rem(i, 4)))>>
  end

  defp now, do: System.monotonic_time(:nanosecond)

  # Due times are fixed up front, so a late send doesn't move the later ones.
  # The step 7919 (a prime) spreads the messages over the connections.
  defp load(clients, rate, total) do
    main = self()
    start = now()
    interval = div(1_000_000_000, rate)

    spawn_link(fn ->
      for seq <- 1..total do
        due = start + seq * interval
        early = due - now()
        if early > 0, do: Process.sleep(div(early + 999_999, 1_000_000))
        client = elem(clients, rem(seq * 7919, tuple_size(clients)))
        send(client, {:echo, main, seq, due})
      end
    end)

    collect(total, 0, [], 0)
  end

  defp collect(0, check, lats, failed), do: {check, lats, failed}

  defp collect(left, check, lats, failed) do
    receive do
      {:echoed, seq, ns} -> collect(left - 1, check + seq, [ns | lats], failed)
      :failed -> collect(left - 1, check, lats, failed + 1)
    after
      # Replies still missing now are lost.
      @timeout_ms * 2 -> {check, lats, failed + left}
    end
  end

  # In milliseconds.
  defp at({}, _permille), do: "-"

  defp at(sorted, permille) do
    n = tuple_size(sorted)
    Float.round(elem(sorted, min(n - 1, div(n * permille, 1000))) / 1.0e6, 3)
  end
end
