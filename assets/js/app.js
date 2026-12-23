import "../css/app.css"
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"

const csrf = document.querySelector("meta[name='csrf-token']").content
const liveSocket = new LiveSocket("/live", Socket, {longPollFallbackMs: 2500, params: {_csrf_token: csrf}})
liveSocket.connect()

// Space on a pane is a click, not a scroll
addEventListener("keydown", (e) => { if (e.key === " " && e.target.closest?.(".glass")) e.preventDefault() })
