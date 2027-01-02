/// Runs the self-test, a little in each frame, so that a browser doesn't think it hangs
passed = 0;
failed = 0;
lines = "";
stage = 0;
stage_name = "";
ended = false;
began = get_timer();
stages = [["texts", t_texts], ["markup", t_markups], ["plurals", t_plurals], ["compiled", t_compiled], ["functions", t_functions], ["variables", t_variables], ["groups", t_groups], ["languages", t_languages],
	["saves", t_saves], ["wrong", t_wrong], ["broken", t_broken], ["scenes", t_scenes], ["speed", t_speed]];
bench = undefined;      // the comparison with Yarn Spinner's own compiler and runtime: see t_same_start
benched = false;
t_log($"GMDialogue {DIALOGUE_VERSION}, GameMaker {GM_runtime_version}, os {os_type}, browser {os_browser}, compiled {code_is_compiled()}");
// a test that nobody watches must not wait at a message box
exception_unhandled_handler(function(_e) {
	show_debug_message("[GMDialogue autotest] FAIL unhandled: " + string(_e.longMessage));
	return 1;
});
