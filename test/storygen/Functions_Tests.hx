package storygen;

import dropecho.storygen.Generator.WordList;
import dropecho.storygen.*;
import utest.Assert;

class Functions_Tests extends utest.Test {
	var generator:Generator;

	public function setup() {
		var config = ["test" => (['a'] : WordList), "test2" => (['b'] : WordList)];
		generator = new Generator(config);
	}

	public function test_repeat() {
		var repeat = Functions.get("repeat");
		Assert.notNull(repeat);

		var out = repeat(generator, ["test2", "4", "4"]);
		Assert.equals("b b b b", out);
	}

	public function test_repeat_custom_delimiter() {
		var repeat = Functions.get("repeat");
		Assert.notNull(repeat);

		var out = repeat(generator, ["test2", "3", "3", ", "]);
		Assert.equals("b, b, b", out);
	}

	public function test_repeat_newline_alias() {
		var repeat = Functions.get("repeat");
		Assert.notNull(repeat);

		var out = repeat(generator, ["test2", "2", "2", "n"]);
		Assert.equals("b\nb", out);
	}

	public function test_random() {
		var random = Functions.get("random");
		Assert.notNull(random);

		var out = random(generator, ["1", "1"]);
		Assert.equals("1", out);
	}

	public function test_switch_test() {
		generator.memory.set("bar", "test2");
		var sw = Functions.get("switch");
		Assert.notNull(sw);

		var out = sw(generator, ["bar", "test=>test", "test2=>test2"]);
		Assert.equals("#test2#", out);
	}

	public function test_switch_to_null() {
		generator.memory.set("bar", "test2");
		var sw = Functions.get("switch");
		Assert.notNull(sw);

		var out = sw(generator, ["bar", "test=>test"]);
		Assert.equals("", out);
	}

	public function test_switch_test_default() {
		generator.memory.set("bar", "test2");
		var sw = Functions.get("switch");
		Assert.notNull(sw);

		var out = sw(generator, ["bar", "test=>test", "_=>default"]);
		Assert.equals("default", out);
	}

	public function test_map_match() {
		generator.memory.set("bar", "test");
		var map = Functions.get("map");
		Assert.notNull(map);

		var out = map(generator, ["bar", "test=>matched", "test2=>other"]);
		Assert.equals("matched", out);
	}

	public function test_map_no_match_returns_empty() {
		generator.memory.set("bar", "unknown");
		var map = Functions.get("map");
		Assert.notNull(map);

		var out = map(generator, ["bar", "test=>matched"]);
		Assert.equals("", out);
	}

	public function test_map_default() {
		generator.memory.set("bar", "unknown");
		var map = Functions.get("map");
		Assert.notNull(map);

		var out = map(generator, ["bar", "test=>matched", "_=>fallback"]);
		Assert.equals("fallback", out);
	}

	public function test_map_unset_key_uses_default() {
		final out = Functions.get("map")(generator, ["unset", "test=>matched", "_=>fallback"]);

		Assert.equals("fallback", out);
	}

	public function test_switch_unset_key_uses_default() {
		final out = Functions.get("switch")(generator, ["unset", "test=>test", "_=>fallback"]);

		Assert.equals("fallback", out);
	}

	public function test_switch_match_outside_the_grammar_is_literal() {
		generator.memory.set("bar", "test");

		final out = Functions.get("switch")(generator, ["bar", "test=>plain text"]);

		Assert.equals("plain text", out);
	}

	public function test_switch_default_in_the_grammar_becomes_a_token() {
		generator.memory.set("bar", "other");

		final out = Functions.get("switch")(generator, ["bar", "test=>test", "_=>test2"]);

		Assert.equals("#test2#", out);
	}

	public function test_map_argument_without_arrow_throws_naming_both() {
		final message = errorFrom("#map(k, foo)#");

		Assert.stringContains('"foo"', message);
		Assert.stringContains('"map"', message);
	}

	public function test_switch_argument_without_arrow_throws_naming_both() {
		final message = errorFrom("#switch(k, foo)#");

		Assert.stringContains('"foo"', message);
		Assert.stringContains('"switch"', message);
	}

	public function test_argument_without_arrow_throws_after_a_matching_case() {
		generator.memory.set("k", "a");

		final message = errorFrom("#map(k, a=>x, foo)#");

		Assert.stringContains('"foo"', message);
	}

	/**
	Expands a text that is expected to fail. `Generator_Tests` has a similar helper.

	@param text The text to expand with the shared generator.
	@return The thrown message, or an empty string when nothing is thrown.
	**/
	private function errorFrom(text:String):String {
		try {
			generator.run(text);
		} catch (error:haxe.Exception) {
			return error.message;
		}
		return "";
	}

	public function test_repeat_blank_line_alias() {
		final out = Functions.get("repeat")(generator, ["test2", "2", "2", "nn"]);

		Assert.equals("b\n\nb", out);
	}

	public function test_repeat_zero_times_is_empty() {
		final out = Functions.get("repeat")(generator, ["test2", "0", "0"]);

		Assert.equals("", out);
	}

	public function test_set_registers_a_function() {
		Functions.set("functionsTestsCount", (_, args) -> Std.string(args.length));

		final out = Functions.get("functionsTestsCount")(generator, ["x", "y"]);

		Assert.equals("2", out);
	}

	public function test_get_unknown_name_is_null() {
		Assert.isNull(Functions.get("functionsTestsUnknown"));
	}
}
