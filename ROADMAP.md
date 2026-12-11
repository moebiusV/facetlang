# Facet — Roadmap

> **Scope right now:** Specification and HyperBNF grammars only (modeled on `9Frank`). The AST will later be wired to LLVM for native compilation and to HyperBNF's `languages/` pipeline for source-to-source lowering to C99/C++, Rust, Zig, Ada, and other targets.
>
> **Governing Rule:** Treat Facet as an evolution of standard C — start from C (and `c99.hbnf`) and modify incrementally to fit the canonical specification ([`spec/facet-v4.md`](spec/facet-v4.md)).

---

## Phase 0 — Core Facet (`Facet-0`) Spec & Executable HBNF Grammar *(Current)*

- [x] Consolidate the entire Facet design chronicle, restored §13 Linkage, disciplined early-C `tunion` overlays, and all May–December 2026 rulings into one canonical specification ([`spec/facet-v4.md`](spec/facet-v4.md)) and remove all superseded pre-v4 drafts.
- [x] Author initial `Facet-0` HBNF grammar ([`grammars/facet0.hbnf`](grammars/facet0.hbnf) + [`grammars/facet0-words.hbnf`](grammars/facet0-words.hbnf)) evolved directly from C99 with Facet's settled precedence ladder, adjectives, `tunion` + `layout` overlays, `match`, `let`/`var`/`const`, `progn` blocks, and loops.
- [x] Settle the four load-bearing Phase-0 surface choices (mandatory `;`, C-derived `struct`/`union`/`enum`/`tunion` with Plan 9 anonymous headers, C-derived loops + `for...fold`/`for...yield`, and `(T){ ... }` compound-literal constructors).
- [ ] Close the compact remaining decision queue in [`spec/facet-v4.md` §18](spec/facet-v4.md#18-open-design-choices-compact-decision-queue).
- [ ] Grow `tests/` with positive and negative `.facet` test suites covering every rule in `spec/facet-v4.md` §4 (migrating golden expression tests from `faceparser`).

## Phase 1 — HBNF Integration (Sister Language First, Then Tier-2 AST)

- [x] Verify `grammars/facet0.hbnf` generates clean parsers across C, Rust, Zig, and Ada via `hbnf` (verified with `hbnf --lint`, `gcc`, `rustc`, `gnatmake`, and `tests/check.sh`).
- [ ] Start `Facet-0` as a sister language in HyperBNF (`languages/facet/`) while HBNF finishes its flexible Parser IR, `layouts/`, and `languages/` rewrite backends.
- [ ] Define the canonical `Facet-0` AST (~20 core node kinds) shared between `facet` and `hbnf`.
- [ ] Build `Facet-0` → C99/C++ lowering (near-identity by design) and verify against `hbnf`'s C test suite.
- [ ] Once HBNF's `layouts/` and `languages/` are built over the Parser IR, insert `Facet-0` cleanly between layout-shaped Parser IR and target languages as HBNF's Tier-2 AST and default portable jet language (`%emit`, `%where`, `%bind`, `%action`, `%scan`).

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
