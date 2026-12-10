# C4 (Project Facet)

*Explosively powerful. Give me back my portable assembler.*

**Facet** is the design project; **C4** is the language: a systems programming language evolved directly from standard C, separating **physical representation** (size, layout, endianness, overflow policy, storage) from **logical constraints** (refinement types, layout-explicit `tunion` overlays, linear views), repairing C's operator precedence and preprocessor hazards, and keeping every fact about representation knowable from the type.

**Status:** specification and HBNF grammars (revision 0.1). No compiler backend yet — the AST will later be wired to LLVM (and translated to C99/C++, Rust, Zig, Ada, and other targets through [HyperBNF](https://github.com/moebiusV/hbnf)).

## Governing Rule

> **Start from standard C, then modify it to fit the Facet specification.**

Where the Facet specification is silent, standard C semantics win; where the Facet specification speaks, it wins. This keeps Core Facet (`Facet-0`) concrete, immediately parseable by an HBNF grammar evolved from `c99.hbnf`, and trivially lowerable to C99 during bootstrap before LLVM code generation is wired up.

## Key Properties

- **Representation vs. logic split:** Representation lives in type adjectives (`u16 be`, `u32 le`, `packed`, `align(N)`, `wrap`/`nowrap`/`sat`/`trap`, `view`, `in heap | static | arena(e)`); logical constraints live in refinement types (`type Pct is u8 nowrap where self in 0..100`) and tagged sum types (`tunion` with exhaustive `match`).
- **Repaired operator & precedence ladder:** Monotonic precedence from tight unary (`~`, `not`, `@`, `!`, `-`, `+` — including `-3^2 = (-3)^2 = 9`), right-associative exponentiation (`^`), shifts (`<<`, `>>`) at the exponent tier, multiplicative, additive, bitwise (`&`, `&|`/`⊕`, `|`) *above* comparison, chainable comparisons (`=`, `<>`/`≠`, `<`, `<=`/`≤`, `>`, `>=`/`≥`, `in`), logical keywords (`and`, `xor`, `or`), and right-associative assignment/mini-folds (`:=`/`←`, `+=`, `^=`, `&|=`). No `==`, no `?:`, no comma operator.
- **Structural compile-time:** Replaces C's textual preprocessor with `□`-marked compile-time evaluation and parse-don't-resolve conditionals (`□if`, `□when`), plus `◇` operatives.
- **Blocks as expressions:** Braced blocks yield the value of their trailing expression (`progn` semantics); `let` is immutable, `var` is mutable, `const` is compile-time.
- **Debuggable, not preventive:** Chooses *Least Astonishment Given Full Authority* over forced monadic/`Io` parameter threading — persisting the compiler's call, data-flow, and effect graphs (`intrinsic.callers`/`readers`/`writers`/`effects`, `--show-resolved`, `facet explain`) rather than forbidding ambient state.
- **Disciplined early-C overlays:** `tunion` with layout clauses, Plan 9 anonymous headers, and tracked views recover everything earliest C (V4–V6) allowed in an undisciplined way — with verified layout and zero UB.
- **HBNF integration:** Core Facet (`Facet-0`) serves as HyperBNF's default jet language and Tier-2 lowering AST, so HBNF parsers and grammar helpers compile across C, Rust, Zig, Ada, and future targets from one grammar.

## Repository Layout

- [`book/`](book/) — ***The Design of C4*** (`buildabook` volume, 52 pages): narrative chapter-by-chapter book starting from "Where Did the Fun and Power Go?" and the 12 Warts of C through every mechanism, built to [PDF](book/the-design-of-c4.pdf) and [HTML](book/the-design-of-c4.html).
- [`ROADMAP.md`](ROADMAP.md) — phased plan from spec & HBNF grammar through HBNF Tier-2 lowering and the LLVM backend.
- [`spec/`](spec/) — canonical language specification and provenance:
  - [`spec/facet-v4.md`](spec/facet-v4.md) — **canonical unified specification (Revision 4.0)**: single authoritative spec integrating all settled rulings, the precedence ladder, disciplined early-C `tunion` overlays, restored §13 Linkage, guaranteed DCE, C-like modules, number tower / COBOL `PIC` / units / algebras, combinators, reentrancy/SMP, `facetver`, and open design choices.
  - [`spec/facet-chronicle-log.md`](spec/facet-chronicle-log.md) — complete May 2025 – September 2026 chronicle provenance log across all 22 design threads.
- [`grammars/`](grammars/) — executable HyperBNF grammars:
  - [`grammars/facet0-words.hbnf`](grammars/facet0-words.hbnf) — lexical tokens (ASCII + Unicode operators, keywords, comments, numbers, strings).
  - [`grammars/facet0.hbnf`](grammars/facet0.hbnf) — Core Facet (`Facet-0`) HBNF grammar evolved from C99.
- [`tests/`](tests/) — grammar verification scripts and `.facet` test cases (`tests/check.sh`).

## License

[ISC](LICENSE).
