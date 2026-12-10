# Facet — Roadmap

> **Scope right now:** Specification and HyperBNF grammars only (modeled on `9Frank`). The AST will later be wired to LLVM for native compilation and to HyperBNF's `languages/` pipeline for source-to-source lowering to C99/C++, Rust, Zig, Ada, and other targets.
>
> **Governing Rule:** Treat Facet as an evolution of standard C — start from C (and `c99.hbnf`) and modify incrementally to fit the Facet specification (`spec/facet-rulings-handoff.md` overrides `spec/facet-design-report-v3.md` wherever they differ).

---

## Phase 0 — Core Facet (`Facet-0`) Spec & Executable HBNF Grammar *(Current)*

- [x] Consolidate Facet specification documents into [`spec/`](spec/).
- [x] Author initial `Facet-0` HBNF grammar ([`grammars/facet0.hbnf`](grammars/facet0.hbnf) + [`grammars/facet0-words.hbnf`](grammars/facet0-words.hbnf)) evolved directly from C99 with Facet's settled operator/precedence table, adjectives, `tunion`, `match`, `let`/`var`/`const`, blocks-as-expressions, and loops.
- [ ] Close the four load-bearing open spec questions (using C-evolution defaults unless overridden):
  1. **Statement termination:** mandatory `;` (C default — simplest lexer, zero ambiguity with juxtaposed type adjectives).
  2. **Struct / enum / tunion declaration syntax:** C-derived `struct Name { field Type; ... }`, `enum Name { ... }`, `tunion Name { Tag(Type); ... }`.
  3. **Control flow / loops:** C-derived `while (cond) { ... }`, `for (init; cond; step) { ... }`, `loop { ... }`, `break`, `continue`, plus labelled blocks.
  4. **Constructor literals in header position (`spec/facet-brace-ambiguity-note.md`):** adopt C compound-literal `(T){ ... }` for construction so `T { ... }` patterns never collide with header braces.
- [ ] Settle secondary open items: block comments (`/* ... */`, nesting?), `match` pattern grammar, `_` digit separators, UAX #31 vs. ASCII identifiers, juxtaposed initializers (`spec/facet-initializer-syntax-note.md`), module/import surface syntax, and `?` postfix reservation.
- [ ] Grow `tests/` with positive and negative `.facet` test suites covering every rule in `facet-rulings-handoff.md` (migrating golden expression tests from `faceparser`).

## Phase 1 — HBNF Integration (`Facet-0` as Tier-2 AST & Default Jet Language)

- [x] Verify `grammars/facet0.hbnf` generates clean parsers across C, Rust, Zig, and Ada via `hbnf` (verified with `hbnf --lint`, `gcc`, `rustc`, `gnatmake`, and `tests/check.sh`).
- [ ] Define the canonical `Facet-0` AST (~20 core node kinds) shared between `facet` and `hbnf`.
- [ ] Build `Facet-0` → C99/C++ lowering (near-identity by design) and verify against `hbnf`'s C test suite.
- [ ] Enable `Facet-0` as the default jet language in HyperBNF (`%emit`, `%where`, `%bind`, `%action`, `%scan`), feeding `languages/{c,rust,zig,ada,...}/` rewriters.

## Phase 2 — Full Facet Specification (`facet.hbnf`)

- [ ] Extend `facet0.hbnf` to full Facet (`grammars/facet.hbnf`):
  - **Disciplined early-C `tunion` overlays** (`layout { ... }` clauses): shared-prefix / common-header field access, arbitrary bit/byte-level tag placement, pointer-tag niches, NaN-boxing, sentinels, and in-place raw-memory/register overlays — recovering what V4–V6 C allowed in an undisciplined way, with verified layout and zero UB.
  - Refinement types (`where self in ...`, `else clamp` / `else exit` / `else fix`).
  - `□` compile-time evaluation & parse-don't-resolve `□if` / `□when` / `□for` / `□match`, and `◇` operatives.
  - Architecture-tagged inline `asm (arch) { ... } clobbers (...) else { ... }`.
  - Implicit generics (`where` constraints), `swap` linearity, views (`raw as u16 be view`), `try` / `erase`, and module/import system (`pub` opt-out).
  - **"Debuggable, not preventive" codebase graph queries** (`intrinsic.callers`/`callees`/`readers`/`writers`/`effects` backed by persisted compiler graph index).
- [ ] Write a formal conformance test suite paired with the specification.

## Phase 3 — Semantic Front End & LLVM Backend

- [ ] Implement name resolution, type checking (separating physical representation adjectives from logical refinement constraints), exhaustiveness checking on `tunion`/`match`, and `□` compile-time evaluation.
- [ ] Wire the typed Facet AST directly to **LLVM** (LLVM IR / ORC JIT / `lld`), emitting native code without requiring C as an intermediary.
- [ ] Implement `--show-resolved` and `facet explain` (transparency/discoverability tooling for representation and storage).
- [ ] Optional binary-section type metadata for headerless linking.
