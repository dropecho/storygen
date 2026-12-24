# Project Todos

## Tests

### T4 — Add a `pluralize` test for words ending in `s`
**File:** `test/storygen/Transforms_Tests.hx`
"glass" currently produces "glasss". Add the test together with the fix.

### T6 — Add a test that the seed `runAdvanced` returns replays its output
**File:** `test/storygen/Generator_Tests.hx`
Passing `GeneratorOutput.seed` back in hashes it again, so the output differs. Add the test together with the fix.

## Refactoring

### R1 — `Token` parses with five separate `EReg.match()` calls, each scanning from scratch
**File:** `src/dropecho/storygen/Token.hx`
Each `check*` method runs its own regex match and stores state in instance vars. The parsing order is correct, but the approach is fragile (regex state depends on match order) and harder to follow than a single structured parse. Consider a single-pass parse or at minimum grouping the calls to make the dependency chain explicit.

### R2 — `switchFunc` and `mapFunc` repeat the same lookup
**File:** `src/dropecho/storygen/Functions.hx:49-95`
Both build the same `StringMap` from the `key=>value` arguments, look up the remembered value and fall back to `_`, then `""`. The one difference is that `switchFunc` wraps a result that names a grammar symbol in `#...#`. They should share one lookup helper, keeping that difference.
