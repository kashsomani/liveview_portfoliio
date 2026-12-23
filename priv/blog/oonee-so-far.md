title: OONEE, so far
date: 2026-12-23
summary: What I'm building, how it's made, and what turned out to be harder than I thought.
draft: true
---
OONEE is a place for your friends. You get group chats, voice and video calls, and games, and it's meant to feel like sitting around a fire more than sitting in an office.

I started it in April 2026 as a one-person team. I also picked a language I'd barely used, which is either brave or silly.

## Why Elixir

A chat app is thousands of small things happening at once. Somebody is typing, somebody joined a call, somebody just moved a rook. In most languages you spend your days stopping those things from tripping over each other. Elixir was built for it. Every person who's connected gets their own tiny process, and if one crashes, the rest don't notice.

Phoenix LiveView sits on top, so most of the screen is drawn by the server and I write far less JavaScript. Calls run on LiveKit.

AI writes a lot of the routine code these days. Deciding what should exist, and noticing when it feels wrong, is still my job.

## What's in it

- Direct messages, group chats, and circles, which are bigger communities with their own channels.
- Voice and video calls, with noise removal.
- Fourteen games you can play inside the chat, from chess and poker to Liar's Dice and Ludo.
- Private chats and calls that are end-to-end encrypted, using methods meant to hold up against quantum computers.

## What was harder than I thought

**Games.** I figured the rules would be the work. The rules are the easy part. A card has to travel and land. A win has to feel like something. My first versions worked fine and were no fun at all, so I did them again.

**Phones.** Something that's perfect on a laptop can be unusable on a small iPhone in ways you'd never guess. I check every screen on both now.

**Speed.** That one gets [its own post](/blog/three-seconds).

## What's next

It opens soon at [oonee.io](https://oonee.io). If you've got a group chat that deserves a better home, bring everyone.
