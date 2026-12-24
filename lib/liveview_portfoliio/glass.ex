defmodule LiveviewPortfoliio.Glass do
  @moduledoc """
  Cuts a new stained glass window. The same seed always gives the same window.

  It starts as one square sheet, 1000 by 1000. Half of it is cut again and again
  along the four angles my logo is made of (flat, upright and both diagonals),
  then copied to the other half turned upside down, so neither side is better.
  Two round panes go on top, also from the logo. They're the first two panes, 0
  (bottom left) and 1 (top right), and each side of a game starts on one.

  `touching` says which panes share enough of an edge to count as neighbors. A
  contact so short that the lead covers it doesn't count, and nor does a corner.
  """
  import Bitwise, only: [bxor: 2]

  defstruct [:panes, :touching, :leads]

  @size 1000.0
  @round 78.0
  @homes {{112.0, 888.0}, {888.0, 112.0}}
  @rim for i <- 0..71, do: {:math.cos(i * :math.pi() / 36), :math.sin(i * :math.pi() / 36)}
  @arc 2 * :math.pi() * @round / 72

  # how much edge two panes must share, and how small or thin a pane may get
  @contact 16.0
  @shortest 34.0
  @plump 0.43

  @half :math.sqrt(0.5)
  @angles [{0.0, 1.0}, {1.0, 0.0}, {@half, @half}, {@half, -@half}]

  @doc "Cut a window of `2 * half + 2` panes (a few fewer if the glass won't take it)."
  def cut(seed, half) do
    rand = :rand.seed_s(:exsss, bxor(seed, 0x5EED))
    {first, rand} = pick([{0.0, 1.0}, {1.0, 0.0}, {@half, -@half}], rand)
    square = [{0.0, 0.0}, {@size, 0.0}, {@size, @size}, {0.0, @size}]
    halves = Tuple.to_list(split(square, first, dot(first, {@size / 2, @size / 2})))
    mine = Enum.max_by(halves, &rim_inside(&1, elem(@homes, 0)))

    pieces = cut_up([mine], [], half, rand)
    turned = Enum.map(pieces, fn p -> Enum.map(p, fn {x, y} -> {@size - x, @size - y} end) end)

    polygons = Enum.with_index(pieces ++ turned, 2)
    build(polygons)
  end

  # Cutting

  defp cut_up(open, done, want, _) when open == [] or length(open) + length(done) >= want,
    do: open ++ done

  defp cut_up(open, done, want, rand) do
    # one of the three biggest, so the sizes stay close but not equal
    sorted = Enum.sort_by(open, &(-visible(&1)))
    {piece, rand} = pick(Enum.take(sorted, 3), rand)
    rest = List.delete(open, piece)

    case best_cut(piece, rand) do
      {nil, rand} -> cut_up(rest, [piece | done], want, rand)
      {{a, b}, rand} -> cut_up([a, b | rest], done, want, rand)
    end
  end

  defp best_cut(piece, rand) do
    {cx, cy} = middle(piece)
    reach = :math.sqrt(area(piece)) * 0.22

    {cuts, rand} =
      Enum.map_reduce(1..14, rand, fn _, rand ->
        {angle, rand} = pick(@angles, rand)
        {dx, rand} = :rand.uniform_s(rand)
        {dy, rand} = :rand.uniform_s(rand)
        {luck, rand} = :rand.uniform_s(rand)
        at = {cx + (dx - 0.5) * 2 * reach, cy + (dy - 0.5) * 2 * reach}
        slant = if elem(angle, 0) * elem(angle, 1) == 0, do: 0, else: 0.17
        {{split(piece, angle, dot(angle, at)), luck + slant}, rand}
      end)

    good = Enum.filter(cuts, fn {{a, b}, _} -> fine?(a) and fine?(b) end)

    best =
      Enum.max_by(
        good,
        fn {{a, b}, luck} -> min(plump(a), plump(b)) + luck * 0.35 end,
        fn -> {nil, 0} end
      )

    {elem(best, 0), rand}
  end

  defp fine?(polygon) do
    length(polygon) >= 3 and plump(polygon) >= @plump and
      Enum.all?(edges(polygon), fn {a, b} -> distance(a, b) >= @shortest end) and
      Enum.all?(Tuple.to_list(@homes), fn home ->
        # a round pane mustn't hide most of this one, or cut it in two
        arcs(polygon, home) <= 1 and
          (rim_inside(polygon, home) == 0 or visible(polygon) >= 0.5 * area(polygon))
      end)
  end

  # Both sides of a straight cut. Every pane stays convex, which keeps this short.
  defp split(polygon, normal, at) do
    {side(polygon, normal, at, 1), side(polygon, normal, at, -1)}
  end

  defp side(polygon, normal, at, sign) do
    Enum.flat_map(edges(polygon), fn {a, b} ->
      da = sign * (dot(normal, a) - at)
      db = sign * (dot(normal, b) - at)
      cross = if da * db < -1.0e-9, do: [between(a, b, da / (da - db))], else: []
      if da >= -1.0e-9, do: [a | cross], else: cross
    end)
    |> Enum.dedup_by(fn {x, y} -> {round(x * 10), round(y * 10)} end)
  end

  # Who touches whom

  defp build(polygons) do
    shared =
      for {p, i} <- polygons,
          {q, j} <- polygons,
          i < j,
          {from, to} <- shared(p, q),
          do: {i, j, from, to}

    round_pairs =
      for {home, h} <- Enum.with_index(Tuple.to_list(@homes)),
          {p, i} <- polygons,
          rim_inside(p, home) * @arc >= @contact,
          do: {h, i}

    pairs =
      round_pairs ++
        for {i, j, from, to} <- shared, outside(from, to) >= @contact, do: {i, j}

    touching =
      Enum.reduce(pairs, Map.new(0..(length(polygons) + 1), &{&1, []}), fn {i, j}, acc ->
        acc |> Map.update!(i, &[j | &1]) |> Map.update!(j, &[i | &1])
      end)

    circles =
      for {{x, y}, h} <- Enum.with_index(Tuple.to_list(@homes)), do: {h, {:circle, x, y, @round}}

    %__MODULE__{
      panes: Map.new(circles ++ Enum.map(polygons, fn {p, i} -> {i, {:polygon, p}} end)),
      touching: Map.new(touching, fn {i, js} -> {i, Enum.uniq(js)} end),
      leads: shared
    }
  end

  # The part of an edge that two panes have in common. Cuts can meet an edge
  # anywhere along it, so the ends rarely line up.
  defp shared(p, q) do
    for {a, b} <- edges(p), {c, d} <- edges(q), {from, to} <- overlap(a, b, c, d), do: {from, to}
  end

  defp overlap(a, b, c, d) do
    length = distance(a, b)
    {ux, uy} = u = {(elem(b, 0) - elem(a, 0)) / length, (elem(b, 1) - elem(a, 1)) / length}
    off = fn {x, y} -> abs((x - elem(a, 0)) * -uy + (y - elem(a, 1)) * ux) end

    if off.(c) < 0.5 and off.(d) < 0.5 do
      along = fn p -> dot(u, p) - dot(u, a) end
      from = max(0.0, min(along.(c), along.(d)))
      to = min(length, max(along.(c), along.(d)))

      if to - from > 0.5,
        do: [{between(a, b, from / length), between(a, b, to / length)}],
        else: []
    else
      []
    end
  end

  # How much of an edge isn't hidden under a round pane
  defp outside(from, to) do
    steps = 40

    seen =
      Enum.count(0..steps, fn i ->
        p = between(from, to, i / steps)
        Enum.all?(Tuple.to_list(@homes), &(distance(p, &1) > @round))
      end)

    distance(from, to) * seen / (steps + 1)
  end

  # Shapes

  defp visible(polygon),
    do: area(polygon) - Enum.sum_by(Tuple.to_list(@homes), &hidden(polygon, &1))

  defp hidden(polygon, {hx, hy} = home) do
    if rim_inside(polygon, home) == 0 do
      0.0
    else
      # trim the pane to the round one, a side at a time
      Enum.take_every(@rim, 3)
      |> Enum.reduce(polygon, fn {x, y}, left ->
        if left == [], do: [], else: side(left, {x, y}, x * hx + y * hy + @round, -1)
      end)
      |> area()
    end
  end

  defp rim_inside(polygon, home), do: Enum.count(rim(polygon, home), & &1)

  # In how many separate stretches does the circle run through this pane?
  defp arcs(polygon, home) do
    [first | _] = inside = rim(polygon, home)
    inside |> Enum.zip(tl(inside) ++ [first]) |> Enum.count(fn {a, b} -> a and not b end)
  end

  defp rim(polygon, {hx, hy}) do
    sides = edges(polygon)

    for {x, y} <- @rim do
      p = {hx + x * @round, hy + y * @round}
      Enum.all?(sides, fn {a, b} -> cross(a, b, p) >= 0 end)
    end
  end

  defp plump(polygon) do
    around = Enum.sum_by(edges(polygon), fn {a, b} -> distance(a, b) end)
    if around == 0, do: 0.0, else: 4 * :math.pi() * area(polygon) / (around * around)
  end

  defp area([]), do: 0.0

  defp area(polygon),
    do: abs(Enum.sum_by(edges(polygon), fn {{ax, ay}, {bx, by}} -> ax * by - bx * ay end)) / 2

  defp middle(polygon) do
    n = length(polygon)
    {Enum.sum_by(polygon, &elem(&1, 0)) / n, Enum.sum_by(polygon, &elem(&1, 1)) / n}
  end

  defp edges([]), do: []
  defp edges([first | rest] = polygon), do: Enum.zip(polygon, rest ++ [first])

  defp cross({ax, ay}, {bx, by}, {px, py}), do: (bx - ax) * (py - ay) - (by - ay) * (px - ax)
  defp dot({ax, ay}, {bx, by}), do: ax * bx + ay * by
  defp distance({ax, ay}, {bx, by}), do: :math.sqrt((ax - bx) ** 2 + (ay - by) ** 2)
  defp between({ax, ay}, {bx, by}, t), do: {ax + (bx - ax) * t, ay + (by - ay) * t}

  defp pick(list, rand) do
    {n, rand} = :rand.uniform_s(length(list), rand)
    {Enum.at(list, n - 1), rand}
  end
end
