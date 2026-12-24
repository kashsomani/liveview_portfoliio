defmodule LiveviewPortfoliio.Takeover.Bot do
  @moduledoc """
  Plays Takeover by looking ahead.

  It tries each color, then each of your answers, then each of its own, and
  assumes you'll always pick what's worst for it (minimax). Lines that can't
  change its mind are skipped (alpha-beta). It looks one move ahead, then two,
  then three, and stops when it has used up its boards for the turn.
  """
  alias LiveviewPortfoliio.Takeover

  # how far ahead, and how many boards it may look at
  @levels %{"easy" => {1, 100}, "medium" => {2, 1_000}, "hard" => {12, 6_000}}
  @win 1_000

  def levels, do: ~w(easy medium hard)

  @doc "Pick a color. Also says how many boards that took, and how far ahead it looked."
  def think(game, level) do
    # on easy, one move in three is a guess
    if level == "easy" and :rand.uniform(3) == 1,
      do: %{color: Enum.random(Takeover.choices(game)), depth: 0, boards: 0, ms: 0},
      else: look_ahead(game, level)
  end

  defp look_ahead(game, level) do
    {deepest, budget} = Map.fetch!(@levels, level)
    started = System.monotonic_time(:microsecond)
    {color, depth, boards} = deepen(game, 1, deepest, budget, nil, 0)
    took = System.monotonic_time(:microsecond) - started
    %{color: color, depth: depth, boards: boards, ms: max(1, round(took / 1000))}
  end

  defp deepen(game, depth, deepest, budget, best, boards) do
    case search(game, depth, -@win * 2, @win * 2, boards, budget) do
      {:out, boards} ->
        {best, depth - 1, boards}

      {score, color, boards} when depth == deepest or abs(score) >= @win ->
        {color, depth, boards}

      {_, color, boards} ->
        deepen(game, depth + 1, deepest, budget, color, boards)
    end
  end

  # The score is from the side of whoever's turn it is.
  defp search(_, _, _, _, boards, budget) when boards >= budget, do: {:out, boards}

  defp search(%{winner: nil} = game, depth, alpha, beta, boards, budget) when depth > 0 do
    next =
      game
      |> Takeover.choices()
      |> Enum.map(&{&1, Takeover.play(game, &1)})
      |> Enum.sort_by(fn {_, after_} -> score(after_) end)

    boards = boards + length(next)
    [{first, _} | _] = next
    each(next, depth, alpha, beta, boards, budget, first)
  end

  defp search(%{winner: nil} = game, _, _, _, boards, _), do: {score(game), nil, boards}
  # a win counts for more the sooner it comes
  defp search(game, depth, _, _, boards, _),
    do: {score(game) + sign(score(game)) * depth, nil, boards}

  defp each([], _, alpha, _, boards, _, best), do: {alpha, best, boards}

  defp each([{color, after_} | rest], depth, alpha, beta, boards, budget, best) do
    case search(after_, depth - 1, -beta, -alpha, boards, budget) do
      {:out, boards} ->
        {:out, boards}

      {score, _, boards} ->
        score = -score

        cond do
          score >= beta -> {score, color, boards}
          score > alpha -> each(rest, depth, score, beta, boards, budget, color)
          true -> each(rest, depth, alpha, beta, boards, budget, best)
        end
    end
  end

  defp score(%{winner: :draw}), do: 0

  defp score(%{turn: turn, winner: winner} = game) do
    lead = Map.fetch!(game, turn).size - Map.fetch!(game, Takeover.other(turn)).size
    if winner, do: lead + sign(lead) * @win, else: lead
  end

  defp sign(n) when n < 0, do: -1
  defp sign(_), do: 1
end
