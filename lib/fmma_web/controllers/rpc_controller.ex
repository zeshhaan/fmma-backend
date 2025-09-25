defmodule FmmaWeb.RpcController do
  use FmmaWeb, :controller

  def run(conn, params) do
    # Actor (and tenant if needed) must be set on the conn before calling run/2 or validate/2
    # For now, we'll set a placeholder actor - this will be replaced with proper auth later
    # conn = Ash.PlugHelpers.set_actor(conn, conn.assigns[:current_user])
    # conn = Ash.PlugHelpers.set_tenant(conn, conn.assigns[:tenant])
    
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