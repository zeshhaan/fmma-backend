defmodule FmmaWeb.Router do
  use FmmaWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {FmmaWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
    plug CORSPlug, origin: [
      "http://localhost:3000",
      "http://localhost:3001",
      "http://localhost:19006",
      "http://192.168.1.78:3000",
      "http://192.168.1.78:3001",
      "http://192.168.1.78:4000",
      "http://192.168.1.78:8081",  # Expo Metro bundler
      "http://192.168.1.78:19006", # Expo web
      "https://kenley-incorrupt-lily.ngrok-free.dev",  # Cloudflare tunnel
      "*"  # Allow all origins for development
    ]
  end

  pipeline :graphql do
    plug :accepts, ["json"]
    plug AshGraphql.Plug
  end

  scope "/", FmmaWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  # RPC Routes for TypeScript integration
  scope "/rpc", FmmaWeb do
    pipe_through :api

    options "/run", RpcController, :options
    post "/run", RpcController, :run
    options "/validate", RpcController, :options
    post "/validate", RpcController, :validate
  end

  # GraphQL Routes (commented out - using RPC as primary API)
  # scope "/api" do
  #   pipe_through :graphql
  #
  #   forward "/graphql", Absinthe.Plug,
  #     schema: FmmaWeb.Schema
  #
  #   if Application.compile_env(:fmma, :dev_routes) do
  #     forward "/graphiql", Absinthe.Plug.GraphiQL,
  #       schema: FmmaWeb.Schema,
  #       socket: FmmaWeb.UserSocket
  #   end
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:fmma, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: FmmaWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end

    # AshAdmin for data management during development
    import AshAdmin.Router

    scope "/admin" do
      pipe_through :browser
      ash_admin "/", domains: [Fmma.Facilities, Fmma.Accounts, Fmma.Inspections]
    end
  end
end
