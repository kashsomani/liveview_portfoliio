defmodule LiveviewPortfoliio.Blog do
  @moduledoc """
  Posts are Markdown files in priv/blog, read when the app is built. The name is
  the address (priv/blog/hello.md is /blog/hello). A file starts with

      title: ...
      date: 2026-12-23
      summary: ...
      draft: true

  then a line with ---, then the post. Drafts show only on your own machine.
  """
  defmodule Post do
    @enforce_keys [:slug, :title, :date, :summary, :html, :minutes]
    defstruct [:slug, :title, :date, :summary, :html, :minutes, draft: false]
  end

  @dir Path.expand("../../priv/blog", __DIR__)
  @files Path.wildcard(Path.join(@dir, "*.md"))
  @external_resource @dir
  for file <- @files, do: @external_resource(file)

  @posts @files
         |> Enum.map(fn file ->
           [head, body] = file |> File.read!() |> String.split("\n---\n", parts: 2)

           meta =
             for line <- String.split(head, "\n", trim: true), into: %{} do
               [key, value] = String.split(line, ":", parts: 2)
               {key, String.trim(value)}
             end

           struct!(Post,
             slug: Path.basename(file, ".md"),
             title: meta["title"],
             date: Date.from_iso8601!(meta["date"]),
             summary: meta["summary"],
             draft: meta["draft"] == "true",
             minutes: max(1, round(length(String.split(body)) / 220)),
             html: MDEx.to_html!(body, extension: [table: true], render: [unsafe: false])
           )
         end)
         |> Enum.sort_by(&{Date.to_iso8601(&1.date), &1.slug}, :desc)

  def posts, do: Enum.filter(@posts, &(not &1.draft or show_drafts?()))
  def get(slug), do: Enum.find(posts(), &(&1.slug == slug))

  defp show_drafts?, do: Application.get_env(:liveview_portfoliio, :show_drafts, false)

  # Notice added and removed files in development.
  def __mix_recompile__?, do: Path.wildcard(Path.join(@dir, "*.md")) != @files
end
