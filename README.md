# kashsomani.com

My website. Phoenix LiveView, plain CSS, no database.

- `mix setup`, then `mix phx.server`, and open http://localhost:4000
- `mix check` compiles, checks the formatting and runs the tests
- Blog posts are Markdown files in `priv/blog`. `draft: true` keeps a post off the live site; take the line out to publish it
- The window on the front page is `lib/liveview_portfoliio/window.ex`
- The games are `takeover.ex` and `four_colors.ex` next to it, and `glass.ex` cuts their windows
- A push to `main` puts it live on Fly
