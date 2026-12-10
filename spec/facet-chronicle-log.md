# Facet — Complete Chronicle Design Log (May – September 2026)

*Comprehensive forensic inventory of every Facet design discussion, proposal, ruling, historical investigation, and unratified idea mined from the Chronicle archive (`conversations.db`), cross-checked against the files in [`spec/`](.).*

**Tag Legend**
- **`[SETTLED]`** — Explicitly approved or confirmed by David in the chronicle.
- **`[PRESENTED / UNCONFIRMED]`** — Presented in chat without explicit rejection or formal ratification. Highlighted so David can review and claim the ones he liked.
- **`[REJECTED / SUPERSEDED]`** — Explicitly dropped or replaced by a later ruling (reason noted).
- **`[NOT IN SPEC]`** — Present in the chronicle, missing from `facet-design-report-v3.md` and/or `facet-grammar.md` / `facet-state.md` / `facet-rulings-handoff.md`.

---

## Source Threads Indexed (22 Threads, May 2025 – Sep 21, 2026)

### Pre-Facet Genesis Threads (May 2025 – May 17, 2026 — Before It Was Named "Facet")

| Thread | Platform | Dates (UTC) | Msgs | Pre-Facet Contribution |
|---|---|---|---|---|
| **2416** | `grok_x` | 2025-05-28 | 14 | One-Reference-Only (ORO) memory management (newLISP vs. Common Lisp) — earliest seed of single-owner linear memory without borrow-checker ceremony. |
| **2976** | `grok_x` | 2025-07-13 | 8 | C3 scoped temp allocation vs. newLISP ORO (*"in lisp, an evaluation level is the same as a scope... their memory management is about as equivalent as it is possible to be"*). |
| **2977** | `grok_x` | 2025-07-13 | 4 | C3 vs. C vs. Zig systems-programming evaluation. |
| **2248** | `grok_x` | 2025-08-01 | 6 | HolyC vs. regular C. |
| **2355** | `grok_x` | 2025-08-25 | 6 | Ada vs. Rust / C++ / COBOL learning curve & FFI. |
| **125** | `claude_web` | 2026-02-11 | 402 | **newLISP Module System paper** (Modula-2/SML backbone, private-by-default, explicit `pub`, qualified access, selective unqualified import + rename, load-once, DAG cycles) — directly carried into Facet's module design. |
| **1451** | `grok` | 2026-03-20 | 6 | Zig vs. Rust vs. Odin 2026 comparison. |
| **213** | `claude_web` | 2026-03-29 | 6 | **Genesis I — "C language syntax and semantics flaws":** David's 12-wart C audit (UB, spiral-rule pointer syntax, `++`/`--` eval order, preprocessor, implicit decls, array decay, NUL strings, `switch` fallthrough, int promotion, weak `typedef`, sequence points, `volatile`) tested against **D** (fixes ~10/12, rejected for GC & template error walls). |
| **289** | `claude_web` | 2026-05-17 | 16 | **Genesis II — "Low-level C variant with transparent assembly interop":** **First thread where David explicitly sets Facet's design parameters (8 days before Thread 267 named it!)** — no backward-compat shackles, transparent CPU/GPU asm interop, zero UB, exact memory/disk/wire layout, separating abstract types from physical representation, non-opaque function pointers with calling conventions (10–50 line newLISP FFI without `libffi`), banning `<>` for generics, ditching CPP for Lisp-like comptime, no function coloring, rejecting forced monadic/`Io` parameter threading, and the **"Debuggable, Not Preventive"** codebase-as-queryable-graph principle (`@callers`/`@readers`/`@writers`/`@effects`). |

### Core & Post-Spec Facet Threads (May 25 – Sep 21, 2026)

| Thread | Platform | Dates (UTC) | Msgs | Topic & Principal Contributions |
|---|---|---|---|---|
| **267** | `claude_web` | 2026-05-25 → 08-25 | 293 | **Founding thread:** representation vs. logic split, views, adjectives, refinements, inline `asm`, **precedence ladder (full evolution)**, `define`, `@`/`!` refs, `^` exponent, `&|` XOR, `tunion`/`match`, `progn` blocks, mini-folds, `<>`, Position B tight unary `-`, reentrancy/SMP brainstorm. |
| **423** | `claude_web` | 2026-06-30 | 22 | Funarg problem & fexpr compilation (Kraken/Braswell, Fexpress/Angle); **hybrid fexpr compilation + linkable `eval(term, env_record)`**. |
| **501** | `claude_web` | 2026-08-11 → 08-19 | 57 | **Lost §13 Linkage:** binary-section type metadata (`.facet.iface`, `.facet.symtab`, `.text.facet.*`), default `extern "C"`, dual-body opt-in compilation, two-hash split, `facet explain`, `facet abi-diff`, ACM pseudocode parity, headerless binary `import`. |
| **506** | `claude_web` | 2026-08-15 | 2 | History of `[]` array indexing (ALGOL 58 → BCPL `v!i` → B pointer arithmetic → C; Ada's `A(I)` counter-tradition). |
| **513** | `claude_web` | 2026-08-19 | 34 | Historic Unix C (V4–V8, 32V, SysIII, BSD) `opdope[]` / `cgram.y` precedence forensics; 61/196 C-vs-Facet divergence set; K&R juxtaposed initializers. |
| **514** | `claude_web` | 2026-08-19 | 9 | **Modal logic symbols:** `□` (U+25A1) comptime necessity, `◇` (U+25C7) fexpr/operative possibility, `◈` & `⟦ ⟧` multi-stage alternatives. |
| **515** | `claude_web` | 2026-08-19 | 8 | Unix V10 & Plan 9 C dialect (anonymous structs, no `#if`, structure displays, UTF-8 identifiers); recovery of `@`/`!` FORTH-inversion debate. |
| **1923** | `claude_cli` | 2026-08-19 | 53 | Synthesis of `facet-state.md`; ruling adopting `□`/`◇` over `compile_` prefix. |
| **1918** | `claude_cli` | 2026-08-24 → 09-02 | 9,239 | **`faceparser` implementation:** pcc dialect target, `#line`, `-a >> b` discovery driving tight unary `-`, `^` non-`pow()` lowering, `x =- 4` hard error, brace ambiguity note, four-slot `for`, juxtaposed initializers note. |
| **529** | `claude_web` | 2026-08-27 | 6 | Ada evolution vs. Facet convergence: SPARK proof layer, `in`/`out`/`inout` modes, `pure`/`Global`, `aliased`, representation clauses, RM 11.6 check reordering. |
| **552** | `claude_web` | 2026-09-11 → 09-15 | 30 | **Post-spec expansion:** PCC fork + edgewise V7 migration, **guaranteed Scheme-TCO-grade DCE**, **C-like module system**, **static Scheme number tower**, **COBOL `PIC` / decimal rank / rounding**, **F# erased units**, **parameterized algebras**, **LAPACK/Fortran/Ada optimization signatures**, C header emission. |
| **561** | `claude_web` | 2026-09-15 | 15 | Adjacent Trading Harness Ada 2022/SPARK analysis (128-bit decimal money & unit types paralleling Thread 552). |
| **562** | `claude_web` | 2026-09-15 | 6 | **PARI/GP vs. Facet expression & precedence comparison** (validating raised shifts, right-assoc `^`, `<>`, no silent grouping). |
| **748** | `grok` | 2026-09-16 | 10 | Ada token usage vs. FacetLang as a 2–5× lower-token LLM alternative. |
| **567** | `claude_web` | 2026-09-17 | 4 | **Post-spec functional programming:** `map`/`filter`/`reject`/`compact`/`fold`/`reduce`, guaranteed fusion, `for...fold`, `for...yield`, eager default + explicit `lazy`/`collect`, `unfold`/stackless generators, best-effort + opt-in `tail`. |
| **573** | `claude_web` | 2026-09-20 → 09-21 | 17 | **Post-spec versioning & LSP:** `facetver` per-file directive, first-class `v`-prefix PEP-440 + natural-sort version type, LSP recovery & inlay-hint architecture. |

---

## Part 0: Pre-Facet Genesis — Setting the Parameters Before the Name (`T213` & `T289`)

Before the name **Facet** was coined on May 25, 2026 (`Thread 267`), David established the exact problem statement and founding parameters across two direct predecessor threads (building on 2025–early 2026 explorations of ORO/C3 scoped memory [`T2416`, `T2976`], Zig/Odin/Ada/HolyC [`T2977`, `T2248`, `T2355`, `T1451`], and the newLISP module paper [`T125`]):

1. **The 12-Wart C Audit & Why D Wasn't Enough (`[Thread 213, seq 0–5, 2026-03-29]`):**
   - David kicked off by cataloging C's core defects (UB weaponization, deep pointer syntax / spiral rule, `++`/`--` prefix-vs-postfix sequencing), expanded into a 12-item checklist (adding textual preprocessor, implicit declarations, array-pointer decay, NUL-terminated strings, default `switch` fallthrough, `-1 > 1u` integer promotions, non-distinct `typedef`, sequence points, and `volatile` concurrency misuse).
   - Tested **D** against the list: D cleanly solved ~10 of 12 (left-to-right types, fat slices, CTFE/`static if`, `goto case` fallthrough, defined evaluation order, `shared`), **but failed on mandatory GC** (disqualifying hard-real-time/embedded/OS work) and C++-class template error diagnostics.
2. **Setting Facet's Founding Charter (`[Thread 289, seq 0–15, 2026-05-17]` — 8 days before Thread 267):**
   - **No backward-compatibility shackles; transparent CPU/GPU assembly interop** with target/platform awareness built into compilation (`seq 0`) `[SETTLED]`.
   - **Zero UB + exact queryable & specifiable memory, disk, and wire layout** (`seq 0`) `[SETTLED]`.
   - **Founding type-system diagnosis:** C types conflate *abstract meaning* with *physical memory/disk/wire representation* (`seq 0`) — picked up directly as the opening premise of Thread 267 eight days later `[SETTLED]`.
   - **Non-opaque function pointers with explicit calling conventions:** real addresses, enabling a 10–50 line newLISP FFI callback shim with no `libffi` (`seq 0`) `[SETTLED]`.
   - **Ban `<>` for generics** on aesthetic and parsing grounds (`seq 7`) `[SETTLED]`.
   - **Eliminate C's textual preprocessor** in favor of Lisp-macro-like / compile-time mechanisms (`seq 7`) `[SETTLED]`.
   - **Reject function coloring** (avoiding async/sync ecosystem fragmentation, `seq 7`) `[SETTLED]`.
   - **Reject forced monadic / capability-threading discipline** (`seq 10, 12`): David explicitly rejected both Haskell `IO` and Zig 0.16's mandatory `Io` parameter threading (*"io taints everything it touches. in the camp that I always want the freedom to cheat by reading a global"*) → **a language should let you choose your own discipline rather than impose one** `[SETTLED]` `[NOT IN SPEC]`.
   - **Founding Principle — "Debuggable, Not Preventive" (`seq 14–15`) `[SETTLED — affirmed 2026-12-10]` `[NOT IN SPEC in report-v3]`:**
     - David (`seq 14`): *"sometimes you want action at a distance. just not spooky. so.... everything a function uses should have a debug tool the language should make it easy to see all incoming edges of the graph from everywhere in the codebase so you have an idea where to look for the bug. or the source of the 'spooky action'. **make it debugable, don't prevent it.**"*
     - **Principle of Least Astonishment Given Full Authority** (vs. Principle of Least Authority): instead of forbidding ambient/global state, persist the call-graph, data-flow, and effect-graph that the compiler already builds, and expose them as first-class compiler/IDE/reflection queries (`seq 15`):
       - `@callers(foo)` / `@callees(foo)` (or `intrinsic.callers` / `intrinsic.callees`) — transitive call graph.
       - `@readers(global_x)` / `@writers(global_x)` — every read/mutation of a global across the codebase.
       - `@effects(foo)` — full transitive effect closure (I/O, allocation, syscalls, shared-state writes).
       - **Warn-not-forbid annotations** — surface hidden dependencies at call sites in IDE/compiler without blocking compilation.
       - **Persistent incremental on-disk graph index** shared by compiler, IDE, debugger, REPL, and program reflection (SLIME `who-calls`/`who-sets` + Smalltalk senders/implementors + time-travel `rr` integration).

---

## Part I: The Crown Jewel — Complete Precedence Ladder Chronicle

> *"This table **is** the language."* — [`archive/facet-state.md`](archive/facet-state.md)

### 1.1 Final Settled Precedence Ladder (Tightest → Loosest)

| Tier | Role | Operators (ASCII / Unicode) | Assoc | Status & Key Semantics |
|---|---|---|---|---|
| 1 | **Postfix** | `f(...)`, `a[...]`, `.field`, `x++`, `x--` | Left | `[SETTLED]` `?` reserved for future `tunion` error propagation (`f()?`); `++`/`--` reinstated `[T267, seq 277–278]`. |
| 2 | **Unary (ALL tight)** | `~`/`¬`, `not`, `@`, `!`, `-`, `+`, `++x`, `--x` | Right (prefix) | `[SETTLED]` **Position B (Excel / Trit Ruling, Aug 25):** ALL unaries bind tighter than every binary op (`-3^2 = (-3)^2 = 9`; `-a >> b = (-a) >> b`). **Dereference is PREFIX `!r`** (`[T267, seq 291–292]`, fixing the postfix `x!` bug in `facet-rulings-handoff.md` §9). `not a = b` parses as `(not a) = b` (guarded by strong typing). |
| 3 | **Exponent** | `^` | **Right** | `[SETTLED]` Reclaimed from XOR (Knuth/TeX, Iverson's J, ALGOL 60, BASIC). `a^b^c = a^(b^c)`. Must **not** lower to C `pow()` (returns `double`, breaking `a \| b ^ c`) — emit typed `facet_powi`/`u`/`f`/`d` (`[T1918, seq 136, 197]`). |
| 4 | **Shift (base-2 exp)** | `<<` `>>` | Left *(open: R?)* | `[SETTLED]` Sits at the exponent tier, above `*` (Algol W nearest ancestor; PARI/GP lifts to `*`). `x << n = x · 2^n`. *(Open question: right-assoc like `^`? `[T1918, seq 255]`)* |
| 5 | **Multiplicative** | `*` `/` `%` | Left | `[SETTLED]` Linear scaling. |
| 6 | **Additive** | `+` `-` | Left | `[SETTLED]` Offset. Semantically `x - y ≡ x + (-y)` (two's-complement ALU honesty — subtraction inherits `+`'s `wrap`/`sat`/`trap` rule `[T267, seq 162–164]`). |
| 7 | **Bitwise AND** | `&` | Left | `[SETTLED]` Boolean-ring product (true for 1/4 of pairs). `∧` dropped (looks like `^`). |
| 8 | **Bitwise XOR** | `&|` / `⊕` (U+2295) | Left | `[SETTLED]` Boolean-ring sum mod 2 (2/4 of pairs). `&|` motivated by `(A ∧ ¬B) ∨ (¬A ∧ B)`. (`><` floated `[T501, seq 45]`.) |
| 9 | **Bitwise OR** | `|` | Left | `[SETTLED]` Boolean-ring join (3/4 of pairs). `∨` dropped (lookalike). |
| 10 | **Range** *(Core)* | `..` (inclusive), `...` (exclusive) | Non-assoc | `[SETTLED]` `..` inclusive (`0..255`, primary); `...` exclusive (`0...len`, rare `[T267, seq 130–139]`). |
| 11 | **Comparison (Predicate)** | `=` `<>`/`≠` `<` `<=`/`≤` `>` `>=`/`≥` `in` | **Chainable** | `[SETTLED]` Value-to-boolean seam. `a < b < c` desugars to `(a < b) and (b < c)` with `b` evaluated **once** `[T267, seq 68–74]`. `=` is equality ONLY; `<>` replaced `/=` on Aug 24 when `/=` became divide-assign. |
| 12 | **Logical AND** | `and` | Left | `[SETTLED]` Word-only, short-circuit, boolean product. |
| 13 | **Logical XOR** | `xor` | Left | `[SETTLED]` Word-only, evaluates both operands, boolean sum. |
| 14 | **Logical OR** | `or` | Left | `[SETTLED]` Word-only, short-circuit, boolean join. |
| 15 | **Assignment & Mini-Folds** | `:=`/`←`, `+= -= *= /= %= <<= >>= ^= &= |= &|=` | **Right** | `[SETTLED]` Expression yielding assigned value, right-assoc chaining (`a := b := c`). `:=` is identity element; `x op= a, b, c` is `x := fold(op, x, a, b, c)`. **`x =- 4` is a hard syntax error** (V6 `=op` forbidden `[T1918, seq 886–890]`). |

**Explicitly excluded from the ladder (`[SETTLED]`):**
- No `==`, no `!=`, no `&&`, no `||`, no `^^`.
- No `?:` ternary (`if ... then ... else` is the sole conditional expression; `?` reserved for `tunion` error propagation).
- No comma sequence operator (`{ a; b; c }` `progn`-style blocks sequence directly; comma is separator only).
- No V6 `=op` compound assignment (`x =- 4` is a hard syntax error).
- No whitespace-sensitive precedence (`- -x` never collapses to `--x`, and `x-3` / `x - 3` both parse as binary subtraction).

### 1.2 Governing Design Principles Behind the Ladder

1. **One Monotonic Gradient ("Pascal's Gradient Finished")** `[T267, seq 75–86, 170–172]`: Stronger scaling / higher selectivity binds tighter from top to bottom. Wirth placed `and` at multiplicative and `or` at additive; Facet finishes the three-band tower (integer → bitwise → logical) with comparison as the seam.
2. **Producers Bind Tighter Than Consumers** ("Booleans at the Bottom") `[T267, seq 66–94]`: Arithmetic produces numbers → Bitwise operates on bits → Comparison converts values to booleans → Logical keywords combine booleans. Placing bitwise *below* `+ -` AND *above* `=` resolves both C traps simultaneously (`base + offset & MASK` AND `x & FLAG = FLAG` both parse right with zero parentheses).
3. **Repeating Product / Sum / Join Motif** `[T267, seq 81–86]`: Both the bitwise band (`& > &| > |`) and the logical band (`and > xor > or`) follow the exact Boolean-ring order (product > sum mod 2 > lattice join; selectivity 1/4 > 2/4 > 3/4).
4. **Sigil = Bitwise, Word = Logical** `[T267, seq 66–74, 159–161, 200–213]`: Visual altitude gap prevents mistaking `&` for `and` (no `&&`/`||`, no polymorphic `xor`, no `∧`/`∨`).
5. **Four-Pillar Hardware-Honest Derivation (§4.10)** `[T267, seq 173–175]`:
   - `shift` = base-2 exponentiation (`x << n = x · 2^n`).
   - `x - y` = `x + (-y)` (two's-complement adder; one overflow rule instead of two).
   - `bitwise op` = logical op applied in parallel across bits.
   - `NOT` (`~` / `not`) = XOR with all-ones of target width ($N$ bits, or 1 bit after OR-reduce).
6. **Right-Associativity = Outward-Nesting Family** `[T267, seq 190–199]`: Exponent towers (`a^b^c`), `if ... else if`, curried function arrows, cons `::`, and chained assignment (`a := b := c`).
7. **No Silent Grouping Where Reasonable Readers Disagree (§4.11)** `[T267, seq 190–199]`: Retained as a standing principle (the initial `-2^2` instance was resolved by Position B on Aug 25).

### 1.3 Full Evolution Timeline of the Precedence Ladder

| Stage | Date | Milestone & Decision |
|---|---|---|
| **1. Eyeball / Parenthesize-to-Mix** | May 25 (`T267 seq 44–53`) | Pony/Zig-style error on mixing bitwise/shift/comparison. `[REJECTED / SUPERSEDED]` |
| **2. BERLDMAS** | May 25 (`T267 seq 54–57`) | David lifts `<<`/`>>` above `* / %`. David tests *"rarity → tighter"* heuristic; disproved by `&` alignment vs. flag-test conflict and dropped. |
| **3. BERLDMASAXOE** | May 25 (`T267 seq 57–65`) | David puts bitwise below `+ -` and comparison at the bottom, dissolving the `&` paradox. Splits `=` (equality) from `:=` (mutation). `<-` rejected (R's `x <- 1` vs `x < -1` hazard). **The Bracketizer** validation tool proposed. |
| **4. BERLDMASAXOCL & Chaining** | May 25–26 (`T267 seq 66–80`) | Comparison chaining (`a < b < c`, middle eval'd once). Logical ops split to floor as keywords `and`/`xor`/`or` (David overrules AI to keep `xor`). Shifts occupy `E` tier directly. |
| **5. Product/Sum/Join Motif** | May 26 (`T267 seq 81–86`) | Flat bitwise/logical bands ordered into `& > ^ > |` and `and > xor > or`. |
| **6. Booleans at Bottom & `/=`** | May 26 (`T267 seq 87–94, 159–169`) | `not` initially placed at boolean floor (Python-style); `←` accepted; `!=` replaced by `/=`. |
| **7. `^` Exponent, `&\|` XOR, Tight `not`** | Jun 7 (`T267 seq 170–226`) | `^` reclaimed for right-assoc exponentiation; `&|`/`⊕` becomes bitwise XOR; `not` moved to top unary tier (Pascal-style); `∧`/`∨`/`↑` dropped; `-2^2` temporarily a parse error. |
| **8. Mini-Folds, `<>`, `++`/`--`** | Aug 24 (`T267 seq 271–280`) | `:=` becomes expression + right-assoc mini-folds (`^=`, `&|=`, multi-arg `x += a, b, c`); `/=` reclaimed for divide-assign → not-equal finalized as **`<>`/`≠`**; `++`/`--` reinstated; unary `-` briefly tried at additive tier (newLISP `-x = 0 - x`). |
| **9. Position B: Tight Unary `-` & Prefix `!r`** | Aug 25 (`T267 seq 287–292`, `T1918 seq 255–890`) | `faceparser` reveals additive-tier `-` silently breaks `-a >> b` vs. C (`-(7>>1) = -3` vs `(-7)>>1 = -4`). **Final Excel/Trit ruling:** `-`/`+` bind tight (`-3^2 = 9`, `-a >> b = (-a) >> b`), no whitespace sensitivity. Prefix `!r` confirmed. `x =- 4` hard error. `^` lowers to typed `facet_pow*` (never `pow()`). |
| **10. PARI/GP Cross-Check** | Sep 15 (`T562 seq 0–5`) | External validation: PARI/GP independently lifted `<<`/`>>` (to `*`), made `^` right-assoc, made assignment an expression, and used `<>`/`/=`. Facet improves on GP by forbidding silent lvalue regrouping (`1 + x = 1`), binding unary `-` tight, providing bitwise ops above comparison, chaining comparisons, and encoding overflow honestly. |

### 1.4 Historic Unix C Precedence Forensics (`Thread 513` & `Thread 506`)

- **Ritchie's `opdope[]` frozen 1974–1979 (`[T513, seq 17–29]`):** V4, V5, V6, and V7 share identical precedence tables — and **`|` and `^` are CO-EQUAL at precedence 15** (left-associative: `a | b ^ c` = `(a|b)^c`, NOT ANSI C's `a|(b^c)`).
- **32V / pcc split & SysIII schizophrenia (`[T513, seq 19, 27, 29]`):** 32V's `cgram.y` split `|` and `^` into the modern ANSI order. System III (1980) shipped **both** compilers (`cc/pdp11/c05.c` co-equal vs. `cc/vax/mip/cgram.y` split) — the exact same C expression parsed differently on PDP-11 vs. VAX.
- **C-vs-Facet divergence set (`[T513, seq 13]`):** Exactly **61 of 196** ordered binary operator pairs diverge between C and Facet (22 from `^` semantic collision alone).
- **K&R juxtaposed initializers (`[T513, seq 23–25]`):** V4/V5/V6 were 100% juxtaposed (`int rflg 1;`), V7 23%, 32V 8% — directly inspiring Facet's optional juxtaposed initializers.
- **Array `[]` history (`[T506, seq 0–1]`):** Originated in ALGOL 58 to separate array indexing from FORTRAN `A(I)` calls without symbol-table feedback → BCPL (`v!i`) → B (`E1[E2] ≡ *(E1+E2)`). Ada kept `A(I)` to keep arrays and functions interchangeable.

---

## Part II: Master Design Inventory by Subsystem

### 2.1 Philosophy, Founding Law, Naming & C-Baseline

| Item | Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **Representation vs. Logic split** | Physical representation (transparent bit patterns) separated from logical constraints (opaque invariants/refinements). | `[SETTLED]` | Yes | `[T267, seq 0–8]` |
| **Refined Founding Law (Discoverability)** | Every fact about representation is *knowable* from the type (not forced to be written noisily); spec defaults + `--show-resolved` / `facet explain`. | `[SETTLED]` | Yes (`report-v3`, `state.md`) | `[T267, seq 214, 226]`, `[T501, seq 46–47]` |
| **Governing C-Baseline (pcc dialect)** | Standard C (modern pcc dialect: C99 + `_Generic` + `({ ... })` + `__typeof__`) except where the spec speaks. *"Parsimony of concepts with maximization of ergonomics."* | `[SETTLED]` | `handoff` (§0); `report-v3` §2 | `[T267, seq 95, 159, 239]`, `[T501, seq 50]`, `[T1918, seq 38, 45]` |
| **ACM Pseudocode Parity** | *"Pseudocode's notation with the representation restored"* — reader of ACM papers never unlearns a symbol. | `[SETTLED]` | `state.md`; `[NOT IN SPEC]` in `report-v3` | `[T501, seq 42–47]` |
| **No-UB Clarification** | Zero undefined behavior means hardware-honest defined semantics (not Rust-style memory safety); audit holes: uninit storage, padding views, C-ABI boundary. | `[PRESENTED / UNCONFIRMED]` | `[NOT IN SPEC]` | `[T267, seq 87–94]`, `[T552, seq 1]` |
| **Name, Subtitle & Extensions** | **Facet** (F-slot; rejected Flint/Forge/Fathom); subtitle *"Give Me Back My Portable Assembler"*; extensions `.fct`/`.fac`, binary `facetc`. | Name `[SETTLED]`; `.fct`/`.fac`/`facetc` `[PRESENTED / UNCONFIRMED]` | Name yes; ext/bin `[NOT IN SPEC]` | `[T267, seq 30–37, 87–94]`, `[T501, seq 55–56]` |

### 2.2 Type System: Base Types, Axes, Adjectives, Endianness & Strings

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **Four Orthogonal Axes** | (1) Base/width (`bitN`), (2) Layout (`be`, `le`, `pdp`/`me`, `bytes(...)`, `align(n)`, `packed`), (3) Semantics (`wrap`, `nowrap`, `sat`, `trap`, `promote`, rounding), (4) Storage (`[N]`, `[..N]`, `[1..N]`, `[1..]`, `[..]`, `in heap`/`static`/`arena(a)`). | `[SETTLED]` | Core in `report-v3`; `promote`/rounding `[NOT IN SPEC]` | `[T267, seq 18–24, 87–97, 275]`, `[T552, seq 15–21]` |
| **`bitN` + Interpretation Adjectives** | `bit8`/`bit16`/`bit32`/`bit64` raw storage + `signed`, `unsigned`, `float`. `u32` = `bit32 unsigned`, `i32` = `bit32 signed`, `f64` = `bit64 float`. (`int` alias for `signed` floated.) | `[SETTLED]` (`int` alias `[PRESENTED / UNCONFIRMED]`) | Yes (`int` alias `[NOT IN SPEC]`) | `[T267, seq 87–97, 132–139]` |
| **Middle-Endian & Arbitrary Byte Order** | `u32 pdp` (or `me`, PDP-11/VAX `34 12 78 56`) + `u32 bytes(3, 4, 1, 2)` (also handles Microsoft GUID/UUID). | `[SETTLED]` | `report-v3` §3.1; `[NOT IN SPEC]` in `grammar`/`state` | `[T267, seq 275–278]` |
| **Extensible Representation Axes** | `signed sm` (sign-magnitude), `signed oc` (one's-complement), `signed tc` (two's-complement default); radix axis (`trit32 signed tc`); digit axis (BCD); float rounding/NaN adjectives. | `[PRESENTED / UNCONFIRMED]` | Brief mention in `report-v3`; full syntax `[NOT IN SPEC]` | `[T267, seq 96, 214, 226]`, `[T552, seq 17–21]` |
| **Strict `is` / `=` / `:=` Triad** | `type Port is u16 be nowrap`, `const N is 64` (compile-time definition); `=` equality ONLY (never initializer); `:=` runtime binding & mutation (`let`/`var`). | `[SETTLED]` | Yes | `[T267, seq 132–139, 214–226, 251–256]` |
| **Curly Aspect Blocks (Escape Hatch)** | `u16 { order = big, align = 4, on_overflow = saturate, range = 0..1000 }` — verbose desugaring form when stacking many predicates. | `[PRESENTED / UNCONFIRMED]` | `[NOT IN SPEC]` | `[T267, seq 18–19]` |
| **Honest 4-Rung String Ladder** | `str` (`[N]byte utf8 in static`), `Text` (`slice(byte utf8)`), `[..32]byte utf8` (inline bounded), `String` (`[..]byte utf8 in heap`); `codepoint` (32-bit scalar); `len` = bytes vs `cnt` = scalars; JS escapes (`\xHH`, `\uHHHH`, `\u{...}`); UTF-8 → ASCII checked narrowing; `char(latin1)`. | Ladder, `byte utf8`, `codepoint`, `len`/`cnt`, JS escapes `[SETTLED]`; narrowing & `char(latin1)` `[PRESENTED / UNCONFIRMED]` | Mostly in `report-v3` §8; `len`/`cnt` missing in `state.md` | `[T267, seq 16–26, 165–169, 214–226]` |
| **Rejected Type Syntaxes** | `be<u16>` angle brackets (`<>` banned outside comparisons), `int16(be, nowrap)` positional call-form, `u16.be.nowrap` static dot-chain; `°`/`∘` crypto literals (`3°5`, `383∘5`). | `[REJECTED / SUPERSEDED]` | — | `[T267, seq 16–19, 106, 200–209]` |

### 2.3 Views, Provenance, Mobility (`pinned`/`movable`) & Container Layouts

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **Tracked Views & Linear Borrowing** | `raw as u16 be` checked bit-compatible; minting a view suspends prior view for the lexical block, restoring it on exit (dissolves strict-aliasing UB). | `[SETTLED]` | Yes (`report-v3` §5) | `[T267, seq 3–8, 18]` |
| **Open: `view` Adjective vs. Implicit `as`** | Keep explicit `let port u16 be view := raw as u16 be` OR let `as` carry the view discipline implicitly? Also: unify `@T` references with §5 view-borrows? | `[PRESENTED / UNCONFIRMED]` | `report-v3` uses `view` | `[T267, seq 158, 261–262, 268]` |
| **Capacity-Derived Mobility (`pinned`/`movable`)** | Fixed maxcap (`[..16]u8`) → `pinned` (interior ptrs valid across pushes); unbounded (`[..]u8`) → `movable` (raw interior ptrs across mutation = compile error, prevents iterator invalidation); overridable adjectives; linked lists = individually allocated `pinned` nodes. | `[PRESENTED / UNCONFIRMED]` | In `report-v3` §7.1; `[NOT IN SPEC]` in `grammar`/`state` | `[T267, seq 19–24]` |
| **Dargent Physical Container Layout Overrides** | `[..16]u8 layout { len at 0: u4; data at 4 }` — pack length into a nibble or customize slice layout. | `[PRESENTED / UNCONFIRMED]` | `[NOT IN SPEC]` | `[T267, seq 21]` |
| **MMIO as Pinned Views** | Hardware registers modeled as pinned views over fixed physical addresses (ordered by pinning rule; replaces `volatile` UB roulette without `asm`). | `[PRESENTED / UNCONFIRMED]` | `[NOT IN SPEC]` | `[T267, seq 40, 43]` |
| **View Extras** | `octet` vs `u8` view; explicit `port.host()` method; dot-chain runtime coercions `buf.as(u16).be`; `via arena(a)` alternative to `in`. | `[PRESENTED / UNCONFIRMED]` | `[NOT IN SPEC]` | `[T267, seq 8, 18, 21]` |

### 2.4 Refinements, Aggregates (`struct`/`union`/`enum`/`tunion`), `match` & `progn` Blocks

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **`where` Refinements & Violation Law** | `type Pct is u8 nowrap where self in 0..100 else clamp` (`else exit`, `else fix(self)`, `try raw as Pct` → `Pct \| RangeError`, checked-once-then-trusted elision). Also floated: named composable predicates (`where (even and positive) or sentinel`), literal fallback (`else 100`), `never` bottom type. | Core `[SETTLED]`; named preds / `else 100` / `never` `[PRESENTED / UNCONFIRMED]` | Core yes; extras `[NOT IN SPEC]` | `[T267, seq 18–24]` |
| **Four Aggregates + Plan 9 Anonymous Fields** | `struct` (with **Plan 9 anonymous structs & unions** scope promotion), `union` (first-class, **NOT** deprecated), `enum`, and **`tunion`** (`tunion Result(T, E) { Ok(T), Err(E) }`). Plan 9 extras: pointer-to-outer promotion `lock(node)`, typedef access `p.Point`, `extern register`. | 4 aggregates + anon fields `[SETTLED]`; Plan 9 extras & generic `struct Pair(A, B)` `[PRESENTED / UNCONFIRMED]` | `report-v3` §3.4; `[NOT IN SPEC]` in `grammar`/`state` | `[T267, seq 241–244, 261–266]`, `[T515, seq 3]` |
| **Layout-Explicit `sum ... : layout` DSL & Early-C Disciplined Overlays** | **Settled 2026-12-10:** `tunion` must let programmers do everything the **earliest C versions (V4–V6 K&R C, pre-V7 `union` & pre-strict-aliasing)** allowed in an undisciplined way — *with full layout control and zero UB*: (1) shared-prefix / common-header field overlays (what V6 did via flat global struct-member namespaces like `p->common`), (2) arbitrary bit/byte-level tag placement, pointer-tag niches, NaN-boxing, and sentinel discriminants (`sum Packet : layout { tag at bit 0..2 in header : u3; Ack when tag == 0 : ... }`), (3) raw-memory / register / word-part overlays (V6's `0177770->r`, `p->integ`/`lobyte`/`hibyte`) via pinned views + `bitN` + `be`/`le`/`pdp`/`bytes(...)`, and (4) in-place variant reinterpretation without copying. | Requirement `[SETTLED 2026-12-10]`; exact `layout { ... }` DSL syntax `[PRESENTED / UNCONFIRMED]` | DSL `[NOT IN SPEC]` (stayed in chat; now tracked in `ROADMAP.md`) | `[T267, seq 7–8, 109]`, `[2026-12-10 ruling]` |
| **`match` + Fixed `switch` (2×2 Symmetry)** | `enum`/`switch` (**no implicit fall-through**, explicit `continue` to fall through) vs `tunion`/`match` (variant/literal/range/nested/struct patterns, guards `if`, or-patterns, `if match`/`while match`, hard exhaustiveness error, `_` & reachability warnings). Deferred: slice patterns, `@` sub-bindings, custom `~=`. | Core `[SETTLED]`; deferred patterns `[PRESENTED / UNCONFIRMED]` | `report-v3` §3.4; `[NOT IN SPEC]` in `grammar`/`state` | `[T267, seq 245–260]` |
| **Blocks as Lisp `progn` Expressions** | `{ a; b; c }` and `{ a; b; c; }` BOTH yield `c` (rejects Rust's trailing-semicolon-yields-unit rule). GNU `({ ... })` falls out naturally. | `[SETTLED]` | `report-v3` §4.13; `[NOT IN SPEC]` in `grammar`/`state` | `[T267, seq 281–286]` |
| **Brace Ambiguity & `(T){ ... }` Constructors** | `if match Some(x) := Packet{v: 1} { ... }` collides with body `{`. Recommended fix: C compound-literal `(T){ ... }` for construction, `T { ... }` for patterns. | `[PRESENTED / UNCONFIRMED]` | Standalone note (`facet-brace-ambiguity-note.md`), `[NOT IN SPEC]` in `report-v3` | `[T1918, seq 323–341]` |
| **K&R Juxtaposed Initializers** | `let x u32 5` ≡ `let x u32 := 5`, `var y 0` ≡ `var y := 0` at bare declarations (and parameter defaults `define f(a int 0)`). Pattern contexts require `:=`. **`=` NEVER allowed.** | `[SETTLED]` in T267 (`a int 0;` un-prefixed form `[PRESENTED / UNCONFIRMED]`) | `report-v3` §4.4 + standalone note; `[NOT IN SPEC]` in `grammar`/`state` | `[T267, seq 251–256]`, `[T1918, seq 350–498]` |

### 2.5 References (`@`/`!`), Functions, Function Pointers & Generics

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **References `@x`, `!r`, `@T` & `intrinsic.`** | **Recovered Open Question #3!** `@x` address-of (Pascal), `@T` ref type, `swap(@a, @b)` (newLISP-faithful call-site ref), auto-deref default, **prefix `!r`** explicit deref (inverted from FORTH `@`/`!`), compiler builtins moved to `intrinsic.` (`intrinsic.typeinfo/src/config/build`). `var` by-ref params dropped. | `[SETTLED]` | `report-v3` §4.9; **`handoff` §9 has postfix `x!` BUG** | `[T267, seq 147–158, 275–276, 290–292]`, `[T515, seq 7]` |
| **Go-Style `define` & Spiral-Rule Abolition** | `define divmod(a, b bit32 signed) (bit32 signed, bit32 signed) { ... }`; bare fn name = address; `()` sole applicator; fn type = `define(params) ret`; type-precise forward-edge CFI. | `[SETTLED]` | Yes | `[T267, seq 95–112]` |
| **Bracketless `where` Generics** | `define sum(a T, b T) T where T is integer { ... }` — `where` introduces and constrains type-holes (monomorphized + definition-site checked). Open: `where T is any`, user-defined constraints, identical-layout code sharing. | Core `[SETTLED]`; open items `[PRESENTED / UNCONFIRMED]` | Core yes (`report-v3` §12) | `[T267, seq 132–148]` |

### 2.6 Compile-Time (`compile_` vs. `□`), Guaranteed DCE & Hybrid Fexprs (`◇` / `eval`)

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **`compile_` Prefix Family** | `compile_if`, `compile_when`, `compile_match` (C11 `_Generic` analog), `compile_for`, `compile_switch` — structural **parse-don't-resolve** dead branches. | `[SETTLED]` | `report-v3` §9.2 | `[T267, seq 234–238, 273–279]` |
| **Modal `□` (U+25A1) & `◇` (U+25C7)** | Davies–Pfenning S4 necessity (`□(fib 30)`, `□if`, `□when`, `□for`, `□match`) & possibility (`◇` fexpr/operative). Multi-stage alternatives if nesting added: `⟦ ⟧` block brackets, `◇` = escape/splice, **`◈` (U+25C8)** = fexpr (dot = captured env). | **Forked:** adopted in `T1923`/`state.md`, kept `compile_` "for now" in `T267 seq 279` (`[PRESENTED / UNCONFIRMED]`) | `state.md` only; `[NOT IN SPEC]` in `report-v3` & `grammar` | `[T514, seq 0–8]`, `[T1923, seq 16]`, `[T267, seq 279]` |
| **Guaranteed Scheme-TCO-Grade DCE** | Named constants trigger guaranteed DCE (`if`, `and`/`or`, `match` in syntactic "constant context"): **zero code, zero data, zero retained strings, zero undefined linker symbols even at `-O0`**. Checked `if` type-checks both branches (prevents `DEBUG` rot); `compile_if` skips name resolution. Embedded interface carries & hashes constant values. | Core `[SETTLED]`; split/details `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T552, seq 8–10]` |
| **Hybrid Fexpr Compilation + Linkable `eval`** | Compile statically resolvable operatives to native code (Braswell/Kraken PE + Angle declared binding-time contracts); residualize dynamic operatives to **`eval` linked as an ordinary library function** (zero cost when unused; LISP 1.5 SUBR+FEXPR precedent). | `[SETTLED]` | **`[NOT IN SPEC]`** | `[T423, seq 7–21]` |
| **Three-Point Mode Axis & `eval(term, env_record)`** | Unified axis: `value` / `@T` ref / `operand<T>` (unevaluated typed term); explicit first-class `env_record` with known layout solves upward funarg without stack peeking. Open fork: immutable-at-capture env vs. live-aliasing mutable slots. | `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T423, seq 14–21]` |
| **Special Forms (for ~3.8% V7/`pari.h` macros)** | Member aliases (`b_actf` → `av_forw`), place-yielding lvalue forms (`gel(x,i) := v`), call-by-name conditional args (visible in signature), `intrinsic.source(e)`, hygienic by default + explicit capture, named `match` pattern groups. | `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T552, seq 6–7]`, `[T562, seq 3]` |

### 2.7 Inline Assembly & Inlining Policy

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **Cooperative Semantic `asm(arch)` Floor** | `asm(x86_64 avx) { ... } else { ... }` (mandatory portable fallback); names = addresses; opcode semantics model infers read/write/clobbers; SIMD/atomics = callable stdlib `asm` functions; additive-only `clobbers` escape hatch; `%scratch0` symbolic regs; implicit comptime operands; regular calls inside `asm`; view-borrow narrowing for computed ptrs; formatter support. | Core + `%scratch0`/calls/clobbers `[SETTLED]`; view-borrow narrowing & formatter `[PRESENTED / UNCONFIRMED]` | In `report-v3` §10; extras missing in `state.md` | `[T267, seq 38–53]` |
| **Three-Level Inlining Policy** | `inline` (mandatory, compile error if impossible), `inlinable` (hint), `noinline` (forbidden). | `[SETTLED]` | `report-v3` §9.3; missing in `state.md` | `[T267, seq 44–53]` |

### 2.8 Lost §13 Linkage: Binary-Section Interface Metadata (`Thread 501` — 100% Missing from `report-v3`!)

*On Aug 11 (`Thread 501`), a complete 8-subsection §13 was written into a separate copy of the design report and lost when `Thread 267` continued editing the pre-501 copy to produce `facet-design-report-v3.md`.*

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **Default `extern "C"` (`pub` = ABI Line)** | `pub` exports bare C symbol + platform psABI (`dlsym`, `LD_PRELOAD`, `gdb`/`perf` work natively); `private` = internal linkage. | `[SETTLED]` | **`[NOT IN SPEC]`** | `[T501, seq 14–27, 33–39]` |
| **Embedded + Standalone Interface Sections** | Content-addressed byte-identical interface in standalone file AND binary section: ELF `.facet.iface`, Mach-O `__FACET,__abi`, PE `.fctabi` (standalone copy survives distro `strip`). | `[SETTLED]` | **`[NOT IN SPEC]`** | `[T501, seq 0–7, 27, 41]` |
| **Two-Hash Verification Split** | (1) **Source-interface hash** (Facet types, refinements, linearity, effects, consts, rounding) checked at compile time; (2) **Lowered-ABI hash** (regs, stack, alignment, `sret`, psABI) checked at link time. | `[SETTLED]` | **`[NOT IN SPEC]`** | `[T501, seq 7, 27]` |
| **Dual-Body Opt-In Compilation (Private ELF Sections)** | Default = single C-ABI body. Opt-in build flag emits a **second full body** (NOT a thunk) only when Facet hash ≠ C hash. Fast symbols live ONLY in **`.facet.symtab`** + **`.text.facet.*`** (standard `.symtab`/`.dynsym` stay 100% C-clean; `--gc-sections` drops unused fast bodies automatically; never crosses dynamic `.so` boundary; DWARF `DW_TAG_subprogram` names fast frames). | `[SETTLED]` | **`[NOT IN SPEC]`** | `[T501, seq 28–41]` |
| **Function Address Always C Entry** | `@aes.encrypt = dlsym(h, "aes.encrypt")` unconditionally across C/Facet boundaries, callbacks, `dyn`, `setjmp`. | `[SETTLED]` | **`[NOT IN SPEC]`** | `[T501, seq 36–38]` |
| **Per-Artifact ABI, `abi(stable)`, Sidecar Mangling & `is` Aliases** | Per-artifact lowering + `abi(stable)` epochs; readable `module.path.fn$7f3a91c2` (sidecar demangle, never Itanium); `pub maxabs is __maxabs_v1` (WG14 N2901 `_Alias`). | Per-artifact/mangling `[SETTLED]`; `is` alias `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T501, seq 7–10, 22–27]` |
| **Inspection Tooling (`facet explain`, `facet abi-diff`, Inverse Tool)** | Persisted build artifact: `facet explain fn foo` prints regs/stack/`sret`/padding/which psABI rule fired/fusion/DCE; `facet abi-diff old new`; inverse ABI-to-Facet generator. | `facet explain` `[SETTLED]`; `abi-diff` & inverse `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T501, seq 4–7, 27, 47]` |

### 2.9 Post-Spec (Sep 2026): C-Like Module System & Headerless Import (`T501`, `T552`, `T573`)

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **C-Like Module Syntax (Modula-2 + Ada + SML)** | `module ht : bdev;`, `import buf;`, `import tty is dev.tty;`, `use buf { struct buf, B_READ };` (no wildcards), `const NBUF is param.NBUF;`, `interface bdev { ... };`, parameterized `module dir(const DIRSIZ is 14);` / `import bigdir is dir(DIRSIZ is 255);`. | No header guards `[SETTLED]`; surface syntax `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T552, seq 9, 11–13]` |
| **3-Level Ada Opacity** | `pub struct buf { ... };` (transparent), `pub opaque struct inode { ... };` (layout exported for stack alloc, fields hidden — hidden edits change ABI hash, not source-interface hash), `pub struct file;` (pointer-only). | `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T552, seq 13]` |
| **Two-Phase Cycle Rule, No Init, Link Names & LSP Rule** | Cycles legal in implementations (Phase 1 extracts interfaces, Phase 2 compiles bodies), fatal between interfaces; **no module init code** (`Pure`/`Preelaborate` only); explicit link-name clause on `pub`; module-level `compile_if` branches must export identical interfaces (single-pass LSP). | `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T552, seq 13]`, `[T573, seq 3]` |
| **Headerless Binary `import`** | `import "path/library.a"` / selective `import path/library.la sym1 sym2` (David) vs. logical module names on flat search path reading standalone iface → `.a` → `.so` + `extern "c"` for C libs (Claude). | `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T501, seq 51–54]` |

### 2.10 Post-Spec (Sep 2026): Static Scheme Number Tower, COBOL `PIC` & Rounding (`T552`, `T562`)

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **No Operator Overloading + Static Number Tower** | Ranks: **integer, rational, decimal, float, complex**. Static compile-time lattice join (NOT runtime tag-switching); explicit conversion functions; `--show-resolved` prints promotions. Two fixed ints stay fixed int (`a/b` truncates, V7 safe). Compile-time exact unbounded tower always available; runtime tower opt-in (0 bytes if unused via DCE). | `[SETTLED]` | **`[NOT IN SPEC]`** | `[T562, seq 4–5]`, `[T552, seq 14–18]` |
| **`promote` Policy & Visible Allocators** | 4th semantics-axis policy (`u16 promote` widens statically to next tower rank). Unbounded bignums/rationals require visible allocator. Open: `bignum fixed[256]` vs arbitrary-width inline `u256`/`u4096`; `exact`/`inexact` cast keywords; require explicit exact→inexact; rational literals `1r3` vs `1\|180`. | `promote` & allocator `[SETTLED]`; details `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T552, seq 15–17]` |
| **COBOL `PIC` Representation Features** | Adopted all 5 (editing pictures `Z`/`$`/`CR` & positional PIC strings `[REJECTED]`): (1) **exact decimal fixed-point rank** (packed BCD, zoned decimal, IEEE decimal64/128), (2) **scale in the type** (Ada `delta`/`digits` style), (3) **non-2's-comp sign encodings**, (4) **sibling-field slice bound (`OCCURS DEPENDING ON`)**, (5) **88-level condition names** adjacent to field. | `[SETTLED]` | **`[NOT IN SPEC]`** | `[T552, seq 16–20]` |
| **Rounding Modes on Semantics Axis** | `decimal(9,2) round_half_even` / `round_half_up` / `truncate` / `trap` (participates in source-interface hash). | `[SETTLED]` (hash inclusion `[PRESENTED / UNCONFIRMED]`) | **`[NOT IN SPEC]`** | `[T552, seq 19–21]` |

### 2.11 Post-Spec (Sep 2026): F# Erased Units & Parameterized Algebras (`T552`)

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **F#-Style Erased Compile-Time Units** | Dimensional cancellation via exponent vector over base dimensions (`m/s * s = m`), erased before codegen (zero runtime cost); **scale kept in type** (`cm` = `length` + `10^-2`), reusing decimal rescale. Presented: **rational dimension exponents** (`√area = length`), comptime-only `x^n` exponents, transparent dimensionless. Affine units (`degC`) explicitly deferred. | Core `[SETTLED]`; details `[PRESENTED / UNCONFIRMED]`; `degC` deferred | **`[NOT IN SPEC]`** | `[T552, seq 16–22]` |
| **Parameterized Algebras & Shaped Arrays** | Unified shape + product rule + tower element type: `complex [2]`, `quaternion [4] hamilton`, `octonion [8] cayley_dickson`, `polynomial [n] convolution`, `vector [n]`, `matrix [n,m] matmul` (also yields dual numbers / Clifford algebras). Presented: **algebraic law flags** (`commutative`, `associative`, `alternative`, `has-inverse`, `ordered`) guiding optimizer; leave `/` undefined on non-commutative algebras; layout-axis choices (row/col-major, SIMD-padded `vec3`). | Core `[SETTLED]`; law flags & `/` & layouts `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T552, seq 18–23]` |

### 2.12 Post-Spec (Sep 2026): LAPACK/Fortran/Ada Optimization Signatures & C Headers (`T529`, `T552`)

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **C Header Emission from Interface Section** | Compiler emits C `.h` from `.facet.iface` (not AST); `facet_*` prefix (avoid POSIX `*_t`), `_Static_assert` on `sizeof`/`offsetof`, unit comments, rescale/rounding C helpers. | Core `[SETTLED]`; details `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T552, seq 18–21]` |
| **LAPACK & Whole-Program Optimization Signatures** | David committed to LAPACK compatibility & permitting every Fortran/COBOL/Ada/dmr optimization. Presented mechanisms (all persisted in `.facet.iface` for no-LTO cross-`.a` optimization): (1) **stride distinct from extent (`LDA`)** matching Fortran 2018 `CFI_cdesc_t`; (2) LAPACK storage formats (`full`/`packed`/`band`/`tridiagonal`/`UPLO`); (3) **same-type parameter disjointness**; (4) **parameter modes (`in`/`out`/`inout`)**; (5) **compiler-verified `pure`/`Global => null`/`Nonblocking`**; (6) **cross-module `aliased`**; (7) fixed-trip-count loop; (8) Ada RM 11.6 check reordering; (9) Ada representation clauses (`for Reg'Address use`); (10) SPARK/Why3 proof layer readiness; (11) **pluggable DWARF foreign-`.o` interface extractor**; (12) V7 `f77` + LINPACK/EISPACK testbed. | Goal `[SETTLED]`; 12 concrete mechanisms `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T529, seq 3, 5]`, `[T552, seq 24–29]` |

### 2.13 Post-Spec (Sep 2026): Functional Combinators, Loops, Laziness & Tail Calls (`T567`, `T501`)

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **Core Combinators (`map`/`filter`/`reject`/`compact`/`fold`/`reduce`)** | `map(xs, f)` (pure `f`, preserves shape; `map_in_place(@xs, f)`; `each`/`inspect` for effects); `filter` / `reject` (newLISP `clean`) / `compact` (no silent alloc); `fold(xs, init, f)` (`f: (A, T) → A`, move-accumulator via `swap` linearity, `fold_right`); `reduce(xs, op)` (associative `op`, monoid identity avoids option; inexact `+` requires explicit reassoc opt-in); full family (`zip`, `enumerate`, `scan`, `partition`, `take`/`drop`, `flat_map`, `windows`, `chunks`, einops named-axis `sum(m, axis: rows)`, `sum`/`product`/`min`/`max`/`argmin`/`argmax`/`count`/`any`/`all`/`concat`). | `[SETTLED]` (`T567 seq 2`) | **`[NOT IN SPEC]`** | `[T501, seq 46–47]`, `[T567, seq 1–2]` |
| **Guaranteed Pipeline Fusion** | Pure combinator pipelines compile to a single pass with zero intermediate storage, or emit diagnostic (`facet explain` reports fused vs. why-not). Catamorphism `fold` derivable from reflection (`T501 seq 47`). | Fusion `[SETTLED]`; catamorphism `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T501, seq 47]`, `[T567, seq 1–2]` |
| **Awk/Racket `for ... fold` Accumulation Loop** | `lo, hi, total, n := for x in xs fold lo := ∞, hi := -∞, total := 0, n := 0 { ... }` — compiler verifies body assigns ONLY to `fold` vars; outer locals read-only. | `[SETTLED]` (`T567 seq 2`) | **`[NOT IN SPEC]`** | `[T567, seq 1–2]` |
| **Eager Default + Opt-In `lazy` + `for ... yield` + `unfold` Generators + `tail`** | Eager default & best-effort tail calls `[SETTLED]` (`seq 2`). Follow-ups awaiting sign-off (`seq 3`): `select` naming collision (`filter`/`reject`+`select` index vs. `select`/`reject`+`gather`/`pick`); opt-in **`tail`** call-site guarantee (`musttail`); stackless `yield` generators desugared to **`unfold`**; explicit **`lazy`** + **`collect(v, @buf \| alloc)`**; unified **`for x in xs if x > 0 yield x * x`** (open: is `for x in xs, y in ys` Cartesian or `zip`?). Earlier: `foreach (x in xs)` (`T267 seq 130–139`), four-slot `for {init} {test} {iter} {body}` (`T1918 seq 323–341`). | Eager & best-effort TCO `[SETTLED]`; `seq 3` & `foreach`/4-slot `for` `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T567, seq 2–3]`, `[T267, seq 130–139]`, `[T1918, seq 323–341]` |

### 2.14 Post-Spec (Sep 2026): `facetver` Directive, First-Class Version Type & LSP (`T573`)

| Item | Concrete Syntax / Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **`facetver` Per-File Directive** | `facetver v1.0.0` — special non-decl syntax, bare version symbol, must precede first statement (comments allowed before it). `major.minor` selects grammar (separate from `abi` epoch); no `+build` or ranges; absent = edition 0 for V7. | Directive & placement `[SETTLED]`; details `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T573, seq 4–7, 9, 11]` |
| **First-Class `v`-Prefix Version Type** | `v1`, `v1.2`, `v1.2.3` all legal in expressions; undotted `-rc1`/`-mat3` allowed; `<`, `<=`, `>`, `>=`, `=`, `<>`; PEP 440 + natural digit-run hybrid sorting (`dev < a/alpha < b/beta < rc/c/pre < unknown < release < post`, zero-padded segments `v1 = v1.0.0`). Open: outside vs. inside number tower; `post` rank; ban `rc01` leading zeros; `+build` eq-only; `semver_precedence(a,b)` helper. | Core & `v`-prefix & PEP-440+natural `[SETTLED]`; rank/tower details `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T573, seq 6–16]` |
| **LSP Architecture Findings** | Preserve per-file ASCII vs. Unicode operator spelling; UTF-16 line index; `--show-resolved` powers inlay hints; `facetver` as invalidation root; mandatory `;` urgent for half-typed recovery. | `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T573, seq 3, 5]` |

### 2.15 Reentrancy, Threading & SMP Suite (`Thread 267, seq 269–270`, Aug 22 — 100% Unconfirmed!)

Entirely `[PRESENTED / UNCONFIRMED]` `[NOT IN SPEC]`:
1. **`Send` / `Share` auto-derived markers** (Rust `Send`/`Sync`).
2. **Memory ordering in the type:** `atomic u32 relaxed`, `atomic u32 acquire`, `atomic u64 seq_cst` (C11/C++11 memory model from day one).
3. **5th Type Axis — `sync` / sharedness:** `local` (default, thread-private) | `shared` (requires sync discipline) | `atomic` | `mmio`.
4. **Function context-safety attributes:** `signal_safe`, `interrupt_safe`, `fork_safe` (default unsafe after `fork`).
5. **Cross-thread view exclusivity** (extending §5 view suspension across threads).
6. **Structured concurrency** (scoped task groups; explicit detach required to outlive scope).
7. **Reentrancy-by-declaration** (every function reentrant by default unless signature declares shared state + sync discipline).

### 2.16 Compiler Strategy, Reflection & LLM Token-Efficiency

| Item | Details | Status | In `spec/`? | Citation |
|---|---|---|---|---|
| **Runtime Reflection Table & Opt-In Erasure** | `intrinsic.typeinfo(T)` (comptime); static per-type runtime rbtree on by default (opt-out `-fno-reflect` or per-module `noreflect`); `let a dyn = erase(port); a.typename`. | Core `[SETTLED]`; `noreflect`/`registry.lookup`/`dyn` `[PRESENTED / UNCONFIRMED]` | Core in `report-v3` §11; details `[NOT IN SPEC]` | `[T267, seq 25–28]` |
| **PCC Fork, Edgewise V7 Migration & Two-Edition Rule** | Evolve Ragge's PCC edgewise over V7 Unix (byte-identical asm for pure syntactic editions; two-edition rule before reassigning `=`/`!`/`^`; parallel ELF/amd64 + 32V VAX backends; Ada differential emitter; `#line` pragmas + DWARF source-map sidecar). *(Note: current repo adds HBNF multi-backend grammars + future direct LLVM backend alongside this.)* | PCC fork & `#line` `[SETTLED]`; edition/Ada-diff rules `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T552, seq 1–6]`, `[T1918, seq 123]` |
| **LLM Token-Efficiency Levers** | Single-file modules, terse nominal ranges/PIC, one-line contracts, BPE-friendly short English keywords, 1–3 line mean compiler errors (2–5× lower token spend than Ada). | `[PRESENTED / UNCONFIRMED]` | **`[NOT IN SPEC]`** | `[T748, seq 3, 5]` |

---

## Part III: "Unclaimed Gems" Master Checklist (`[PRESENTED / UNCONFIRMED]`)

A compact list of ideas presented across the chronicle that were **not explicitly rejected or formally ratified** — ready for David to claim or cut:

1. **Merge Lost §13 Linkage (`T501`)** into the canonical spec (`.facet.iface`, `.facet.symtab`, `.text.facet.*`, dual-body opt-in, two-hash split, `pub x is __x_v1`, `facet explain`, `facet abi-diff`, inverse ABI tool).
2. **Reconcile `□`/`◇` vs. `compile_`** (`T514`/`T1923` vs. `T267 seq 279`) — plus whether staging is single-stage (`◇` = fexpr) or multi-stage (`◇` = escape, `◈` = fexpr, `⟦ ⟧` = block brackets).
3. **Linkable Fexpr `eval(term, env_record)` (`T423`)** — 3-point mode axis (`value`/`@T`/`operand<T>`), plus immutable-at-capture vs. live-aliasing env record.
4. **Reentrancy & SMP Suite (`T267 seq 269–270`)** — `Send`/`Share`, `atomic u32 relaxed|acquire|seq_cst`, 5th `sync` axis (`local|shared|atomic|mmio`), `signal_safe`/`interrupt_safe`/`fork_safe`, cross-thread views, structured concurrency, reentrancy-by-declaration.
5. **Capacity-Derived Mobility (`pinned`/`movable`) + Dargent Container Layout Overrides** (`[..16]u8 layout { len at 0: u4; data at 4 }`) (`T267 seq 19–24`).
6. **Layout-Explicit `tunion` / `sum ... : layout` Syntax (`T267 seq 7–8` + 2026-12-10 ruling)** — Finalize the exact surface syntax for bit-level tag placement, shared-prefix overlays, pointer-tag niches, NaN-boxing, sentinel tags, and in-place overlays that recover earliest-C (V4–V6) overlay power with full discipline.
7. **Curly Aspect Blocks Escape Hatch** (`u16 { order = big, align = 4, on_overflow = saturate, range = 0..1000 }`) (`T267 seq 18–19`).
8. **Named Composable Predicates** (`where (even and positive) or sentinel`), **literal fallback (`else 100`)**, and **`never` bottom type** (`T267 seq 21–24`).
9. **MMIO as Pinned Views** (no `asm`, no `volatile` UB) (`T267 seq 40, 43`).
10. **C-Like Module Syntax (`T552 seq 13`)** — `module M : I;`, `import`, `use M { ... };`, `pub opaque struct`, `interface`, parameterized `module dir(const DIRSIZ is 14);`, no module init, two-phase cycle rule, explicit link-name on `pub`, headerless binary import.
11. **Guaranteed DCE Split (`T552 seq 10`)** — checked `if` (dead branch type-checked) vs. unchecked `compile_if` (dead branch skipped for resolution) + const values in interface hash.
12. **Special Forms (`T552 seq 7`)** — member aliases, place-yielding lvalue forms, call-by-name conditional args, `intrinsic.source(e)`, hygienic by default, named `match` pattern groups.
13. **Number Tower, Units & Algebras Details (`T552`)** — `u256`/`u4096` vs. `bignum fixed[256]`, `exact`/`inexact` casts, explicit exact→inexact, `1|180` vs. `1r3` rational literals, rational dimension exponents, affine `degC`, algebraic law flags, `/` undefined on non-commutative algebras.
14. **LAPACK / Fortran / Ada Optimization Signatures (`T529`, `T552 seq 25–29`)** — `LDA` stride, LAPACK storage layouts, `in`/`out`/`inout`, same-type disjointness, compiler-verified `pure`, cross-module `aliased`, fixed-trip-count loop, RM 11.6 check reordering, Ada rep clauses, DWARF foreign-`.o` extractor.
15. **Combinator & Loop Follow-Ups (`T567 seq 3`, `T267`, `T1918`)** — `filter`/`reject`+`select`(index) vs. `select`/`reject`+`gather`/`pick`; opt-in `tail` guarantee; stackless `unfold` generators; `lazy` + `collect`; `for ... yield` (Cartesian vs. `zip`); `foreach (x in xs)`; four-slot `for {init} {test} {iter} {body}`; brace-ambiguity `(T){ ... }` fix.
16. **Version Type & `facetver` Details (`T573`)** — ordered scalar outside vs. inside tower; hybrid phase table (`dev`/`a`/`b`/`rc`/`unknown`/`release`/`post`); ban `rc01` leading zeros & `+build` in `facetver`; `major.minor` grammar vs. `abi` epoch.
17. **Precedence & Operator Edge Cases** — shift right-assoc like `^`? (`T1918 seq 255`); implicit truthiness `if x` vs. explicit `if x <> 0` (`T267 seq 175`); mixed-direction comparison chain lint (`a < b > c`); `view` adjective vs. implicit `as` discipline & `@T` unification (`T267 seq 158, 262`); **The Bracketizer** C-corpus validator (`T267 seq 57–65`).
18. **"Debuggable, Not Preventive" Codebase Graph Queries (`T289 seq 14–15`, affirmed 2026-12-10)** — Finalize exact surface syntax for first-class compiler/IDE/reflection queries (`intrinsic.callers`/`callees`/`readers`/`writers`/`effects`), warn-not-forbid global-usage annotations, and persistent incremental codebase graph index (Principle of Least Astonishment Given Full Authority).

---

## Part IV: Live Spec Errata & Reconciliation Table

Concrete defects discovered by cross-checking the chronicle against the pre-v4 drafts (now resolved in [`facet-v4.md`](facet-v4.md); pre-v4 snapshots preserved in [`archive/`](archive/)):

| File | Defect / Drift Found | Governing Chronicle Ruling |
|---|---|---|
| [`archive/facet-rulings-handoff.md`](archive/facet-rulings-handoff.md) §9 | Wrote dereference as **postfix `x!`** *(fixed in v4 & handoff)* | **Prefix `!r`** (`[T267, seq 291–292, 2026-08-25]`, matching C `*r`, avoiding Swift `x!`). |
| [`archive/facet-rulings-handoff.md`](archive/facet-rulings-handoff.md) §1 | Omitted `++` and `--` *(fixed in v4 & handoff)* | Reinstated by David (`[T267, seq 277–278, 2026-08-24]`). |
| [`archive/facet-rulings-handoff.md`](archive/facet-rulings-handoff.md) Open Q #3 | Claimed `@`/`!` thread wasn't recovered *(closed)* | **Fully recovered** in `[T267, seq 147–158, 2026-05-26]` & `[T515, seq 7]`. |
| [`archive/facet-design-report-v3.md`](archive/facet-design-report-v3.md) | **Entire §13 Linkage (Thread 501) missing** *(restored in v4 §13)* | Lost when Aug 11 report forked from Thread 267's copy; restored in `facet-v4.md` §13. |
| [`archive/facet-design-report-v3.md`](archive/facet-design-report-v3.md) line 683 | Ladder diagram printed `^` as bitwise XOR right above §4.1 (`^` = exponent) *(fixed in v4 §4)* | `&\|` / `⊕` is bitwise XOR; `^` is exponentiation. |
| [`archive/facet-design-report-v3.md`](archive/facet-design-report-v3.md) §4.1 | Claimed `x >> n` is `x / 2^n` without negative-operand floor-vs-truncate caveat *(fixed in v4 §4)* | ASR rounds toward $-\infty$ (`(-7) >> 1 = -4`), division truncates toward $0$. |
| [`archive/facet-design-report-v3.md`](archive/facet-design-report-v3.md) §4.12 & line 447 | Stale §4.12 heading; line 447 `p.version = 1` *(fixed in v4)* | Tight unary prefixes; `p.version := 1`; `facet_pow*` & `x =- 4` hard error integrated. |
| [`archive/facet-grammar.md`](archive/facet-grammar.md) & [`archive/facet-state.md`](archive/facet-state.md) | Frozen at Aug 19 (superseded by Aug 19–25 & Sep rulings; archived) | Superseded by canonical [`facet-v4.md`](facet-v4.md). |
