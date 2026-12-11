# The Design of C4

Explosively powerful. Give me back my portable assembler. (16 documents)

<small>Created: December 2026 · Updated: 2026-12-10</small>

*The Design of C4* is the complete architectural narrative of C4 (designed under Project Facet),
a systems programming language evolved directly from standard C. Starting from the disappearance
of low-level fun and power under weaponized undefined behavior and nanny-language abstractions,
the book catalogs the twelve structural warts of C, sets out seven founding principles, and walks
chapter by chapter through every mechanism C4 introduces to fix C without surrendering the machine.

Topics include the five orthogonal representation axes, the fifteen-tier monotonic operator
precedence ladder (the crown jewel of the language), syntax ergonomics that earn their keep,
disciplined early-C `tunion` overlays and linear views, refinement types and capacity-derived
mobility, the static number stack (Scheme tower, COBOL `PIC` decimal fixed-point, F# erased
units, and parameterized algebras), zero-hidden-allocation functional combinators, guaranteed
dead-code elimination and hybrid linkable fexprs, binary-section ABI linkage that segues
directly into cooperative semantic inline assembly, C-like modules with whole-program
optimization signatures, SMP concurrency, and compiler-persisted codebase debuggability.

---

## Download

| Format | Link | Created | Updated |
|---|---|---|---|
| PDF | [the-design-of-c4.pdf](the-design-of-c4.pdf) | 2026-12-10 | 2026-12-10 |
| HTML | [the-design-of-c4.html](the-design-of-c4.html) | 2026-12-10 | 2026-12-10 |

## Contents

**[Introduction: Where Did the Fun and Power Go?](the-design-of-c4.html#ch-00-intro)**: Where the fun and power of C went under weaponized UB and nanny abstractions, and how Project Facet designed C4 to take the machine back.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 1: The Twelve Warts of C](the-design-of-c4.html#ch-01-twelve-warts)**: The twelve structural warts of C (from March 29, 2026) and why existing successors (D, Zig, Rust, C3, Odin) missed the complete mark.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 2: The Founding Principles](the-design-of-c4.html#ch-02-principles)**: The seven founding principles of C4: representation vs. logic, the One Law, C-baseline, hardware honesty, ACM parity, Debuggable Not Preventive, and value-to-view-to-asm descent.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 3: Representation in the Type: The Five Axes](the-design-of-c4.html#ch-03-representation)**: bitN raw storage, five orthogonal type axes, byte order in the type (le, be, pdp, bytes), honest wrapping integers, curly aspect escape hatches, and distinct nominal types.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 4: The Crown Jewel: The Operator Precedence Ladder](the-design-of-c4.html#ch-04-precedence)**: The crown jewel: the fifteen-tier monotonic precedence ladder, Unix V4-V7 vs. 32V/SysIII compiler forensics, tight unary minus (Excel/trit ruling), typed exponent lowering, mini-folds, PARI/GP validation, and The Bracketizer.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 5: Syntax Niceties That Pay Rent](the-design-of-c4.html#ch-05-syntax-niceties)**: Splitting is/=/ :=, <> inequality, inclusive .. and exclusive ... ranges, @x and prefix !r references, progn blocks, K&R juxtaposed initializers, (T){...} constructors, spiral-rule abolition, facetver, and first-class v-prefix versions.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 6: Tunion, Match, and Disciplined Early-C Overlays](the-design-of-c4.html#ch-06-tunion-overlays)**: Recovering earliest C zero-copy overlay power without its warts: layout-explicit tunion, shared Plan 9 anonymous headers, linear as views, MMIO as pinned views, quarantined union, and switch vs. match symmetry.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 7: Refinements, Storage, Mobility, and Honest Strings](the-design-of-c4.html#ch-07-refinements-storage-strings)**: Checked-once-then-trusted refinement types, the Violation Law, unified [min..max]T storage brackets, capacity-derived pinned/movable mobility, Dargent container layouts, and the four-rung string ladder.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 8: The Number Stack: Tower, COBOL PIC, Units, and Algebras](the-design-of-c4.html#ch-08-number-stack)**: Static Scheme number tower with promote and visible allocators, COBOL PIC decimal fixed-point and rounding modes, F# erased compile-time units with rational exponents, and parameterized algebras with optimizer law flags.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 9: Functional Programming Without Hidden Allocation](the-design-of-c4.html#ch-09-functional)**: Bracketless where generics, pure combinators (map, filter, reject, fold, reduce) with guaranteed single-pass fusion, for...fold accumulation loops, for...yield comprehensions, opt-in lazy/collect, stackless unfold generators, and tail calls.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 10: Killing the Preprocessor: DCE, Comptime, and Hybrid Fexprs](the-design-of-c4.html#ch-10-comptime-fexprs)**: Guaranteed Scheme-TCO-grade dead-code elimination on named constants, parse-don't-resolve compile_ conditionals and modal notation, three-level inlining policy, special forms, and hybrid linkable fexprs.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 11: The ABI: The Interface Travels With the Binary](the-design-of-c4.html#ch-11-abi-linkage)**: Default extern C linkage, .facet.iface/.facet.symtab/.text.facet.* sections, two-hash verification split, opt-in dual-body compilation, c4 explain and abi-diff tooling, and the bridge into inline assembly.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 12: The Representation Floor: Cooperative Inline Assembly](the-design-of-c4.html#ch-12-inline-asm)**: Direct segue from ABI metadata into cooperative semantic inline assembly: architecture-tagged blocks with mandatory else fallbacks, names-are-addresses, opcode-inferred clobbers, %scratch0, calls inside asm, and SIMD/atomics as asm functions.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Chapter 13: Modules, Concurrency, and Whole-Program Debuggability](the-design-of-c4.html#ch-13-modules-concurrency-debug)**: C-like modules without header guards, LAPACK/Fortran/Ada whole-program optimization signatures, Axis 5 SMP concurrency and reentrancy, per-type reflection, and compiler-persisted codebase graph queries.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Afterword: From Chronicle to Compiler](the-design-of-c4.html#ch-14-afterword)**: Three converging implementation tracks (HyperBNF Facet-0, edgewise PCC over Research Unix V7, and direct LLVM backend) plus the compact twelve-item open decision queue.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

**[Quick Reference Card: C4 for C Programmers](the-design-of-c4.html#ch-15-quick-reference)**: Back-of-book C-to-C4 quick reference card: side-by-side translation table, 15-tier precedence ladder, five type axes, desugaring cheat sheet, forbidden C traps, and CLI inspection tools.

<small>Created: 2026-12-10 · Updated: 2026-12-10</small>

