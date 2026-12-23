title: The window on my front page
date: 2026-12-23
summary: My logo always looked like stained glass. Now it is, and everyone who visits shares the same window.
draft: true
---
I've had this logo for years: some bars, two circles and a K. When I sat down to redo this site, it finally clicked that it looks like a stained glass window.

So now it is one. Click a pane on [the front page](/) and the glass changes color. If somebody else is there, they see it change too, because there's only one window.

## How it works

Every visitor is connected to the server by Phoenix LiveView. When you click, the page sends the name of the pane. The server picks the next color and tells everyone who's looking. There's no database and almost no JavaScript.

The site runs in more than one place, so there's more than one server, and they have to agree. Each pane remembers its color and when it last changed. When two servers disagree, the newest change wins:

```elixir
case acc do
  %{^id => {_, seen}} when seen >= at -> acc
  _ -> Map.put(acc, id, {color, at})
end
```

If two people click the same pane at the same moment, one of them wins, and nobody gets hurt. It's a window.

## Why bother

It's a small version of what I do all day with [OONEE](https://oonee.io): lots of people, one shared thing, and everybody should see the same one. It also beats a contact form.
