# Facet

A systems programming language designed as a direct, disciplined evolution of C: separating **physical representation** (size, layout, endianness, overflow policy, storage) from **logical constraints** (refinement types, tagged sum types, exhaustive matching), repairing C's operator precedence and preprocessor hazards, and keeping every fact about representation knowable from the type.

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

- [`ROADMAP.md`](ROADMAP.md) — phased plan from spec & HBNF grammar through HBNF Tier-2 lowering and the LLVM backend.
- [`spec/`](spec/) — the normative specification documents and design notes:
  - [`spec/facet-chronicle-log.md`](spec/facet-chronicle-log.md) — complete May–September 2026 chronicle design log (full precedence ladder provenance, lost §13 linkage, post-spec subsystems, unclaimed proposals, and spec errata).
  - [`spec/facet-rulings-handoff.md`](spec/facet-rulings-handoff.md) — settled operator and precedence rulings (supersedes v3 where they differ).
  - [`spec/facet-design-report-v3.md`](spec/facet-design-report-v3.md) — full language design report (revision 3).
  - [`spec/facet-grammar.md`](spec/facet-grammar.md) — implementor's EBNF handoff and open questions.
  - [`spec/facet-state.md`](spec/facet-state.md) — concise overview of what is settled vs. open.
  - [`spec/facet-brace-ambiguity-note.md`](spec/facet-brace-ambiguity-note.md) — §3.4 struct literal vs. header brace resolution (`(T){ ... }` recommended).
  - [`spec/facet-initializer-syntax-note.md`](spec/facet-initializer-syntax-note.md) — juxtaposed initializer proposal (`a int 0` vs. `let a int := 0`).
  - [`spec/facet-unary-minus-proposal.md`](spec/facet-unary-minus-proposal.md) — background proposal (settled by §5 of `facet-rulings-handoff.md`).
- [`grammars/`](grammars/) — executable HyperBNF grammars:
  - [`grammars/facet0-words.hbnf`](grammars/facet0-words.hbnf) — lexical tokens (ASCII + Unicode operators, keywords, comments, numbers, strings).
  - [`grammars/facet0.hbnf`](grammars/facet0.hbnf) — Core Facet (`Facet-0`) HBNF grammar evolved from C99.
- [`tests/`](tests/) — grammar verification scripts and `.facet` test cases (`tests/check.sh`).

## License

[ISC](LICENSE).
