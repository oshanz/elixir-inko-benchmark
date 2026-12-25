defmodule Bench.Http do
  @behaviour Plug
  import Plug.Conn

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
  def call(%{method: "POST", path_info: ["orders"]} = conn, _opts) do
    {:ok, body, conn} = read_body(conn)

    case total(JSON.decode(body)) do
      {:ok, reply} ->
        conn
        |> put_resp_content_type("application/json", nil)
        |> send_resp(200, JSON.encode!(reply))

      :error ->
        send_resp(conn, 400, "")
    end
  end

  def call(conn, _opts), do: send_resp(conn, 404, "")

  defp total({:ok, %{"id" => id, "items" => items}}) when is_integer(id) and is_list(items),
    do: total(items, id, 0, 0, 0)

  defp total(_), do: :error

  # String keys, so the reply's keys are always encoded in the same order.
  defp total([], id, count, quantity, total),
    do: {:ok, %{"id" => id, "items" => count, "quantity" => quantity, "total" => total}}

  defp total([%{"quantity" => q, "price" => p} | rest], id, count, quantity, total)
       when is_integer(q) and is_integer(p),
       do: total(rest, id, count + 1, quantity + q, total + q * p)

  defp total(_, _, _, _, _), do: :error
end
