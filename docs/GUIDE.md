# Guide

GMDialogue tells branching dialogue that is written in `.yarn` files, the text format of [Yarn Spinner](https://yarnspinner.dev). You write the story in any text editor, or in VS Code with their free extension, and your game shows it. This guide is about the GameMaker side. The language itself is explained in [their documentation](https://docs.yarnspinner.dev/write-yarn-scripts).

1. [Add it to your game](#1-add-it-to-your-game)
2. [The first conversation](#2-the-first-conversation)
3. [Two ways to load a story](#3-two-ways-to-load-a-story)
4. [Lines and options](#4-lines-and-options)
5. [Commands](#5-commands)
6. [Variables](#6-variables)
7. [Your functions in the story](#7-your-functions-in-the-story)
8. [Text effects: markup](#8-text-effects-markup)
9. [Line groups, node groups, once](#9-line-groups-node-groups-once)
10. [Languages and voices](#10-languages-and-voices)
11. [Saving](#11-saving)
12. [Errors](#12-errors)
13. [Speed](#13-speed)
14. [What is different from Yarn Spinner](#14-what-is-different-from-yarn-spinner)

## 1. Add it to your game

Copy the nine scripts whose names begin with `GMDialogue` (folder *GMDialogue* of the project) into yours. The easiest way: in GameMaker, *Tools > Create Local Package*, choose that folder, and import the package in your game. There are no objects, no native files and nothing to switch on.

## 2. The first conversation

Put this in an included file, `inn.yarn`:

```
title: Start
---
Mae: You look tired. A room?
-> How much is it?
    Mae: Five gold.
-> No, thanks
    Mae: Then sleep under the stars.
===
```

A story is made of **nodes**: a title, `---`, the text, `===`. In your game:

```gml
// Create
story = dialogue_load("inn.yarn");
if (story == undefined) show_error(dialogue_error(), true);
dialogue_start(story, "Start");
now = dialogue_next(story);

// Step: Space goes on, the number keys choose
if (now.type == DIALOGUE_LINE && keyboard_check_pressed(vk_space)) now = dialogue_next(story);
if (now.type == DIALOGUE_OPTIONS) {
	for (var i = 0; i < array_length(now.options); i++) {
		if (keyboard_check_pressed(ord(string(i + 1))) && now.options[i].available) {
			dialogue_choose(story, i);
			now = dialogue_next(story);
			break;
		}
	}
}

// Draw GUI
if (now.type == DIALOGUE_LINE) draw_text(40, 40, now.character + ": " + now.words);
if (now.type == DIALOGUE_OPTIONS) for (var i = 0; i < array_length(now.options); i++) draw_text(40, 40 + i * 30, string(i + 1) + ". " + now.options[i].words);
```

That is all that a game must do. `dialogue_next` gives one thing at a time, and nothing happens between two calls: you decide when the story goes on.

## 3. Two ways to load a story

**The `.yarn` file itself.** `dialogue_load("inn.yarn")` compiles it in the game. With several files, give an array: `dialogue_load(["inn.yarn", "town.yarn"])`; their nodes and variables belong to one story. `dialogue_load_text` takes the text itself, so players can bring their own stories. This is the usual way.

**A compiled file.** Yarn Spinner's own compiler (`ysc compile`) makes a `.yarnc` file and two tables. Then:

```gml
story = dialogue_load("inn.yarnc");
dialogue_add_texts(story, table_text);       // inn-Lines.csv, read as text
dialogue_add_texts(story, tags_text);        // inn-Metadata.csv, if you use tags
```

Loading is faster this way, and the story isn't in the game as readable source. Use it for very long stories.

To run a story several times at once (each guard with the same story), load it once and use `dialogue_copy`: the copies share the text and have their own variables and place.

## 4. Lines and options

A line (`DIALOGUE_LINE`) has:

| | |
|---|---|
| `text` | the whole line, without markup: `Mae: Five gold.` |
| `character` | who speaks: `Mae`, or `""` |
| `words` | the line without the speaker: `Five gold.` |
| `attributes` | the markup, see [8](#8-text-effects-markup) |
| `tags` | what stands after `#` at the end of the line |
| `id` | the line's name, the same in every language |

Options (`DIALOGUE_OPTIONS`) have an array `options`, and each option has all of that, and also `index` (for `dialogue_choose`) and `available`. An option whose condition isn't true comes with `available` false: draw it grey or leave it out. If no option is available, or your game has a time limit, `dialogue_choose(story, -1)` goes on without choosing.

The last line before options has the tag `lastline`, so that your game can leave it on the screen while the player chooses.

## 5. Commands

`<<shake 5>>` in a story is a message to your game. There are two ways to hear it:

```gml
// a function: the story goes on by itself
dialogue_on_command(story, "shake", function(_power) { screen_shake(real(_power)); });

// or without a function: the command comes out of dialogue_next
if (now.type == DIALOGUE_COMMAND && now.name == "shake") ...
```

What a command gets are always texts: use `real()` for numbers. `<<give {"rope"} {$count}>>` puts in the values of expressions, and `"two words"` in quotes are one argument.

If the story must wait until a walk or a fade has ended, return `DIALOGUE_WAIT`. Then `dialogue_next` stops at the command, and your game calls `dialogue_next` again when it is ready:

```gml
dialogue_on_command(story, "walk", function(_where) {
	obj_mae.walk_to(_where);
	return DIALOGUE_WAIT;
});
```

`<<stop>>` ends the conversation, `<<jump Town>>` goes to a node, `<<detour Memory>>` goes there and comes back. These three belong to the language, and your game doesn't see them.

## 6. Variables

```
<<declare $gold = 5>>
<<set $gold += 10>>
<<if $gold >= 15>> ... <<endif>>
<<declare $rich = $gold > 100>>      // a smart variable: worked out each time
```

```gml
dialogue_get(story, "$gold");
dialogue_set(story, "$gold", 20);
dialogue_on_variable(story, "$gold", function(_name, _value) { bar = _value; });
```

A variable is a number, a string or a bool, and keeps its type. Variables stay until `dialogue_reset`, also between conversations. `dialogue_variables` lists them.

## 7. Your functions in the story

```gml
dialogue_function("has_item", function(_name) { return inventory_has(_name); }, "bool", ["string"]);
```

Do this **before** loading: the compiler checks the types. In the story: `<<if has_item("rope")>>`. The functions that every story has: `visited`, `visited_count`, `has_any_content`, `random`, `random_range`, `random_range_float`, `dice`, `min`, `max`, `round`, `round_places`, `floor`, `ceil`, `inc`, `dec`, `decimal`, `int`, `string`, `number`, `bool`, `format`, `format_invariant`.

## 8. Text effects: markup

`Mae: I am [wave]so happy[/wave]!` gives the text without the brackets, and an attribute: `{ name: "wave", position: 10, length: 8, properties: [] }`. How a wave looks is up to your game. Draw letter by letter and ask for each one:

```gml
var _here = dialogue_attributes_at(now, i);      // the attributes at letter i of now.text
```

- `[big size=2]` has properties: `dialogue_property(attribute, "size", 1)`.
- `[pause/]` is a point without length: a good place to stop the typing.
- `[select]`, `[plural]` and `[ordinal]` are worked out already: `[plural value={$n} one="% coin" other="% coins"/]`.
- A marker that changes the text itself: `dialogue_on_marker(story, "shout", function(_attribute, _text, _language) { return string_upper(_text); })`.
- `\[` writes a bracket.

`position` counts letters from 0 in `text`, with the speaker's name. To count in `words`, take `string_pos(now.words, now.text) - 1` away. The demo's `demo_rich` shows all of this.

An emoji counts as one letter. **In browsers, take letters with `string_char_at`:** GameMaker's `string_copy` skips a letter there when an emoji comes before it (seen in runtime 2024.14.4).

## 9. Line groups, node groups, once

The story can pick by itself what fits best:

```
=> Guard: Move along.
=> Guard: It is raining again. <<if $rain>>
=> Guard: Welcome, hero! <<once if $hero>>
```

Nodes can form a group too: several nodes with the same title, each with one or more `when:` headers. `dialogue_start(story, "Guard")` or `<<jump Guard>>` picks one. `dialogue_has_content(story, "Guard")` tells if there is anything to say, for a mark over the head of a character, and `dialogue_candidates` shows why which node can be picked.

The usual rule takes what was seen least, then what has most conditions, then by chance. Another one: `dialogue_set_picking(story, DIALOGUE_PICK_BEST)`, or a function of your own that gets the candidates and returns an index.

## 10. Languages and voices

1. Give the lines names in the story: `Mae: Hello #line:hello`. Lines without a name get one that changes when they move.
2. `dialogue_texts_csv(story)` writes the table for your translators. Yarn Spinner's own tools write the same table.
3. `dialogue_set_texts(story, "es", csv_text)` changes the language, also in the middle of a conversation: then `dialogue_current(story)` gives the same line again in the new language. What isn't translated stays as it was.

The language also decides the plural: Polish has *one*, *few*, *many* and *other*. 219 languages are known. For voices, use the line's `id` as the name of the sound; `dialogue_lines_of(story, "Start")` lists the ids of a node, to load its sounds in time.

## 11. Saving

```gml
text = dialogue_save(story);           // a string: put it in your save file
dialogue_restore(story, text);         // later, on the same story
now = dialogue_current(story);         // the line or the options where the player stopped
```

Everything is in it: variables, visits, what `once` and the groups remember, and the place in the conversation, detours included. You may save at any time.

If you change the story after a player saved, the variables always come back. If the node of the conversation was changed, its instructions don't fit any more: the conversation goes back to the beginning of that node, and `dialogue_has_moved` says so. If the node is gone, `dialogue_restore` gives `false`.

## 12. Errors

Your game never stops because of a story. A function that can't do its work gives `undefined`, `false`, `""` or `[]`, and `dialogue_error()` has the reason in words. The errors of a story come with the file and the line:

```
inn.yarn, line 4: Expected an <<endif>> to match the <<if>> statement on line 4 (YS0005)
```

`dialogue_problems()` has them as structs, with warnings too: a jump to a node that doesn't exist, a variable without a `declare`. The codes are the same as in Yarn Spinner's documentation. While the story runs, something impossible (a jump to a node whose name was worked out wrong, an endless loop) gives an event of the type `DIALOGUE_ERROR`, and the conversation ends.

A mistake in your own function isn't hidden: GameMaker shows it as always.

`dialogue_next` and `dialogue_start` can't be called inside a function that the story itself called. Do it in the next step.

## 13. Speed

Compiling takes the time, telling doesn't. See the numbers in the [README](../README.md#speed). For a story with hundreds of pages: load it once on a loading screen and keep it, or load a `.yarnc` file.

## 14. What is different from Yarn Spinner

GMDialogue follows version 3.3 of the language. On purpose, or because GameMaker is different:

- **Plurals:** when the form that a language asks for isn't written, GMDialogue takes `other`. Yarn Spinner reports an error and shows the raw text. (In French, a line with only `one` and `other` fails there for numbers above 1.)
- **Words of errors:** the codes and lines are the same, the sentences sometimes aren't.
- **Accents made of two characters** (a letter and a separate accent) aren't joined into one. Text editors write them as one character, so this is rare.
- **Emoji in browsers:** GameMaker counts letters differently there. Positions of markup fit `string_copy` on each platform.
- **Chance** gives other numbers than C#, of course.
- Not here: their Unity, Godot and Unreal components, Story Solver and other tools. Look at [yarnspinner.dev](https://yarnspinner.dev) for those.
