title: Three seconds from Singapore to Amsterdam
date: 2026-12-23
summary: Messages were slow across the world, and the fix wasn't a faster database. It was asking it fewer questions.
draft: true
---
I tested OONEE with one browser in Singapore and one in Amsterdam. A direct message took three seconds to arrive. If I sent six quickly, the last one could take ten.

The odd part was the typing indicator. "Kash is typing" crossed the same distance in 0.4 seconds. So the network was fine. I was the slow part.

## Counting trips

OONEE runs in four places: Virginia, Los Angeles, Amsterdam and Singapore. Each has its own copy of the database, so reading is quick everywhere, about 2 milliseconds. Writing is different. There's one main database, in Virginia, and every write goes there.

From Singapore, one trip to Virginia and back takes about 230 milliseconds. That's not bad. But saving a message isn't one question. Are you in this chat? Has anyone blocked anyone? Are you sending too fast? Save it. Update the chat. Each of those was its own trip, one after another.

Typing doesn't touch the database at all. That's why it won.

## Send the job, not the questions

I'd been sending questions one at a time across the world. Now I send the whole job once. The server in Singapore says "send this message" to a server sitting right next to the database. That one asks all its questions at about a millisecond each, and the answer comes back in a single trip.

Elixir makes this almost too easy. My servers already talk to each other, so running a function on another machine is close to calling it on this one. For the code that needs it, it's a line at the top of the file:

```elixir
use Primary, only: [vote: 3, close: 2]
```

## The catch

If the far server doesn't answer, you don't know whether it did the job. Trying again could do it twice.

Messages get around that because their id is made in your browser. Sending the same one twice can't store it twice, so it's safe to retry. Everything else gives up and says so.

## Don't make people wait anyway

Physics still wants its 230 milliseconds, so the app doesn't wait for it. When you hit send, your message shows up right away and settles when the server answers. If the server says no, it's taken back with a plain explanation.

If you're chasing something slow, count the trips before you buy a bigger database.
