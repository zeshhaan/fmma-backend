defmodule FmmaWeb.PageController do
  use FmmaWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
