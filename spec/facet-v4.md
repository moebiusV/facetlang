# C4 Language Specification — Project Facet (Revision 4.0)

*Explosively powerful. Give me back my portable assembler.*

**Status:** Canonical unified specification (2026-12-10). **Facet** is the project; **C4** is the final language name. Consolidates `facet-design-report-v3.md`, `facet-rulings-handoff.md`, `facet-grammar.md`, `facet-state.md`, the recovered Thread 501 §13 Linkage spec, the pre-Facet genesis charter (`T213`/`T289`), and all May–December 2026 chronicle rulings into a single authoritative document. For the chapter-by-chapter narrative book, see [`../book/`](../book/); full chronological provenance lives in [`facet-chronicle-log.md`](facet-chronicle-log.md); superseded pre-v4 drafts have been removed from the working tree (preserved in git history).

---

## 1. Governing Charter & Founding Laws

### 1.1 The Two Jobs C Conflated
C's type system attempts two incompatible jobs at once: describing **physical representation** (bit width, layout, endianness, alignment, wire/disk ABI) and describing **logical constraints** (valid value ranges, invariants, tagged alternatives, aliasing contracts). C encodes representation crudely and logical constraints not at all, while modern C compilers weaponized undefined behavior (signed overflow, strict aliasing, null dereference) to recover optimization facts the type system never stated.

Facet splits the two jobs cleanly across orthogonal axes: physical representation stays foundational and transparent, while logical constraints, views, and refinement predicates layer on top without hiding the bits.

### 1.2 The One Law (Discoverability, Not Compulsory Verbosity)
> **Every fact about physical representation and runtime cost is knowable from the type.**

Nothing expensive looks free; semantic promises (like `nowrap` or `pure`) are opt-in named facts, never silent compiler assumptions. This is a **discoverability** law, not a verbosity requirement: defaults are spec-defined so code reads concisely, while `--show-resolved` and `facet explain` let the programmer inspect every inferred layout, alignment, padding byte, register, promotion, allocation, and fusion decision on demand.

### 1.3 Governing Baseline & Zero Undefined Behavior
> **Standard C (modern PCC dialect: C99 + `_Generic` + `({ ... })` + `__typeof__`), modified to fit this specification.**

Where this document is silent, C syntax and idioms win; where this document speaks, it wins. Governing aesthetic: **parsimony of concepts with maximization of ergonomics**, paired with **ACM pseudocode parity** (*"pseudocode's notation with the representation restored"* — a reader of ACM papers should never have to unlearn a symbol).

**No undefined behavior** means hardware-honest defined semantics (wrapping integer arithmetic by default, defined raw-bit union reinterpretation, defined evaluation order, explicit views), not forced Rust-style memory-safety ceremony. Audit boundaries to keep closed: uninitialized storage, padding reads, and the C-ABI boundary.

### 1.4 Debuggable, Not Preventive (Least Astonishment Given Full Authority)
Facet explicitly rejects forced monadic or capability-threading discipline (Haskell `IO` or Zig 0.16's mandatory `Io` parameter threading) that taints every function signature across a codebase. A systems programmer keeps the freedom to read ambient globals when appropriate; the language lets you choose your discipline rather than imposing one.

In exchange, Facet replaces "prevent spooky action at a distance" with **"make it debuggable, don't prevent it"**: the compiler persists the call graph, data-flow graph, and transitive effect graph it already computes, exposing them directly to the programmer, IDE, debugger, and compile-time reflection (§12.2).

### 1.5 Three-Rung Descent
Facet provides one continuous, analyzable descent from high-level values to raw instructions:
**`value` (refined, typed, algebraic) → `view` (checked zero-copy reinterpretation over bits) → `asm` (cooperative semantic inline assembly).**

---

## 2. Type System: Axes, Adjectives & Literals

### 2.1 Base Storage & Interpretation
Raw storage widths are `bit8`, `bit16`, `bit32`, `bit64` (extensible to `bitN` / arbitrary inline widths such as `u256`). Bare `bitN` is raw uninterpreted storage for registers and wire fields. Interpretation adjectives give it arithmetic meaning: `signed` (two's complement `tc` default; extensible to sign-magnitude `sm` and one's-complement `oc`), `unsigned`, `float` (IEEE 754), or exact decimal (§8.2). Standard shorthands are exact aliases:

```facet
u8   is bit8  unsigned    i32 is bit32 signed    f64 is bit64 float
u16  is bit16 unsigned    i64 is bit64 signed    usize, isize (pointer-width)
```

### 2.2 Five Orthogonal Axes

| Axis | Adjectives / Forms | Default |
|---|---|---|
| **1. Base / Width / Precision** | `bitN`, `u8..u64`, `i8..i64`, `f32`/`f64`, `bool`, `void`, `codepoint`, `decimal(p,s)`, `rational`, `bignum`, `version` | Explicit |
| **2. Layout** | `le`, `be`, `pdp` (`me`, PDP-11/VAX `34 12 78 56`), `bytes(3,4,1,2)` (arbitrary permutation, e.g. GUIDs), `align(N)`, `packed`, `layout { ... }` | Target native |
| **3. Semantics** | `wrap`, `nowrap`, `sat`, `trap`, `promote`, rounding (`round_half_even`, `round_half_up`, `truncate`), `where <pred> else <policy>` | `wrap` (integers) |
| **4. Storage / Capacity** | `[N]T`, `[..N]T`, `[1..N]T`, `[1..]T`, `[..]T`, `pinned`/`movable`, `in static \| heap \| arena(a)` | Inline stack / pinned when bounded |
| **5. Sharedness / Sync** | `local`, `shared`, `atomic relaxed \| acquire \| release \| seq_cst`, `mmio` | `local` (thread-private) |

**Honest Integers:** Default integer arithmetic wraps mod $2^N$ (defined, zero UB). `nowrap` is an explicit programmer promise that overflow will not occur (traps in debug, enables optimizer assumptions in release); `sat` saturates; `trap` faults; `promote` statically widens to the next number-tower rank (§8.1).

### 2.3 Adjective Juxtaposition & Curly Aspect Escape Hatch
Type adjectives are order-free in grammar and conventionally ordered *noun → layout → semantics → storage*:

```facet
type Port  is u16 be nowrap where self in 1..65535;
type Frame is u32 le wrap align(4);
type Guid  is u32 bytes(3, 4, 1, 2);
```

Angle brackets `<>` are strictly banned outside comparisons. When stacking many aspects, **curly aspect blocks** serve as the verbose desugaring escape hatch:

```facet
type Sensor is u16 { order = big, align = 4, on_overflow = saturate, range = 0..1000 };
```

### 2.4 The Strict `is` / `=` / `:=` Triad & Bindings
- **`is`** — compile-time definitions (`type Port is u16 be;`, `const BUFSZ is 4096;`, `pub maxabs is __maxabs_v1;`).
- **`=`** — **equality comparison ONLY**; never assignment, never an initializer.
- **`:=`** (Unicode **`←`**, U+2190) — runtime binding initialization and mutation (`let` immutable, `var` mutable, `const` compile-time):
  ```facet
  const MAX_LEN is 64;
  let   x u32   := 5;
  var   count   := 0;
  count := count + 1;
  ```
- **K&R Pre-V5 Juxtaposed Initializers:** At bare `let`/`var`/`const` declarations only, `let x u32 5;` and `var y 0;` are accepted equivalents of `:=` (and enable parameter defaults `define f(a i32 0)`). Pattern contexts (`if match Ok(fd) := ...`) always require `:=`.

### 2.5 Lexical Rules & Literals
- Mandatory `;` statement terminators (with C comments `//` and `/* ... */`).
- Integer literals: decimal, `0x` hex, `0b` binary, `0o` octal, `_` digit separators (`65_536`).
- Floating literals: `3.14`, `3e5`, `3e-6` — a digit is required after `.` so `0..10` and `0...len` never lex as floats.
- String literals use JavaScript escape sequences (`\n \t \r \\ \" \0 \xHH \uHHHH \u{1..6 hex}`). Adjacent string concatenation `"a" "b"` is the sole implicit token composition.
- Whitespace separates tokens strictly: `- -x` never collapses to `--x`. Maximal munch applies to digraphs (`:=`, `<>`, `&|`, `<=`, `>=`, `<<`, `>>`, `++`, `--`).
- Source files are UTF-8 clean; Unicode operator aliases (`¬`, `⊕`, `≤`, `≥`, `≠`, `←`) lex to the identical tokens as their ASCII counterparts.

---

## 3. Aggregates, Disciplined Early-C `tunion` Overlays & Pattern Matching

Facet provides four aggregate constructs — keeping earliest C's zero-copy overlay power while eliminating its warts (silent wrong-face reads, V6's flat global struct-member namespace, and C/C++ strict-aliasing / active-member UB).

### 3.1 `struct` (with Plan 9 Anonymous Promotion) & `enum`
`struct` is C's product type with Plan 9's scope-promotion rule for anonymous `struct`/`union` fields (a scope rule, not a memory rule):

```facet
struct Header {
    version u8;
    flags   u8;
}
struct Packet {
    struct Header;        // promotes version and flags into Packet's scope
    payload []u8;
}
```

`enum` is C's tag-only enumeration (`enum Color { Red := 1, Green := 2, Blue := 3 }`).

### 3.2 `tunion`: Tagged Sums & Disciplined Early-C Overlays
`tunion` (pronounced like *onion*, from "tagged union") covers both ordinary ML/Rust-style algebraic sums and bit-exact wire/disk/register overlays:

```facet
// Standard tagged sum (compiler sizes and places the tag)
pub tunion Result(T, E) {
    Ok(T);
    Err(E);
}

// Disciplined early-C overlay: shared anonymous header + explicit bit-level tag layout
pub tunion WireFrame layout {
    struct Header;                         // shared prefix fields readable directly (pkt.version)
    tag at bit 0..2 in flags : u8;         // discriminant lives inside existing header bits
    Ack  when tag = 0 (u16 be);
    Data when tag = 1 {
        seq  u16 be;
        body []u8;
    };
    Nak  when tag = 3 (u16 be);
}
```

Four rules govern `tunion` and `union`:
1. **Optional `layout` clause:** Place the discriminant at an explicit bit or byte offset (`tag at bit 0..2`, `tag at byte 3`), bind discriminant values (`when tag = 0`), or declare niche encodings (pointer low bits, NaN-boxing, sentinels). The compiler verifies bit widths, alignment, non-overlap, and niche soundness — zero hidden tag byte when mapping hardware or wire formats.
2. **Shared / common-prefix headers:** Anonymous headers (`struct Header;`) or shared prefix fields declared on the `tunion` are readable directly (`pkt.version`) without matching every variant — scoped and offset-verified, never V6's flat global member namespace.
3. **Disciplined zero-copy cross-face reinterpretation:** Normal variant access stays tag-checked via `match` (no silent wrong-face reads). Deliberate bit-punning across faces goes through an explicit linear `as` view (`val as u32 le view` or `val as bit32`), checked for bit-width/endianness with zero strict-aliasing UB (§5).
4. **Quarantined `union` for C-ABI interop:** Plain untagged `union` remains in the language strictly for C-ABI interop and untracked external layouts, with **defined raw-bit reinterpretation semantics** (writing member `a` and reading member `b` is defined bit-level access as in earliest C / C99, never C++-style active-member UB).

### 3.3 2×2 Dispatch Symmetry: `switch` vs. `match`
- **`enum` / `switch`** (C row): Scalar and enum dispatch with **implicit fall-through disabled**; write explicit `continue` to fall through.
- **`tunion` / `match`** (Facet row): Full pattern matching — variant, literal, range (`0..9`), nested (`Ok(Some(x))`), struct (`Packet { version: 4, payload, .. }`), guards (`t where t < 0` / `t if t < 0`), or-patterns (`'a' | 'e'`), `if match`, `while match`, **hard-error exhaustiveness proof**, wildcard `_` warning when hiding named variants, and reachability warnings.

### 3.4 Compound-Literal Constructors `(Type){ ... }`
Struct and aggregate construction uses C's compound-literal shape `(PacketHeader){ .version: 4, .flags: 0 }` while patterns use `PacketHeader { version: 4, .. }`. This eliminates the header-brace ambiguity (`if match Some(x) := (Packet){ .v: 1 } { ... }`) structurally with zero special-case parser hacks.

---

## 4. Operator Precedence Ladder (The Crown Jewel)

*This table is the core ergonomic contract of Facet.* Every tier follows one monotonic scaling/selectivity gradient from tightest (1) to loosest (15):

| Tier | Role | Operators (ASCII / Unicode) | Assoc | Key Semantics |
|---|---|---|---|---|
| 1 | **Postfix** | `f(...)`, `a[...]`, `.field`, `as T`, `x++`, `x--` | Left | `?` reserved for future `tunion` error-prop (`f()?`); `++`/`--` kept. |
| 2 | **Unary (ALL tight)** | `~`/`¬`, `not`, `@`, `!`, `-`, `+`, `++x`, `--x` | Right (prefix) | **Position B (Excel / Trit Ruling):** ALL unaries bind tighter than every binary op (`-3^2 = (-3)^2 = 9`; `-a >> b = (-a) >> b`). **Prefix `!r`** is dereference; `@x` is address-of. |
| 3 | **Exponent** | `^` | **Right** | Reclaimed from XOR (TeX/Knuth/J/ALGOL/BASIC). `a^b^c = a^(b^c)`. Lowers to typed `facet_powi`/`u`/`f`/`d`, **never** C `pow()` returning `double`. |
| 4 | **Shift (base-2 exp)** | `<<` `>>` | Left *(see §18)* | Exponent tier, above `*` (`x << n = x · 2^n`). Note: arithmetic `>>` on signed negatives rounds toward $-\infty$ (`(-7) >> 1 = -4`), whereas `/` truncates toward $0$. |
| 5 | **Multiplicative** | `*` `/` `%` | Left | Linear scaling. |
| 6 | **Additive** | `+` `-` | Left | Offset. Semantically `x - y ≡ x + (-y)` (two's-complement ALU; inherits `+`'s overflow policy). |
| 7 | **Bitwise AND** | `&` | Left | Boolean-ring product (1/4 true). `∧` rejected (collides visually with `^`). |
| 8 | **Bitwise XOR** | `&|` / `⊕` (U+2295) | Left | Boolean-ring sum mod 2 (2/4 true). `&|` reflects `(A ∧ ¬B) ∨ (¬A ∧ B)`. |
| 9 | **Bitwise OR** | `|` | Left | Boolean-ring join (3/4 true). `∨` rejected (lookalike). |
| 10 | **Range** | `..` (inclusive), `...` (exclusive) | Non-assoc | `0..255` includes `255`; `0...len` excludes `len`. |
| 11 | **Comparison** | `=` `<>`/`≠` `<` `<=`/`≤` `>` `>=`/`≥` `in` | **Chainable** | Value-to-boolean seam. `a < b < c` desugars to `(a < b) and (b < c)` with `b` evaluated **once**. `=` is equality only; `<>` is not-equal. |
| 12 | **Logical AND** | `and` | Left | Word-only, short-circuit, boolean product. |
| 13 | **Logical XOR** | `xor` | Left | Word-only, evaluates both operands, boolean sum. |
| 14 | **Logical OR** | `or` | Left | Word-only, short-circuit, boolean join. |
| 15 | **Assignment & Mini-Folds** | `:=`/`←`, `+= -= *= /= %= <<= >>= ^= &= |= &|=` | **Right** | Expression yielding assigned value (`while (line := read()) <> null`). `:=` is identity element; `x op= a, b, c` is `x := fold(op, x, a, b, c)`. **`x =- 4` is a hard syntax error** (V6 `=op` forbidden). |

### 4.1 Governing Laws of the Ladder
1. **Pascal's Gradient Finished:** Moving shift *up* above `*` and comparison *down* below `|` dissolves both notorious C traps simultaneously: `1 << 4 + 1` = `(1 << 4) + 1`, `base + offset & MASK` = `(base + offset) & MASK`, and `x & FLAG = FLAG` = `(x & FLAG) = FLAG` — all with zero parentheses.
2. **Repeating Product / Sum / Join Motif:** Both bitwise (`& > &| > |`) and logical (`and > xor > or`) follow the Boolean-ring order (product > sum mod 2 > join; selectivity 1/4 > 2/4 > 3/4).
3. **Sigil = Bitwise, Word = Logical:** The visual gap between `&`/`&|`/`|` and `and`/`xor`/`or` reflects their six-tier altitude separation.
4. **Four-Pillar Hardware Honesty:** `shift` = base-2 exponent; `x - y` = `x + (-y)`; bitwise ops = per-bit parallel logical ops; `~x` / `not x` = XOR with all-ones of target width ($N$ bits, or 1 bit after OR-reduce).
5. **Tight Unary Minus (Excel / Trit Ruling):** `-3` is one signed atomic value (as in balanced ternary `{-1, 0, +1}`), so `-3^2 = (-3)^2 = 9`. Crucially, this guarantees `-a >> b` parses as `(-a) >> b` matching C, whereas additive-tier unary minus silently diverged from C on negative signed shifts. Infix `-` after a complete operand still wins (`x-3` and `x - 3` are identical, with zero whitespace sensitivity). Write `-(3^2)` or `0 - 3^2` for post-exponent negation.
6. **No Silent Grouping Where Readers Disagree:** Standing principle — never regroup silently by lvalue-ness (unlike PARI/GP's `1 + x = 1` → `1 + (x = 1)`).
7. **References `@x` and Prefix `!r`:** `@x` takes an address (`@T` reference type, `swap(@a, @b)`), references auto-deref on ordinary use, and prefix `!r` names the pointee explicitly (intentionally inverted from FORTH's `@` fetch / `!` store).

### 4.2 Excluded From C
- **No `==`, `!=`, `&&`, `||`, `^^`:** Eliminated cleanly.
- **No `?:` ternary:** `if cond then a else b` and expression blocks replace it; `?` is reserved for future `tunion` error propagation.
- **No comma sequence operator:** Braced blocks `{ a; b; c }` and `{ a; b; c; }` are expressions with **Lisp `progn` semantics** — both yield `c` unconditionally (rejecting Rust's trailing-semicolon-yields-unit rule). GNU `({ ... })` falls out automatically as parenthesized blocks.
- **No V6 `=op` compound assignment:** `x =- 4` is a hard syntax error.

### 4.3 Empirical & Historical Grounding
- **Unix V4–V7 vs. 32V/SysIII:** Ritchie's `opdope[]` (V4–V7) made `|` and `^` co-equal at precedence 15; 32V `pcc` split them; System III shipped both compilers simultaneously (same expression parsed differently on PDP-11 vs. VAX). Across all 196 ordered binary pairs, 61 diverge between C and Facet (22 from `^` alone).
- **PARI/GP validation:** Independently lifted `<<`/`>>` (to `*`), made `^` right-associative, made assignment an expression, and used `<>`/`/=`.
- **The Bracketizer:** Empirical validation tool that fully parenthesizes C corpora under C vs. Facet precedence to measure intent alignment and redundant-parenthesis reduction.

---

## 5. Views: Zero-Copy Reinterpretation Without Aliasing UB

A **view** (`let port u16 be view := raw as u16 be`) reinterprets existing storage as a bit-compatible target type with zero copy:
- **Linear suspension:** Minting a view over `raw` suspends access to `raw` under its prior view for the lexical block; when the inner view exits scope, the prior view resumes. Strict-aliasing UB dissolves into compile-time provenance bookkeeping over declared edges.
- **View lattice:** Dominating refinements are free; layout-compatible reinterpretations are free and recorded; incompatible reinterpretations are compile errors.
- **MMIO as pinned views:** Hardware registers are modeled as pinned views over fixed physical addresses with declared width and endianness (`mmio`), ordered by the pinning rule — replacing C's `volatile` UB roulette without needing inline `asm`.

---

## 6. Refinement Types & The Violation Law

Refinement predicates attach pure boolean constraints over `self` to any base type:

```facet
type Pct   is u8 nowrap where self in 0..100 else clamp;
type Port  is u16 be nowrap where self in 1..65535 else exit;
type Weird is u32 where (even and positive) or sentinel;
```

- **Checked once, then trusted:** At unrefined → refined boundaries, the compiler proves the predicate (elides the check), disproves it (compile error), or inserts one runtime check. Dominating branches (`if raw in 0..100`) elide downstream checks; interior uses never recheck.
- **The Violation Law:** Every failure policy must produce a valid inhabitant or diverge (`never` bottom type); `else ignore` is illegal. Policies: `trap` (default in debug), `else clamp`, `else <literal>` (fallback value), `else exit`, `else fix(self)` (repair function), or fallible `try raw as Pct` yielding sum type `Pct | RangeError` (forcing exhaustive `match`).

---

## 7. Dynamic Storage, Mobility, Dargent Layouts, Ranges & Strings

### 7.1 Unified Storage Bracket & Capacity-Derived Mobility
One prefix bracket expresses all five storage/capacity disciplines:
- `[16]u8` — fixed inline (`len = cap = 16`, `pinned`).
- `[..16]u8` — bounded inline (`0..16`, no allocation, `pinned`).
- `[1..16]u8` — bounded non-empty inline (`1..16`, `pinned`).
- `[1..]u8` — growable non-empty (**structural replacement for non-null**: `first()` returns `T`, not optional; `movable`).
- `[..]u8` — growable, may be empty (`movable`).

**Mobility falls out of capacity:** Fixed-maxcap containers are `pinned` (interior pointers stay valid across pushes). Unbounded containers are `movable` (may realloc; compiler rejects raw interior pointers held across mutations, eliminating iterator invalidation statically — use indices/handles instead). Both `pinned` and `movable` are overridable adjectives. Linked lists are collections of individually allocated `pinned` nodes.

**Explicit Allocation:** Dynamic storage names its allocator in the type: `in heap`, `in static`, `in arena(a)`.

**Dargent Physical Container Layout Overrides:** Any container can override its physical layout for bit-packed wire/embedded representations:

```facet
type TinyBuf is [..16]u8 layout { len at 0: u4; data at 4 };
```

### 7.2 Ranges & Honest Strings
- **Ranges:** `..` is **inclusive** (`0..255`, primary); `...` is **exclusive** (`0...len`, rare); `x in 0..255` tests membership.
- **Four-Rung String Ladder** (no magic `string` type):
  1. `str` — literal `[N]byte utf8 in static` (rodata, compile-time length).
  2. `type Text is slice(byte utf8)` — immutable ptr+len zero-copy view.
  3. `[..32]byte utf8` — bounded inline mutable buffer (compile-time capacity check).
  4. `type String is [..]byte utf8 in heap` — owned growable heap string.
- `codepoint` is a 32-bit Unicode scalar. Standardized length properties: **`len`** = byte count (code units), **`cnt`** = unit/scalar count. ASCII coerces freely to UTF-8; UTF-8 → ASCII is a checked narrowing obeying the Violation Law. Parameterized encodings (`char(latin1)`) follow the same axis.

---

## 8. Static Number Tower, COBOL `PIC`, Erased Units & Parameterized Algebras

### 8.1 No Operator Overloading & Static Scheme Number Tower
Facet forbids ad-hoc user operator overloading. Instead, numeric arithmetic operates over a **static compile-time number tower**:

**`integer` → `rational` → `decimal` → `float` → `complex`**

- **Static lattice, never runtime tag-switching:** Mixed operands join statically at compile time (`--show-resolved` prints every promotion). Two fixed-width integers remain fixed-width integers (`a / b` truncates, preserving C/V7 semantics); exact rational division occurs when a rational participates.
- **`promote` on the semantics axis:** `u16 promote` statically widens the result type to the next rank instead of wrapping or trapping.
- **Visible allocator for unbounded values:** Unbounded `bignum` and `rational` require an explicit allocator in the type; arbitrary fixed-width inline integers (`u256`, `u4096`) need none.
- **Compile-time exact unbounded tower** is always available for constant folding (even in freestanding kernels); runtime tower code is opt-in per module (zero bytes via guaranteed DCE if unused).
- `exact` / `inexact` casts make exact-to-inexact lossy transitions explicit.

### 8.2 COBOL `PIC` Representation Features & Rounding Modes
Facet adopts COBOL's five sound numeric representation features (omitting display-editing pictures `Z`, `*`, `$`, `CR`/`DB` and opaque positional PIC strings):
1. **Exact decimal fixed-point rank:** packed BCD, zoned decimal, and IEEE 754 `decimal64`/`decimal128`.
2. **Scale in the type:** Ada `delta`/`digits`-style radix-dependent precision and implied-zero scaling (`decimal(9, 2)`).
3. **Non-two's-complement sign encodings:** sign-magnitude, ones'-complement, leading/trailing separate or overpunched sign.
4. **Sibling-field slice bounds (`OCCURS DEPENDING ON`):** struct slices whose runtime length is tied to a named sibling field.
5. **88-level condition names:** named boolean predicates declared directly adjacent to the field they constrain.

**Rounding modes live on the semantics axis** (generalizing overflow policy to "what happens when the exact result is not representable") and participate in the source-interface hash:

```facet
type Money is decimal(18, 2) round_half_even;
type Tax   is decimal(18, 2) round_half_up;
type Exact is decimal(18, 2) trap;
```

### 8.3 F#-Style Erased Compile-Time Units of Measure
Dimensions are checked at compile time via an exponent vector over base dimensions (including **rational exponents**, e.g. $\sqrt{\text{area}} = \text{length}$) and **erased before codegen** (zero runtime cost). Scale (`cm` = `length` × $10^{-2}$) remains in the type, reusing decimal rescale machinery and reported by `--show-resolved`. Dimensionless cancellations work directly in transcendentals (`sin`/`log`/`exp`).

### 8.4 Parameterized Algebras & Shaped Arrays
Complex numbers, quaternions, octonions, polynomials, vectors, and matrices unify under one parameterized construct (**shape + product rule + tower element type**):

```facet
complex    : shape [2]    product complex
quaternion : shape [4]    product hamilton
octonion   : shape [8]    product cayley_dickson
polynomial : shape [n]    product convolution
vector     : shape [n]    product none
matrix     : shape [n, m] product matmul
```

Each algebra carries **algebraic law flags** (`commutative`, `associative`, `alternative`, `has-inverse`, `ordered`) that the optimizer consults per type (preventing illegal reassociation of octonions/floats or reordering of quaternion products). `/` is left undefined on non-commutative algebras (use explicit left/right inverse or named matrix solve). Layouts (row/column-major, `re,im`/`im,re`, `w,x,y,z`, SIMD-padded `vec3`) live on the layout axis.

---

## 9. Functions, Generics, Loops & Functional Combinators

### 9.1 Go-Style `define` & Spiral-Rule Abolition
```facet
pub define divmod(a, b bit32 signed) (bit32 signed, bit32 signed) {
    return (a / b, a % b);
}
```

- Grouped same-type parameters, no `->`, native multiple returns.
- **No C spiral rule:** A bare function name is its address (one-word copyable value); `()` is the sole applicator (`f(x)`, never `(*fp)(x)`); the function type is `define(params) ret` (the definition minus name and body). This yields type-precise forward-edge CFI and prevents silent integer-to-function-pointer forging (requiring an auditable view event).

### 9.2 Bracketless `where` Generics
Type parameters are introduced and constrained by `where` with no angle or square brackets:

```facet
define sum(a T, b T) T where T is integer { return a + b; }
define swap(a @T, b @T) where T is pod { var t T := a; a := b; b := t; }
```

Hybrid execution model: **monomorphized** per concrete type (C++/Rust performance, inheriting concrete overflow/rounding policy) with **definition-site constraint checking** (clean errors).

### 9.3 Functional Combinators, Guaranteed Fusion & Accumulation Loops
- **Core combinators** (one conventional name, one meaning each):
  - `map(xs, f)` — compiler-checked **pure** `f`, preserves shape; companions `map_in_place(@xs, f)` and `each`/`inspect` for side effects.
  - `filter(xs, p)`, `reject(xs, p)` (complement), `compact(xs)` — **never silently allocate** (return a view, write into caller buffer, or take a visible allocator).
  - `fold(xs, init, f)` (`f : (A, T) → A`, strict left-to-right, `fold_right` for right) — accumulator passed by move (`swap` linearity) so appending is $O(1)$ amortized in-place.
  - `reduce(xs, op)` — `op : (T, T) → T` must be declared **associative** (enables tree/SIMD/parallel reduction); monoid identity returns plain `T`, otherwise option `tunion`. Inexact `+` falls back to strict left order unless explicitly opted into per-expression reassociation.
  - Full family: `zip`, `enumerate`, `scan`, `partition`, `take`, `drop`, `take_while`, `drop_while`, `find`, `position`, `flat_map`, `unfold`, `windows`, `chunks`, named-axis reduction (`sum(m, axis: rows)`), specialized reducers (`sum`, `product`, `min`, `max`, `argmin`, `argmax`, `count`, `any`, `all`, `concat`), separate in-place vs. copying `sort`, `swap`.
- **Guaranteed pipeline fusion:** Pure combinator pipelines (`map(filter(xs, p), f)`) compile to a single loop with zero intermediate storage, or emit a diagnostic (`facet explain` reports fused vs. why-not).
- **Accumulation loops (`for ... fold`) & comprehensions (`for ... yield`):**
  ```facet
  lo, hi, total, n := for x in xs
      fold lo := ∞, hi := -∞, total := 0, n := 0
  {
      lo    := min(lo, x);
      hi    := max(hi, x);
      total := total + x;
      n     := n + 1;
  };
  squares := for x in xs if x > 0 yield x * x;
  ```
  In `for ... fold`, the compiler enforces that the body assigns **only** to declared `fold` variables (outer bindings stay read-only). Standard C `while`, `for`, `loop`, `break`, `continue`, `goto`, and `foreach (x in xs)` are also available.
- **Eager by default; opt-in `lazy` + `collect`:** `lazy xs` / `lazy unfold(...)` marks a lazy view in the type; unbounded `unfold`/stackless `yield` generators are legal only in `lazy` form and materialize explicitly via `collect(v, @buf | alloc)`.
- **Tail calls:** Best-effort elimination by default (`facet explain` reports why if not eliminated), with opt-in `tail` call-site guarantee (eliminated or compile error).

---

## 10. Compile-Time, Guaranteed DCE, Special Forms & Hybrid Fexprs

### 10.1 Guaranteed Scheme-TCO-Grade Dead-Code Elimination
Named compile-time constants (`const`) trigger **guaranteed DCE** across `if`, `and`/`or` short-circuiting, and `match` in syntactic constant context — promised as strictly as Scheme promises tail-call optimization:
- **Eliminated means:** zero code, zero data, zero retained string literals, and **zero undefined linker symbol references**, even at `-O0`.
- **Checked `if` vs. unchecked `compile_if`:** Statement-level `if` on a named constant **type-checks both branches** (preventing `DEBUG` code rot). `compile_if`, `compile_when`, `compile_match` (C11 `_Generic` analog), `compile_for`, and `compile_switch` are structural **parse-don't-resolve** forms whose dead branches are syntax-checked but skipped for name resolution (for target-specific absent symbols or declaration-scope conditionals).
- Constant values are stored and hashed in `.facet.iface` so imported constants still trigger guaranteed DCE.
- Modal Unicode notation **`□`** (U+25A1, Davies–Pfenning S4 necessity: `□(fib 30)`, `□if`, `□when`) and **`◇`** (U+25C7, fexpr/operative possibility) exist as an alternate spelling (see §18 #1).

### 10.2 Three-Level Inlining Policy
- **`inline`** — mandatory (compile error if impossible: recursion, address-taken, varargs; honest macro replacement).
- **`inlinable`** — compiler discretion / hint.
- **`noinline`** — strictly forbidden.

### 10.3 Special Forms & Hybrid Fexpr Compilation (`eval`)
For the ~3.8% of C macros not covered by `const`/`is`/`if`/`inline`, Facet provides hygienic-by-default special forms: struct field aliases, place-yielding lvalue forms, call-by-name conditional arguments (visible in the signature), `intrinsic.source(e)`, and named `match` pattern groups.

For general **operatives / fexprs** (`◇` / `operand<T>` on a unified three-point mode axis `value` / `@T` / `operand<T>`):
- **Hybrid execution model:** Compile statically resolvable operatives to straight machine code (online partial evaluation + declared binding-time contracts); residualize dynamic operatives to runtime **`eval(term, env_record) → value`**, where `eval` is an **ordinary library function linked in only when used** (zero cost when unused; dead-code eliminated in static binaries).
- Escaping operands carry an explicit first-class Facet `env_record` with known layout (containing only referenced free variables), solving the upward-funarg problem cleanly with no dynamic stack peeking.

---

## 11. The Representation Floor: Cooperative Inline Assembly

```facet
define cycle_count() u64 {
    asm (x86_64)  { rdtsc; shl rdx, 32; or rax, rdx; }
    asm (aarch64) { mrs x0, cntvct_el0; }
    else          { return soft_counter(); }
}
```

- **Architecture-tagged + mandatory portable fallback:** Supports ISA extensions (`asm (x86_64 avx)`). Missing matching target with no `else` is a compile error.
- **Cooperative semantic assembler (not a GCC string black box):** Bare variable names mean their addresses; registers are named directly; the compiler consults its backend opcode semantics model to **infer** register/memory reads, writes, barriers, traps, and clobbers automatically.
- **Ergonomics:** Symbolic scratch registers (`%scratch0`), implicit compile-time immediate folding (`(N * 4 + 1)`), and regular function calls inside `asm` (callee effects and ABI caller-saved registers propagate into inferred clobbers).
- **Additive-only `clobbers` escape hatch:** Optional prelude enlarges inferred effects; under-declaring anything disprovable by the opcode model is a compile error. Opaque pointer arithmetic can be narrowed via an explicit view borrow.
- **Intrinsics are callable `asm` functions:** SIMD (`v8xf32`) and atomics are first-class types whose operations are readable stdlib `asm` functions that inline to single instructions.

---

## 12. Reflection & Codebase Graph Introspection

### 12.1 Per-Type Reflection & Opt-In Erasure
- **Compile-time:** `intrinsic.typeinfo(T)` returns a zero-cost compile-time struct (name, width, layout, field offsets, endianness, predicates, mobility).
- **Runtime (on by default):** Static per-type rbtree keyed by type name (scales with distinct types, zero per-instance cost). Opt out via `-fno-reflect` or per-module `noreflect`.
- **Opt-in type erasure:** `let a dyn := erase(port);` pays a vtable pointer only at explicit erasure sites.

### 12.2 Compiler-Persisted Codebase Graph Queries
Operationalizing §1.4 ("Debuggable, Not Preventive"), the compiler persists its call, data-flow, and transitive effect graphs in an incremental on-disk index queryable by the IDE, debugger, REPL, and compile-time reflection:
- `intrinsic.callers(fn)` / `intrinsic.callees(fn)` — transitive call edges.
- `intrinsic.readers(global)` / `intrinsic.writers(global)` — every access to shared/global state across the codebase.
- `intrinsic.effects(fn)` — transitive effect closure (I/O, allocation, syscalls, shared-state mutation).
- **Warn-not-forbid annotations** surface ambient dependencies at call sites without blocking compilation.

---

## 13. Linkage: The Interface Travels With the Binary *(Restored from Thread 501)*

1. **Default `extern "C"` (`pub` = ABI boundary):** `pub` exports a bare C symbol using the platform psABI (`dlsym`, `LD_PRELOAD`, `gdb`, `perf` work out of the box); private items have internal linkage owned entirely by the compiler.
2. **Embedded + standalone interface sections:** The compiler emits a content-addressed, byte-identical interface artifact both as a standalone file (surviving distro `strip`) and in an object section: **ELF `.facet.iface`**, **Mach-O `__FACET,__abi`**, **PE `.fctabi`**.
3. **Two-hash verification split:**
   - **Source-interface hash:** Facet types, refinements, linearity, effects, constant values, rounding modes — checked at module compile time.
   - **Lowered-ABI hash:** Registers, stack slots, alignment, `sret`, psABI — checked at link time.
4. **Opt-in dual-body compilation in private ELF sections:** Default emits **one body (C ABI)**. When enabled at build time and the Facet lowering hash differs from the C lowering hash (aggregates, multiple returns, `tunion`), the compiler emits a **second full body** (never a thunk, so the C body writes directly into caller `sret`). Fast symbols live exclusively in **`.facet.symtab`** and **`.text.facet.*`**:
   - Standard `.symtab` and `.dynsym` contain **only the single C symbol** (`nm`/`objdump` see a plain C object).
   - Standard `--gc-sections` drops unused `.text.facet.*` automatically on C-only links.
   - Fast-path calls **never cross a dynamic `.so` boundary**, preserving `LD_PRELOAD` interposition.
   - DWARF `DW_TAG_subprogram` names fast-path frames for `gdb`, `addr2line`, and `perf`.
5. **Function address is always the C entry:** `@aes.encrypt` in Facet and `dlsym(h, "aes.encrypt")` in C always compare equal across callbacks, `dyn`, and `setjmp`.
6. **Per-artifact ABI, `abi(stable)`, sidecar mangling & `is` aliases:** Lowering is per-artifact data; `abi(stable)` pins drop-in `.so` upgrades. Monomorphized/internal names use readable fixed-width discriminators (`crypto.aes.encrypt$7f3a91c2`, demangled by sidecar lookup, never Itanium substitution tables). Transparent symbol aliasing uses `is`: `pub maxabs is __maxabs_v1`.
7. **C header emission & inspection tooling:** The compiler emits C `.h` headers directly from `.facet.iface` (`facet_*` prefix avoiding POSIX `*_t`, `_Static_assert` on `sizeof`/`offsetof`, unit comments, rescale/rounding C helpers). Companion tools: **`facet explain fn foo`** (persisted artifact reporting exact registers, stack frame, padding bytes, which psABI rule fired, DCE regions, and combinator fusion), **`facet abi-diff old new`**, and an **inverse ABI-to-Facet generator** plus **pluggable DWARF foreign-`.o` extractor** (e.g., for Fortran/LAPACK).

---

## 14. Module System & Whole-Program Optimization Signatures

### 14.1 C-Like Module System (Modula-2 + Ada + SML)
No `#include`, no header guards, no repeated parsing:

```facet
module ht : bdev;                              // SML structural interface ascription
import buf;                                    // static dependency -> buf.xxx
import tty is dev.tty;                         // alias + dotted child hierarchy
use buf { struct buf, B_READ, B_ERROR };       // explicit unqualified list (no wildcards)
const NBUF is param.NBUF;                      // renaming via is

pub struct buf { ... };                        // transparent: layout + fields exported
pub opaque struct inode { ... };               // Ada private: layout exported (stack alloc), fields hidden
pub struct file;                               // incomplete: pointer-only

module dir(const DIRSIZ is 14);                // parameterized module (Ada generic package)
import bigdir is dir(DIRSIZ is 255);           // deduplicated instance with own interface hash
```

- **Two-phase cycle rule (Modula-2):** Implementation cycles are legal (Phase 1 extracts interfaces from declarations; Phase 2 compiles bodies); interface cycles are fatal.
- **No hidden module init (`Pure`/`Preelaborate`):** File-scope initializers must be constant or link-time.
- **Explicit link-name clause on `pub`** (for V7 8-char `a.out` symbols or Fortran trailing underscores).
- **LSP single-pass rule:** Module-level `compile_if` branches must export identical interfaces; module parameters cannot alter exported symbol names.
- **Headerless binary import:** Logical module names resolve along a flat search path trying standalone interface → `.a` → `.so` (with `extern "c"` declarations for unannotated C libraries).

### 14.2 LAPACK / Fortran / Ada Optimization Signatures
Facet exposes every optimization-enabling contract that Fortran, COBOL, Ada, and dmr's C compiler leverage — persisted inside `.facet.iface` so whole-program optimization works across `.a` boundaries without LTO:
- **Stride distinct from extent (`LDA`)** on shaped arrays/matrices, matching Fortran 2018 `CFI_cdesc_t` directly.
- **LAPACK storage formats on the layout axis:** `full`, `packed`, `band`, `tridiagonal`, `UPLO`.
- **Same-type parameter disjointness** at the signature level (checkable unlike C `restrict`).
- **Parameter modes (`in` / `out` / `inout`)** eliminating pointer-indirected out-params and feeding future SPARK/Why3 proofs.
- **Compiler-verified `pure` / `Global => null` / `Nonblocking`** on signatures (checked against body).
- **Cross-module `aliased`** (Ada rule: `@x` requires `aliased`, giving non-escaping locals free SROA/register promotion).
- Fixed-trip-count loop form, Ada RM 11.6 check-reordering permission, and Ada-style address representation clauses.

---

## 15. Reentrancy, Threading & SMP

Facet eliminates C's historical reentrancy hazards (hidden statics, ambient `errno`, missing memory model, overloaded `volatile`) through the 5th type axis and signature discipline:
1. **`Send` / `Share`** auto-derived type markers.
2. **Memory ordering in the type:** `atomic u32 relaxed`, `atomic u32 acquire`, `atomic u32 release`, `atomic u64 seq_cst` (C11/C++11 memory model from day one).
3. **5th axis (`sync` / sharedness):** `local` (default, thread-private) | `shared` (requires synchronization) | `atomic` | `mmio`.
4. **Context-safety attributes:** `signal_safe`, `interrupt_safe`, `fork_safe` (default unsafe across `fork`).
5. **Cross-thread view exclusivity** extending §5 linear view suspension across threads.
6. **Structured concurrency** (scoped task groups; explicit detach required to outlive scope) and **reentrancy-by-declaration** (functions are reentrant by default unless their signature declares shared state).

---

## 16. `facetver`, First-Class Version Type & LSP Architecture

- **Per-file edition directive:** `facetver v1.0.0` (special non-declaration syntax, bare version symbol, must precede the first statement; comments allowed above it). `major.minor` selects grammar (separate from `abi` epoch); no `+build` or ranges in `facetver`. Needed because editions evolve tokens under the **two-edition rule** (free a token as a hard error in edition $k+1$ before reassigning it in $k+2$).
- **First-class `v`-prefix version type:** `v1`, `v1.2`, `v1.2.3` are legal in expression position with `<`, `<=`, `>`, `>=`, `=`, `<>` and undotted pre-release suffixes (`-rc1`, `-mat3`). Ordering follows a **PEP 440 + natural digit-run hybrid** (`dev < a/alpha < b/beta < rc/c/pre < unknown tag < release < post`; zero-padded release segments `v1 = v1.0.0`; digit runs compared numerically so `v1.2-rc9 < v1.2-rc10` and `v1.2-mat3 < v1.2-mat4`).
- **LSP & LLM Ergonomics:** Mandatory `;` ensures parser recovery on half-typed adjectives; LSP preserves per-file ASCII vs. Unicode operator spelling and tracks UTF-16 line indices; `--show-resolved` powers inlay hints; `facetver` is its own incremental invalidation root; single-file modules, concise syntax, and 1–3 line compiler diagnostics target 2–5× lower LLM token cost than Ada.

---

## 17. Implementation Pipeline (HBNF, PCC & LLVM)

1. **Executable HBNF Grammars (`grammars/facet0.hbnf` → `grammars/facet.hbnf`):** Core Facet (`Facet-0`) is parsed by HyperBNF across C, Rust, Zig, and Ada backends and serves as HyperBNF's default jet language and Tier-2 AST for multi-language lowering.
2. **Direct LLVM Backend (Phase 3):** Wires the typed Facet AST directly to LLVM IR / ORC JIT / `lld` without requiring C as an intermediary.
3. **Edgewise PCC / V7 Migration Path:** Parallel C/PCC lowering (emitting `#line` pragmas and DWARF source-map sidecars) supports migrating V7 Unix / koitix edgewise with byte-identical assembly verification on pure syntactic editions, plus optional Ada differential testing to expose under-specified corners.

---

## 18. Open Design Choices (Compact Decision Queue)

Everything above is settled or integrated. Only these narrow syntax/semantic forks remain open for final sign-off:

1. **Comptime primary spelling:** Keep `compile_if`/`compile_when`/`compile_match` with `□`/`◇` as Unicode aliases, OR make `□`/`◇` sole spelling with no ASCII fallback? And if multi-stage nesting is ever added, reserve `◈` (U+25C8) for fexpr and `⟦ ⟧` for block brackets?
2. **Shift associativity:** Keep `<<`/`>>` left-associative (default), or make right-associative like `^`?
3. **`view` keyword vs. implicit `as` discipline:** Keep explicit `view` type adjective (`let p u16 be view := raw as u16 be`), or let `as` carry view discipline implicitly? And unify `@T` references with §5 view-borrows?
4. **Implicit vs. explicit truthiness:** Allow `if x` via OR-reduce truth-collapse, or require explicit `if x <> 0`?
5. **Fexpr `env_record` mutability:** Immutable-at-capture (maximizes statically compiled set — recommended) vs. live-aliasing mutable slots?
6. **Juxtaposed initializers without `let`:** Keep `let x u32 5` / `var y 0` (settled), or also allow bare `x u32 5;` without `let`?
7. **Comprehension multi-clause meaning:** Does `for x in xs, y in ys yield (x, y)` mean nested Cartesian product or parallel `zip`?
8. **`select` naming collision:** `filter`/`reject` + `select` for index gathering (recommended), OR `select`/`reject` + `gather`/`pick`?
9. **Number tower details:** Exact rational literal (`1r3` vs. `1|180` vs. none); require explicit exact→inexact conversion; affine units (`degC` vs. Kelvin).
10. **Version type placement & edge rules:** Ordered scalar outside number tower (recommended) vs. inside tower; keep `post` rank; ban leading zeros (`rc01`); `+build` equality-only + `semver_precedence(a, b)` helper.
11. **Headerless binary import syntax:** Path-with-extension (`import "path/lib.a"`) vs. logical module name on flat search path (`import "net/http"`, recommended for cross-compilation).
12. **Mixed-direction comparison chain lint:** Keep `a < b > c` legal as `(a < b) and (b > c)` with an optional lint warning?
