defmodule Fmma.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      FmmaWeb.Telemetry,
      Fmma.Repo,
      {DNSCluster, query: Application.get_env(:fmma, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Fmma.PubSub},
      # Start a worker by calling: Fmma.Worker.start_link(arg)
      # {Fmma.Worker, arg},
      # Start to serve requests, typically the last entry
      FmmaWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Fmma.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    FmmaWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
