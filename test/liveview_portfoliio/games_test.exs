defmodule LiveviewPortfoliio.GamesTest do
  use ExUnit.Case, async: true
  alias LiveviewPortfoliio.{FourColors, Glass, Takeover}
  alias LiveviewPortfoliio.Takeover.Bot

  @seeds 1..25

  defp everything_from(glass, seen, []), do: MapSet.size(seen) == map_size(glass.panes)

  defp everything_from(glass, seen, [id | rest]) do
    new = Enum.reject(glass.touching[id], &(&1 in seen))
    everything_from(glass, MapSet.union(seen, MapSet.new(new)), new ++ rest)
  end

  test "a window is all in one piece, and the same seed cuts it the same way" do
    for seed <- @seeds do
      glass = Glass.cut(seed, 41)
      assert glass == Glass.cut(seed, 41)
      assert map_size(glass.panes) == 84
      assert everything_from(glass, MapSet.new([0]), [0])
      for {id, ids} <- glass.touching, other <- ids, do: assert(id in glass.touching[other])
    end
  end

  test "neither side gets a better window" do
    for seed <- @seeds do
      glass = Glass.cut(seed, 41)

      around = fn id ->
        glass.touching[id] |> Enum.map(&length(glass.touching[&1])) |> Enum.sort()
      end

      assert around.(0) == around.(1)
    end
  end

  defp play_out(game, levels, moves \\ 0)
  defp play_out(%{winner: nil}, _, 120), do: flunk("this game never ends")

  defp play_out(%{winner: nil} = game, levels, moves) do
    before = Takeover.look(game)
    next = Takeover.play(game, Bot.think(game, levels[game.turn]).color)
    after_ = Takeover.look(next)

    # glass is never lost, and every pane is always somebody's or nobody's
    assert map_size(after_) == 84
    for {id, {_, owner}} <- before, owner != nil, do: assert(elem(after_[id], 1) == owner)
    play_out(next, levels, moves + 1)
  end

  defp play_out(game, _, _), do: game

  test "games end, and the winner has the most glass" do
    # 52 once ended with one walled-in pane each, and went round forever
    for seed <- [52 | Enum.to_list(@seeds)] do
      game = play_out(Takeover.new(seed), %{a: "medium", b: "medium"})

      lead = game.a.size - game.b.size
      assert game.winner == if(lead == 0, do: :draw, else: if(lead > 0, do: :a, else: :b))
    end
  end

  test "you can't pick your own color, theirs, or one that doesn't exist" do
    game = Takeover.new(1)
    assert length(Takeover.choices(game)) == 4

    for color <- [game.a.color, game.b.color, "mauve"],
        do: assert(Takeover.play(game, color) == game)
  end

  test "an offer is what you get" do
    game = Takeover.new(3)

    for {color, ids} <- Takeover.offers(game) do
      next = Takeover.play(game, color)
      assert next.a.size == game.a.size + length(ids)
      assert Enum.all?(ids, &(Takeover.look(next)[&1] == {color, :a}))
    end
  end

  test "looking further ahead wins more" do
    wins = fn a, b ->
      Enum.count(1..30, &(play_out(Takeover.new(&1), %{a: a, b: b}).winner == :a))
    end

    assert wins.("hard", "medium") > wins.("medium", "hard")
  end

  test "every Four Colors window can be finished, by hints alone" do
    for seed <- @seeds do
      puzzle =
        Enum.reduce(1..29, FourColors.new(seed), fn _, puzzle ->
          puzzle |> FourColors.hint() |> elem(0)
        end)

      assert FourColors.solved?(puzzle)
    end
  end

  test "a hint gets you out of a dead end and never touches the fixed panes" do
    for seed <- @seeds do
      puzzle = FourColors.new(seed)
      # paint it all red, which can't be right
      wrong =
        Enum.reduce(puzzle.glass.panes, puzzle, fn {id, _}, acc ->
          FourColors.paint(acc, id, "red")
        end)

      assert FourColors.clashes(wrong) != []
      {better, off} = FourColors.hint(wrong)
      assert off > 0
      assert FourColors.clashes(better) == []
      assert better.given == puzzle.given
      assert Map.take(FourColors.look(better), Map.keys(puzzle.given)) == puzzle.given
    end
  end
end
