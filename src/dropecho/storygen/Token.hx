package dropecho.storygen;

using StringTools;

class Token {
	private var expandableRegex:EReg = ~/#(.*?)#/;
	private var silentRegex:EReg = ~/\[(.*?)\]/;
	private var memoryRegex:EReg = ~/(.*):(.*)/;
	private var transformRegex:EReg = ~/(.*?)\.(.*)/;
	private var functionRegex:EReg = ~/(.*)\((.*)\)/;

	public var symbol:String;
	/** The memory key the token stores its text under, or null when it stores nothing. */
	public var memSymbol:String;
	public var functionArgs:Array<String> = new Array<String>();
	public var transforms:Array<String> = new Array<String>();

	public var isExpandable:Bool = false;
	public var isMemorized:Bool = false;
	/** Whether the token only reads memory, as `#:key#` does. The key is in `symbol`. */
	public var isMemoryOnly:Bool = false;
	public var isTransformed:Bool = false;
	public var isFunction:Bool = false;
	public var isSilent:Bool = false;

	private var origText:String;

	public function new(text:String) {
		origText = text;

		if (!expandableRegex.match(text)) {
			isExpandable = false;
			return;
		}
		isExpandable = true;

		var inner = expandableRegex.matched(1);

		if (silentRegex.match(inner)) {
			isSilent = true;
			inner = silentRegex.matched(1);
		}

		if (memoryRegex.match(inner)) {
			final source = memoryRegex.matched(1);
			final key = memoryRegex.matched(2);

			isMemoryOnly = source == "";
			if (isMemoryOnly) {
				inner = key;
			} else {
				checkKey(source, key);
				isMemorized = true;
				memSymbol = key;
				inner = source;
			}
		}

		if (transformRegex.match(inner)) {
			isTransformed = true;
			transforms = transformRegex.matched(2).split('.');
			inner = transformRegex.matched(1);
		}

		if (functionRegex.match(inner)) {
			isFunction = true;
			functionArgs = functionRegex.matched(2)
				.split(',')
				.map(s -> s.trim())
				.filter(s -> s != null && s != '');
			inner = functionRegex.matched(1);
		}

		symbol = inner;

		final hasNoKeyToRead = isMemoryOnly && symbol == "";
		if (hasNoKeyToRead) {
			final example = asToken(":some_key");
			throw '
				No memory key after the colon in "$origText".
				Add the key to read from memory.
				example: ``` $example ```
			';
		}
	}

	/** Wraps text as a token, in brackets when this token is silent. */
	private function asToken(inner:String):String {
		return isSilent ? '#[$inner]#' : '#$inner#';
	}

	/**
	 * Refuses a memory key that is empty or carries transforms.
	 *
	 * @param source The text before the colon, which generates the value.
	 * @param key The text after the colon.
	 * @throws String If the key can't be used to store a value.
	 */
	private function checkKey(source:String, key:String) {
		if (key == "") {
			final example = asToken('$source:some_key');
			throw '
				No memory key after the colon in "$origText".
				Add the key to store the text under, or remove the colon.
				example: ``` $example ```
			';
		}

		final hasTransforms = key.contains(".");
		if (hasTransforms) {
			final swapped = asToken('$key:$source');
			throw '
				The memory key "$key" in "$origText" has transforms.
				The symbol and its transforms go before the colon, and the key goes after it.
				example: ``` #some_symbol.capitalize:some_key# ```
				If this uses the old "key:symbol" order, swap the two sides.
				example: ``` $swapped ```
			';
		}
	}
}
