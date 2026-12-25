package dropecho.storygen;

import dropecho.interop.AbstractArray;
import haxe.DynamicAccess;
import haxe.Int64;
import haxe.Json;
import seedyrng.Random;
import dropecho.interop.AbstractMap;

using StringTools;

/** 
 * An array of strings, representing words or tokens as part of a grammer. 
 */
typedef WordList = AbstractArray<String>;

/** 
 * A map of strings to array of strings (WordList). 
 * This represents "types" of words/tokens in a grammar.
 * 
 * @example <caption>As 'JSON'</caption> 
 * var grammar = { 'color' : ['red', 'blue', 'green'] };
 */
typedef Grammar = AbstractMap<String, WordList>;

@:struct
@:nativeGen
class GeneratorOutput {
	public var seed:String;
	public var output:String;
	public var memory:AbstractMap<String, String>;

	public function new(seed:String, output:String, memory:AbstractMap<String, String>) {
		this.seed = seed;
		this.output = output;
		this.memory = memory;
	}
}

@:expose("Generator")
class Generator {
	private static final CLOSING_PUNCTUATION = ".,;:!?)";

	public var tokenRegex:EReg = ~/(#.*?#)/;
	public var random:Random = new Random();
	public var memory:AbstractMap<String, String> = new Map<String, String>();
	public var grammars:Grammar;

	/** The seed last applied to `random`, as it was given. **/
	private var seed:String;

	/**
	 * @param grammars The String to Array<string> map representing the available tokens in a grammar. 
	 */
	public function new(grammars:Grammar) {
		this.grammars = grammars;
		applySeed(drawSeed());
	}

	/**
	Gets the seed last applied, by a run or by creating the generator.
	An unseeded `run` applies none, so the seed then replays every run made since it was applied, in order.
	Replaying needs the same grammar and the same starting memory.

	@return The seed as it was given, or the generated one when none was given.
	**/
	public function getSeed():String {
		return seed;
	}

	/** Draws a new 64-bit seed from `random`, so a seeded generator draws the same one each time. **/
	private function drawSeed():String {
		return Std.string(Int64.make(random.nextFullInt(), random.nextFullInt()));
	}

	/**
	Restarts `random` from a seed and keeps the seed for `getSeed`.

	@param seed The seed to apply. Dynamic targets may pass a number.
	**/
	private function applySeed(seed:String) {
		this.seed = Std.string(seed);
		// Only the part before the first "." seeds the generator.
		random.setStringSeed(this.seed.split(".")[0]);
	}

	public function clearMemory() {
		memory = new Map<String, String>();
	}

	/**
	 * Merge another grammar into the generator. 
	 * This is mostly for convience to ease grammar data creation/storage as json or etc.
	 *
	 * @param grammars The String to Array<string> map representing the available tokens in a grammar. 
	 */
	public function mergeGrammar(grammars:Grammar) {
		for (key => value in grammars) {
			this.grammars.set(key, cast(value));
		}
	}

	public static function configFromJson(json:String) {
		var json:DynamicAccess<Array<String>> = Json.parse(json);
		return [for (f in Reflect.fields(json)) f => Reflect.field(json, f)];
	}

	private inline function inMemory(symbol) {
		return this.memory.exists(symbol);
	}

	private function expand(token:Token):String {
		if (token.isMemorized || inMemory(token.symbol)) {
			var sym = token.memSymbol != null ? token.memSymbol : token.symbol;
			if (inMemory(sym)) {
				return this.memory.get(sym);
			}
		}

		if (token.isFunction) {
			return callFunction(token);
		}

		var grammar = grammars[token.symbol];

		if (grammar == null) {
			throw '
				No symbol "${token.symbol}" exists in your grammar.
				Ensure the object/map contains an array for this or
				that you have stored this in memory.
				example: ``` var grammar = {${token.symbol}: ["choice1", "choice2"]}; ```
				example: ``` var grammar = {"example": ["#${token.symbol}:some_other#"]}; ```
			';
		}

		if (grammar.length <= 0) {
			throw '
				No choices in grammar for symbol "${token.symbol}", has 0 elements.
				Try adding some.
				example: ``` var grammar = {${token.symbol}: ["choice1", "choice2"]}; ```
			';
		}

		var pos = this.random.randomInt(0, grammar.length - 1);
		return grammar[pos];
	}

	private function callFunction(token:Token) {
		var func = Functions.get(token.symbol);
		if (func != null) {
			return func(this, token.functionArgs);
		} else {
			throw '
					No function "${token.symbol}" exists on the function object.
					Double check spelling (#random(5,10)#) or add function to Functions.
					example:
					``` storygen.Functions.set("${token.symbol}", (s:String) => return "hi");```
				';
		}
	}

	private function doTransforms(text:String, token:Token):String {
		for (transformName in token.transforms) {
			var transform = Transforms.get(transformName);
			if (transform == null) {
				throw '
              No transform "$transformName" exists on the transforms object.
              Double check spelling (#sym.capitalize#) or add transform to Transforms.
              example: 
              ``` storygen.Transforms.set("$transformName", (s:String) => return "hi");```
            ';
			} else {
				text = transform(text);
			}
		}

		return text;
	}

	/**
	 * Drops the extra space an empty token leaves in the text around it.
	 * The space before the token goes when closing punctuation follows it, otherwise the space
	 * after it goes when nothing or whitespace is before it. In any other case both texts are kept.
	 *
	 * @param before The text up to the empty token.
	 * @param after The text following the empty token.
	 * @return Both texts, with at most one space removed between them.
	 */
	private static function closeGap(before:String, after:String):{before:String, after:String} {
		final isBeforePunctuation = after != "" && CLOSING_PUNCTUATION.contains(after.charAt(0));
		if (isBeforePunctuation) {
			final trimmed = before.endsWith(" ") ? before.substr(0, before.length - 1) : before;
			return {before: trimmed, after: after};
		}

		final isAfterGap = before == "" || before.isSpace(before.length - 1);
		final hasExtraSpace = isAfterGap && after.startsWith(" ");
		if (hasExtraSpace) {
			return {before: before, after: after.substr(1)};
		}

		return {before: before, after: after};
	}

	private function parse(string:String):String {
		var tempMemory = [];
		final re = ~/(#.*?#)/;
		var output = "";
		var rest = string;

		while (re.match(rest)) {
			final token = new Token(re.matched(0));
			output += re.matchedLeft();
			rest = re.matchedRight();

			if (!token.isExpandable) {
				output += re.matched(0);
				continue;
			}

			var expanded = expand(token);
			expanded = parse(expanded);

			if (token.isTransformed) {
				expanded = doTransforms(expanded, token);
			}

			if (token.isMemorized) {
				this.memory.set(token.memSymbol, expanded);
				if (token.memSymbol.charAt(0) == '_') {
					tempMemory.push(token.memSymbol);
				}
			}

			final isEmpty = token.isSilent || expanded == "";
			if (isEmpty) {
				final closed = closeGap(output, rest);
				output = closed.before;
				rest = closed.after;
				continue;
			}

			output += expanded;
		}

		for (t in tempMemory) {
			memory.remove(t);
		}
		return output + rest;
	}

	/**
	Expands a symbol or a text starting with a token.
	An unseeded run carries on from where the last run left `random`.

	@param from The symbol to expand, or a text starting with `#`.
	@param seed The seed that makes the output repeatable. Anything after the first `.` is ignored.
	@return The expanded text.
	**/
	public function run(from:String, seed:String = ""):String {
		if (seed != "") {
			applySeed(seed);
		}
		if (from.charAt(0) != "#") {
			from = "#" + from + "#";
		}
		return parse(from);
	}

	/**
	Expands a text and returns it with the seed that replays it and the memory after the run.
	An unseeded run applies a newly generated seed.

	@param from The text to expand, with its tokens written in full (`#symbol#`).
	@param seed The seed that makes the output repeatable. Anything after the first `.` is ignored.
	@return The seed as it was given or generated, the expanded text, and a copy of the memory.
	**/
	public function runAdvanced(from:String, seed:String = ""):GeneratorOutput {
		final isUnseeded = seed == null || seed == "";
		applySeed(isUnseeded ? drawSeed() : seed);

		var initialSeed = getSeed();
		var output = parse(from);
		var mem = [for (k => v in this.memory.keyValueIterator()) k => v];
		return new GeneratorOutput(initialSeed, output, mem);
	}
}
