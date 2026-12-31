// GMDialogue 1.0.0: branching dialogue for GameMaker, compatible with Yarn Spinner's .yarn files. By Kaguva.
// Not made or endorsed by Yarn Spinner Pty. Ltd. or Secret Lab Pty. Ltd.
// Everything a game calls is in this script. The guide is docs/GUIDE.md, the list of functions docs/API.md.
//
//     story = dialogue_load("inn.yarn");
//     dialogue_start(story, "Start");
//     event = dialogue_next(story);                     // a line, options, a command, or the end
//     if (event.type == DIALOGUE_LINE) show_debug_message(event.character + " says " + event.words);
//     if (event.type == DIALOGUE_OPTIONS) dialogue_choose(story, 0);

#macro DIALOGUE_VERSION "1.0.0"
#macro DIALOGUE_STEP_LIMIT 250000    // steps without a line before a story is stopped, so that an endless loop in it can't hang the game

// event.type of dialogue_next and dialogue_current
#macro DIALOGUE_LINE "line"          // { id, text, character, words, attributes, tags, source, problem }
#macro DIALOGUE_OPTIONS "options"    // { options: [{ index, available, and what a line has }, ...] }
#macro DIALOGUE_COMMAND "command"    // { text, name, args }
#macro DIALOGUE_END "end"            // the dialogue is over
#macro DIALOGUE_ERROR "error"        // { text }: the story did something impossible, and has stopped

// for dialogue_set_picking: which line of a line group, or node of a node group, comes next
#macro DIALOGUE_PICK_FIRST 0         // the first that can
#macro DIALOGUE_PICK_BEST 1          // the one with the most conditions
#macro DIALOGUE_PICK_FRESH 2         // the one seen least, then the one with the most conditions
#macro DIALOGUE_PICK_FRESH_RANDOM 3  // the same, by chance between equals. This is the usual rule

#macro DIALOGUE_WAIT "dialogue wait"    // what a function of dialogue_on_command returns when dialogue_next must stop at the command

/// @desc A running story. Made by dialogue_load, dialogue_load_text and dialogue_load_buffer; the dialogue_ functions take it as their first argument. Nothing to free
function DialogueStory() constructor {
	program = undefined;
	// variables
	vars = {};
	var_names = [];
	watchers = {};
	watched = 0;
	// the game's functions
	commands = {};
	markers = {};
	on_start = undefined;
	on_end = undefined;
	picking = DIALOGUE_PICK_FRESH_RANDOM;
	// texts in another language
	language = "en";
	table = undefined;
	// running
	running = false;
	choosing = false;
	moved = false;
	busy = false;
	node = undefined;
	pc = 0;
	stack = [];
	calls = [];
	options = [];
	at = [DIALOGUE_END];
	depth = 0;
	broken = undefined;
	problems = [];
	static toString = function() { return "DialogueStory"; }
}

// ------------------------------------------------------------------ inside

function __dialogue_fail(_e) {
	global.__dialogue_error = __dialogue_error_text(_e);
	show_debug_message("GMDialogue: " + global.__dialogue_error);
}

/// For the catch of a public function: a story's error is kept, a mistake in the game's own code goes on to GameMaker
function __dialogue_caught(_e) {
	if (!__dialogue_is_error(_e)) throw _e;
	__dialogue_fail(_e);
}

function __dialogue_is_story(_s) {
	if (is_struct(_s) && is_instanceof(_s, DialogueStory)) return true;
	__dialogue_fail("That isn't a story: dialogue_load gives undefined when a file has errors");
	return false;
}

function __dialogue_name_of(_file) {
	var _n = string_replace_all(_file, "\\", "/"), _p = string_last_pos("/", _n);
	return _p > 0 ? string_delete(_n, 1, _p) : _n;
}

function __dialogue_story_of(_sources) {
	var _r = __dialogue_compile(_sources), _s, i, _d, _t = "", _n = 0;
	global.__dialogue_problems = _r.diags;
	if (_r.program == undefined) {
		for (i = 0; i < array_length(_r.diags); i++) {
			_d = _r.diags[i];
			if (_d.kind != "error") continue;
			_n++;
			if (_n <= 10) _t += (_n > 1 ? "\n" : "") + _d.file + ", line " + string(_d.line) + ": " + _d.message + " (" + _d.code + ")";
		}
		if (_n > 10) _t += "\nand " + string(_n - 10) + " more";
		__dialogue_throw(_t);
	}
	_s = new DialogueStory();
	_s.program = _r.program;
	_s.problems = _r.diags;
	return _s;
}

global.__dialogue_problems = [];

// ------------------------------------------------------------------ loading

/// @desc Loads a story from one file or an array of files: .yarn files, which are compiled now, or one compiled .yarnc file (then dialogue_add_texts must give its texts). undefined when it can't: see dialogue_error and dialogue_problems
/// @param {String|Array<String>} file
/// @returns {Struct.DialogueStory}
function dialogue_load(_file) {
	var _s = undefined, i, _list = is_array(_file) ? _file : [_file], _sources = [], _b;
	global.__dialogue_error = "";
	global.__dialogue_problems = [];
	try {
		if (array_length(_list) == 0) __dialogue_throw("dialogue_load needs a file");
		if (string_lower(filename_ext(_list[0])) == ".yarnc") {
			if (!file_exists(_list[0])) __dialogue_throw("There is no file \"" + _list[0] + "\"");
			_b = buffer_load(_list[0]);
			_s = dialogue_load_buffer(_b);
			buffer_delete(_b);
			return _s;
		}
		for (i = 0; i < array_length(_list); i++) array_push(_sources, { name: __dialogue_name_of(_list[i]), text: __dialogue_file_text(_list[i]) });
		_s = __dialogue_story_of(_sources);
	} catch (_e) { __dialogue_caught(_e); }
	return _s;
}

/// @desc Compiles a story from a text in the game. undefined when it has errors
/// @param {String} text
/// @param {String} [name] What errors call it, and part of the names of lines without a #line tag
/// @returns {Struct.DialogueStory}
function dialogue_load_text(_text, _name = "story.yarn") {
	var _s = undefined;
	global.__dialogue_error = "";
	global.__dialogue_problems = [];
	try { _s = __dialogue_story_of([{ name: string(_name), text: string(_text) }]); } catch (_e) { __dialogue_caught(_e); }
	return _s;
}

/// @desc Loads a compiled story (.yarnc) from a buffer. The buffer stays yours
/// @param {Id.Buffer} buffer
/// @returns {Struct.DialogueStory}
function dialogue_load_buffer(_buffer) {
	var _s = undefined, _p;
	global.__dialogue_error = "";
	global.__dialogue_problems = [];
	try {
		if (!is_numeric(_buffer) && !is_handle(_buffer)) __dialogue_throw("dialogue_load_buffer needs a buffer");
		if (!buffer_exists(_buffer)) __dialogue_throw("The buffer doesn't exist");
		_p = __dialogue_read_program(_buffer);
		_s = new DialogueStory();
		_s.program = _p;
	} catch (_e) { __dialogue_caught(_e); }
	return _s;
}

/// @desc A new conversation with the same story: its own place and variables, without compiling again
/// @param {Struct.DialogueStory} story
/// @returns {Struct.DialogueStory}
function dialogue_copy(_story) {
	if (!__dialogue_is_story(_story)) return undefined;
	var _s = new DialogueStory(), _names = struct_get_names(_story.vars), i;
	_s.program = _story.program;
	_s.problems = _story.problems;
	for (i = 0; i < array_length(_names); i++) _s.vars[$ _names[i]] = _story.vars[$ _names[i]];
	_s.var_names = __dialogue_copy_array(_story.var_names);
	_s.commands = _story.commands;
	_s.markers = _story.markers;
	_s.on_start = _story.on_start;
	_s.on_end = _story.on_end;
	_s.picking = _story.picking;
	_s.language = _story.language;
	_s.table = _story.table;
	return _s;
}

/// @desc What went wrong in the last dialogue_ function that could fail, in words. "" when nothing did
/// @returns {String}
function dialogue_error() { return global.__dialogue_error; }

/// @desc Errors, warnings and notes about a story: [{ code, kind, file, line, column, message }, ...]. kind is "error", "warning" or "info"
/// @param {Struct.DialogueStory} [story] Without it: of the last story that was compiled, also when that failed
/// @returns {Array<Struct>}
function dialogue_problems(_story = undefined) {
	if (_story == undefined) return global.__dialogue_problems;
	return __dialogue_is_story(_story) ? _story.problems : [];
}

// ------------------------------------------------------------------ the conversation

/// @desc Goes to a node. The conversation begins with the next dialogue_next
/// @param {Struct.DialogueStory} story
/// @param {String} [node]
/// @returns {Bool}
function dialogue_start(_story, _node = "Start") {
	if (!__dialogue_is_story(_story)) return false;
	global.__dialogue_error = "";
	try {
		if (_story.busy) __dialogue_throw("dialogue_start can't be called by a function that the story called");
		_story.choosing = false;
		_story.depth = 0;
		_story.moved = false;
		_story.at = [DIALOGUE_END];
		__dialogue_enter(_story, string(_node), true);
		_story.running = true;
	} catch (_e) {
		__dialogue_caught(_e);
		return false;
	}
	return true;
}

/// @desc Goes on to the next thing: a line, options, a command or the end. See the macros DIALOGUE_LINE, DIALOGUE_OPTIONS, DIALOGUE_COMMAND, DIALOGUE_END and DIALOGUE_ERROR. While options wait for dialogue_choose, it gives the same options again
/// @param {Struct.DialogueStory} story
/// @returns {Struct}
function dialogue_next(_story) {
	if (!__dialogue_is_story(_story)) return { type: DIALOGUE_ERROR, text: global.__dialogue_error };
	if (_story.running && !_story.choosing) {
		global.__dialogue_error = "";
		if (_story.busy) {
			__dialogue_fail("dialogue_next can't be called by a function that the story called");
			return { type: DIALOGUE_ERROR, text: global.__dialogue_error };
		}
		_story.busy = true;
		_story.moved = false;
		try { __dialogue_step(_story); } catch (_e) {
			_story.busy = false;
			__dialogue_finish(_story);
			__dialogue_caught(_e);
			_story.at = [DIALOGUE_ERROR, global.__dialogue_error];
		}
		_story.busy = false;
	}
	return __dialogue_make_event(_story);
}

/// @desc What dialogue_next gave last, made again: after dialogue_restore, or in another language after dialogue_set_texts
/// @param {Struct.DialogueStory} story
/// @returns {Struct}
function dialogue_current(_story) { return __dialogue_is_story(_story) ? __dialogue_make_event(_story) : { type: DIALOGUE_ERROR, text: global.__dialogue_error }; }

/// @desc Chooses an option. The conversation goes on with the next dialogue_next
/// @param {Struct.DialogueStory} story
/// @param {Real} index The option's index. -1: none of them, and the story goes on after the options
/// @returns {Bool}
function dialogue_choose(_story, _index) {
	if (!__dialogue_is_story(_story)) return false;
	global.__dialogue_error = "";
	if (!_story.choosing) {
		__dialogue_fail("There are no options to choose from now");
		return false;
	}
	if (!is_numeric(_index) || is_nan(_index) || _index < -1 || _index >= array_length(_story.options) || frac(_index) != 0) {
		__dialogue_fail("There is no option " + string(_index) + ": there are " + string(array_length(_story.options)));
		return false;
	}
	if (_index >= 0) array_push(_story.stack, _story.options[_index][2]);
	array_push(_story.stack, bool(_index >= 0));
	_story.options = [];
	_story.choosing = false;
	return true;
}

/// @desc Ends the conversation now. The variables stay
/// @param {Struct.DialogueStory} story
function dialogue_stop(_story) { if (__dialogue_is_story(_story)) {
	__dialogue_finish(_story);
	_story.choosing = false;
} }

/// @desc Is a conversation going on?
/// @param {Struct.DialogueStory} story
/// @returns {Bool}
function dialogue_is_running(_story) { return __dialogue_is_story(_story) && _story.running; }

/// @desc Do options wait for dialogue_choose?
/// @param {Struct.DialogueStory} story
/// @returns {Bool}
function dialogue_is_choosing(_story) { return __dialogue_is_story(_story) && _story.choosing; }

/// @desc The node that the conversation is in, "" when there is none
/// @param {Struct.DialogueStory} story
/// @returns {String}
function dialogue_current_node(_story) { return (__dialogue_is_story(_story) && _story.node != undefined) ? _story.node.name : ""; }

// ------------------------------------------------------------------ the game's own functions

/// @desc Adds a function that every story may call in its expressions: <<if has_item("rope")>>. Do this before loading the stories that use it
/// @param {String} name
/// @param {Function} function Gives a text, a number or a bool
/// @param {String} result What it gives: "string", "number" or "bool"
/// @param {Array<String>} [arguments] What it takes: "string", "number", "bool" or "any" for each
/// @returns {Bool}
function dialogue_function(_name, _function, _result, _arguments = []) {
	var _t = {}, i, _a = [], _k, _d;
	global.__dialogue_error = "";
	_t[$ "$string"] = global.__dialogue_type_string;
	_t[$ "$number"] = global.__dialogue_type_number;
	_t[$ "$bool"] = global.__dialogue_type_bool;
	_t[$ "$any"] = global.__dialogue_type_any;
	_d = global.__dialogue_functions[$ __DIALOGUE_KEY + string(_name)];
	if (!is_callable(_function)) __dialogue_fail("dialogue_function needs a function for " + string(_name));
	else if (_d != undefined && !_d.own) __dialogue_fail(string(_name) + "() is one of the functions that every story has");
	else if (_result == "any" || _t[$ __DIALOGUE_KEY + string(_result)] == undefined || !is_array(_arguments)) __dialogue_fail("dialogue_function needs \"string\", \"number\" or \"bool\" as what " + string(_name) + "() gives, and an array for what it takes");
	else {
		for (i = 0; i < array_length(_arguments); i++) {
			_k = _t[$ __DIALOGUE_KEY + string(_arguments[i])];
			if (_k == undefined) {
				__dialogue_fail("dialogue_function: what " + string(_name) + "() takes must be \"string\", \"number\", \"bool\" or \"any\", not \"" + string(_arguments[i]) + "\"");
				return false;
			}
			array_push(_a, _k);
		}
		global.__dialogue_functions[$ __DIALOGUE_KEY + string(_name)] = { f: _function, result: _t[$ __DIALOGUE_KEY + _result], args: _a, own: true };
		return true;
	}
	return false;
}

/// @desc Calls a function of the game when the story reaches a command: <<shake 5>> calls it with "5". dialogue_next then goes on by itself, unless the function returns DIALOGUE_WAIT. Commands without a function come out of dialogue_next
/// @param {Struct.DialogueStory} story
/// @param {String} name
/// @param {Function} function undefined takes it away
function dialogue_on_command(_story, _name, _function) {
	if (!__dialogue_is_story(_story)) return;
	if (is_callable(_function)) _story.commands[$ __DIALOGUE_KEY + string(_name)] = _function;
	else variable_struct_remove(_story.commands, __DIALOGUE_KEY + string(_name));
}

/// @desc Calls function(name, value) each time the story or the game changes a variable
/// @param {Struct.DialogueStory} story
/// @param {String} name With its $
/// @param {Function} function undefined takes it away
function dialogue_on_variable(_story, _name, _function) {
	if (!__dialogue_is_story(_story)) return;
	if (is_callable(_function)) _story.watchers[$ __DIALOGUE_KEY + string(_name)] = _function;
	else variable_struct_remove(_story.watchers, __DIALOGUE_KEY + string(_name));
	_story.watched = array_length(struct_get_names(_story.watchers));
}

/// @desc Calls functions when a node begins and ends, with the node's name
/// @param {Struct.DialogueStory} story
/// @param {Function} begins undefined for none
/// @param {Function} [ends] undefined for none
function dialogue_on_node(_story, _begins, _ends = undefined) {
	if (!__dialogue_is_story(_story)) return;
	_story.on_start = is_callable(_begins) ? _begins : undefined;
	_story.on_end = is_callable(_ends) ? _ends : undefined;
}

/// @desc A marker of your own that changes the text: [shout]hey[/shout] calls function(attribute, text, language), and what it returns takes the place of the text
/// @param {Struct.DialogueStory} story
/// @param {String} name
/// @param {Function} function undefined takes it away
function dialogue_on_marker(_story, _name, _function) {
	if (!__dialogue_is_story(_story)) return;
	if (is_callable(_function)) _story.markers[$ __DIALOGUE_KEY + string(_name)] = _function;
	else variable_struct_remove(_story.markers, __DIALOGUE_KEY + string(_name));
}

/// @desc How to pick between the lines of a line group and the nodes of a node group: a DIALOGUE_PICK_ macro, or a function(candidates) that returns an index or -1. A candidate is { index, id, complexity, passed, failed, views, is_node }
/// @param {Struct.DialogueStory} story
/// @param {Real|Function} rule
/// @returns {Bool}
function dialogue_set_picking(_story, _rule) {
	if (!__dialogue_is_story(_story)) return false;
	if (!is_method(_rule) && is_numeric(_rule) && _rule >= DIALOGUE_PICK_FIRST && _rule <= DIALOGUE_PICK_FRESH_RANDOM) _story.picking = floor(_rule);
	else if (is_callable(_rule) && !(is_numeric(_rule) && _rule < 100000)) _story.picking = is_method(_rule) ? _rule : method(undefined, _rule);
	else {
		__dialogue_fail("dialogue_set_picking needs a DIALOGUE_PICK_ macro or a function");
		return false;
	}
	return true;
}

// ------------------------------------------------------------------ variables

/// @desc The value of a variable of the story: a string, a number or a bool. Smart variables are worked out now
/// @param {Struct.DialogueStory} story
/// @param {String} name With its $
/// @param {Any} [otherwise] Given when there is no such variable
/// @returns {Any}
function dialogue_get(_story, _name, _otherwise = undefined) {
	if (!__dialogue_is_story(_story)) return _otherwise;
	var _v = undefined;
	global.__dialogue_error = "";
	try {
		_story.depth = 0;
		_v = __dialogue_value_of(_story, string(_name));
	} catch (_e) { __dialogue_caught(_e); }
	return _v == undefined ? _otherwise : _v;
}

/// @desc Changes a variable of the story. The value must be of the type that the story gives it
/// @param {Struct.DialogueStory} story
/// @param {String} name With its $
/// @param {String|Real|Bool} value
/// @returns {Bool}
function dialogue_set(_story, _name, _value) {
	if (!__dialogue_is_story(_story)) return false;
	var _v = __dialogue_from_gml(_value), _k = __DIALOGUE_KEY + string(_name), _was = _story.program.initial[$ _k];
	global.__dialogue_error = "";
	if (string_char_at(string(_name), 1) != "$") __dialogue_fail("The name of a variable begins with $, and \"" + string(_name) + "\" doesn't");
	else if (_v == undefined) __dialogue_fail("A variable can be a string, a number or a bool");
	else if (_story.program.nodes[$ _k] != undefined) __dialogue_fail(string(_name) + " is a smart variable: the story works it out");
	else {
		if (is_bool(_was) && is_numeric(_v)) _v = bool(_v);    // true and false are 1 and 0 in many games
		if (_was != undefined && (is_string(_was) != is_string(_v) || is_bool(_was) != is_bool(_v))) {
			__dialogue_fail(string(_name) + " is a " + (is_string(_was) ? "string" : (is_bool(_was) ? "bool" : "number")) + " in the story");
			return false;
		}
		__dialogue_put(_story, string(_name), _v);
		return true;
	}
	return false;
}

/// @desc The names of the story's variables, smart ones included, in order of the alphabet
/// @param {Struct.DialogueStory} story
/// @returns {Array<String>}
function dialogue_variables(_story) {
	var _r = [], i, _p, _seen = {}, _all, _n;
	if (!__dialogue_is_story(_story)) return _r;
	_p = _story.program;
	_all = [_p.initial_names, _story.var_names, _p.names];
	for (var k = 0; k < 3; k++) for (i = 0; i < array_length(_all[k]); i++) {
		_n = _all[k][i];
		if (string_char_at(_n, 1) != "$" || __dialogue_starts(_n, "$Yarn.Internal.") || _seen[$ __DIALOGUE_KEY + _n] != undefined) continue;
		_seen[$ __DIALOGUE_KEY + _n] = true;
		array_push(_r, _n);
	}
	array_sort(_r, true);
	return _r;
}

/// @desc All variables as they were at the beginning, nothing visited, and no conversation
/// @param {Struct.DialogueStory} story
function dialogue_reset(_story) {
	if (!__dialogue_is_story(_story)) return;
	dialogue_stop(_story);
	_story.vars = {};
	_story.var_names = [];
}

/// @desc How often a node was finished. Only counted for nodes that the story asks about with visited() or visited_count(), or that have the header "tracking: always"
/// @param {Struct.DialogueStory} story
/// @param {String} node
/// @returns {Real}
function dialogue_visits(_story, _node) { return __dialogue_is_story(_story) ? __dialogue_count_of(_story, __DIALOGUE_VISITS + string(_node)) : 0; }

// ------------------------------------------------------------------ nodes and texts

/// @desc The names of all nodes. A group of nodes is there with its name, and each of its nodes too
/// @param {Struct.DialogueStory} story
/// @returns {Array<String>}
function dialogue_nodes(_story) {
	var _r = [], i, _p;
	if (!__dialogue_is_story(_story)) return _r;
	_p = _story.program;
	for (i = 0; i < array_length(_p.names); i++) if (!__dialogue_is_smart(_p.nodes[$ __DIALOGUE_KEY + _p.names[i]])) array_push(_r, _p.names[i]);
	return _r;
}

/// @desc Is there a node with this name?
/// @param {Struct.DialogueStory} story
/// @param {String} node
/// @returns {Bool}
function dialogue_has_node(_story, _node) {
	if (!__dialogue_is_story(_story)) return false;
	var _n = _story.program.nodes[$ __DIALOGUE_KEY + string(_node)];
	return bool(_n != undefined && !__dialogue_is_smart(_n));
}

/// @desc What a node has written above its ---: dialogue_header(story, "Inn", "mood"). "" when it hasn't
/// @param {Struct.DialogueStory} story
/// @param {String} node
/// @param {String} header
/// @returns {String}
function dialogue_header(_story, _node, _header) {
	if (!__dialogue_is_story(_story)) return "";
	var _n = _story.program.nodes[$ __DIALOGUE_KEY + string(_node)], i;
	if (_n != undefined) for (i = 0; i < array_length(_n.heads); i++) if (_n.heads[i][0] == _header) return _n.heads[i][1];
	return "";
}

/// @desc Would a node, or one node of a group, have something to say now? For a mark over a character's head
/// @param {Struct.DialogueStory} story
/// @param {String} node
/// @returns {Bool}
function dialogue_has_content(_story, _node) {
	var _list = dialogue_candidates(_story, _node), i;
	if (array_length(_list) == 0) return dialogue_has_node(_story, _node) && dialogue_header(_story, _node, __DIALOGUE_H_HUB) == "";
	for (i = 0; i < array_length(_list); i++) if (_list[i].failed == 0) return true;
	return false;
}

/// @desc The nodes of a group and how they stand now: [{ id, complexity, passed, failed, views }, ...]. A node can come when failed is 0
/// @param {Struct.DialogueStory} story
/// @param {String} group
/// @returns {Array<Struct>}
function dialogue_candidates(_story, _group) {
	var _r = [], i, _p, _n, _c;
	if (!__dialogue_is_story(_story)) return _r;
	_p = _story.program;
	global.__dialogue_error = "";
	try {
		for (i = 0; i < array_length(_p.names); i++) {
			_n = _p.names[i];
			if (dialogue_header(_story, _n, __DIALOGUE_H_GROUP) != string(_group)) continue;
			_story.depth = 0;
			_c = __dialogue_node_candidate(_story, _p.nodes[$ __DIALOGUE_KEY + _n], 0);
			array_push(_r, { id: _n, complexity: _c.score, passed: _c.pass, failed: _c.fail, views: __dialogue_count_of(_story, __DIALOGUE_VIEWS + _n) });
		}
	} catch (_e) { __dialogue_caught(_e); }
	return _r;
}

/// @desc The ids of all lines and options of a node, to load its voice files before they are needed
/// @param {Struct.DialogueStory} story
/// @param {String} node
/// @returns {Array<String>}
function dialogue_lines_of(_story, _node) {
	var _r = [], i, _n;
	if (!__dialogue_is_story(_story)) return _r;
	_n = _story.program.nodes[$ __DIALOGUE_KEY + string(_node)];
	if (_n != undefined) for (i = 0; i < array_length(_n.code); i++) if (_n.code[i][0] == __DIALOGUE_OP.LINE || _n.code[i][0] == __DIALOGUE_OP.OPTION) array_push(_r, _n.code[i][1]);
	return _r;
}

/// @desc Where a line or an option is written, for tools and for messages to the writer
/// @param {Struct.DialogueStory} story
/// @param {String} id
/// @returns {Struct} { file, line, node }, or undefined when there is no such line
function dialogue_where(_story, _id) {
	if (!__dialogue_is_story(_story)) return undefined;
	var _l = _story.program.strings[$ __DIALOGUE_KEY + string(_id)];
	return _l == undefined ? undefined : { file: _l.file, line: _l.line, node: _l.node };
}

/// @desc The text of a line by its id, in the language of the story, with its markup and {0} still in it
/// @param {Struct.DialogueStory} story
/// @param {String} id
/// @returns {String}
function dialogue_text(_story, _id) {
	if (!__dialogue_is_story(_story)) return "";
	return (_story.program.strings[$ __DIALOGUE_KEY + string(_id)] == undefined && (_story.table == undefined || _story.table[$ __DIALOGUE_KEY + string(_id)] == undefined)) ? "" : __dialogue_raw_text(_story, string(_id));
}

/// @desc All texts of the story as a table for translators, with the columns id, text, file, node, lineNumber
/// @param {Struct.DialogueStory} story
/// @returns {String}
function dialogue_texts_csv(_story) {
	var _r = "id,text,file,node,lineNumber\n", i, _p, _l;
	if (!__dialogue_is_story(_story)) return "";
	_p = _story.program;
	for (i = 0; i < array_length(_p.ids); i++) {
		_l = _p.strings[$ __DIALOGUE_KEY + _p.ids[i]];
		if (_l.text != undefined) _r += _p.ids[i] + "," + __dialogue_csv_field(_l.text) + "," + __dialogue_csv_field(_l.file) + "," + __dialogue_csv_field(_l.node) + "," + string(_l.line) + "\n";
	}
	return _r;
}

/// @desc Gives a compiled story its texts or tags: the tables (.csv, as text) that were made with it
/// @param {Struct.DialogueStory} story
/// @param {String} csv
/// @returns {Real} How many lines the table has
function dialogue_add_texts(_story, _csv) {
	if (!__dialogue_is_story(_story)) return 0;
	return __dialogue_read_table(_story.program, string(_csv));
}

/// @desc The story in another language. Lines that the table doesn't have stay in the first language
/// @param {Struct.DialogueStory} story
/// @param {String} language "de", "pt-BR"...: also decides about [plural] and [ordinal]
/// @param {String} [csv] A table with at least the columns id and text, as text. Without it the texts are the story's own
/// @returns {Real} How many texts the table has
function dialogue_set_texts(_story, _language, _csv = undefined) {
	var _rows, i, _id, _t, _count = 0;
	if (!__dialogue_is_story(_story)) return 0;
	_story.language = string(_language);
	_story.table = undefined;
	if (_csv == undefined) return 0;
	_story.table = {};
	_rows = __dialogue_csv(string(_csv));
	for (i = 0; i < array_length(_rows); i++) {
		_id = _rows[i][$ __DIALOGUE_KEY + "id"];
		_t = _rows[i][$ __DIALOGUE_KEY + "text"];
		if (_id == undefined || _t == undefined || _id == "" || _t == "") continue;
		_story.table[$ __DIALOGUE_KEY + _id] = _t;
		_count++;
	}
	return _count;
}

/// @desc Reads the markup of any text: { text, attributes, error }. An attribute is { name, position, length, properties }; its text is string_copy(text, position + 1, length)
/// @param {String} text
/// @param {String} [language]
/// @returns {Struct}
function dialogue_markup(_text, _language = "en") { return __dialogue_markup(string(_text), string(_language), true, {}); }

/// @desc A property of an attribute: dialogue_property(attribute, "size", 1) for [big size=2]
/// @param {Struct} attribute
/// @param {String} name
/// @param {Any} [otherwise] Given when the attribute hasn't got it
/// @returns {Any}
function dialogue_property(_attribute, _name, _otherwise = undefined) {
	var _v = is_struct(_attribute) ? __dialogue_m_prop(_attribute.properties, string(_name)) : undefined;
	return _v == undefined ? _otherwise : _v;
}

/// @desc The attributes that cover a character of a line, for drawing letter by letter. _index counts from 1, like string_char_at
/// @param {Struct} line
/// @param {Real} index
/// @returns {Array<Struct>}
function dialogue_attributes_at(_line, _index) {
	var _r = [], i, _a;
	for (i = 0; i < array_length(_line.attributes); i++) {
		_a = _line.attributes[i];
		if (_index > _a.position && _index <= _a.position + _a.length) array_push(_r, _a);
	}
	return _r;
}

// ------------------------------------------------------------------ saving

/// @desc Where the conversation is and all variables, as a text to keep in a file
/// @param {Struct.DialogueStory} story
/// @returns {String}
function dialogue_save(_story) { return __dialogue_is_story(_story) ? __dialogue_save_story(_story) : ""; }

/// @desc Goes back to what dialogue_save gave; dialogue_current then gives the same line or options. If the node was changed since, it begins again: see dialogue_has_moved. The language isn't changed
/// @param {Struct.DialogueStory} story
/// @param {String} saved
/// @returns {Bool}
function dialogue_restore(_story, _saved) {
	if (!__dialogue_is_story(_story)) return false;
	global.__dialogue_error = "";
	var _wrong = "The saved story is damaged";
	try { _wrong = __dialogue_restore_story(_story, _saved); } catch (_e) { }
	if (_wrong != "") __dialogue_fail(_wrong);
	return _wrong == "";
}

/// @desc After dialogue_restore: was the node changed since the save, so that it begins again?
/// @param {Struct.DialogueStory} story
/// @returns {Bool}
function dialogue_has_moved(_story) { return __dialogue_is_story(_story) && _story.moved; }
