package storygen;

import dropecho.storygen.Generator.WordList;
import dropecho.storygen.*;
import utest.Assert;

class Generator_Tests extends utest.Test {
	var generator:Generator;

	public function setup() {
		var config = [
			"test" => (['a'] : WordList),
			"bar" => (['#test# bar'] : WordList),
			"foo" => (['#bar#'] : WordList),
			"baz" => (['#bar# #bar#'] : WordList)
		];

		generator = new Generator(config);
	}

	public function test_canInstantiate() {
		Assert.notNull(generator);
	}

	#if js
	public function test_runDynamicConfig() {
		var config:Dynamic = {test: ["a"]};
		var gen = new Generator(config);
		var out = gen.run("#test#");
		var expected = "a";

		Assert.equals(expected, out);
	}
	#end

	public function test_run() {
		var out = generator.run("#test#");
		var expected = "a";

		Assert.equals(expected, out);
	}

	public function test_run_bare_symbol() {
		var out = generator.run("test");
		var expected = "a";
		Assert.equals(expected, out);
	}

	public function test_run_merged() {
		var c = ["origin" => (["#c2_name# met #c3_name#"] : WordList)];
		var c2 = ["c2_name" => (["bob"] : WordList)];
		var c3 = ["c3_name" => (["sally"] : WordList)];

		var gen = new Generator(c);
		gen.mergeGrammar(c2);
		gen.mergeGrammar(c3);

		var out = gen.run("#origin#");
		var expected = "bob met sally";

		Assert.equals(expected, out);
	}

	public function test_recurse() {
		var out = generator.run("#bar#");
		var expected = "a bar";

		Assert.equals(expected, out);
	}

	public function test_recurse2Levels() {
		var out = generator.run("#foo#");
		var expected = "a bar";

		Assert.equals(expected, out);
	}

	public function test_recurse3Levels() {
		var out = generator.run("#baz#");
		var expected = "a bar a bar";

		Assert.equals(expected, out);
	}

	public function test_memory_advanced() {
		var config = [
			"sentence" => (["#n:name# #n:name# #n# #n#"] : WordList),
			"name" => (["Arjun", "Yuuma", "Darcy", "Mia", "Chiaki", "Izzi", "Azra", "Lina"] : WordList)
		];

		generator = new Generator(config);
		var generated = generator.runAdvanced("#sentence#");
		var name = generated.output.split(" ")[0];
		var expected = name + " " + name + " " + name + " " + name;

		Assert.equals(expected, generated.output);
		Assert.equals(name, generated.memory["n"]);
	}

	public function test_memory() {
		var config = [
			"sentence" => (["#n:name# #n:name# #n# #n#"] : WordList),
			"name" => (["Arjun", "Yuuma", "Darcy", "Mia", "Chiaki", "Izzi", "Azra", "Lina"] : WordList)
		];

		generator = new Generator(config);
		var generated = generator.run("#sentence#");
		var name = generated.split(" ")[0];
		var expected = name + " " + name + " " + name + " " + name;

		Assert.equals(expected, generated);
	}

	public function test_memory_with_silent_action() {
		var config = [
			"sentence" => (["#[n:name]##n# #n#"] : WordList),
			"name" => (["Arjun", "Yuuma", "Darcy", "Mia", "Chiaki", "Izzi", "Azra", "Lina"] : WordList)
		];

		generator = new Generator(config);
		var generated = generator.run("#sentence#");
		var name = generated.split(" ")[0];
		var expected = name + " " + name;

		Assert.equals(expected, generated);
	}

	public function test_memory_with_multiple_silent_action() {
		var config = [
			"sentence" => (["#[n:name]# #[b:name]# #n# #n# #b# #b#"] : WordList),
			"name" => (["Arjun", "Yuuma", "Darcy", "Mia", "Chiaki", "Izzi", "Azra", "Lina"] : WordList)
		];

		generator = new Generator(config);
		var generated = generator.run("#sentence#");
		var split = generated.split(" ");

		Assert.equals(split[0], split[1]);
		Assert.equals(split[2], split[3]);
	}

	public function test_memory_with_transforms() {
		final config = [
			"sentence" => (["#n:name.capitalize# #n#"] : WordList),
			"name" => (["arjun"] : WordList)
		];

		final generated = new Generator(config)
			.run("#sentence#");

		Assert.equals("Arjun Arjun", generated);
	}

	public function test_memory_stores_expanded_sub_tokens() {
		final config = [
			"sentence" => (["#n:full_name# #n# #n#"] : WordList),
			"full_name" => (["#first_name#-#last_name#"] : WordList),
			"first_name" => (["Fred", "Sally", "Barb", "Lance", "Francine"] : WordList),
			"last_name" => (["Smith", "Jones", "Barker", "White", "Snodgrass"] : WordList)
		];

		final generated = new Generator(config)
			.runAdvanced("#sentence#", "storygen-test-seed");

		Assert.equals("Barb-Jones Barb-Jones Barb-Jones", generated.output);
		Assert.equals("Barb-Jones", generated.memory["n"]);
	}

	public function test_memory_nested() {
		final config = [
			"sentence" => (["#[n:char]##n# #n#"] : WordList),
			"char" => (["#[on:othername]##[h:heritage]##on##h#"] : WordList),
			"othername" => (["Fred"] : WordList),
			"heritage" => (["-elf"] : WordList)
		];

		final generated = new Generator(config)
			.run("#sentence#");

		Assert.equals("Fred-elf Fred-elf", generated);
	}

	public function test_memory_is_kept_across_runs() {
		generator.run("#n:test#");

		final generated = generator.run("#n#");

		Assert.equals("a", generated);
	}

	public function test_clearMemory_forgets_stored_values() {
		generator.run("#n:test#");

		generator.clearMemory();

		Assert.isFalse(generator.memory.exists("n"));
		Assert.stringContains('"n"', errorFrom("#n#"));
	}

	public function test_underscore_memory_is_removed_after_the_run() {
		final generated = generator.run("#[_n:test]##_n# #kept:test#");

		Assert.equals("a a", generated);
		Assert.isFalse(generator.memory.exists("_n"));
		Assert.isTrue(generator.memory.exists("kept"));
	}

	public function test_transform() {
		final birds = new Generator(["name" => (["bird"] : WordList)]);

		Assert.equals("a bird", birds.run("#name.a#"));
	}

	public function test_transforms_apply_left_to_right() {
		final birds = new Generator(["name" => (["bird"] : WordList)]);

		Assert.equals("a Bird", birds.run("#name.capitalize.a#"));
		Assert.equals("A bird", birds.run("#name.a.capitalize#"));
		Assert.equals("A Bird", birds.run("#name.capitalize.a.capitalize#"));
	}

	public function test_custom_transform() {
		Transforms.set("generatorTestsExclaim", text -> text + "!");

		final generated = generator.run("#test.generatorTestsExclaim#");

		Assert.equals("a!", generated);
	}

	public function test_function_call() {
		Assert.equals("7", generator.run("#random( 7, 7)#"));
	}

	public function test_switch_follows_the_memorized_value() {
		final config = [
			"origin" => (["#[race:raceName]##name# the #race#"] : WordList),
			"raceName" => (["dwarf"] : WordList),
			"elfNames" => (["bob"] : WordList),
			"dwarfNames" => (["sally"] : WordList),
			"name" => (["#switch(race, elf=>elfNames, dwarf=>dwarfNames)#"] : WordList)
		];

		final generated = new Generator(config)
			.run("#origin#");

		Assert.equals("sally the dwarf", generated);
	}

	public function test_custom_function_receives_its_arguments() {
		Functions.set("generatorTestsJoin", (_, args) -> args.join("+"));

		final generated = generator.run("#generatorTestsJoin(x, y)#");

		Assert.equals("x+y", generated);
	}

	public function test_custom_function_output_is_expanded() {
		Functions.set("generatorTestsToken", (_, _) -> "#bar#");

		final generated = generator.run("#generatorTestsToken()#");

		Assert.equals("a bar", generated);
	}

	public function test_silent_memory_function_with_transforms() {
		Functions.set("generatorTestsWord", (_, _) -> "word");

		final generated = generator.run("#[t:generatorTestsWord().capitalize.a]##t#");

		Assert.equals("a Word", generated);
	}

	public function test_configFromJson() {
		final config = Generator.configFromJson('{"sentence": ["#name# waves"], "name": ["lina"]}');

		final generated = new Generator(config)
			.run("#sentence#");

		Assert.equals("lina waves", generated);
	}

	public function test_mergeGrammar_overwrites_an_existing_symbol() {
		generator.mergeGrammar(["test" => (["b"] : WordList)]);

		Assert.equals("b bar", generator.run("#bar#"));
	}

	public function test_missing_symbol_throws_naming_the_symbol() {
		Assert.stringContains('No symbol "missing"', errorFrom("#missing#"));
	}

	public function test_empty_choices_throws_naming_the_symbol() {
		generator.mergeGrammar(["nothing" => ([] : WordList)]);

		Assert.stringContains('No choices in grammar for symbol "nothing"', errorFrom("#nothing#"));
	}

	public function test_missing_function_throws_naming_the_function() {
		Assert.stringContains('No function "missingFunction"', errorFrom("#missingFunction()#"));
	}

	public function test_missing_transform_throws_naming_the_transform() {
		Assert.stringContains('No transform "missingTransform"', errorFrom("#test.missingTransform#"));
	}

	/**
	 * Expands a text that is expected to fail.
	 *
	 * @param text The text to expand with the shared generator.
	 * @return The thrown message, or null when nothing is thrown.
	 */
	private function errorFrom(text:String):Null<String> {
		try {
			generator.run(text);
		} catch (error:haxe.Exception) {
			return error.message;
		}
		return null;
	}

	public function test_seeded_runAdvanced_is_deterministic() {
		final letters = ["origin" => (["a", "b", "c", "d", "e", "f", "g", "h"] : WordList)];
		final gen = new Generator(letters);
		final text = "#origin##origin##origin##origin#";

		final first = gen.runAdvanced(text, "storygen-test-seed");
		final second = gen.runAdvanced(text, "storygen-test-seed");

		Assert.equals(first.output, second.output);
		Assert.equals(first.seed, second.seed);
	}

	public function test_seeded_run_is_deterministic() {
		var config = ["origin" => (["a", "b", "c", "d", "e", "f", "g", "h"] : WordList)];
		var gen = new Generator(config);
		var seed = "storygen-test-seed";

		var out1 = gen.run("#origin#", seed);
		var out2 = gen.run("#origin#", seed);
		var out3 = gen.run("#origin#", seed);

		Assert.equals(out1, out2, "second seeded run should match first");
		Assert.equals(out1, out3, "third seeded run should match first");
	}

	/** Twelve tokens with eight choices each, so two different seeds practically never give the same text. **/
	private static final SEEDED_TEXT = "#letter##letter##letter##letter##letter##letter##letter##letter##letter##letter##letter##letter#";

	/** Builds a new generator for `SEEDED_TEXT`. **/
	private function letterGenerator():Generator {
		return new Generator(["letter" => (["a", "b", "c", "d", "e", "f", "g", "h"] : WordList)]);
	}

	public function test_getSeed_returns_the_seed_given_to_run() {
		final gen = letterGenerator();

		gen.run(SEEDED_TEXT, "42");

		Assert.equals("42", gen.getSeed());
	}

	public function test_getSeed_returns_the_seed_given_to_runAdvanced() {
		final gen = letterGenerator();

		gen.runAdvanced(SEEDED_TEXT, "42");

		Assert.equals("42", gen.getSeed());
	}

	public function test_runAdvanced_returns_the_seed_it_was_given() {
		final result = letterGenerator().runAdvanced(SEEDED_TEXT, "42");

		Assert.equals("42", result.seed);
	}

	public function test_runAdvanced_returns_a_seed_with_decimals_as_given() {
		final result = letterGenerator().runAdvanced(SEEDED_TEXT, "12.7");

		Assert.equals("12.7", result.seed);
	}

	public function test_seed_returned_by_seeded_runAdvanced_replays_its_output() {
		final first = letterGenerator().runAdvanced(SEEDED_TEXT, "42");

		final replay = letterGenerator().runAdvanced(SEEDED_TEXT, first.seed);

		Assert.equals(first.output, replay.output);
	}

	public function test_seed_returned_by_later_unseeded_runAdvanced_replays_its_output() {
		final gen = letterGenerator();
		gen.runAdvanced(SEEDED_TEXT, "42");
		final later = gen.runAdvanced(SEEDED_TEXT);

		final replay = letterGenerator().runAdvanced(SEEDED_TEXT, later.seed);

		Assert.equals(later.output, replay.output);
	}

	public function test_getSeed_matches_the_seed_unseeded_runAdvanced_returns() {
		final gen = letterGenerator();
		gen.runAdvanced(SEEDED_TEXT, "42");

		final later = gen.runAdvanced(SEEDED_TEXT);

		Assert.equals(later.seed, gen.getSeed());
	}

	public function test_getSeed_replays_a_seeded_run() {
		final gen = letterGenerator();
		final first = gen.run(SEEDED_TEXT, "42");

		final replay = letterGenerator().run(SEEDED_TEXT, gen.getSeed());

		Assert.equals(first, replay);
	}

	public function test_getSeed_replays_the_first_unseeded_run() {
		final gen = letterGenerator();
		final first = gen.run(SEEDED_TEXT);

		final replay = letterGenerator().run(SEEDED_TEXT, gen.getSeed());

		Assert.equals(first, replay);
	}

	private function runWithSize(text:String, size:String):String {
		final config = [
			"origin" => ([text] : WordList),
			"size" => ([size] : WordList),
			"empty" => ([""] : WordList)
		];
		return new Generator(config).run("#origin#");
	}

	public function test_empty_token_between_words_leaves_one_space() {
		Assert.equals("like burgers", runWithSize("like #size# burgers", ""));
		Assert.equals("like big burgers", runWithSize("like #size# burgers", "big"));
	}

	public function test_empty_token_at_start_leaves_no_leading_space() {
		Assert.equals("burgers", runWithSize("#size# burgers", ""));
		Assert.equals("fries\nburgers", runWithSize("fries\n#size# burgers", ""));
	}

	public function test_consecutive_empty_tokens_leave_one_space() {
		Assert.equals("a b", runWithSize("a #size# #empty# b", ""));
	}

	public function test_empty_token_never_joins_words() {
		Assert.equals("cat sat", runWithSize("cat#empty# sat", ""));
		Assert.equals("cat sat", runWithSize("cat #empty#sat", ""));
	}

	public function test_silent_token_leaves_no_extra_space() {
		Assert.equals("big b", runWithSize("#[m:size]# #m# b", "big"));
		Assert.equals("a big b", runWithSize("a #[m:size]# #m# b", "big"));
	}

	public function test_empty_token_before_punctuation_drops_space_in_front() {
		for (mark in [".", ",", ";", ":", "!", "?", ")"]) {
			Assert.equals('like it$mark', runWithSize('like it #empty#$mark', ""));
		}
		Assert.equals("a.", runWithSize("a #size# #empty#.", ""));
	}

	public function test_spaces_in_the_text_itself_are_kept() {
		Assert.equals("a  big  b .", runWithSize("a  #size#  b .", "big"));
	}
}
