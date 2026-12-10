# Facet — Operator & Precedence Rulings

*Handoff notes for the language designer. This is the settled set of decisions on
how Facet's operators and precedence work, distilled from the design report
(`facet-design-report-v3.md`) plus the rulings made after it. Where the report
and these notes differ, these notes are current.*

---

## 0. The governing rule

> **Standard C, in the pcc dialect, except where the document says otherwise.**

Every decision below is derived from that one sentence. Where the document is
silent, C wins; where it speaks, it wins. Facet is conceptually
C23-minus-preprocessor, but the concrete compilation target is now **pcc's
dialect** (C99 + `_Generic` + statement expressions + `__typeof__`), because
koitix adopted modern pcc.

---

## 1. The precedence ladder

From tightest to loosest:

| tier | operators | notes |
|---|---|---|
| postfix | `f(...)` `a[...]` `.field` `x++` `x--` | `++`/`--` reinstated (`T267 seq 277–278`); `?` reserved (§6) |
| unary | `~` `not` `@` `!` `-` `+` `++x` `--x` | **all** unaries bind tight, incl. `-`/`+` (§5); **prefix `!x`** (§9) |
| exponent | `^` | right-associative, `a^b^c` = `a^(b^c)` |
| shift | `<<` `>>` | sits at the exponent tier, above multiply |
| multiply | `*` `/` `%` | |
| additive | `+` `-` | |
| bitwise AND | `&` | |
| bitwise XOR | `&|` `⊕` | `⊕` = U+2295; ASCII digraph `&|` |
| bitwise OR | `|` | |
| comparison | `=` `<>` `<` `<=` `>` `>=` | **chainable** (`a < b < c`) |
| `and` | | |
| `xor` | | |
| `or` | | |

The whole thing is one monotonic gradient: the more "expansive" an operation
(scaling harder), the tighter it binds. Boolean operators live at the floor
because they consume the booleans that comparison produces.

---

## 2. `^` is exponentiation, not XOR

C squandered `^` on XOR. Facet reclaims it for power (the meaning ALGOL 60,
BASIC, TeX, Knuth, and Iverson's J all settled on). Bitwise XOR is spelled
`⊕` (U+2295) with the ASCII digraph `&|`, motivated by the Boolean identity
`A ⊕ B = (A ∧ ¬B) ∨ (¬A ∧ B)`.

- `a ^ b` — `a` raised to the `b`.
- `a &| b` — bitwise xor.

**Consequence (found building the parser):** `^` must *not* lower to `pow()`.
`pow()` returns `double`, so `a | b ^ c` stops composing with the whole bitwise
band — exactly where powers of two are used. The emitter infers the numeric
kind and emits `facet_powi` / `facet_powu` / `facet_powf` / `facet_pow`,
falling back to `_Generic` only for bare identifiers it cannot type.

---

## 3. Equality `=` vs assignment `:=`

C overloaded `=` for assignment and `==` for equality, and the `if (x = 5)`
bug is the bill. Facet splits them cleanly:

- `=` is **equality** — a question about values, always a boolean.
- `:=` is **assignment** — "becomes", a command to store.

There is no `==`. `if (x := 5)` is unambiguously "assign and test" and cannot
be mistaken for a comparison, which is the whole point of the split.

---

## 4. Not-equal is `<>`

Not `!=` (one keystroke from dereference `!`), not `/=` (now claimed by
divide-assign), not `~=` (collides with bitwise-not `~`), not `.neq.` (Fortran
affords it only because Fortran has no `.` member access).

- `<>` — ASCII, from Pascal/Modula-2/Oberon/SQL lineage.
- `≠` (U+2260) — the Unicode alternate, unchanged.

---

## 5. Unary `-` and `+` bind tight (the Excel ruling)

**Final ruling.** Unary `-` and `+` bind **at the top of the ladder, tighter
than every binary operator**, exactly like `~`, `not`, `@`, and `!`.

```
-3^2  is  (-3)^2  =  9
-2^2  is  (-2)^2  =  4
-a >> b  is  (-a) >> b      // matches C
```

**Facet follows Excel/Google Sheets, and holds that C, Python, Java, C++,
Fortran, Julia, Lua, and Wolfram Alpha are simply wrong here.** The
justification is the *trit intuition*: in balanced ternary the digits are
literally `{-1, 0, +1}` and `-1` is a single atomic value with intrinsic sign,
not the negation of `1`. `-3` is one value — negative three — and `-3^2`
squares negative three. The order-of-operations defence of the other reading
("negation is multiplication by −1, so −x² = −(x²)") is exactly the mistake: it
turns a signed value into a product and then lets the product's precedence drag
the sign off its operand.

Two things fall out cleanly:

- **`x - 3` and `x -3` still agree.** A `-` that follows a complete operand is
  *infix* (binary subtraction) before the tight-unary reading is consulted. The
  tight binding only governs a *prefix* `-` with no left operand — the syntactic
  position already disambiguates, so **no whitespace-sensitivity is needed.**
- **`-a >> b` matches C.** This is the one case where the additive-tier reading
  silently diverged from C: arithmetic right shift rounds toward −∞ while
  division truncates toward zero, so `-(a >> b) ≠ (-a) >> b` for negative `a`.
  Tight binding never lets the sign float above its operand, so it agrees.

If a programmer wants the sign applied *after* the exponent, they write
`-(3^2)` or `0 - 3^2`; the default never surprises them into the wrong answer.

---

## 6. No `?:`, and `?` is reserved

The ternary `?:` is not in Facet. `if … then … else` is the only conditional
expression (and blocks are expressions in Facet, so the block form lowers to a
GNU statement expression `({ … })`, which pcc supports).

The `?` glyph is **reserved** for a future error-propagation postfix on
`tunion` values — Rust's `f()?` shape.

---

## 7. No comma operator

The comma operator (`a, b, c` evaluating each in sequence, yielding the last)
is not adopted. Facet's statement blocks `{ a; b; c }` sequence directly, so the
operator is redundant. Comma as a *separator* — argument lists, mini-fold
arguments, `where` constraints — is a different grammatical position and is
unaffected.

---

## 8. Assignment is a fold, and an expression

The whole assignment family sits on one axis:

- `:=` is the **identity element** — replacement, no combining operator.
- `x op= e` is the **two-element mini-fold** of `op`.
- Multi-argument `x += a, b, c` is legal and means `x := fold(+, x, a, b, c)`.
- `:=` and the mini-folds are **right-associative and chaining**
  (`a := b := c` is `a := (b := c)`), and yield a value, so they work in
  `while (line := read()) <> null` and `if (n := compute()) > 0`.

Because the family is *derived from the base operator* rather than copied from
C, the Facet-specific operators get their own compound forms:

- `^=` is **exponent-assign** (`x ^= n` is `x := x ^ n`).
- `&|=` is **xor-assign**.

`+= -= *= /= %= <<= >>= &= |=` are inherited as in C — which is exactly why
`/=` had to give up not-equal (it is now divide-assign).

The compound forms are spelled **`op=`** — the modern C form — never the
historical `=op`. So `x =- 4` is a **syntax error**, not `x = -4` and not
`x -= 4`: the lexer does not quietly split `=-` into `=` `-`, and the old
`=op` operator no longer exists. (Unix made this same call — the `=op` spelling
was dropped in favour of `op=` by Dennis Ritchie around 1976-77, shipped in V7;
V6-era code still wrote `x =- 1`. V7's compiler tolerated the old form only as
a deprecated warning — Facet rejects it outright.)

*Note: "assignment is an expression" contradicts the report's §6, which once
listed it under statement. The report has been updated to say "assignment is an
expression, not merely a statement"; flag any remaining §6 reference if a
future revision renumbers sections.*

---

## 9. References: `@` and `!`

- `@x` is **address-of** (C's `&`, which is taken by bitwise-and; Pascal/Delphi precedent).
- `!x` is **prefix dereference** (C's `*`, which is taken by multiply; explicitly confirmed prefix `!r`, not postfix `r!`, in `Thread 267 seq 291–292` to match C's `*r` and avoid Swift's postfix force-unwrap).
- `!` is free for dereference because logical negation is the keyword `not`.
- Note on FORTH: FORTH uses `@` for fetch and `!` for store — Facet's `@`/`!` are intentionally inverted from FORTH (`Thread 267 seq 154–158`).

`!` is rarely written in practice — references auto-deref on use — it exists for
when the pointee must be named explicitly.

---

## 10. Logical operators are keywords

`and`, `or`, `xor` — not `&&`, `||`, `^^`. Bitwise `&` and logical `&&` differ
by one character and read almost alike; the distance between sigil-band and
word-band should be visible. They order among themselves exactly as the bitwise
three: `and` (boolean product, tightest), `xor` (boolean sum), `or` (broadest
combiner, loosest). `and`/`or` short-circuit; `xor` cannot.

---

## 11. `tunion` layout, shared headers & disciplined early-C overlays

Facet's `tunion` (paired with explicit §5 views) must recover everything the
earliest C versions (V4–V6, before strict aliasing) allowed in an undisciplined
way — **keeping the overlay power while eliminating the warts**:

1. **Optional `layout` clause on `tunion`** (reviving `Thread 267 seq 7–8`):
   place the discriminant at an explicit bit or byte offset (`tag at bit 0..2`,
   `tag at byte 3`), bind explicit discriminant values (`when tag = 0`), or use
   niche encodings (pointer low bits, NaN-boxing, sentinels). The compiler
   verifies bit widths, alignment, non-overlap, and niche soundness — zero
   hidden compiler tag byte when mapping wire packets, disk blocks, or hardware
   registers.
2. **Shared / common-prefix fields on `tunion`:** declare common header fields
   (or a Plan 9 anonymous `struct Header;`) directly on the `tunion`, readable
   at the top level (`pkt.version`) without matching every variant — scoped and
   offset-verified, never V6's flat global struct-member namespace.
3. **Disciplined zero-copy cross-face reinterpretation:** ordinary variant access
   remains tag-checked via `match` (no silent wrong-face reads). Deliberate
   bit-punning across faces goes through an explicit, linear `as` view
   (`val as u32 le view` or `val as bit32`), which is checked for bit-width and
   endianness, suspends the prior view for the block, and has **zero
   strict-aliasing UB**.
4. **Plain `union` quarantined for C-ABI interop:** untagged `union` stays in
   the language strictly for C-ABI interop and untracked external layouts, with
   **defined raw-bit reinterpretation semantics** (writing member `a` and
   reading member `b` is defined bit-level access as in earliest C / C99, never
   C++-style active-member UB).

---

## Open questions to put to the designer

1. **Does `:=` yielding a value reopen the `if (x = 5)` bug class** that
   splitting `=` from `:=` was meant to close? `if (x := 5)` is unambiguous
   against `if (x = 5)`, but it *is* assignment in expression position. Confirm
   the intent is "recover assignment-as-expression without recovering the
   C footgun" (report §4.4 says yes).
2. **`?` reserved** for `tunion` error-propagation — confirm the reservation
   stands, and whether it blocks any current use of the glyph.
3. *(Resolved — 2026-12-10)* The `@`/`!` FORTH-inversion debate, `swap(@a, @b)`,
   and `core.` → `intrinsic.` rulings were recovered in full from
   `Thread 267 seq 147–158` and `Thread 515 seq 7` (see
   [`facet-chronicle-log.md`](facet-chronicle-log.md)).
