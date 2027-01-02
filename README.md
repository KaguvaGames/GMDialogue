# GMDialogue

Branching dialogue for GameMaker, compatible with [Yarn Spinner](https://yarnspinner.dev)'s `.yarn` files. Write a conversation as a text file, almost like a film script, and let your game tell it. Every function starts with `dialogue_`.

![The demo: a story that directs a 3D scene](docs/demo.jpg)

[Watch the film](docs/gmdialogue.mp4): the story on the right moves the camera, pours the tea and changes the sky.

- **The `.yarn` file is all you need.** GMDialogue compiles it in the game: no tool, no export step. It also reads the compiled `.yarnc` files of Yarn Spinner's own compiler.
- **The whole language, version 3.3:** lines, options, variables, smart variables, enums, functions, commands, `once`, line groups, node groups, detours, markup, plurals in 219 languages, shadow lines.
- **The same as Yarn Spinner's own compiler and library,** instruction by instruction and line by line: see [Tested](#tested).
- **Saves** at any moment, also in the middle of a choice, and tells you when the story was changed since.
- **Translations** from plain CSV tables, switched in the middle of a talk.
- **Doesn't stop your game:** errors come with file, line and a clear sentence. A damaged save or an endless loop is refused.
- **All GML.** Nothing native, so it runs wherever GameMaker does.

```
title: Start
---
Mae: You have [wave]{$gold} gold[/wave]. A room?
-> Yes <<if $gold >= 5>>
    <<set $gold -= 5>>
    <<give_key 12>>
-> No, thanks
===
```

```gml
// Create
story = dialogue_load("inn.yarn");
dialogue_on_command(story, "give_key", function(_room) { inventory_add("key " + _room); });
dialogue_set(story, "$gold", 20);
dialogue_start(story, "Start");
now = dialogue_next(story);

// the player goes on
if (now.type == DIALOGUE_LINE) now = dialogue_next(story);                  // now.character, now.words, now.attributes

// or picks an option
if (now.type == DIALOGUE_OPTIONS && dialogue_choose(story, 0)) now = dialogue_next(story);
```

**Start here:** [the guide](docs/GUIDE.md). All functions: [docs/API.md](docs/API.md).

## When to use it

| | Without | With GMDialogue |
|---|---|---|
| A choice with a condition | a `switch`, a state variable and an array of texts, by hand | two lines in a text file |
| The writer changes a sentence | the programmer changes code | the writer changes the file |
| Saving in the middle of a talk | your own bookkeeping for each talk | one text |
| Another language | your own table and plural rules | `dialogue_set_texts` |

**Better with something else:** a few signs without choices need only an array of texts. If you already write in ink, take [GMInk](https://github.com/KaguvaGames/GMInk).

## The demo

Open `source/GMDialogue_gml/GMDialogue.yyp` and run it. The menu has the showcase (*The tea stall*), a small game scene (*The troll bridge*: one choice, three endings, and a morning that remembers) and one small page for each part: lines and options beside their source, variables, commands, text effects, languages, node groups, saving, and what a wrong story says. Mouse, finger, or arrows and Space. It fits a phone held upright too.

The 3D scene of the showcase is one shader, `sh_stall`, and that of the bridge is made of small models (`scr_demo_stage`, `sh_bridge`). They are part of the demo, not of GMDialogue. The showcase needs a graphics card or a recent phone.

Start it with the environment variable `GMDIALOGUE_SHOW` set to `joke`, `coin`, `run`, `two`, `aurora`, `ember` or `hush`, and it writes that scene as raw pictures (1920x1080, 60 for each second) to the folder `gmdialogue_clip` of the save folder.

## Tested

A small program ([tools/reference](tools/reference/README.md)) uses Yarn Spinner's own C# library, version 3.3.2. It compiles stories and talks through them, and writes everything down. GMDialogue gets the same files and must do the same.

- **Which stories:** 204. 45 are the test stories of Yarn Spinner itself; the others are ours, for every operator, type, error, group and marker.
- **104 programs, the same instruction by instruction.** 100 wrong stories, refused with the same error codes on the same lines.
- **272 conversations, 19,122 lines of answers, all the same:** lines, options, commands, variables, picks, markup.
- 107 more lines of markup, right and wrong, and the plural of 63 numbers in each language: the same.
- A story compiled by Yarn Spinner's compiler and by GMDialogue: the same.
- About 500 more checks for what a comparison doesn't show: wrong calls, saves at every point of a talk, changed stories, endless loops, files damaged by chance, and errors from 58 smart variables deep.

| Platform | Passed | Failed |
|---|---|---|
| Windows, 2027-01-02 | 20,189 | 0 |
| macOS (Apple M1), 2027-01-02 | 20,189 | 0 |
| Linux (Ubuntu, in a virtual machine), 2027-01-02 | 20,189 | 0 |
| HTML5 (Edge, no window), 2027-01-02 | 20,184 | 0 |
| Android 15 (emulator, 64-bit ARM) | 20,179 | 0 |
| iOS (simulator) | 20,179 | 0 |
| A real iPhone 13, 2027-01-02 | 20,189 | 0 |
| A real Pixel 9 | 20,179 | 0 |

## Never tried

- The demo by hand on a real phone: there, only the self-test ran, once on each. An early version crashed on the Pixel 9 while it read a wrong story; this one did not.
- Consoles, Opera GX, Firefox, Safari.
- A finished game's story. The largest one tested has 185 KB, made by a loop.

## Speed

A story of 185 KB with 4000 lines, each with a name, a marker and a number to put in. Measured once, with other work going on, so only a rough idea.

| | Windows PC | Mac mini M1 | Edge on the same PC | iPhone 13 | Pixel 9 (test build) |
|---|---|---|---|---|---|
| Compile the whole story | 2.2 s | 0.9 s | 0.6 s | 0.8 s | 1.2 s |
| One step to the next line | 0.7 ms | 0.3 ms | 0.17 ms | 0.3 ms | 0.4 ms |
| Load a small story, from text / compiled | 6 / 4 ms | 3 / 2 ms | 8 / 7 ms | 3 / 2 ms | 4 / 2 ms |
| Save | 0.03 ms | 0.01 ms | 0.03 ms | 0.01 ms | 0.02 ms |

The demo's 3D scenes are the slow part. In Edge on an Intel HD Graphics 630, the troll bridge keeps 60 frames a second and the tea stall 21.
In browsers the bridge's shadow picture has half the width and height, for weak graphics cards.

Load a long story once, on a loading screen, and keep it. A compiled `.yarnc` file loads faster.

## What else there is

Checked in December 2026.

- YoYo Games has nothing for `.yarn` files among its public repositories.
- [Chatterbox](https://github.com/JujuAdams/Chatterbox) by Juju Adams (MIT) is the well-known dialogue library for GameMaker. It began with Yarn's version 2 and has its own language now, close to it. It is older, used in finished games and has a larger community. Take GMDialogue when you want the `.yarn` files of version 3, with node groups, `once`, detours and enums, and the same behaviour as in Unity, Godot or Unreal.

## Support

GMDialogue is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

Free for any purpose, also in games you sell, with one line in the credits:

> Uses GMDialogue by Kaguva

See [LICENSE](LICENSE). The scripts follow Yarn Spinner's compiler and library, which have the MIT licence, and the plural rules are Unicode's: give both texts with your game as well. They are in [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt).

GMDialogue is not made or endorsed by Yarn Spinner Pty. Ltd. or Secret Lab Pty. Ltd. Yarn Spinner is their work and their name; if you like the language, [support them](https://yarnspinner.dev).
