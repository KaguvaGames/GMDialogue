# Every function

Written from the comments in the source by `tools/gen_api.py`. `name = value` is what you get when you leave that argument out.
The [guide](GUIDE.md) shows how they work together.

A wrong call never stops the game: the function returns `false`, `undefined`, `""` or `[]`, and `dialogue_error` says why.

## Loading

### `dialogue_load(file)`

Loads a story from one file or an array of files: .yarn files, which are compiled now, or one compiled .yarnc file (then dialogue_add_texts must give its texts). undefined when it can't: see dialogue_error and dialogue_problems

Returns `DialogueStory`

### `dialogue_load_text(text, name = "story.yarn")`

Compiles a story from a text in the game. undefined when it has errors

- `name`: What errors call it, and part of the names of lines without a #line tag

Returns `DialogueStory`

### `dialogue_load_buffer(buffer)`

Loads a compiled story (.yarnc) from a buffer. The buffer stays yours

Returns `DialogueStory`

### `dialogue_copy(story)`

A new conversation with the same story: its own place and variables, without compiling again

Returns `DialogueStory`

### `dialogue_error()`

What went wrong in the last dialogue_ function that could fail, in words. "" when nothing did

Returns `String`

### `dialogue_problems(story = undefined)`

Errors, warnings and notes about a story: [{ code, kind, file, line, column, message }, ...]. kind is "error", "warning" or "info"

- `story`: Without it: of the last story that was compiled, also when that failed

Returns `Array<Struct>`

## The conversation

### `dialogue_start(story, node = "Start")`

Goes to a node. The conversation begins with the next dialogue_next

Returns `Bool`

### `dialogue_next(story)`

Goes on to the next thing: a line, options, a command or the end. See the macros DIALOGUE_LINE, DIALOGUE_OPTIONS, DIALOGUE_COMMAND, DIALOGUE_END and DIALOGUE_ERROR. While options wait for dialogue_choose, it gives the same options again

Returns `Struct`

### `dialogue_current(story)`

What dialogue_next gave last, made again: after dialogue_restore, or in another language after dialogue_set_texts

Returns `Struct`

### `dialogue_choose(story, index)`

Chooses an option. The conversation goes on with the next dialogue_next

- `index`: The option's index. -1: none of them, and the story goes on after the options

Returns `Bool`

### `dialogue_stop(story)`

Ends the conversation now. The variables stay

### `dialogue_is_running(story)`

Is a conversation going on?

Returns `Bool`

### `dialogue_is_choosing(story)`

Do options wait for dialogue_choose?

Returns `Bool`

### `dialogue_current_node(story)`

The node that the conversation is in, "" when there is none

Returns `String`

## The game's own functions

### `dialogue_function(name, function, result, arguments = [])`

Adds a function that every story may call in its expressions: <<if has_item("rope")>>. Do this before loading the stories that use it

- `function`: Gives a text, a number or a bool
- `result`: What it gives: "string", "number" or "bool"
- `arguments`: What it takes: "string", "number", "bool" or "any" for each

Returns `Bool`

### `dialogue_on_command(story, name, function)`

Calls a function of the game when the story reaches a command: <<shake 5>> calls it with "5". dialogue_next then goes on by itself, unless the function returns DIALOGUE_WAIT. Commands without a function come out of dialogue_next

- `function`: undefined takes it away

### `dialogue_on_variable(story, name, function)`

Calls function(name, value) each time the story or the game changes a variable

- `name`: With its $
- `function`: undefined takes it away

### `dialogue_on_node(story, begins, ends = undefined)`

Calls functions when a node begins and ends, with the node's name

- `begins`: undefined for none
- `ends`: undefined for none

### `dialogue_on_marker(story, name, function)`

A marker of your own that changes the text: [shout]hey[/shout] calls function(attribute, text, language), and what it returns takes the place of the text

- `function`: undefined takes it away

### `dialogue_set_picking(story, rule)`

How to pick between the lines of a line group and the nodes of a node group: a DIALOGUE_PICK_ macro, or a function(candidates) that returns an index or -1. A candidate is { index, id, complexity, passed, failed, views, is_node }

Returns `Bool`

## Variables

### `dialogue_get(story, name, otherwise = undefined)`

The value of a variable of the story: a string, a number or a bool. Smart variables are worked out now

- `name`: With its $
- `otherwise`: Given when there is no such variable

Returns `Any`

### `dialogue_set(story, name, value)`

Changes a variable of the story. The value must be of the type that the story gives it

- `name`: With its $

Returns `Bool`

### `dialogue_variables(story)`

The names of the story's variables, smart ones included, in order of the alphabet

Returns `Array<String>`

### `dialogue_reset(story)`

All variables as they were at the beginning, nothing visited, and no conversation

### `dialogue_visits(story, node)`

How often a node was finished. Only counted for nodes that the story asks about with visited() or visited_count(), or that have the header "tracking: always"

Returns `Real`

## Nodes and texts

### `dialogue_nodes(story)`

The names of all nodes. A group of nodes is there with its name, and each of its nodes too

Returns `Array<String>`

### `dialogue_has_node(story, node)`

Is there a node with this name?

Returns `Bool`

### `dialogue_header(story, node, header)`

What a node has written above its ---: dialogue_header(story, "Inn", "mood"). "" when it hasn't

Returns `String`

### `dialogue_has_content(story, node)`

Would a node, or one node of a group, have something to say now? For a mark over a character's head

Returns `Bool`

### `dialogue_candidates(story, group)`

The nodes of a group and how they stand now: [{ id, complexity, passed, failed, views }, ...]. A node can come when failed is 0

Returns `Array<Struct>`

### `dialogue_lines_of(story, node)`

The ids of all lines and options of a node, to load its voice files before they are needed

Returns `Array<String>`

### `dialogue_where(story, id)`

Where a line or an option is written, for tools and for messages to the writer

Returns `Struct`: { file, line, node }, or undefined when there is no such line

### `dialogue_text(story, id)`

The text of a line by its id, in the language of the story, with its markup and {0} still in it

Returns `String`

### `dialogue_texts_csv(story)`

All texts of the story as a table for translators, with the columns id, text, file, node, lineNumber

Returns `String`

### `dialogue_add_texts(story, csv)`

Gives a compiled story its texts or tags: the tables (.csv, as text) that were made with it

Returns `Real`: How many lines the table has

### `dialogue_set_texts(story, language, csv = undefined)`

The story in another language. Lines that the table doesn't have stay in the first language

- `language`: "de", "pt-BR"...: also decides about [plural] and [ordinal]
- `csv`: A table with at least the columns id and text, as text. Without it the texts are the story's own

Returns `Real`: How many texts the table has

### `dialogue_markup(text, language = "en")`

Reads the markup of any text: { text, attributes, error }. An attribute is { name, position, length, properties }; its text is string_copy(text, position + 1, length)

Returns `Struct`

### `dialogue_property(attribute, name, otherwise = undefined)`

A property of an attribute: dialogue_property(attribute, "size", 1) for [big size=2]

- `otherwise`: Given when the attribute hasn't got it

Returns `Any`

### `dialogue_attributes_at(line, index)`

The attributes that cover a character of a line, for drawing letter by letter. _index counts from 1, like string_char_at

Returns `Array<Struct>`

## Saving

### `dialogue_save(story)`

Where the conversation is and all variables, as a text to keep in a file

Returns `String`

### `dialogue_restore(story, saved)`

Goes back to what dialogue_save gave; dialogue_current then gives the same line or options. If the node was changed since, it begins again: see dialogue_has_moved. The language isn't changed

Returns `Bool`

### `dialogue_has_moved(story)`

After dialogue_restore: was the node changed since the save, so that it begins again?

Returns `Bool`
