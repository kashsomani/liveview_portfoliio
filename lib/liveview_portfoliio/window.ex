defmodule LiveviewPortfoliio.Window do
  @moduledoc """
  The stained glass window on the front page: the logo, one color per pane.

  Everyone sees the same window. A pane keeps the time it was last changed, so
  when two servers meet (or disagree) the newest change wins and they end up
  the same. Nothing is saved: a restart brings the first window back.
  """
  use GenServer

  @topic "window"
  @colors ~w(clear red blue yellow green sky)

  # {id, name, shape, first color}; the shapes are traced from the logo (2073 x 2020)
  @panes [
    {"b1", "First bar", {:path, "M163 131H235V1888H163Z"}, "clear"},
    {"b2", "Second bar, top", {:path, "M308 131H377V1000H308Z"}, "blue"},
    {"b3", "Third bar, top", {:path, "M453 131H518V1000H453Z"}, "clear"},
    {"b4", "Fourth bar", {:path, "M593 131H662V1888H593Z"}, "clear"},
    {"b5", "Second bar, bottom", {:path, "M308 1000H377V1888H308Z"}, "clear"},
    {"b6", "Third bar, bottom", {:path, "M453 1000H518V1888H453Z"}, "green"},
    {"top", "Top corner", {:path, "M792 131H1488L792 827Z"}, "clear"},
    {"arm", "Arms of the K", {:path, "M1660 131H1878L1012 998L1904 1888H1682L792 1000Z"},
     "yellow"},
    {"sky", "Right side", {:path, "M1945 237V1757L1185 997Z"}, "sky"},
    {"low", "Bottom corner", {:path, "M792 1172L1508 1888H792Z"}, "blue"},
    {"eye", "Small circle", {:circle, 415, 1000, 104}, "yellow"},
    {"sun", "Large circle", {:circle, 1712, 998, 190}, "red"}
  ]
  @ids Enum.map(@panes, &elem(&1, 0))

  def panes, do: @panes
  def colors, do: @colors

  def start_link(_), do: GenServer.start_link(__MODULE__, nil, name: __MODULE__)

  @doc "Hear about changes as `{:pane, id, color}`."
  def subscribe, do: Phoenix.PubSub.subscribe(LiveviewPortfoliio.PubSub, @topic)

  @doc "The window now: `%{pane id => color}`."
  def glass do
    @panes
    |> Map.new(fn {id, _, _, color} -> {id, color} end)
    |> Map.merge(GenServer.call(__MODULE__, :glass))
  end

  @doc "Give a pane the next color. Unknown panes are ignored."
  def turn(id) when id in @ids, do: GenServer.cast(__MODULE__, {:turn, id})
  def turn(_), do: :ok

  @impl true
  def init(_) do
    Phoenix.PubSub.subscribe(LiveviewPortfoliio.PubSub, @topic <> ":servers")
    :net_kernel.monitor_nodes(true)
    {:ok, %{}}
  end

  @impl true
  def handle_call(:glass, _from, changed),
    do: {:reply, Map.new(changed, fn {id, {color, _}} -> {id, color} end), changed}

  @impl true
  def handle_cast({:turn, id}, changed) do
    {^id, _, _, first} = List.keyfind(@panes, id, 0)
    {now, _} = Map.get(changed, id, {first, 0})
    next = Enum.at(@colors, rem(Enum.find_index(@colors, &(&1 == now)) + 1, length(@colors)))
    new = %{id => {next, System.system_time(:microsecond)}}
    tell_servers(new)
    {:noreply, merge(changed, new)}
  end

  @impl true
  def handle_info({:changed, new}, changed), do: {:noreply, merge(changed, new)}

  def handle_info({:nodeup, _}, changed) do
    # PubSub on the other side needs a moment to join
    Process.send_after(self(), :share, 1000)
    {:noreply, changed}
  end

  def handle_info(:share, changed) do
    tell_servers(changed)
    {:noreply, changed}
  end

  def handle_info(_, changed), do: {:noreply, changed}

  defp tell_servers(new) do
    Phoenix.PubSub.broadcast_from(
      LiveviewPortfoliio.PubSub,
      self(),
      @topic <> ":servers",
      {:changed, new}
    )
  end

  # Keep the newest of each pane, and tell the pages on this server what's new.
  defp merge(changed, new) do
    Enum.reduce(new, changed, fn {id, {color, at}}, acc ->
      case acc do
        %{^id => {_, seen}} when seen >= at ->
          acc

        _ ->
          Phoenix.PubSub.local_broadcast(
            LiveviewPortfoliio.PubSub,
            @topic,
            {:pane, id, color}
          )

          Map.put(acc, id, {color, at})
      end
    end)
  end
end
