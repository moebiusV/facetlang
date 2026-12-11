# The Design of C4

*Explosively powerful. Give me back my portable assembler.*

Read the book online chapter by chapter below, or download the typeset [**PDF (the-design-of-c4.pdf)**](../the-design-of-c4.pdf) or single-file [**HTML**](../the-design-of-c4.html). Back to [Project Facet / C4 Home](../../).

## Chapters

- [**Introduction: Where Did the Fun and Power Go?**](00-intro.html): Where the fun and power of C went under weaponized UB and nanny abstractions, and how Project Facet designed C4 to take the machine back.
- [**Chapter 1**](01-twelve-warts.html): The twelve structural warts of C (from March 29, 2026) and why existing successors (D, Zig, Rust, C3, Odin) missed the complete mark.
- [**Chapter 2**](02-principles.html): The seven founding principles of C4: representation vs. logic, the One Law, C-baseline, hardware honesty, ACM parity, Debuggable Not Preventive, and value-to-view-to-asm descent.
- [**Chapter 3**](03-representation.html): bitN raw storage, five orthogonal type axes, byte order in the type (le, be, pdp, bytes), honest wrapping integers, curly aspect escape hatches, and distinct nominal types.
- [**Chapter 4**](04-precedence.html): The crown jewel: the fifteen-tier monotonic precedence ladder, Unix V4-V7 vs. 32V/SysIII compiler forensics, tight unary minus (Excel/trit ruling), typed exponent lowering, mini-folds, PARI/GP validation, and The Bracketizer.
- [**Chapter 5**](05-syntax-niceties.html): Splitting is/=/ :=, <> inequality, inclusive .. and exclusive ... ranges, @x and prefix !r references, progn blocks, K&R juxtaposed initializers, (T){...} constructors, spiral-rule abolition, facetver, and first-class v-prefix versions.
- [**Chapter 6**](06-tunion-overlays.html): Recovering earliest C zero-copy overlay power without its warts: layout-explicit tunion, shared Plan 9 anonymous headers, linear as views, MMIO as pinned views, quarantined union, and switch vs. match symmetry.
- [**Chapter 7**](07-refinements-storage-strings.html): Checked-once-then-trusted refinement types, the Violation Law, unified [min..max]T storage brackets, capacity-derived pinned/movable mobility, Dargent container layouts, and the four-rung string ladder.
- [**Chapter 8**](08-number-stack.html): Static Scheme number tower with promote and visible allocators, COBOL PIC decimal fixed-point and rounding modes, F# erased compile-time units with rational exponents, and parameterized algebras with optimizer law flags.
- [**Chapter 9**](09-functional.html): Bracketless where generics, pure combinators (map, filter, reject, fold, reduce) with guaranteed single-pass fusion, for...fold accumulation loops, for...yield comprehensions, opt-in lazy/collect, stackless unfold generators, and tail calls.
- [**Chapter 10**](10-comptime-fexprs.html): Guaranteed Scheme-TCO-grade dead-code elimination on named constants, parse-don't-resolve compile_ conditionals and modal notation, three-level inlining policy, special forms, and hybrid linkable fexprs.
- [**Chapter 11**](11-abi-linkage.html): Default extern C linkage, .facet.iface/.facet.symtab/.text.facet.* sections, two-hash verification split, opt-in dual-body compilation, c4 explain and abi-diff tooling, and the bridge into inline assembly.
- [**Chapter 12**](12-inline-asm.html): Direct segue from ABI metadata into cooperative semantic inline assembly: architecture-tagged blocks with mandatory else fallbacks, names-are-addresses, opcode-inferred clobbers, %scratch0, calls inside asm, and SIMD/atomics as asm functions.
- [**Chapter 13**](13-modules-concurrency-debug.html): C-like modules without header guards, LAPACK/Fortran/Ada whole-program optimization signatures, Axis 5 SMP concurrency and reentrancy, per-type reflection, and compiler-persisted codebase graph queries.
- [**Afterword: From Chronicle to Compiler**](14-afterword.html): Three converging implementation tracks (HyperBNF Facet-0, edgewise PCC over Research Unix V7, and direct LLVM backend) plus the compact twelve-item open decision queue.
- [**Quick Reference Card: C4 for C Programmers**](15-quick-reference.html): Back-of-book C-to-C4 quick reference card: side-by-side translation table, 15-tier precedence ladder, five type axes, desugaring cheat sheet, forbidden C traps, and CLI inspection tools.
