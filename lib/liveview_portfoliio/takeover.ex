defmodule LiveviewPortfoliio.Takeover do
  @moduledoc """
  The rules of Takeover. No processes and no clock, only a game and its next move.

  Two players start on the round panes of a window. On your turn you pick a
  color. All your glass turns that color, and takes every pane of that color it
  touches. You can't pick the color you are, or the one the other player is.
  Whoever ends up with more than half the window wins.

  A set of panes is one integer with a bit per pane, so "which red panes do I
  touch?" is a single `band`. The bot plays out thousands of games a turn, and
  this is what makes that quick.
  """
  import Bitwise
  alias LiveviewPortfoliio.Glass

  @colors ~w(clear red blue yellow green sky)
  @half 41

  defstruct [:glass, :next_to, :free, :a, :b, :total, turn: :a, winner: nil]

  def colors, do: @colors
  def other(:a), do: :b
  def other(:b), do: :a

  @doc "A new game. The same seed gives the same window and the same colors."
  def new(seed, first \\ :a) do
    glass = Glass.cut(seed, @half)
    rand = :rand.seed_s(:exsss, seed)
    ids = glass.panes |> Map.keys() |> Enum.sort()

    {paint, rand} =
      Enum.map_reduce(ids, rand, fn id, rand ->
        {n, rand} = :rand.uniform_s(length(@colors), rand)
        {{id, Enum.at(@colors, n - 1)}, rand}
      end)

    # the two starting panes can't match
    {n, _} = :rand.uniform_s(length(@colors) - 1, rand)
    paint = Map.new(paint)
    paint = Map.put(paint, 1, Enum.at(@colors -- [paint[0]], n - 1))

    next_to = Map.new(glass.touching, fn {id, ids} -> {1 <<< id, set(ids)} end)

    free =
      Map.new(@colors, fn color ->
        {color, set(for {id, ^color} <- paint, id > 1, do: id)}
      end)

    game = %__MODULE__{
      glass: glass,
      next_to: next_to,
      free: free,
      total: length(ids),
      turn: first
    }

    # glass that already matches its neighbors joins them before anyone moves
    game
    |> Map.put(:a, %{panes: 1, reach: next_to[1], color: paint[0], size: 1})
    |> Map.put(:b, %{panes: 2, reach: next_to[2], color: paint[1], size: 1})
    |> take(:a, paint[0])
    |> take(:b, paint[1])
  end

  @doc "The colors the next player may pick."
  def choices(%{winner: nil} = game), do: @colors -- [game.a.color, game.b.color]
  def choices(_), do: []

  @doc "Make a move. Anything that isn't allowed leaves the game as it was."
  def play(game, color) do
    if color in choices(game) do
      game |> take(game.turn, color) |> Map.update!(:turn, &other/1) |> finish()
    else
      game
    end
  end

  defp take(game, player, color) do
    side = Map.fetch!(game, player)
    free = Map.fetch!(game.free, color)
    {side, left} = spread(%{side | color: color}, free, game.next_to)
    %{game | :free => %{game.free | color => left}, player => side}
  end

  # Take what we touch, then what that touches, until there's nothing new.
  defp spread(side, free, next_to) do
    case band(side.reach, free) do
      0 ->
        {side, free}

      new ->
        {reach, count} = look_around(new, next_to, side.reach, 0)
        side = %{side | panes: bor(side.panes, new), reach: reach, size: side.size + count}
        spread(side, bxor(free, new), next_to)
    end
  end

  defp look_around(0, _, reach, count), do: {reach, count}

  defp look_around(panes, next_to, reach, count) do
    lowest = band(panes, -panes)
    look_around(bxor(panes, lowest), next_to, bor(reach, Map.fetch!(next_to, lowest)), count + 1)
  end

  defp finish(%{a: a, b: b, total: total} = game) do
    cond do
      a.size * 2 > total -> %{game | winner: :a}
      b.size * 2 > total -> %{game | winner: :b}
      a.size + b.size == total -> %{game | winner: :draw}
      true -> share_out(game)
    end
  end

  # When no pane is left that both could still reach, the rest is only a matter
  # of time, so each side gets what's walled in with it and the game ends.
  defp share_out(%{a: a, b: b} = game) do
    all = Enum.reduce(game.free, 0, fn {_, free}, acc -> bor(acc, free) end)

    if band(band(a.reach, b.reach), all) == 0 do
      {far_a, left_by_a} = spread(a, all, game.next_to)
      {far_b, _} = spread(b, all, game.next_to)

      if band(far_a.panes, far_b.panes) == 0 and band(far_b.panes, left_by_a) == left_by_a do
        done = %{game | a: far_a, b: far_b, free: Map.new(@colors, &{&1, 0})}
        %{done | winner: leader(done)}
      else
        game
      end
    else
      game
    end
  end

  defp leader(%{a: %{size: same}, b: %{size: same}}), do: :draw
  defp leader(game), do: if(game.a.size > game.b.size, do: :a, else: :b)

  @doc "What each color would win the player whose turn it is: `%{color => pane ids}`."
  def offers(game) do
    before = Map.fetch!(game, game.turn).panes

    for color <- choices(game), into: %{} do
      {color, ids(bxor(Map.fetch!(take(game, game.turn, color), game.turn).panes, before))}
    end
  end

  @doc "Every pane as `%{id => {color, owner}}`, where the owner is `:a`, `:b` or nil."
  def look(game) do
    free = for {color, set} <- game.free, id <- ids(set), do: {id, {color, nil}}
    a = for id <- ids(game.a.panes), do: {id, {game.a.color, :a}}
    b = for id <- ids(game.b.panes), do: {id, {game.b.color, :b}}
    Map.new(free ++ a ++ b)
  end

  defp set(ids), do: Enum.reduce(ids, 0, &bor(&2, 1 <<< &1))
  defp ids(set), do: ids(set, 0)
  defp ids(0, _), do: []
  defp ids(set, id) when band(set, 1) == 1, do: [id | ids(set >>> 1, id + 1)]
  defp ids(set, id), do: ids(set >>> 1, id + 1)
end
