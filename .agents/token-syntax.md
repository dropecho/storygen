# Token DSL Reference

Tokens are delimited by `#`. Everything between the hashes is parsed according to the pipeline below.

## Forms (from simplest to fullest)

```
#symbol#                               Expand grammar symbol
#symbol.transform#                     Expand, then apply transform
#symbol.t1.t2#                         Expand, then apply transform chain left-to-right
#symbol:memKey#                        Expand and store result in memory as memKey
#symbol.transform:memKey#              Expand, transform, store
#[symbol:memKey]#                      Silent: store in memory but output nothing
#:memKey#                              Read memory only; throws if nothing is stored
#:memKey.transform#                    Read memory only, then transform the output
#[symbol]#                             Silent expand (no output, no memory)
#funcName(arg1, arg2)#                 Call a function
#funcName(arg).transform:memKey#       Function + store + transform
#[funcName(arg).transform:memKey]#     Full form: silent + memory + function + transform
```

## Parsing Rules

1. **Silent** — wrapping the inner content in `[...]` sets `isSilent = true`; output is suppressed.
2. **Memory** — the last `:` splits `rest:memKey`; the result is stored under `memKey` in generator memory. With nothing before the `:`, the token is memory-only: it outputs the stored value, never uses the grammar, stores nothing, and throws when the key is missing. An empty `memKey` throws in either form, and so does storing under a `memKey` with transforms.
3. **Transform chain** — `.` separates transforms; all text after the first `.` is split by `.` to build the chain. Applied in order after expansion.
4. **Function** — `name(args)` syntax; args are comma-separated and trimmed. `functionArgs` will be an empty array for `name()`.

The parse order in `Token.new()` is: expandable → silent → memory → transform → function. Each step consumes its piece of `inner`; the remainder becomes `symbol`.

## Empty Tokens

A token whose final output is an empty string (an empty choice, a silent token, a function that
returns `""`) drops at most one plain space from the text around it:

| Text around the token | Removed | Example, with `x` empty |
|---|---|---|
| Followed by one of `. , ; : ! ? )` | The space before it | `like it #x#.` → `like it.` |
| At the start of the text, or after whitespace | The space after it | `like #x# burgers` → `like burgers` |
| Anything else | Nothing | `cat#x# sat` → `cat sat` |

- An empty token at the end of a text keeps the space before it.
- Newlines, tabs and spaces around non-empty tokens are never removed.
- Emptiness is decided after transforms, so `#x.a#` with an empty `x` gives `"an "` and is not empty.
- Each expansion is handled on its own: a nested choice that starts with an empty token loses its
  leading space, whatever text comes before it in the outer choice. So `foo#nested#` with the
  nested choice `#x# bar` gives `foobar`.
- Punctuation that starts a word counts as closing punctuation: `costs #x#.50` gives `costs.50`.

## Memory Key Scoping

- Normal keys persist across multiple `run()` calls on the same Generator instance.
- Keys prefixed with `_` (e.g. `_tmpName`) are **scoped to the current `parse()` call** and are removed before it returns.

## Built-in Functions

| Syntax | Description |
|---|---|
| `#random(min, max)#` | Random integer between min and max (inclusive) as a string |
| `#repeat(symbol, min, max)#` | Expand symbol N times (space-separated), N is random in [min, max] |
| `#repeat(symbol, min, max, delim)#` | Same with custom delimiter; `"n"` = newline, `"nn"` = double newline, `"s"` = space |
| `#switch(memKey, val=>choice, ...)#` | Branch on memory value; `_` is default; choice may be a grammar symbol |
| `#map(memKey, val=>choice, ...)#` | Like switch but always returns a literal string, never a grammar reference |

## Built-in Transforms

| Name | Effect |
|---|---|
| `capitalize` | Uppercases the first character |
| `titlize` | Capitalizes every word |
| `toUpperCase` | Full uppercase |
| `toLowerCase` | Full lowercase |
| `pluralize` | English pluralization (handles `-y`, `-th`, `-ey`, `-x`, `-h` endings) |
| `a` | Prepends "a" or "an" based on vowel detection |
| `trim` | Strips leading/trailing whitespace |

## Adding Custom Functions and Transforms

```haxe
// Function: receives generator + args, returns string
Functions.set("myFunc", (gen:Generator, args:Array<String>) -> {
    return "result";
});

// Transform: String -> String
Transforms.set("myTransform", (s:String) -> s.split("").join("-"));
```
