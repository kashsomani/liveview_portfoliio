defmodule LiveviewPortfoliio.FourColors do
  @moduledoc """
  Color a window so that no two touching panes match, with only four colors.

  It's always possible. That was a guess for 124 years, until two people and a
  computer proved it in 1976. A few panes come already filled in, and those are
  what make it a puzzle.
  """
  alias LiveviewPortfoliio.Glass

  @colors ~w(red blue yellow sky)
  @half 17
  @given 7

  defstruct [:glass, :given, painted: []]

  def colors, do: @colors

  def new(seed) do
    glass = Glass.cut(seed, @half)
    rand = :rand.seed_s(:exsss, seed)
    {order, rand} = shuffle(@colors, rand)
    {ids, _} = glass.panes |> Map.keys() |> Enum.sort() |> shuffle(rand)
    answer = solve(glass, %{}, order)
    %__MODULE__{glass: glass, given: Map.take(answer, Enum.take(ids, @given))}
  end

  @doc "Every filled pane as `%{id => color}`. `painted` is yours, newest first."
  def look(puzzle), do: Map.merge(Map.new(puzzle.painted), puzzle.given)

  @doc "Paint a pane, or wipe it if it's that color already. Given panes stay as they are."
  def paint(puzzle, id, color) do
    cond do
      not is_map_key(puzzle.glass.panes, id) or is_map_key(puzzle.given, id) -> puzzle
      color not in @colors -> puzzle
      {id, color} in puzzle.painted -> %{puzzle | painted: List.keydelete(puzzle.painted, id, 0)}
      true -> %{puzzle | painted: [{id, color} | List.keydelete(puzzle.painted, id, 0)]}
    end
  end

  def wipe(puzzle), do: %{puzzle | painted: []}

  @doc "Pairs of touching panes that match."
  def clashes(puzzle) do
    look = look(puzzle)

    for {id, color} <- look,
        other <- puzzle.glass.touching[id],
        id < other,
        look[other] == color do
      {id, other}
    end
  end

  def solved?(puzzle),
    do: map_size(look(puzzle)) == map_size(puzzle.glass.panes) and clashes(puzzle) == []

  @doc """
  One right pane. If there's no way to finish from here, it first takes your
  newest panes off, one at a time, back to where there still was one.

  Returns `{puzzle, how many it took off}`.
  """
  def hint(puzzle, off \\ 0) do
    look = look(puzzle)

    case solve(puzzle.glass, look, @colors) do
      nil ->
        hint(%{puzzle | painted: tl(puzzle.painted)}, off + 1)

      answer ->
        case tightest(puzzle.glass, look) do
          nil -> {puzzle, off}
          id -> {paint(puzzle, id, answer[id]), off}
        end
    end
  end

  @doc "Finish a window, or nil if it can't be done from here."
  def solve(glass, look, order) do
    fits? = Enum.all?(look, fn {id, c} -> Enum.all?(glass.touching[id], &(look[&1] != c)) end)
    if fits?, do: fill(glass, look, order)
  end

  # Always do the pane with the fewest colors left. It finds dead ends early,
  # which is the difference between a millisecond and a very long time.
  defp fill(glass, look, order) do
    case tightest(glass, look) do
      nil ->
        look

      id ->
        Enum.find_value(order -- around(glass, look, id), fn color ->
          fill(glass, Map.put(look, id, color), order)
        end)
    end
  end

  defp tightest(glass, look) do
    glass.panes
    |> Map.keys()
    |> Enum.reject(&is_map_key(look, &1))
    |> Enum.max_by(&{length(around(glass, look, &1)), length(glass.touching[&1])}, fn -> nil end)
  end

  defp around(glass, look, id),
    do: glass.touching[id] |> Enum.flat_map(&List.wrap(look[&1])) |> Enum.uniq()

  defp shuffle(list, rand) do
    {keyed, rand} =
      Enum.map_reduce(list, rand, fn x, rand ->
        {n, rand} = :rand.uniform_s(rand)
        {{n, x}, rand}
      end)

    {keyed |> Enum.sort() |> Enum.map(&elem(&1, 1)), rand}
  end
end
