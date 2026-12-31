if (ended) exit;
if (stage < array_length(stages)) {
	stage_name = stages[stage][0];
	var _t = get_timer(), _f = failed, _p = passed;
	try { stages[stage][1](); }
	catch (_e) {
		failed++;
		t_log($"FAIL {stage_name}: {is_struct(_e) ? _e.longMessage : _e}");
	}
	t_log($"{failed == _f ? "ok  " : "BAD "} {stage_name}: {passed - _p} good, {failed - _f} bad, {round((get_timer() - _t) / 1000)} ms");
	stage++;
	exit;
}
if (!benched) {
	stage_name = "the same as Yarn Spinner";
	if (bench == undefined) bench = t_same_start("test/conformance.txt");
	var _until = get_timer() + 30000;
	while (get_timer() < _until && !t_same_next(bench)) { }
	if (bench.at < bench.count) exit;
	t_log($"{bench.bad == 0 ? "ok  " : "BAD "} {stage_name}: {bench.stories} stories, {bench.refused} of them refused, {bench.walks} conversations, {bench.good} lines the same, {bench.bad} not, compiling {round(bench.compile_time / 1000)} ms, playing {round(bench.play_time / 1000)} ms");
	passed += bench.good;
	failed += bench.bad;
	bench = undefined;
	benched = true;
	exit;
}
ended = true;
t_log($"done pass={passed} fail={failed} in {round((get_timer() - began) / 1000000)} s");
t_log("RESULT=" + (failed == 0 ? "PASS" : "FAIL"));
if (os_browser != browser_not_a_browser) t_post("gmdialogue_autotest_log.txt", lines);
else {
	var _file = file_text_open_write("gmdialogue_autotest_log.txt");
	file_text_write_string(_file, lines);
	file_text_close(_file);
	game_end(failed == 0 ? 0 : 1);
}
