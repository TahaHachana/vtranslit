# The `vtranslit` specification

`vtranslit` turns Unicode text into ASCII: `Crème Brûlée` → `Creme Brulee`. This
page is the single source of truth for what it does. When the code and this page
disagree, this page wins. The expected results live in
[`spec/vectors.json`](spec/vectors.json), and the tests load that file directly.

Every rule has an ID (`R1`…) and at least one vector with the same `rule`.

This is spec version **1**, for library version 0.1.

## Scope (v0.1)

| Range | Contents | Rule |
|-------|----------|------|
| U+0000–U+007F | ASCII | R2 |
| U+0080–U+009F | C1 control characters | R9 (unknown) |
| U+00A0–U+00BF | Latin-1 symbols | R8 |
| U+00C0–U+00FF | Latin-1 letters, plus `×` and `÷` | R4, R5, R8 |
| U+0100–U+017F | Latin Extended-A | R4, R5 |
| U+0300–U+036F | Combining Diacritical Marks | R10 (nothing) |
| everything else | Greek, Cyrillic, `ẞ`, `€`, emoji… | R11 (unknown) |

## The result of one rune

Every rune has exactly one of three results:

- **a mapping**: a non-empty ASCII string (`é` → `e`, `ß` → `ss`)
- **nothing**: the empty string; the rune is removed and never replaced (R12)
- **unknown**: no ASCII equivalent in this version; the caller decides (R11)

## Rules

**R1. The output is always ASCII.** Every byte of every result is below 0x80,
whatever the input (including invalid UTF-8) and whatever the options.
*Why:* this is the module's one promise. Callers use it to make filenames,
slugs and identifiers, and they must not have to check the result again.

**R2. ASCII passes through unchanged.** U+0000–U+007F map to themselves,
including control characters (NUL, TAB, LF, DEL). An empty string gives an empty
string. *Why:* the module transliterates, it doesn't sanitise. Removing controls
is a different job, and callers who want it can do it before or after.

**R3. Each rune is converted on its own, without context.** The result of
`to_ascii` is the results of its runes in order (R11 and R13 say what unknown
runes become). A rune's result never depends on its neighbours, the language or
the position in a word. *Why:* it makes `rune_to_ascii` and `to_ascii` agree,
keeps the implementation a table lookup, and makes every output explainable one
rune at a time. One consequence: `ŀ` (U+0140) and `l` + `·` both become `l.`,
so the two ways of writing Catalan `col·lecció` give the same result.

**R4. A letter with a canonical decomposition becomes its base letter.** For
U+00C0–U+017F, if the Unicode canonical decomposition (from `UnicodeData.txt`)
starts with an ASCII letter, the result is that letter: `é` → `e`, `Ç` → `C`,
`ő` → `o`, `ž` → `z`, `ÿ` → `y`. Case follows the source. *Why:* this is the rule
every reader expects ("remove the accent"), and it comes from Unicode data, not
from taste. Only compatibility decompositions (`<compat>`) are excluded: those
letters are in R5.

**R5. Letters without a canonical decomposition use this table.**

| Rune | Result | Rune | Result | Why |
|------|--------|------|--------|-----|
| `Æ` U+00C6 | `AE` | `æ` U+00E6 | `ae` | standard ligature spelling |
| `Ð` U+00D0 | `D` | `ð` U+00F0 | `d` | closest letter; Icelandic `dh` is language-specific |
| `Ø` U+00D8 | `O` | `ø` U+00F8 | `o` | the letter under the stroke |
| `Þ` U+00DE | `TH` | `þ` U+00FE | `th` | the conventional spelling everywhere (`Þór` → `Thor`) |
| | | `ß` U+00DF | `ss` | the official German replacement |
| `Đ` U+0110 | `D` | `đ` U+0111 | `d` | the letter under the stroke |
| `Ħ` U+0126 | `H` | `ħ` U+0127 | `h` | the letter under the stroke |
| | | `ı` U+0131 | `i` | dotless i is still an i |
| `Ĳ` U+0132 | `IJ` | `ĳ` U+0133 | `ij` | its compatibility decomposition |
| | | `ĸ` U+0138 | `q` | Greenlandic replaced kra with `q` in 1973 |
| `Ŀ` U+013F | `L.` | `ŀ` U+0140 | `l.` | `.` is the ASCII form of the middle dot (R8), see R3 |
| `Ł` U+0141 | `L` | `ł` U+0142 | `l` | the letter under the stroke |
| | | `ŉ` U+0149 | `'n` | its compatibility decomposition, with an ASCII apostrophe |
| `Ŋ` U+014A | `NG` | `ŋ` U+014B | `ng` | the sound and the usual spelling |
| `Œ` U+0152 | `OE` | `œ` U+0153 | `oe` | standard ligature spelling |
| `Ŧ` U+0166 | `T` | `ŧ` U+0167 | `t` | the letter under the stroke |
| | | `ſ` U+017F | `s` | long s is an s |

**R6. Multi-letter results follow the case of the source rune: an uppercase rune
gives an all-uppercase result.** `Æ` → `AE`, `Œ` → `OE`, `Þ` → `TH`, `Ĳ` → `IJ`,
`Ŋ` → `NG`. So `Ærøskøbing` → `AEroskobing` and `Æsir` → `AEsir`, not `Aesir`.
*Why:* title case (`Ae`) would need to look at the next rune, which R3 rules
out. All-uppercase is right for all-caps text, and readable in mixed text. The
Shipwright slug lowercases the result anyway, so it is unaffected.

**R7. The mapping is language-neutral.** `ä` → `a`, `ö` → `o`, `ü` → `u`,
`å` → `a`, never the German `ae`/`oe`/`ue` or the Scandinavian `aa`. So `Müller`
→ `Muller`. *Why:* a rune doesn't say which language it is written in. `ü` is
`ue` in German, but `u` in Turkish, Spanish, French and Hungarian. A
language-specific option is out of scope for v0.1. Callers who need German rules
can replace `ä`, `ö` and `ü` themselves before calling `to_ascii`.

**R8. Latin-1 symbols map only when they have an obvious ASCII spelling.**

| Rune | Result | Rune | Result |
|------|--------|------|--------|
| U+00A0 no-break space | ` ` (space) | `±` U+00B1 | `+-` |
| `¡` U+00A1 | `!` | `²` U+00B2 | `2` |
| `¦` U+00A6 | `\|` | `³` U+00B3 | `3` |
| `©` U+00A9 | `(C)` | `µ` U+00B5 | `u` |
| `ª` U+00AA | `a` | `·` U+00B7 | `.` |
| `«` U+00AB | `<<` | `¹` U+00B9 | `1` |
| U+00AD soft hyphen | nothing | `º` U+00BA | `o` |
| `®` U+00AE | `(R)` | `»` U+00BB | `>>` |
| `×` U+00D7 | `x` | `¼` U+00BC | `1/4` |
| `÷` U+00F7 | `/` | `½` U+00BD | `1/2` |
| | | `¾` U+00BE | `3/4` |
| | | `¿` U+00BF | `?` |

The other runes in U+00A0–U+00BF are **unknown**: `¢ £ ¤ ¥ § ¨ ¬ ¯ ° ´ ¶ ¸`.
*Why:* a currency sign or `§` has no ASCII spelling that keeps its meaning
(`£5` → `L5` would be wrong), so the caller decides. The soft hyphen is
invisible in normal text, so it disappears. Fractions have no surrounding
spaces, so `1½` becomes `11/2`; callers who care should handle `½` themselves.

**R9. C1 control characters (U+0080–U+009F) are unknown.** *Why:* they almost
never appear in real text. When they do, it usually means the text was decoded
with the wrong encoding, and dropping or flagging them is the caller's call.

**R10. Combining marks (U+0300–U+036F) map to nothing, wherever they are.**
`e` + U+0301 → `e`, the same as `é` → `e`. A mark at the start of the string or
after an unknown rune is also removed. *Why:* in decomposed text the mark is the
accent R4 removes, so both forms give the same result. Removing marks
everywhere follows from R3 (no context). Marks outside this block (U+1AB0…,
U+1DC0…, U+20D0…, U+FE20…) are unknown in v0.1.

**R11. Every rune not covered by R2–R10 is unknown.** By default `to_ascii`
drops unknown runes. `to_ascii_replace` puts the replacement string in place of
**each** unknown rune, so `Ελλάδα` with `?` gives six `?`. A rune is one code
point: an emoji with a skin-tone modifier is two unknowns. *Why:* dropping is
the safe default for slugs and filenames. Replacing makes the loss visible,
which matters for logs and debugging.

**R12. "Nothing" is not "unknown".** The soft hyphen (U+00AD) and combining
marks (R10) are removed even when a replacement is set. *Why:* they are known,
and their ASCII form is genuinely empty. Replacing them would turn `é` written
as `e` + U+0301 into `e?`.

**R13. Invalid UTF-8: each byte that is not part of a well-formed UTF-8
sequence is one unknown.** "Well-formed" follows Unicode §3.9, Table 3-7, so
overlong forms (`C0 AF`), encoded surrogates (`ED A0 80`), code points above
U+10FFFF, truncated sequences (`E2 82`) and stray continuation bytes are all
invalid. Each of their bytes is one unknown: dropped by `to_ascii`, replaced
once per byte by `to_ascii_replace`. A valid sequence after an invalid byte is
decoded normally. *Why:* V strings can hold any bytes, and R1 must still hold.
One unknown per byte is the simplest rule to implement and to test. (Unicode's
"maximal subpart" practice would give one `?` for `E2 82`; we choose
simplicity.)

**R14. The replacement must be ASCII.** `to_ascii_replace` returns an error if
the replacement contains any byte of 0x80 or above. It may be empty (the same
as `to_ascii`) or longer than one character (`[?]`). *Why:* a non-ASCII
replacement would break R1. An error says this clearly, rather than silently
transliterating or dropping the replacement.

**R15. `rune_to_ascii` gives the result of one rune.** It returns the mapping,
`''` for nothing, and none for unknown. A value that isn't a Unicode scalar
value (negative, a surrogate U+D800–U+DFFF, or above U+10FFFF) is unknown.
*Why:* `?string` already has two states, and `''` versus none is exactly the
"nothing" versus "unknown" distinction of R12.

## API

```v
module vtranslit

// to_ascii transliterates `s` to ASCII. Unknown runes are dropped.
pub fn to_ascii(s string) string

// to_ascii_replace transliterates `s` to ASCII and puts `replacement` in place
// of each unknown rune or invalid byte. It returns an error if `replacement`
// isn't ASCII.
pub fn to_ascii_replace(s string, replacement string) !string

// rune_to_ascii returns the ASCII form of `r`: a non-empty string, '' if `r`
// maps to nothing, or none if `r` is unknown.
pub fn rune_to_ascii(r rune) ?string
```

No other public functions, types or constants. The module never panics on any
input.

## Stability and versions

- **Breaking change:** changing an existing mapping or "nothing" result (for
  example `Þ` → `Th`), changing an API signature, or changing how unknown runes
  or invalid bytes are counted. After 1.0 this is a major version. Before 1.0
  it is a minor version (0.1 → 0.2), listed under **Breaking** in the
  CHANGELOG.
- **Not breaking:** making an unknown rune known (a new range, such as Greek
  in v0.2). That is a minor version. Callers must not rely on a rune staying
  unknown.
- **Bug fix:** output that breaks this spec (non-ASCII output, a panic, a
  result that differs from a vector) is a patch version.
- `spec_version` in `vectors.json` goes up whenever an existing expected value
  changes. Adding cases doesn't change it.

## Test vectors

[`spec/vectors.json`](spec/vectors.json) has three parts:

- `cases`: whole strings. Each has a `name`, a `rule`, the `expected` result,
  and the input as either `input` (a UTF-8 string) or `input_hex` (raw bytes in
  hex, for R13). With `options.replacement`, the case calls
  `to_ascii_replace`; without it, `to_ascii`.
- `runes`: `rune_to_ascii` for **every** code point from U+0000 to U+017F and
  U+0300 to U+036F, plus a few unknowns and invalid values. Each has `cp`
  (`"U+00E9"`), a `rule`, and either `expected` (possibly `""`) or
  `"unknown": true`.
- `invalid_replacements`: replacements that `to_ascii_replace` must reject.

Invisible characters (controls, the no-break space, the soft hyphen and
combining marks) are written as `\u` escapes, and everything else as UTF-8. The
four Shipwright slug cases (`Crème Brûlée`, `Straße`, `Ærøskøbing`, `Łódź`) are
included, and their lowercased results match Shipwright's slug vectors.

## Implementation notes (not normative)

- **Tables.** One lookup covers R2–R10: ASCII returns itself, U+0300–U+036F
  returns `''`, and U+0080–U+017F index a 256-entry table of strings, with a
  marker for unknown. The `runes` vectors list every entry of that table, so
  they can be checked one by one.
- **Decoding.** Decode UTF-8 yourself, or check how `string.runes()` and
  `utf8` functions handle invalid bytes before you rely on them. The R13
  vectors catch the difference.
- **Building the result.** `strings.new_builder` with a capacity of `s.len`
  avoids most reallocations: the result is usually about as long as the input.
- **Loading vectors.** `json.decode` into structs works if `expected` is a
  plain `string` field and `unknown` is a `bool`, which is why `null` isn't
  used. Decode `input_hex` with `hex.decode` from `encoding.hex`.
