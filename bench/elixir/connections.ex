defmodule Bench.Connections do
  @behaviour Plug

  # Long enough that no idle client is dropped during a run.
  @timeout_ms 600_000

  def main do
    [port] = Enum.map(:init.get_plain_arguments(), &List.to_integer/1)
    {:ok, _} = Application.ensure_all_started(:bandit)

    {:ok, _} =
      Bandit.start_link(plug: __MODULE__, ip: {127, 0, 0, 1}, port: port, startup_log: false)

    Process.sleep(:infinity)
  end

  @impl Plug
  def init(opts), do: opts

  @impl Plug
  def call(conn, _opts),
    do: Plug.Conn.upgrade_adapter(conn, :websocket, {Bench.Connections.Echo, nil, timeout: @timeout_ms})
end

defmodule Bench.Connections.Echo do
  @behaviour WebSock

  @impl WebSock
  def init(state), do: {:ok, state}

  @impl WebSock
  def handle_in({text, [opcode: :text]}, state), do: {:push, {:text, text}, state}

  @impl WebSock
  def handle_info(_message, state), do: {:ok, state}
end
