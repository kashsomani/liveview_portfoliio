import "../css/app.css"
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"

const csrf = document.querySelector("meta[name='csrf-token']").content
const liveSocket = new LiveSocket("/live", Socket, {longPollFallbackMs: 2500, params: {_csrf_token: csrf}})
liveSocket.connect()

// Send a link with the phone's own share sheet, or copy it
addEventListener("click", async (e) => {
  const button = e.target.closest?.("[data-share]")
  if (!button) return
  const input = document.querySelector(button.dataset.share)
  if (navigator.share && matchMedia("(pointer: coarse)").matches) return navigator.share({url: input.value}).catch(() => {})
  try { await navigator.clipboard.writeText(input.value) } catch { input.select(); document.execCommand("copy") }
  const was = button.textContent
  button.textContent = "Copied"
  setTimeout(() => { button.textContent = was }, 1600)
})

// Space on a pane is a click, not a scroll
addEventListener("keydown", (e) => { if (e.key === " " && e.target.closest?.(".glass, .pane")) e.preventDefault() })
