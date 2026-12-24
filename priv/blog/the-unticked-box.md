title: The box nobody ticked
date: 2026-06-18
summary: A pull request came in with 41 passing tests. Nobody had played the game.
---
Somebody sent me a pull request for a new game, Liar's Dice. AI had written it. It was more than 3,000 lines, with a tidy summary and a test plan full of checkboxes.

These were ticked:

- 41 tests pass
- The build is clean

These weren't:

- Play a full game from start to finish
- Check it on a phone

So I played it. I bet a single one. Then I bet a single one again. I could have done it all night, because the game never told me to stop. In Liar's Dice, raising the bet is the entire game.

## The tests weren't lying

The rules in the code were right, and that's what the 41 tests were checking. The buttons were wrong. Nobody had tested those, because nobody had pressed them.

What gets me is how honest it was. The AI wrote down exactly what still needed doing and left the box empty. A person sent it on anyway.

## I'm not above this

I use AI all day, and it writes plenty of my code. I've also skimmed something long and confident and thought, looks good. I even merged this one before it was fixed, and started on the repairs the same day. My list had seven things on it.

So this isn't about AI being bad at code. Writing used to be the slow part, and the slowness did some checking for you. By the time you'd typed 3,000 lines, you'd met most of them. Now you can send code you've never met.

When you do that, the work hasn't gone away. You've handed it to whoever reviews it, and they have less to go on than you did.

## What I ask for now

**Use it before you send it.** Not the tests. The thing. Open it and press the buttons.

**Say what you didn't check.** "I haven't tried it on a phone" is a great sentence. It saves an hour.

**Be able to explain it.** If I ask why a line is there, "the AI put it there" isn't an answer.

**Send less.** I'll read 200 lines properly. Nobody reads 3,000 properly.

AI can write the code, the tests and the checklist. It still can't tell you whether the game is fun. Someone has to sit down and play.
