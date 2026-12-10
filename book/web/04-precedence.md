<!-- web-nav-top -->
[← Chapter 3](03-representation.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 5 →](05-syntax-niceties.html)

---
<!-- /web-nav-top -->

# Chapter 4

*Wart solved: C's broken operator precedence (`a & b == c`, `1 << 14 + 256`, `a < b < c`, `if (x = 5)`, and `^` squandered on XOR) (Wart #11).*

If C4 has a crown jewel, this precedence ladder is it.

## §4.1

Every C programmer eventually writes `if (flags & MASK == MASK)` and burns an hour discovering that C parsed it as `flags & (MASK == MASK)`. Every kernel programmer eventually writes `1 << shift + 1` and gets `1 << (shift + 1)` instead of `(1 << shift) + 1`. Dennis Ritchie himself explained why it happened: in early B, `&` and `|` served double duty for both bitwise masking and logical `if` conditions before `&&` and `||` existed, so `&` got anchored *below* `==`. Once `&&` and `||` arrived, millions of lines of C already existed, and the accident hardened into fifty years of bug reports.

When we excavated the actual compiler source trees across Research Unix (V4, V5, V6, V7, 32V, and System III) in August 2026, we uncovered an even more startling historical fact:
- Ritchie's PDP-11 `opdope[]` tables (`c05.c`) in V4, V5, V6, and V7 (1974 through 1979) are byte-for-byte identical in precedence, and they put **`|` and `^` at the exact same precedence level (15)**, left-associative. In V4 through V7 C, `a | b ^ c` parsed as `(a | b) ^ c`, not ANSI C's `a | (b ^ c)`.
- Steve Johnson's `pcc` in 32V (1979, `cgram.y`) split `|` and `^` into separate tiers.
- **System III (1980) shipped both compilers in the same OS release** (PDP-11 `c05.c` co-equal `017161` vs. VAX `cgram.y` split). The exact same expression `a | b ^ c` parsed two different ways depending on target CPU.

C's precedence table was never a monument of mathematical necessity. It was a stack of 1970s accidents frozen in amber. C4 replaces it with a single, transparent rule anyone who has finished high school math can reconstruct from memory.

## §4.2

The first design rule of C4's precedence ladder is simple: **anyone who has taken high school math already knows the upper half of the table.**

Every twelve-year-old learns **BEDMAS**: Brackets, Exponents, Division and Multiplication, Addition and Subtraction. You do not relitigate what every human being learned in school. When an early draft of Project Facet considered the Zig and Pony "parenthesize-to-mix" approach (making mixed shifts and arithmetic a compile error), that rule was rejected on the spot: *high school BEDMAS stays intact.*

From BEDMAS, the entire C4 ladder grew in three natural steps:
1. **BEDMAS to BERLDMAS:** Insert Right shift (`>>`) and Left shift (`<<`) right at the Exponent rung, above Division and Multiplication, because shifting by `n` *is* scaling by `2^n` (base-2 exponentiation). Just as `D` and `M` in BEDMAS are co-equal left-to-right (not all divisions before all multiplications), `R` and `L` (`>>` and `<<`) are co-equal left-to-right.
   - Note the one subtle edge case tested during the chronicle: `a * b << c` gives the same result whether shift sits above or alongside `*`, whereas `a / b << c` diverges (`10 / 3 << 1` is `10 / 6 = 1` when shift is above `/`, vs. `3 << 1 = 6` when co-equal). Placing shift strictly above `* / %` won because the monotonic scaling gradient (`Exponent > Shift > Multiply > Add`) stays unbroken.
   - We also tested and explicitly discarded the heuristic *"least expected usage gets tighter precedence."* Bitwise `&` disproved it immediately: alignment (`base + offset & MASK`) wants `&` looser than `+`, while flag testing (`x & FLAG = FLAG`) wants `&` tighter than `=`. Semantic grouping consistency, not rarity, governs the table.
2. **BERLDMAS to BERLDMASAXOE:** Extend the exact same downward descent below `+ -` into the bitwise operators (`&`, `&|`/`⊕`, `|`), which are carry-free, bit-local restrictions of arithmetic, and seat comparison (`=`, `<>`, `<`, `<=`, `>`, `>=`) beneath them as the predicate seam.
3. **BERLDMASAXOE to BERLDMASAXOCL:** Seat the keyword boolean combinators (`and`, `xor`, `or`) at the floor below comparison, where they consume the booleans that comparisons produce.

You never have to memorize the acronym, because the shape *is* the mnemonic: **high school BEDMAS on top, carry-free bitwise product/sum/join underneath, comparison at the value-to-boolean seam, and boolean product/sum/join at the floor.**

## §4.3

From tightest (Tier 1) to loosest (Tier 15):

| Tier | Role | Operators (ASCII / Unicode) | Assoc | Key Semantics |
|---|---|---|---|---|
| 1 | **Postfix** | `f(...)`, `a[...]`, `.field`, `as T`, `x++`, `x--` | Left | `?` reserved for `tunion` error-prop |
| 2 | **Unary (ALL tight)** | `~`/`¬`, `not`, `@`, `!`, `-`, `+`, `++x`, `--x` | Right | **Position B:** every unary binds tighter than every binary op |
| 3 | **Exponent** | `^` | **Right** | `a^b^c = a^(b^c)`; typed `facet_pow*`, never `pow()` |
| 4 | **Shift (base-2 exp)** | `<<` `>>` | Left | Exponent tier, above `*` (`x << n = x * 2^n`) |
| 5 | **Multiplicative** | `*` `/` `%` | Left | Linear scaling (co-tier, L to R) |
| 6 | **Additive** | `+` `-` | Left | Offset (co-tier, L to R); `x - y` is `x + (-y)` |
| 7 | **Bitwise AND** | `&` | Left | Boolean-ring product (1/4 true) |
| 8 | **Bitwise XOR** | `&|` / `⊕` (U+2295) | Left | Boolean-ring sum mod 2 (2/4 true) |
| 9 | **Bitwise OR** | `|` | Left | Boolean-ring join (3/4 true) |
| 10 | **Range** | `..` (inclusive), `...` (exclusive) | Non-assoc | `0..255` includes `255` |
| 11 | **Comparison** | `=` `<>`/`≠` `<` `<=`/`≤` `>` `>=`/`≥` `in` | **Chain** | Value-to-boolean seam; middle evaluated once |
| 12 | **Logical AND** | `and` | Left | Word-only, short-circuit, boolean product |
| 13 | **Logical XOR** | `xor` | Left | Word-only, evaluates both operands, boolean sum |
| 14 | **Logical OR** | `or` | Left | Word-only, short-circuit, boolean join |
| 15 | **Assignment & Mini-Folds** | `:=`/`←`, `+= -= *= /= %= <<= >>= ^= &= |= &|=` | **Right** | Expression yielding value; multi-arg `x += a, b, c` |

## §4.4

Niklaus Wirth started this gradient in Pascal (putting `and` at multiply and `or` at add); C4 finishes Pascal's gradient across all three arithmetic bands.

Two surgical moves relative to C (lifting `<<` and `>>` above `*`, and dropping comparison below `|`) dissolve the infamous `&` paradox in one stroke:
- Alignment (`base + offset & ~7`) needs `&` **looser** than `+`.
- Flag testing (`status & READY = READY`) needs `&` **tighter** than `=`.

C satisfied neither cleanly because it wedged `==` right in the middle between `+` and `&`. By placing the entire bitwise band **below `+ -` and above comparison**, C4 satisfies both idioms simultaneously with zero parentheses:

```c4
let aligned usize := base + offset & ~7;       // (base + offset) & (~7)
let ready   bool  := status & READY = READY;   // (status & READY) = READY
let mask    u32   := 1 << 4 + 1;               // (1 << 4) + 1 = 17
let ok      bool  := 0 <= idx < len and ready; // ((0 <= idx) and (idx < len)) and ready
```

## §4.5

Early drafts tried leaving bitwise `& ^ |` and logical `and xor or` as flat co-equal tiers until a single real condition (`if admin or active and verified`) proved that every reader expects `and` to bind tighter than `or`. Ordering both bands identically exposes the repeating Boolean-ring (GF(2)) motif:
1. **Product** (`&`, `and`): distributes over sum; true for 1 of 4 input pairs (tightest).
2. **Sum mod 2** (`&|`, `xor`): carry-free addition; true for 2 of 4 input pairs.
3. **Lattice join** (`|`, `or`): broadest combiner, `a ⊕ b ⊕ (a & b)`; true for 3 of 4 input pairs (loosest).

Bitwise operators are strictly **sigils** (`&`, `&|`, `|`, `~`); logical operators are strictly **words** (`and`, `xor`, `or`, `not`). Because `&` and `and` sit six tiers apart, they never look like one-character typos of each other (unlike C's `&` vs. `&&`). Unicode lookalikes `∧` and `∨` were deliberately excluded so `∧` can never be misread as `^`.

## §4.6

C squandered `^` on bitwise XOR, breaking the notation shared by ALGOL 60, BASIC, TeX, Knuth, and Iverson's J. C4 reclaims `^` for right-associative exponentiation (`2^3^4 = 2^(3^4)`). Bitwise XOR moves to `⊕` (U+2295) with ASCII digraph `&|`, motivated directly by the Boolean identity `A ⊕ B = (A ∧ ¬B) ∨ (¬A ∧ B)`.

Building the expression parser surfaced a critical lowering trap: **`^` must never lower to C's `pow()`.** Because `pow()` returns `double`, `flags | 2 ^ bit_pos` immediately fails to compile in C's bitwise band (the exact place powers of two are used). C4 lowers `^` to typed helpers (`facet_powi`, `facet_powu`, `facet_powf`, `facet_pow`) with `_Generic` fallback only for untyped identifiers.

## §4.7

`x << n` is literally `x * 2^n`, base-2 exponentiation folded into a scale. Almost no mainstream language seats shift this high: Python has `**` near the top yet still drops `<<` and `>>` below `+` like C; Lua puts `^` at the top and drops shift; Go and Nim lift shift only to `*`; Algol W (which put shift above `*`) is C4's closest historical ancestor.

One hardware honesty caveat belongs explicitly in the spec: on signed negative integers, arithmetic right shift rounds toward negative infinity (`(-7) >> 1 = -4`), whereas integer division truncates toward zero (`(-7) / 2 = -3`).

## §4.8

What does `-3^2` mean? After testing both alternatives (initially making `-2^2` a parse error, then briefly trying additive-tier `-` where `-3^2 = -9`), C4 settled decisively on **Position B: all unary operators bind tightly at Tier 2**, including unary `-` and `+`:

```c4
-3^2    // (-3)^2 = 9   (write -(3^2) or 0 - 3^2 for -9)
-a >> b // (-a) >> b    (matches C!)
x - 3   // binary subtraction (identical to x-3; no whitespace sensitivity)
```

Two proofs settled the debate permanently:
1. **The trit intuition:** In balanced ternary, the digits are literally `{-1, 0, +1}`. Negative three (`-3`) is one atomic value carrying its own sign, just as `i` in complex numbers stands atomically for `sqrt(-1)`. Excel and Google Sheets got `-3^2 = 9` right. Python, C++, Fortran, Julia, Lua, and Wolfram Alpha defended `-9` by rewriting negation as multiplication by `-1` (`-1 * 3^2`), letting multiplication's precedence drag the sign right off its operand.
2. **The `-a >> b` killer bug:** During `faceparser` testing, putting unary `-` at the additive tier silently parsed `-a >> b` as `-(a >> b)`, diverging from C's `(-a) >> b` on every odd negative integer (`-(7 >> 1) = -3` vs. `(-7) >> 1 = -4`). Tight unary binding guarantees `-a >> b` matches C, while syntactic position already separates infix subtraction (after a complete operand) from prefix negation (no left operand) with zero whitespace sensitivity.

## §4.9

Four hardware-honest identities unify the ladder:
1. `shift` is base-2 exponentiation (one rung below `^`).
2. `x - y` is semantically `x + (-y)` (a two's-complement adder has one control line, not a separate subtractor; subtraction inherits `+`'s `wrap`/`sat`/`trap` overflow behavior automatically).
3. `bitwise op` is the logical op applied per bit in parallel.
4. `~x` and `not x` are XOR with all-ones of target width (N bits for `~`, or 1 bit after OR-reduce for `not`).

A companion standing principle governs any future operator addition: **no silent grouping where reasonable readers disagree.** If two readings each carry real intellectual weight and neither the gradient nor hardware identity decides between them, the parser refuses to guess silently and requires parentheses.

## §4.10

- **Chainable comparisons:** Humans read `a < b < c` by mentally doubling `b` and inserting `and`. C4 desugars `a < b < c` to `(a < b) and (b < c)` with `b` evaluated **exactly once**, so `0 <= next_byte() < 128` calls `next_byte()` once.
- **Assignment as a right-associative fold:** `:=` is the identity element (plain replacement); `x op= e` is the two-element mini-fold `x := fold(op, x, e)`; and multi-argument `x += a, b, c` is `x := fold(+, x, a, b, c)` (useful for sums and checksum XOR folds like `crc &|= b0, b1, b2, b3`). Compound assignment derives cleanly from the base operator, giving C4 `^=` (exponent-assign) and `&|=` (xor-assign). Compound assignment is strictly `op=`, never V6 C's deprecated `=op`: **`x =- 4` is a hard syntax error.**

## §4.11

The fastest way to see why C4's ladder matters is to line up the everyday expressions that break or look absurd in other languages, side by side with C4.

### 1. Shift vs. Addition (`1 << 2 + 3` and Scaled Array Indexing)
```c
// C and Python: shift sits BELOW addition!
1 << 2 + 3            // parses as 1 << (2 + 3) = 32  (almost never intended)
addr + index << 2     // parses as (addr + index) << 2 (corrupts pointer math!)
```
```c4
// C4 (BERLDMAS): shift is base-2 scaling, above multiply and add
1 << 2 + 3            // (1 << 2) + 3 = 7
addr + index << 2     // addr + (index << 2)  (exact 4-byte element offset!)
```

### 2. Bitwise Mask vs. Equality (`x & 1 == 0` / `x & FLAG == FLAG`)
```c
// C, C++, Java, Go (equality): & sits BELOW ==!
if (x & 1 == 0)       // parses as x & (1 == 0) -> x & 0 -> ALWAYS ZERO (dead branch!)
if (x & FLAG == FLAG) // parses as x & (FLAG == FLAG) -> x & 1 (tests bit 0, not FLAG!)
```
```c4
// C4: bitwise sits above comparison
if (x & 1 = 0)        // (x & 1) = 0          (even check!)
if (x & FLAG = FLAG)  // (x & FLAG) = FLAG    (exact flag test!)
```

### 3. Alignment Masking vs. Flag Testing (Why Both Work Together)
```c
// C forces ugly parentheses on EVERY flag test AND cannot solve alignment + test cleanly
if (((base + offset) & ALIGN_MASK) == 0) { ... }
```
```c4
// C4: arithmetic > bitwise > comparison solves BOTH idioms with zero parentheses
if (base + offset & ALIGN_MASK = 0) { ... }
// parses as ((base + offset) & ALIGN_MASK) = 0
```

### 4. Bitwise Sum-of-Products (`a & b | c & d`)
```ada
-- Ada makes bitwise operators co-equal and refuses to compile without parens:
X := A and B or C and D;  -- COMPILE ERROR in Ada
```
```c4
// C4 follows Boolean-ring algebra (product & tighter than join |)
let x u32 := a & b | c & d;  // (a & b) | (c & d), matching a*b + c*d
```

### 5. Historic Unix `|` vs. `^` Schizophrenia (`a | b ^ c`)
```c
// Research Unix V4, V5, V6, V7 PDP-11 cc (opdope[] prec 15 co-equal):
a | b ^ c   // parsed as (a | b) ^ c

// Research Unix 32V / VAX pcc (and ANSI C):
a | b ^ c   // parsed as a | (b ^ c)
// System III shipped BOTH compilers in 1980!
```
```c4
// C4: uniform & > &|/⊕ > | everywhere, and ^ is exponentiation
a | b &| c  // a | (b &| c)  (identical on every CPU and era)
```

### 6. Exponentiation Composing With Bitwise (`flags | 2 ^ bit_pos`)
```c
// C: ^ is XOR (WRONG!), and pow() returns double so bitwise OR fails to compile!
uint32_t m = flags | (2 ^ bit_pos);       // BUG: XORs 2 with bit_pos!
uint32_t m = flags | pow(2, bit_pos);     // COMPILE ERROR: double operand to |!
```
```c4
// C4: ^ is integer-typed exponentiation, above shift and bitwise
let m u32 := flags | 2 ^ bit_pos;         // flags | facet_powu(2, bit_pos)
```

### 7. Chained Range Comparisons (`0 <= x <= 100`)
```c
// C, C++, Java, and PARI/GP:
if (0 <= x <= 100)    // parses as (0 <= x) <= 100 -> (0 or 1) <= 100 -> ALWAYS TRUE!
                      // Even for x = 999999, C silently says true!
```
```c4
// C4: chains cleanly with middle term evaluated ONCE
if (0 <= x <= 100)            // (0 <= x) and (x <= 100)
if (0 <= next_byte() < 128)   // calls next_byte() once, checks both bounds
```

### 8. Logical `and` Tighter Than `or`, Below Comparison
```c4
// Producers (comparison) bind tighter than consumers (logical keywords):
if (0 <= x and x <= 100)          // (0 <= x) and (x <= 100)
if (admin or active and verified) // admin or (active and verified)
// Compare what happens if `and` bound tighter than `<=`:
// 0 <= (x and x) <= 100 (nonsense!)
```

### 9. Assignment vs. Equality and the R `<-` Hazard
```c
// C: silent assignment inside a condition
if (x = 5) { ... }    // overwrites x with 5 and enters branch unconditionally!
```
```r
# R: one space completely changes the meaning of the operator
x <- 1                # assigns 1 to x
x < -1                # tests whether x is less than negative 1!
```
```c4
// C4: = is equality ONLY; := is assignment (and still an expression!)
if (x = 5) { ... }                   // equality test, never mutates x
while (line := read_line()) <> null  // explicit assign-and-test, impossible to misread
```

### 10. Tight Unary Minus (`-3^2` and `-a >> b`)
```python
# Python, C++, Fortran, Julia, Wolfram Alpha:
-3**2                 # parses as -(3**2) = -9 (drags the minus sign off the 3!)
```
```c
// What happens if you put unary - at the additive tier in a systems language:
// Additive-tier unary:  -7 >> 1  -> -(7 >> 1)  = -3  (WRONG vs C!)
// C and hardware ASR:   -7 >> 1  -> (-7) >> 1  = -4  (floor toward -infinity!)
```
```c4
// C4 (Position B / Excel & Trit Ruling): ALL unaries bind tight at Tier 2
let sq  i64 := -3^2;     // (-3)^2 = 9   (write -(3^2) or 0 - 3^2 for -9)
let asr i32 := -7 >> 1;  // (-7) >> 1 = -4 (matches C and hardware!)
let sub i32 := x - 3;    // binary subtraction (same as x-3, no whitespace trick)
```

### 11. Tight Unary `not` and `~` (Guarded by Strong Types)
```c4
let masked u32 := ~a & mask;   // (~a) & mask (all unaries bind tight)
// What about `not a = b`?
// Parses as `(not a) = b`. If `b` is an integer, strong typing emits an immediate
// compile error asking for `not (a = b)`, keeping every unary on one uniform tier.
```

### 12. Subtraction Inheriting Overflow From Addition
```c4
let a u8 wrap := 5;
let b u8 wrap := a - 7;   // 5 + (-7) = 5 + 249 = 254 (mod 256)

let c u8 trap := 5;
let d u8 trap := c - 7;   // traps on the exact same addition overflow rule!
```

### 13. Refusing Silent Lvalue Regrouping and V6 `=op`
```c
// PARI/GP silently regroups by assignability:
// 1 + x = 1   parses as   1 + (x = 1)  because `1 + x` is not an lvalue!

// V6 Unix C (deprecated in V7, still traps typos today):
x =- 4;       // in V6 meant x -= 4; in modern C silently means x = -4!
```
```c4
// C4: hard syntax errors on both traps
1 + x := 1;   // compile error: left-hand side is not assignable (never regrouped!)
x =- 4;       // syntax error: V6 =op is forbidden (write x -= 4 or x = -4)
```

Every single one of these thirteen cases follows the exact same shape: a reading in C (or another mainstream language) that shocks a human reader, a C4 reading that matches high school math and hardware reality on sight, and one underlying structural rule that produces it without ad-hoc exceptions.

## §4.12

Across all 196 ordered binary operator pairs, exactly 61 pairs diverge between C and C4 (22 from reclaiming `^` alone). Independently, the mathematical language **PARI/GP** reached several of the same calls: lifting `<<`/`>>` above `+`, making `^` right-associative, making assignment an expression, and pairing `<>` with `/=`. C4 pushes the cleanup all the way through by forbidding GP's silent lvalue regrouping, binding unary `-` tightly, placing bitwise operators above comparison, chaining comparisons, and encoding integer overflow honestly.

To test the ladder against real-world code rather than opinion, Project Facet designed **The Bracketizer**: a concrete-syntax-tree tool that fully parenthesizes real C corpora (starting with Research Unix V4 through V7) under both C's table and C4's table, counting redundant parentheses and surfacing every single expression where the two tables disagree. Sampling those disagreements turns "this reads better" from an aesthetic claim into a measurement.

<!-- web-nav-bot -->
---

[← Chapter 3](03-representation.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 5 →](05-syntax-niceties.html)
<!-- /web-nav-bot -->
