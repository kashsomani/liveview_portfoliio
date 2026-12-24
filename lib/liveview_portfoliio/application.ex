defmodule LiveviewPortfoliio.Application do
  @moduledoc false
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      {DNSCluster,
       query: Application.get_env(:liveview_portfoliio, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: LiveviewPortfoliio.PubSub},
      LiveviewPortfoliio.Window,
      {DynamicSupervisor, name: LiveviewPortfoliio.Matches, max_children: 300},
      LiveviewPortfoliioWeb.Endpoint
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: LiveviewPortfoliio.Supervisor)
  end

  @impl true
  def config_change(changed, _new, removed) do
    LiveviewPortfoliioWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
