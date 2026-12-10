# Facet — Current State of the Language

Synthesized from `facet-chat-1.txt`, `facet-chat-2.txt`, `parser-chat.txt`,
and `facet-grammar.md`. Last updated 2026-08-19.

---

## What Facet is

Facet is a **systems language designed as a deliberate alternative to C** —
currently a *specification* (a design report plus a handoff grammar), not an
implementation. A separate, parallel effort in this directory builds a **K&R C
front-end** (`v6c.py` / `cpp.py` / `dialect.py` / `era.py`) whose eventual job
is to translate C into Facet. That transpiler work is about *parsing C*, not
about the language itself; the language's state lives in the report + grammar +
these chats.

The **founding law** (stated in `facet-chat-2`): *every fact about
representation is knowable from the type*. The corollary refined across the
chats: this is a **discoverability** requirement, not a verbosity requirement —
you can write `A ∪ {x}` tersely, but you must be able to ask where the memory
came from and get an answer. This is what `--show-resolved` and `facet explain`
are for: the type is written short, the machinery is queryable. Transparency
and discoverability, not forced abstraction.

---

## Current state, such as it is

The language is **about 60% specified**. Nailed down and internally consistent:

| Area | Status |
|------|--------|
| Lexical structure | Mostly done — Unicode operators, maximal-munch rules, keywords |
| **Precedence table** | Fully specified and argued; "this table *is* the language" |
| Declarations | `define`/`let`/`var`/`const`/`type`/`pub`, aliases |
| Bindings | `let` (immutable) / `var` (mutable) / `const` (compile-time) |
| Type system | Base noun + adjectives, refinements, sum types, references, views, arrays |
| Expressions | `if`-as-expression, `match`, ranges, casts, `try`, `erase` |
| Compile-time | `□` marker — forced eval, `□if`/`□when` conditional (parse-don't-resolve), `◇` fexpr |
| Inline asm | Architecture-tagged, `clobbers`, required portable `else` |
| Generics | Implicit (unbound identifier + `where`), Pascal-style grouped params |

**Unspecified** — the "such as it is" caveat. Thirteen open questions are
collected in the grammar's §9. The four **load-bearing** ones, any one of which
blocks a real parser:

1. **Statement termination** — semicolons vs newlines vs hybrid. Flagged as
   *decide first*; it couples the lexer's newline handling to the
   adjective-juxtaposition type parser.
2. **Struct and enum declaration syntax** — referenced repeatedly ("a comptime
   struct") but never shown.
3. **Control flow** — *no loop construct exists anywhere*. No `for`, `while`,
   `break`, or `continue`. The single largest gap; the chats agree iteration
   over ranges vs collections should be distinct, and
   `map`/`reduce`/`filter`/`fold`/`sort`/`swap` should be fundamental.
4. **Module and import syntax** — §9 gives the *model* (private-by-default,
   `pub`, qualified access, explicit import) but no surface syntax.

Plus smaller ones: block comments and nesting, the pattern language for
`match`, whether `!` is prefix or postfix, whether `.variant` shorthand is a
lexical rule, digit separators, non-ASCII identifiers.

---

## How it differs from C

Four themes.

### 1. The type system — the core split

Facet starts from the observation (opening of `facet-chat-1`) that C's type
system conflates two things: **physical representation** (size, layout,
endianness — what you need for interop) and **logical/constraint type** (what a
value *is allowed to be*). C encodes the first crudely and the second not at
all. Facet makes both first-class, orthogonal axes:

- **Representation as adjectives** on a base type, e.g. `u16 be`,
  `bit32 signed`, `u8 nowrap`. Adjective set: `signed`/`unsigned`/`float`,
  `be`/`le` (**endianness in the type** — C has no way to say this),
  `packed`/`align`/`volatile`, `wrap`/`nowrap`/`sat`/`trap` (**overflow policy
  in the type**), and a storage clause `in heap | static | arena(e) | <ident>`.
- **Refinement types** for the constraint axis:
  `type Pct is u8 nowrap where self in 0..100`. C's answer to "this integer is
  a percentage" is a comment or a convention; Facet states it in the type, with
  `else clamp` / `else exit` / `else fix(self)` repair clauses. This is the
  "second kind of typing" — *refinement typing*, a dependent-typed flavor —
  absent from C entirely.
- **Sum types** (`Pct | RangeError`) with exhaustive `match`. C has the raw
  material (`union` + a tag enum) but the compiler doesn't enforce the pairing.
- **Views**: `raw as u16 be view` — reinterpret a buffer as a typed value
  without a copy, with lifetime scoping via nested blocks. C does this with
  casts and pointer-punning; Facet makes it a named, checked operation tied to
  `swap` as the linearity primitive.
- **Arrays declared by capacity, element type second**: `[..16]u8` (bounded
  inline buffer), `[1..]` (growable, non-empty), `[..]` (growable, may be
  empty). C's `u8[16]` reads "an array of 16 u8s" in a confusing postfix;
  Facet's form makes the container shape a first-class, queryable fact.
- **Function pointers without the spiral rule.** C's `int (*fp)(int)` follows
  from "declaration mirrors use" — the declaration is shaped to echo the call
  `(*fp)(arg)`, and that mirroring is what generates the spiral rule for
  anything nested. Facet abandons the principle outright: a bare function name
  is its address (no `&`, because a function has no by-value form — the same
  "names are addresses" rule the asm floor already uses), `()` is the *sole*
  applicator (`f(x)` only, never `(*fp)(x)`, no optional deref), and the
  function type is spelled `define(params) ret` — the definition minus name and
  body. Because the type is written as a *type* rather than as a mirror of a
  call, the spiral rule never forms. Native multiple returns come free
  (`define divmod(a, b bit32 signed) (bit32 signed, bit32 signed)`). The
  `()`-vs-grouping ambiguity is resolved by position — application is `()` in
  postfix position, grouping in operand position — backstopped by the type
  system requiring the called primary to be function-typed. Assigning one
  function variable to another copies the address (one word). The design also
  turns this into a security win: type-precise forward-edge CFI (the call site
  is known to target only that exact function type), function-pointer forging
  reduced to a checked view event rather than a silent cast, and `-fno-reflect`
  for stripping shipped libraries opaque.

### 2. Operators and precedence — fixing C's mistakes

The precedence table (grammar §2) is explicitly "the language," and it
systematically repairs C's known defects:

- **`=` is equality, not assignment.** Assignment is `:=` (also `←`). C's use
  of `=` for assignment is the single most-cited source of bugs; Facet splits
  it.
- **The bitwise band sits *above* comparison.** In C, `a & b == c` parses as
  `a & (b == c)`, wrong essentially always. Facet makes `&`, `&|`, `|` bind
  tighter than `=`/`<`/`>`.
- **Shift moved up to the exponent tier** — `<<`/`>>` bind tighter than `*`,
  not looser than `+`. (C's placement of shift below addition is the famous
  mistake that makes `a << 1 + 1` a trap.)
- **`^` is exponent, not XOR.** XOR is `&|` (or `⊕`). `^` being power lets
  `x^2` read like the superscript in a math paper.
- **Comparison chains**: `a < b < c` desugars to `(a < b) and (b < c)` with the
  middle operand evaluated *once*. In C, `a < b < c` means `(a < b) < c`,
  almost never intended.
- **Word operators**: `and`/`or`/`xor`/`not` instead of `&&`/`||`/`!`. No
  `==`; inequality is `/=` (or `≠`).
- **Unicode spellings are first-class**: `←` `≠` `≤` `≥` `⊕` `¬` lex to the
  same tokens as their ASCII digraphs.
- **`-2^2` is a parse error**, not silently resolved either way — you must
  write `(-2)^2` or `-(2^2)`.

The stated ambition: a reader of **ACM pseudocode** should be able to eyeball
Facet code without unlearning symbols — pseudocode's notation with the
representation restored.

### 3. Compile-time — structural, not textual, marked by `□`

C's compile-time story is the preprocessor: `#ifdef`/`#if` are *text
substitution* run before the compiler, with no scoping, no type-checking, and
only able to see what's been `#define`d. Facet replaces this with one uniform
compile-time marker: **`□`** (U+25A1 WHITE SQUARE), S4 modal necessity.

`□` is not an arbitrary glyph. Davies & Pfenning's *A Modal Analysis of Staged
Computation* identifies `□A` with closed code evaluable at an earlier stage —
"necessary" = true in all worlds = determined independent of runtime inputs. It
is prefix-form, so `□(fib 30)` reads correctly to anyone with logic training.
The design is **non-nesting**: one stage boundary, no escape operator.
Multi-stage (MetaML/MetaOCaml) only matters once you generate code that
generates code.

`□` **replaces the `compile_` prefix convention outright**, and covers both of
its jobs:

- **Compile-time evaluation** — `□e` means *evaluate `e` now, at compile time,
  and splice the value*: the single-stage model of Zig `comptime`, C++
  `consteval`, D CTFE, and Lisp `#.`. `□ f(x)` forces a call to run early.
- **Compile-time conditionals** — `□if` (statement scope) and `□when`
  (declaration scope) re-spell `compile_if`/`compile_when`. They are
  **structural** — real parsed blocks, not text — and their unmatched branches
  are **parsed but not name-resolved**, so they may reference symbols absent on
  the target. Hard requirement on any front end: fully parse dead branches,
  skip resolution. C's `#ifdef` "achieves" this only because it isn't a
  compiler at all.
- **Fexprs/operatives** — the dual **`◇`** (possibility) marks a function that
  receives its arguments *unevaluated*: the opposite end of the binding-time
  lattice from `□`'s closedness, the captured environment riding inside the
  diamond.
- Compile-time discipline stays a *modifier on a construct*: `□for`, `□match`,
  and any future compile-time form inherit the rule by prefixing.
- Inline `asm` blocks are architecture-tagged (`asm (x86_64) { ... }`) with
  `clobbers` and a **required portable `else` fallback**, composing with `□if`.

Aspiration from `facet-chat-2`, not yet in the grammar: embed type signatures +
version info in a **binary section** (ELF already allows arbitrary sections;
the macOS/Windows DLL question was raised) so you could *link without header
files*, generating a header from the binary on demand. Direction, not spec.

### 4. Everything is private and explicit by default

Modules are private-by-default with `pub` as the opt-out and explicit imports —
versus C's model where everything in a header is public by textual inclusion
and there are no real modules at all.

---

**One-line answer:** Facet is a not-yet-implemented systems-language spec whose
central bet is that C's type system wrongly conflates *memory representation*
with *logical constraints*, and that both should be first-class and queryable —
so it adds refinement types, endianness/overflow adjectives, sum types and
views, then rebuilds the operator/precedence table to match pseudocode rather
than C's keyboard artifacts, and replaces textual `#ifdef` with structural,
parse-don't-resolve `□`-marked compile-time forms. It's coherent on expressions,
types, and compile-time; it still has no loops, no struct/enum/module syntax,
and an undecided statement terminator.
