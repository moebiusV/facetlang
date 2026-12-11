<!-- web-nav-top -->
[← Chapter 1](01-twelve-warts.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 3 →](03-representation.html)

---
<!-- /web-nav-top -->

# Chapter 2

Eight days before the project was even named Facet, on May 17, 2026, the founding charter of C4 crystallized in a single design session: *imagine an update to C with no backward-compatibility shackles, transparent CPU and GPU assembly interop, zero undefined behavior, exact queryable memory/disk/wire layout, real non-opaque function pointers with calling conventions, no angle-bracket generics, no textual preprocessor, no function coloring, and no forced monadic plumbing.*

Seven principles govern every decision in C4. When two designs compete, these seven rules settle the contest.

## §2.1

C's deepest architectural flaw is forcing a single type name (`int`) to carry six unrelated responsibilities: an abstract number, a sign representation, a bit width, a memory alignment, an ABI register slot, and an implicit promotion rule.

C4 separates those two worlds cleanly along orthogonal axes:
- **Physical representation** stays concrete and transparent: exact bit width, byte order (`le`, `be`, `pdp`, `bytes(...)`), alignment, packing, overflow or rounding policy, and storage discipline.
- **Logical constraints** layer on top without hiding the bits: refinement predicates (`where self in 0..100`), tagged sums (`tunion`), erased physical units (`m / s`), and view exclusivity.

You never have to lie about the bits to get static safety, and you never have to surrender static safety to talk to wire protocols, disk blocks, or hardware registers.

## §2.2

> Every fact about physical representation and runtime cost is knowable from the type.

Nothing expensive looks free. If a string allocates on the heap, `in heap` is written in its type (`type String is [..]byte utf8 in heap`). If an integer addition is permitted to assume no overflow, `nowrap` is written in its type.

An equally important corollary emerged during the design chronicle: **the One Law is a discoverability law, not a verbosity tax.** Nobody wants to type `bit32 unsigned le wrap local` on every loop index. Defaults are fixed by the specification so code reads cleanly, while `--show-resolved` and `c4 explain` (formerly `facet explain`) report every resolved width, byte order, padding byte, register slot, promotion, allocation, and loop-fusion choice on demand.

## §2.3

> Standard C (modern PCC (Portable C Compiler) dialect: C99 + `_Generic` + `({ ... })` + `__typeof__`), modified to fit this specification.

Reinventing syntax for solved problems burns human memory and stalls implementations for years. Mandatory `;` statement terminators, `{}` blocks, `//` and `/* */` comments, `while`, `for`, `switch`, `break`, `continue`, `goto`, `struct`, `union`, `enum`, `++`, `--`, and `(Type){ ... }` compound literals carry straight over from C. Every divergence from C must earn its keep by eliminating a real wart or unlocking concrete power.

This governing rule also collapses the bootstrap problem: Core C4 (`Facet-0`) parses with a compact HyperBNF (an extended Backus-Naur Form parser generator) grammar evolved directly from `c99.hbnf` and lowers almost one-to-one to C99/PCC while the full compiler targets LLVM directly.

## §2.4

"Zero undefined behavior" in C4 is a hardware-honest contract, not a promise to turn C into a managed sandbox:
- Default integer arithmetic wraps modulo 2^N, matching a two's-complement ALU (Arithmetic Logic Unit, the CPU circuit that performs integer math).
- Writing one member of a C-interop `union` and reading another is defined raw-bit reinterpretation, never C++-style active-member UB.
- Expression evaluation order is defined.
- Reinterpreting bytes through a typed `as` view is tracked linearly across the lexical block, replacing strict-aliasing UB with compile-time provenance bookkeeping.

Zero UB keeps raw addresses, manual memory, and bit-exact overlays intact while ending the era of compilers treating edge cases as permission to delete safety checks.

## §2.5

Anyone who has completed high school math already knows **BEDMAS** (Brackets, Exponents, Division and Multiplication, Addition and Subtraction). The principle of least astonishment says a programming language must never relitigate what every reader learned at age twelve. C4 keeps grade-school BEDMAS completely intact, seats bit-shifts right at the Exponent rung where power-of-two scaling belongs (**BERLDMAS**), and extends the exact same downward scaling gradient into bitwise logic, comparisons, and boolean keywords.

Paired with ACM (Association for Computing Machinery) algorithm pseudocode parity (*pseudocode's notation with the representation restored*), a reader who knows high school math and C can read C4 expressions on sight without consulting a lookup table:
- `=` tests equality; `:=` (or `←`) assigns.
- `^` is exponentiation; `&|` (or `⊕`) is bitwise XOR.
- `<>` (or `≠`) is not-equal.
- `a < b < c` means `(a < b) and (b < c)` with `b` evaluated once.
- `0..255` includes `255`.

Whenever two mechanisms turn out to be special cases of one deeper structure (for example, `:=` as the identity element of compound-assignment mini-folds, or `x - y` semantically defined as `x + (-y)` so subtraction inherits `+`'s overflow policy), C4 unifies them under a single rule: *parsimony of concepts with maximization of ergonomics.*

## §2.6

For thirty years, language theory pushed *the principle of least authority*: a function may touch only capabilities explicitly threaded into its parameter list. On small examples that looks clean; on a real kernel or trading system with logging, clocks, metrics, allocators, and signal handlers, it pollutes sixty percent of all function signatures with plumbing arguments.

C4 takes the opposite stand: **the principle of least astonishment given full authority.** Sometimes you want action at a distance; you just never want *spooky* action at a distance. C4 lets you read ambient globals when the task calls for it, and forbids the compiler from throwing away the call graph, data-flow graph, and transitive effect graph it already computed. Those graphs live in a persistent incremental index queryable from the IDE, debugger, REPL (Read-Eval-Print Loop, an interactive prompt), and compile-time reflection (`intrinsic.callers`, `intrinsic.readers`, `intrinsic.writers`, `intrinsic.effects`). Make it debuggable; do not prevent it.

## §2.7

Most languages wall off high-level types, low-level byte casting, and inline assembly behind incompatible `unsafe` cliffs and opaque string blocks. C4 builds one continuous, compiler-analyzable descent:
1. **Values** carry refinements, physical units, algebraic laws, and tagged variants.
2. **Views** drop cleanly to zero-copy byte layouts with checked bit compatibility and linear lexical suspension.
3. **Cooperative `asm`** drops all the way to raw target instructions, sharing the exact same symbol addresses, binary ABI metadata, and compiler-inferred register and effect sets.

<!-- web-nav-bot -->
---

[← Chapter 1](01-twelve-warts.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 3 →](03-representation.html)
<!-- /web-nav-bot -->
