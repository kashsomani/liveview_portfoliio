defmodule LiveviewPortfoliio.Takeover.Match do
  @moduledoc """
  One game of Takeover being played, as its own small process.

  The pages only show it. That way your game is still there when your phone
  wakes up, and a friend on the other side of the world, connected to a
  different server, is talking to the same process you are.

  You play the bot in a match named after you, and a friend in one named after
  the code in the link. Anyone who opens the link third gets to watch.
  """
  use GenServer, restart: :temporary
  alias LiveviewPortfoliio.Takeover
  alias LiveviewPortfoliio.Takeover.Bot

  @idle :timer.minutes(30)
  # long enough to see your own glass change before the bot answers
  @pause Application.compile_env(:liveview_portfoliio, :bot_pause, 900)
  @letters ~c"abcdefghjkmnpqrstuvwxyz23456789"

  defstruct [:a, :b, :game, :thought, level: "medium", first: :a, wins: %{a: 0, b: 0}, here: %{}]

  @doc "Your game with the bot, started if there isn't one."
  def solo(visitor),
    do: start({:solo, visitor}, %{a: visitor, b: :bot, seed: first_seed(visitor)})

  @doc "The window a visitor starts on. The page can draw it before it's connected."
  def first_seed(visitor), do: :erlang.phash2(visitor)

  @doc "A new game for you and whoever opens the link. Returns its code."
  def invite(visitor) do
    code = for <<byte <- :crypto.strong_rand_bytes(6)>>, into: "", do: <<letter(byte)>>

    with {:ok, _} <- start({:friends, code}, %{a: visitor, b: nil, seed: seed()}), do: {:ok, code}
  end

  def find(code), do: whereis({:friends, code})
  def find_solo(visitor), do: whereis({:solo, visitor})

  @doc "Sit down, or watch if both seats are taken. Changes arrive as `{:match, match}`."
  def join(match, visitor), do: call(match, {:join, visitor, self()})

  @doc "The match as it is, without joining."
  def peek(match), do: call(match, :peek)

  def play(match, visitor, color), do: GenServer.cast(match, {:play, visitor, color})
  def again(match, visitor), do: GenServer.cast(match, {:again, visitor})
  def level(match, visitor, level), do: GenServer.cast(match, {:level, visitor, level})

  @doc "Which side a visitor plays: `:a`, `:b`, or nil if they're watching."
  def seat(%{a: visitor}, visitor), do: :a
  def seat(%{b: visitor}, visitor), do: :b
  def seat(_, _), do: nil

  @doc "Is somebody on this side right now? The bot always is."
  def here?(%{b: :bot}, :b), do: true

  def here?(match, side),
    do: Enum.any?(match.here, fn {_, {_, who}} -> who == Map.fetch!(match, side) end)

  defp start(name, args) do
    case DynamicSupervisor.start_child(LiveviewPortfoliio.Matches, {__MODULE__, {name, args}}) do
      {:ok, pid} -> {:ok, pid}
      {:error, {:already_started, pid}} -> {:ok, pid}
      {:error, _} -> {:error, :full}
    end
  end

  def start_link({name, args}),
    do: GenServer.start_link(__MODULE__, args, name: {:global, {__MODULE__, name}})

  defp whereis(name) do
    case :global.whereis_name({__MODULE__, name}) do
      pid when is_pid(pid) -> pid
      :undefined -> nil
    end
  end

  # The match may end, or its server restart, while we're asking.
  defp call(match, message) do
    {:ok, GenServer.call(match, message)}
  catch
    :exit, _ -> :gone
  end

  @impl true
  def init(%{a: a, b: b, seed: seed}),
    do: {:ok, %__MODULE__{a: a, b: b, game: Takeover.new(seed)}, @idle}

  @impl true
  def handle_call(:peek, _, match), do: {:reply, match, match, @idle}

  def handle_call({:join, visitor, page}, _, match) do
    match = if match.b == nil and visitor != match.a, do: %{match | b: visitor}, else: match
    match = put_in(match.here[Process.monitor(page)], {page, visitor})
    {:reply, match, tell(match, page), @idle}
  end

  @impl true
  def handle_cast({:play, visitor, color}, %{game: game, b: b} = match) when b != nil do
    if seat(match, visitor) == game.turn, do: move(match, color), else: {:noreply, match, @idle}
  end

  def handle_cast({:again, visitor}, %{game: %{winner: winner}} = match) when winner != nil do
    if seat(match, visitor),
      do: {:noreply, new_game(match), @idle},
      else: {:noreply, match, @idle}
  end

  # A new level is a new game, so a win on hard was hard all the way through
  def handle_cast({:level, visitor, level}, %{b: :bot} = match) do
    if visitor == match.a and level in Bot.levels() and level != match.level,
      do: {:noreply, new_game(%{match | level: level, wins: %{a: 0, b: 0}}), @idle},
      else: {:noreply, match, @idle}
  end

  def handle_cast(_, match), do: {:noreply, match, @idle}

  @impl true
  def handle_info(:bot, %{b: :bot, game: %{turn: :b, winner: nil}} = match) do
    thought = Bot.think(match.game, match.level)
    move(%{match | thought: thought}, thought.color)
  end

  def handle_info({:DOWN, ref, _, _, _}, match),
    do: {:noreply, tell(%{match | here: Map.delete(match.here, ref)}), @idle}

  # Half an hour of nothing, and nobody looking
  def handle_info(:timeout, %{here: here} = match) when here == %{}, do: {:stop, :normal, match}
  def handle_info(_, match), do: {:noreply, match, @idle}

  # Going first is worth a lot: two equal players win about 7 in 10 that way. So
  # friends take turns at it, you get it against the bot, and on hard the bot does.
  defp new_game(match) do
    first =
      case match do
        %{b: :bot, level: "hard"} -> :b
        %{b: :bot} -> :a
        _ -> Takeover.other(match.first)
      end

    match = %{match | game: Takeover.new(seed(), first), first: first, thought: nil}
    wake_bot(match)
    tell(match)
  end

  defp wake_bot(%{b: :bot, game: %{turn: :b, winner: nil}}),
    do: Process.send_after(self(), :bot, @pause)

  defp wake_bot(_), do: :ok

  defp move(match, color) do
    case Takeover.play(match.game, color) do
      same when same == match.game ->
        {:noreply, match, @idle}

      game ->
        wins =
          if game.winner in [:a, :b],
            do: Map.update!(match.wins, game.winner, &(&1 + 1)),
            else: match.wins

        match = %{match | game: game, wins: wins}
        wake_bot(match)
        {:noreply, tell(match), @idle}
    end
  end

  defp tell(match, except \\ nil) do
    for {_, {page, _}} <- match.here, page != except, do: send(page, {:match, match})
    match
  end

  defp letter(byte), do: Enum.at(@letters, rem(byte, length(@letters)))
  defp seed, do: :rand.uniform(1_000_000_000)
end
