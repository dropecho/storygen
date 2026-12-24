package storygen;

import dropecho.storygen.Generator.GeneratorOutput;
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
			"sentence" => (["#name:n# #name:n# #n# #n#"] : WordList),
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
			"sentence" => (["#name:n# #name:n# #n# #n#"] : WordList),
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
			"sentence" => (["#[name:n]##n# #n#"] : WordList),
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
			"sentence" => (["#[name:n]# #[name:b]# #n# #n# #b# #b#"] : WordList),
			"name" => (["Arjun", "Yuuma", "Darcy", "Mia", "Chiaki", "Izzi", "Azra", "Lina"] : WordList)
		];

		generator = new Generator(config);
		var generated = generator.run("#sentence#");
		var split = generated.split(" ");

		Assert.equals(split[0], split[1]);
		Assert.equals(split[2], split[3]);
	}

	//   public function test_memory_with_transforms() {
	//     var config = [
	//       "sentence" => ["#name.capitalize:n# #name.capitalize:n# #name.capitalize:n# #n#"],
	//       "name" => ["Arjun", "Yuuma", "Darcy", "Mia", "Chiaki", "Izzi", "Azra", "Lina"]
	//     ];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#sentence#");
	//     var name = generated.split(" ")[0];
	//     var expected = name + " " + name + " " + name + " " + name;
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_memory_sub_token() {
	//     var config = ["sentence" => ["#name:n#"], "name" => ["#othername#"], "othername" => ["Arjun"]];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#sentence#");
	//     var expected = "Arjun";
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_memory_nested() {
	//     var config = [
	//       "sentence" => ["#[char:n]##n# #n#"],
	//       "char" => ["[#[othername:on]##[heritage:h]##on##h#"],
	//       "othername" => ["Arjun", "Fred"],
	//       "heritage" => ["-elf", "-dwarf"]
	//     ];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#sentence#");
	//     var name = generated.split(" ")[0];
	//     var expected = name + " " + name;
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_memory_first_last_name() {
	//     var grammar = [
	//       "origin" => ["#full_name:n# #n# #n# #n#"],
	//       "full_name" => ["#first_name#-#last_name#"],
	//       "first_name" => ["Fred", "Sally", "Barb", "Lance", "Francine"],
	//       "last_name" => ["Smith", "Jones", "Barker", "White", "Snodgrass"]
	//     ];
	//
	//     generator = new Generator(grammar);
	//     var generated = generator.run("#origin#");
	//     var name = generated.split(" ")[0];
	//     var expected = name + " " + name + " " + name + " " + name;
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_transforms() {
	//     var config = ["name" => ["bird"]];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#name.a#");
	//     var expected = "a bird";
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_multiple_transforms() {
	//     var config = ["name" => ["bird"]];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#name.capitalize.a#");
	//     var expected = "a Bird";
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_multiple_transforms_other_order() {
	//     var config = ["name" => ["bird"]];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#name.a.capitalize#");
	//     var expected = "A bird";
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_multiple_transforms_other_transform() {
	//     var config = ["name" => ["bird"]];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#name.capitalize.a.capitalize#");
	//     var expected = "A Bird";
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_function_call() {
	//     var config = ["rand" => ["#random( 0, 0)#"]];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#rand#");
	//     var expected = "0";
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_function_call_sw() {
	//     var config = [
	//       "origin" => ["#[race:char_race]##[name:char_name]##char#"],
	//       "char" => ["#char_name# the #char_race#"],
	//       "race" => ["elf", "dwarf"],
	//       "elfNames" => ["bob"],
	//       "dwarfNames" => ["sally"],
	//       "name" => ["#switch(char_race, elf=>elfNames, dwarf=>dwarfNames)#"]
	//     ];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#origin#");
	//
	//     Assert.isTrue(generated == "bob the elf" || generated == "sally the dwarf", generated);
	//   }
	//
	//   public function test_basically_everything() {
	//     Functions.set("test", (gen:Generator, args:Array<String>) -> {
	//       return "test";
	//     });
	//     var config = ["test" => ["#[test().capitalize.a:t]##t#"]];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#test#");
	//     var expected = "a Test";
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_jsonParse() {
	//     var json = '
	//       {
	//       "sentence": ["a"]
	//       }
	//     ';
	//
	//     var config = Generator.configFromJson(json);
	//     var gen = new Generator(config);
	//     var out = gen.run("#sentence#");
	//
	//     Assert.equals("a", out);
	//   }
	//
	//   public function test_transform() {
	//     var config = ["sentence" => ["#name.capitalize#"], "name" => ["lina"]];
	//
	//     generator = new Generator(config);
	//     var generated = generator.run("#sentence#");
	//     var expected = "Lina";
	//
	//     Assert.equals(expected, generated);
	//   }
	//
	//   public function test_advanced() {
	//     var config = ["sentence" => ["#name.capitalize:name#"], "name" => ["lina"]];
	//
	//     generator = new Generator(config);
	//     var generated = generator.runAdvanced("#sentence#");
	//     var expected = "Lina";
	//
	//     Assert.equals(expected, generated.output);
	//   }
	//
	//   public function test_advanced_with_Seed() {
	//     var config = ["origin" => ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k"]];
	//
	//     generator = new Generator(config);
	//     var generated = generator.runAdvanced("#origin#");
	//
	//     var seed = Std.string(generated.seed);
	//     var out1 = generated.output;
	//
	//     var out2 = generator.runAdvanced("#origin#", seed).output;
	//     var out3 = generator.runAdvanced("#origin#", seed).output;
	//     var out4 = generator.runAdvanced("#origin#", seed).output;
	//
	//     Assert.equals(out1, out2, "first run should be same");
	//     Assert.equals(out1, out3, "second run should be same");
	//     Assert.equals(out1, out4, "third run should be same");
	//   }
	//
	//   //   @Ignore
	//   public function test_missing_symbol_exception() {
	//     var config = ["origin" => ["#someFunc()"]];
	//
	//     generator = new Generator(config);
	//     try {
	//       generator.run("other");
	//     } catch (e:Any) {
	//       Assert.notNull(e);
	//       //       trace(e);
	//     }
	//   }
	//
	//   public function test_missing_choices_exception() {
	//     var config = ["origin" => []];
	//
	//     generator = new Generator(config);
	//     try {
	//       generator.run("origin");
	//     } catch (e:Any) {
	//       Assert.notNull(e);
	//       //       trace(e);
	//     }
	//   }
	//
	//   //   @Ignore
	//   public function test_missing_function_exception() {
	//     var config = ["origin" => ["#myFunc()#"]];
	//
	//     generator = new Generator(config);
	//     try {
	//       generator.run("origin");
	//     } catch (e:Any) {
	//       Assert.notNull(e);
	//       //       trace(e);
	//     }
	//   }
	//
	//   //   @Ignore
	//   public function test_missing_transform_exception() {
	//     var config = ["origin" => ["#foo.bar#"], "foo" => ["hi"]];
	//
	//     generator = new Generator(config);
	//     try {
	//       generator.run("origin");
	//     } catch (e:Any) {
	//       Assert.notNull(e);
	//       //       trace(e);
	//     }
	//   }
	/*
		public function test_moreComplicatedGrammar() {
			var config = {
				grammars: [
					"sentence" => ["The #color# #animal# of the #natureNoun# is called #name#"],
					"color" => ["orange", "blue", "white", "black", "grey", "purple", "indigo", "turquoise"],
					"animal" => [
						"unicorn", "raven", "sparrow", "scorpion", "coyote", "eagle", "owl", "lizard", "zebra", "duck", "kitten"
					],
					"natureNoun" => ["ocean", "mountain", "forest", "cloud", "river", "tree", "sky", "sea", "desert"],
					"name" => ["Arjun", "Yuuma", "Darcy", "Mia", "Chiaki", "Izzi", "Azra", "Lina"]
				]
			};

			generator = new Generator(config);
			var out = generator.run("test", "#sentence#");

			trace("TEST", out);
		}

		public function test_guildGenerator() {
			var config = {
				grammars: [
					"origin" => [
						"
			  #name:guild#

			  The #guild# is a guild.
			  They have #number# members.
			  The #guild# is run by a dude.
			  The #guild# is run by a dude.
			  The #guild# is run by a dude.
			  The #guild# is run by a dude.
			  "
					],
					"name" => ["#color# #tool#"],
					"tool" => ["hammer", "anvil", "pot", "clay"],
					"color" => ["white", "grey", "blue", "green"],
					"number" => ["1", "100", "25"],
				]
			};

			generator = new Generator(config);
			var generated = generator.run("guild_1", "#origin#");

			trace("GUILD:", generated);
		}
	 */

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
		Assert.equals("big b", runWithSize("#[size:m]# #m# b", "big"));
		Assert.equals("a big b", runWithSize("a #[size:m]# #m# b", "big"));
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

	private function runWithName(text:String):GeneratorOutput {
		final config = ["origin" => ([text] : WordList), "name" => (["bob"] : WordList)];
		return new Generator(config).runAdvanced("#origin#");
	}

	/** Runs the text, which must throw, and returns the message it throws. */
	private function errorFrom(text:String):String {
		var message = "";
		Assert.raises(() -> {
			try {
				runWithName(text);
			} catch (error:String) {
				message = error;
				throw error;
			}
		}, String);
		return message;
	}

	public function test_memory_only_token_outputs_stored_value() {
		Assert.equals("bob bob", runWithName("#name:n# #:n#").output);
		Assert.equals("hi bob", runWithName("#[name:n]#hi #:n#").output);
	}

	public function test_memory_only_token_reads_function_result() {
		Assert.equals("3 3", runWithName("#random(3, 3):roll# #:roll#").output);
	}

	public function test_transforms_before_the_colon_are_stored() {
		final generated = runWithName("#name.capitalize:n# #:n#");

		Assert.equals("Bob Bob", generated.output);
		Assert.equals("Bob", generated.memory["n"]);
	}

	public function test_memory_only_transforms_change_the_output_only() {
		final generated = runWithName("#[name:n]##:n.capitalize# #:n#");

		Assert.equals("Bob bob", generated.output);
		Assert.equals("bob", generated.memory["n"]);
	}

	public function test_memory_only_token_reads_temporary_key() {
		Assert.equals("bob bob", runWithName("#name:_n# #:_n#").output);
	}

	public function test_memory_only_token_throws_after_temporary_key_is_cleared() {
		final config = ["inner" => (["#name:_n#"] : WordList), "name" => (["bob"] : WordList)];
		final gen = new Generator(config);

		Assert.raises(() -> gen.run("#inner# #:_n#"), String);
	}

	public function test_memory_only_token_reads_stored_empty_string() {
		final gen = new Generator(["empty" => ([""] : WordList)]);

		Assert.equals("ab", gen.run("#[empty:e]#a#:e#b"));
	}

	public function test_memory_only_token_throws_when_nothing_is_stored() {
		final message = errorFrom("#:zip#");

		Assert.stringContains('"zip"', message);
		Assert.stringContains("#some_symbol:zip#", message);
	}

	public function test_silent_memory_only_token() {
		Assert.equals("bob b", runWithName("#name:n# #[:n]# b").output);
		Assert.stringContains('"zip"', errorFrom("#[:zip]#"));
	}

	public function test_memory_only_token_never_uses_the_grammar() {
		Assert.stringContains('"name"', errorFrom("#:name#"));
	}

	public function test_old_memory_order_with_transforms_shows_new_form() {
		Assert.stringContains("#name.capitalize:n#", errorFrom("#n:name.capitalize#"));
	}

	public function test_empty_memory_key_shows_new_form() {
		Assert.stringContains("#name:some_key#", errorFrom("#name:#"));
	}

	public function test_old_memory_order_error_keeps_silent_brackets() {
		Assert.stringContains("#[name.capitalize:n]#", errorFrom("#[n:name.capitalize]#"));
	}

	public function test_empty_memory_key_error_keeps_silent_brackets() {
		Assert.stringContains("#[name:some_key]#", errorFrom("#[name:]#"));
	}

	public function test_memory_only_token_without_key_shows_valid_form() {
		final message = errorFrom("#:#");

		Assert.stringContains('"#:#"', message);
		Assert.stringContains("#:some_key#", message);
	}

	public function test_memory_only_token_with_only_transforms_shows_valid_form() {
		final message = errorFrom("#:.capitalize#");

		Assert.stringContains('"#:.capitalize#"', message);
		Assert.stringContains("#:some_key#", message);
	}

	public function test_silent_memory_only_token_without_key_keeps_brackets() {
		Assert.stringContains("#[:some_key]#", errorFrom("#[:]#"));
	}
}
