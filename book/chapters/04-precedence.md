# {{c:id00400}}

*Wart solved: C's broken operator precedence (`a & b == c`, `1 << 14 + 256`, `a < b < c`, `if (x = 5)`, and `^` squandered on XOR) (Wart #11).*

If C4 has a crown jewel, this precedence ladder is it.

## {{s:id04001}}

Every C programmer eventually writes `if (flags & MASK == MASK)` and burns an hour discovering that C parsed it as `flags & (MASK == MASK)`. Every kernel programmer eventually writes `1 << shift + 1` and gets `1 << (shift + 1)` instead of `(1 << shift) + 1`. Dennis Ritchie himself explained why it happened: in early B, `&` and `|` served double duty for both bitwise masking and logical `if` conditions before `&&` and `||` existed, so `&` got anchored *below* `==`. Once `&&` and `||` were added, too much C code already existed to fix the table.

When we excavated the actual compiler source trees across Research Unix (V4, V5, V6, V7, 32V, and System III) in August 2026, we uncovered an even deeper historical wrinkle:
- Ritchie's PDP-11 `opdope[]` tables (`c05.c`) in V4, V5, V6, and V7 (1974 through 1979) are byte-for-byte identical in precedence, and they put **`|` and `^` at the exact same precedence level (15)**, left-associative! In V4 through V7 C, `a | b ^ c` parsed as `(a | b) ^ c`, not ANSI C's `a | (b ^ c)`.
- Steve Johnson's `pcc` in 32V (1979, `cgram.y`) split `|` and `^` into separate tiers.
- **System III (1980) shipped both compilers in the same release** (PDP-11 `c05.c` co-equal vs. VAX `cgram.y` split). The exact same expression `a | b ^ c` parsed two different ways depending on target CPU.

C's precedence table was never a monument of mathematical inevitability; it was a series of 1970s accidents frozen in amber. C4 rebuilds it from first principles.

## {{s:id04002}}

From tightest (Tier 1) to loosest (Tier 15):

| Tier | Role | Operators (ASCII / Unicode) | Assoc | Key Semantics |
|---|---|---|---|---|
| 1 | **Postfix** | `f(...)`, `a[...]`, `.field`, `as T`, `x++`, `x--` | Left | `?` reserved for `tunion` error-prop |
| 2 | **Unary (ALL tight)** | `~`/`¬`, `not`, `@`, `!`, `-`, `+`, `++x`, `--x` | Right | **Position B:** every unary binds tighter than every binary op |
| 3 | **Exponent** | `^` | **Right** | `a^b^c = a^(b^c)`; typed `facet_pow*`, never `pow()` |
| 4 | **Shift (base-2 exp)** | `<<` `>>` | Left | Sits at exponent tier, above `*` (`x << n = x * 2^n`) |
| 5 | **Multiplicative** | `*` `/` `%` | Left | Linear scaling |
| 6 | **Additive** | `+` `-` | Left | Offset; `x - y` semantically `x + (-y)` |
| 7 | **Bitwise AND** | `&` | Left | Boolean-ring product (1/4 true) |
| 8 | **Bitwise XOR** | `&|` / `⊕` (U+2295) | Left | Boolean-ring sum mod 2 (2/4 true) |
| 9 | **Bitwise OR** | `|` | Left | Boolean-ring join (3/4 true) |
| 10 | **Range** | `..` (inclusive), `...` (exclusive) | Non-assoc | `0..255` includes `255` |
| 11 | **Comparison** | `=` `<>`/`≠` `<` `<=`/`≤` `>` `>=`/`≥` `in` | **Chain** | Value-to-boolean seam; middle evaluated once |
| 12 | **Logical AND** | `and` | Left | Word-only, short-circuit, boolean product |
| 13 | **Logical XOR** | `xor` | Left | Word-only, evaluates both operands, boolean sum |
| 14 | **Logical OR** | `or` | Left | Word-only, short-circuit, boolean join |
| 15 | **Assignment & Mini-Folds** | `:=`/`←`, `+= -= *= /= %= <<= >>= ^= &= |= &|=` | **Right** | Expression yielding value; multi-arg `x += a, b, c` |

## {{s:id04003}}

The entire table obeys one monotonic scaling and selectivity gradient: the harder an operation scales or narrows a value, the tighter it binds. Niklaus Wirth started this gradient in Pascal (placing `and` at multiply and `or` at add); C4 finishes Pascal's gradient into three cleanly stacked bands (integer, bitwise, logical) with comparison sitting at the seam where values become booleans.

Two surgical moves relative to C (lifting `<<`/`>>` above `*`, and dropping comparison below `|`) dissolve the infamous `&` paradox in one stroke. Consider the two classic systems idioms that fought each other under C's table:
- Pointer alignment: `base + offset & ALIGN_MASK` wants `&` **looser** than `+`.
- Bit-flag test: `status & READY = READY` wants `&` **tighter** than `=`.

By seating the bitwise band **below `+ -` and above comparison**, both idioms parse cleanly with zero parentheses:

```c4
let aligned usize := base + offset & ~7;       // (base + offset) & (~7)
let ready   bool  := status & READY = READY;   // (status & READY) = READY
let mask    u32   := 1 << 4 + 1;               // (1 << 4) + 1 = 17
let ok      bool  := 0 <= idx < len and ready; // ((0 <= idx) and (idx < len)) and ready
```

## {{s:id04004}}

Early drafts of the ladder tried making bitwise `& ^ |` and logical `and xor or` flat co-equal tiers, until a single real-world test (`if admin or active and verified`) proved that human readers expect `and` to bind tighter than `or`. Ordering both bands identically reveals a clean repeating algebraic motif (Boolean ring / GF(2)):
1. **Product** (`&`, `and`): distributes over sum; true for 1/4 of input pairs (tightest).
2. **Sum mod 2** (`&|`, `xor`): carry-free addition; true for 2/4 of input pairs.
3. **Lattice join** (`|`, `or`): broadest combiner; true for 3/4 of input pairs (loosest).

Bitwise operators are strictly **sigils** (`&`, `&|`, `|`, `~`); logical operators are strictly **words** (`and`, `xor`, `or`, `not`). Because `&` and `and` sit six rungs apart, they never look like one-character typos of each other. Unicode lookalikes `∧` and `∨` were deliberately dropped so `∧` never gets confused with `^`.

## {{s:id04005}}

C squandered `^` on bitwise XOR, leaving systems programmers without an exponent operator and breaking every math textbook convention from ALGOL 60, BASIC, TeX, Knuth, and Iverson's J. C4 reclaims `^` for right-associative exponentiation (`2^3^4 = 2^(3^4)`). Bitwise XOR moves to `⊕` (U+2295) with ASCII digraph `&|`, directly recalling the Boolean identity `A ⊕ B = (A ∧ ¬B) ∨ (¬A ∧ B)`.

Building the expression parser uncovered a critical lowering rule: **`^` must never lower to C's `pow()`.** C's `pow()` returns `double`, which immediately breaks `a | b ^ c` in the bitwise band (the exact place powers of two live). C4 lowers `^` to typed helpers (`facet_powi`, `facet_powu`, `facet_powf`, `facet_pow`) with `_Generic` fallback only for untyped expressions.

## {{s:id04006}}

`x << n` is literally `x * 2^n`, base-2 exponentiation. Seating `<<` and `>>` right beneath `^` and above `*` (Algol W is its closest historical ancestor) places shifts where their mathematics actually lives.

Hardware honesty requires one explicit caveat: on signed negative integers, arithmetic right shift rounds toward negative infinity (`(-7) >> 1 = -4`), whereas integer division truncates toward zero (`(-7) / 2 = -3`). They agree on all non-negative values and differ by one on odd negatives.

## {{s:id04007}}

What does `-3^2` evaluate to? After testing both options (first making `-2^2` a parse error, then briefly testing additive-tier `-` where `-3^2 = -9`), C4 settled decisively on **Position B: all unary operators bind tightly at Tier 2**, including unary `-` and `+`:

```c4
-3^2    // (-3)^2 = 9   (write -(3^2) or 0 - 3^2 for -9)
-a >> b // (-a) >> b    (matches C!)
x - 3   // binary subtraction (identical to x-3; zero whitespace sensitivity)
```

Two arguments closed the debate:
1. **The trit intuition:** In balanced ternary, the digits are `{-1, 0, +1}`. Negative three (`-3`) is a single atomic value carrying its own sign, not a detached multiplication by `-1` waiting to float above an exponent. Excel and Google Sheets got this right where Python, C, and Fortran pulled the sign off the operand.
2. **The `-a >> b` discovery:** During `faceparser` testing, additive-tier unary minus silently parsed `-a >> b` as `-(a >> b)`, diverging from C's `(-a) >> b` on every negative odd integer (`-(7 >> 1) = -3` vs. `(-7) >> 1 = -4`). Tight unary binding guarantees `-a >> b` matches C, while syntactic position already distinguishes infix `-` (following a complete operand) from prefix `-` (no left operand) without any whitespace-sensitive parsing rules.

## {{s:id04008}}

Four hardware-honest identities unify the entire ladder:
1. `shift` is base-2 exponentiation (one rung below `^`).
2. `x - y` is semantically `x + (-y)` (a two's-complement adder with a single control line, so subtraction derives its `wrap`/`sat`/`trap` overflow behavior from `+` with one rule instead of two).
3. `bitwise op` is the logical op applied per bit in parallel.
4. `~x` and `not x` are XOR with all-ones of target width (N bits for `~`, or 1 bit after OR-reduce for `not`).

## {{s:id04009}}

- **Chainable comparisons:** Humans read `a < b < c` by mentally doubling `b` and inserting `and`. C4 desugars `a < b < c` to `(a < b) and (b < c)` with `b` evaluated **exactly once**, so `0 <= next_byte() < 128` calls `next_byte()` once.
- **Assignment as a right-associative fold:** `:=` is the identity element (plain replacement); `x op= e` is the two-element mini-fold `x := fold(op, x, e)`; and multi-argument `x += a, b, c` is `x := fold(+, x, a, b, c)`. Because compound assignment derives from the base operator, C4 automatically gains `^=` (exponent-assign) and `&|=` (xor-assign). Compound assignment is strictly `op=`, never V6 C's deprecated `=op`: **`x =- 4` is a hard syntax error** (neither `x = -4` nor `x -= 4`).

## {{s:id04010}}

Across all 196 ordered binary operator pairs, 61 pairs diverge between C and C4 (22 from reclaiming `^` alone). Independently, the mathematical language **PARI/GP** reached many of the same design calls: lifting `<<`/`>>` above `+`, making `^` right-associative, making assignment an expression, and pairing `<>` with `/=`. C4 improves on GP by forbidding silent lvalue regrouping (`1 + x = 1` becoming `1 + (x = 1)`), binding unary `-` tightly, placing bitwise operators above comparison, and chaining comparisons.

To validate the ladder on real code rather than opinion, Project Facet designed **The Bracketizer**: a CST tool that fully parenthesizes real C corpora (starting with Research Unix V4 through V7) under both C's table and C4's table, counting redundant parentheses and surfacing every single expression where the two tables disagree.
