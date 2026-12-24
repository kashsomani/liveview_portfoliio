defmodule LiveviewPortfoliioWeb.Pane do
  @moduledoc "Draws a window from `Glass`. Both games use it."
  use Phoenix.Component

  attr :id, :string, required: true
  attr :glass, :map, required: true
  attr :look, :any, required: true, doc: "pane id -> list of classes"
  attr :lead, :any, default: nil, doc: "{pane, pane} -> class for the lead between them"
  attr :order, :any, default: nil, doc: "pane id -> style, used to time the change of color"
  attr :label, :string, required: true
  attr :click, :any, default: nil, doc: "pane id -> attributes that make it clickable"
  attr :role, :string, default: "img"
  slot :inner_block

  def window(assigns) do
    {round, flat} = Enum.split_with(assigns.glass.panes, fn {id, _} -> id < 2 end)
    assigns = assign(assigns, flat: Enum.sort(flat), round: Enum.sort(round))

    ~H"""
    <svg id={@id} class="board" viewBox="0 0 1000 1000" role={@role} aria-label={@label}>
      <polygon
        :for={{id, {:polygon, points}} <- @flat}
        id={"#{@id}-#{id}"}
        points={points(points)}
        class={["pane" | @look.(id)]}
        style={@order && @order.(id)}
        {(@click && @click.(id)) || %{}}
      />
      <line
        :for={{i, j, {x1, y1}, {x2, y2}} <- @glass.leads}
        class={["cane", @lead && @lead.({i, j})]}
        x1={round(x1)}
        y1={round(y1)}
        x2={round(x2)}
        y2={round(y2)}
      />
      <circle
        :for={{id, {:circle, x, y, r}} <- @round}
        id={"#{@id}-#{id}"}
        cx={round(x)}
        cy={round(y)}
        r={round(r)}
        class={["pane", "round" | @look.(id)]}
        style={@order && @order.(id)}
        {(@click && @click.(id)) || %{}}
      />
      {render_slot(@inner_block)}
      <rect class="rim" x="0" y="0" width="1000" height="1000" />
    </svg>
    """
  end

  defp points(points), do: Enum.map_join(points, " ", fn {x, y} -> "#{round(x)},#{round(y)}" end)

  @doc "How many steps every pane is from one of the round ones."
  def steps(glass, from), do: walk(glass, [from], %{from => 0}, 1)

  defp walk(_, [], seen, _), do: seen

  defp walk(glass, edge, seen, n) do
    next =
      edge
      |> Enum.flat_map(&glass.touching[&1])
      |> Enum.uniq()
      |> Enum.reject(&is_map_key(seen, &1))

    walk(glass, next, Enum.into(next, seen, &{&1, n}), n + 1)
  end
end
