defmodule FmmaWeb.RpcController do
  use FmmaWeb, :controller

  def run(conn, params) do
    # Extract actor from RPC params and set on connection for policy enforcement
    conn = case Map.get(params, "actor") do
      actor when is_map(actor) ->
        # Convert string keys to atom keys for Ash
        actor_struct = %{
          id: actor["id"],
          role: actor["role"],
          name: actor["name"]
        }
        Ash.PlugHelpers.set_actor(conn, actor_struct)
      _ ->
        # No actor provided - proceed without actor
        conn
    end

    result = AshTypescript.Rpc.run_action(:fmma, conn, params)
    json(conn, result)
  end

  def validate(conn, params) do
    result = AshTypescript.Rpc.validate_action(:fmma, conn, params)
    json(conn, result)
  end

  def options(conn, _params) do
    # Handle CORS preflight requests
    send_resp(conn, 200, "")
  end
end