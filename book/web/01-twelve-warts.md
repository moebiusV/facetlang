<!-- web-nav-top -->
[← Introduction: Where Did the Fun and Power Go?](00-intro.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 2 →](02-principles.html)

---
<!-- /web-nav-top -->

# Chapter 1

C4 did not start with a brand name or a committee charter. It started on March 29, 2026 with a blunt engineering audit: strip away matters of taste and list the actual structural warts baked into C's syntax and semantics. Twelve defects made the list. Every later chapter in this book traces straight back to fixing them while keeping C's direct grip on the hardware.

## §1.1

### 1. Weaponized Undefined Behavior
"Undefined behavior" drifted from "the CPU does whatever this hardware does" to "the compiler may assume this state is unreachable and delete arbitrary surrounding code." Signed integer overflow, pointer provenance traps, strict aliasing, and unsequenced side effects turn clear systems code into an adversary game against the optimizer.

*C4's answer:* Zero undefined behavior in the hardware-honest sense. Integers wrap modulo 2^N by default; `nowrap`, `sat`, `trap`, and `promote` are explicit opt-in adjectives (Chapter 3). Linear lexical views replace strict-aliasing roulette with compile-time provenance tracking (Chapter 6).

### 2. Declaration Syntax and the Spiral Rule
C chose "declaration mirrors use": `int *p` means `*p` is an `int`. Compose pointers, arrays, and function pointers two levels deep and the notation collapses into `int (*(*fp)(int))[10]`, which nobody reads without running `cdecl` or tracing spirals on paper. Worse, it introduces real parse ambiguities into every C front end.

*C4's answer:* Left-to-right type syntax, `define(params) ret` for function types, bare function names as addresses, and `()` as the sole call applicator (Chapter 5). The spiral rule never forms.

### 3. Underspecified Prefix and Postfix `++` / `--` Sequencing
Both `++i` and `i++` do genuine work (`*p++` maps directly to post-increment addressing modes). The wart is not that both exist, but that `i = i++` and `a[i] = b[i++]` have underspecified evaluation order and collapse into undefined behavior.

*C4's answer:* Keep both prefix and postfix `++`/`--`, specify expression evaluation order deterministically, and keep whitespace strictly token-separating so `- -x` never silently collapses into `--x` (Chapters 4 and 5).

### 4. The Textual Preprocessor (`cpp`)
C's preprocessor is a second, scope-blind macro language bolted onto the front of the compiler. `#include` is textual paste; `#define` ignores types, blocks, and namespaces; `#ifdef` hides dead branches from the parser so platform-specific code silently rots until someone tries to build on another OS three years later.

*C4's answer:* Tail-call-optimization-grade (Scheme TCO) dead-code elimination (DCE, removing unreachable code completely from the compiled output) on named constants (`if` type-checks both branches), structural parse-don't-resolve `compile_if`/`compile_when`/`compile_match`, mandatory `inline`, hygienic special forms, and linkable hybrid fexprs (first-class functions that receive their arguments unevaluated, acting like hygienic syntax extensions) (Chapter 10), paired with real modules (Chapter 13).

### 5. Implicit `int` and Implicit Function Declarations
Calling a function without a prototype silently guessed an `int` return and unchecked arguments, letting signature mismatches survive to link time and corrupt the stack. Even after C99 banned implicit prototypes, C's split between `.h` headers and `.o`/`.a` binaries still lets a header lie about what the compiled object actually expects.

*C4's answer:* Explicit declarations everywhere, and the interface travels inside the binary in `.facet.iface` with a two-hash source and lowered-ABI (Application Binary Interface: the machine-level rules for register arguments, return values, and struct layout) split so a caller and a compiled library can never silently disagree (Chapter 11).

### 6. Array-to-Pointer Decay
Arrays silently decay into bare pointers the instant they cross a function call. `sizeof(arr)` gives the byte count inside the declaring scope and 8 bytes inside the callee. `void f(int a[10])` is a polite lie that actually means `void f(int *a)`. The type system drops buffer sizes at the exact boundary where bugs happen.

*C4's answer:* Unified prefix capacity brackets (`[16]u8`, `[..16]u8`, `[1..]u8`, `[..]u8`), explicit fat slices carrying length, and capacity-derived `pinned` vs. `movable` mobility (Chapter 7).

### 7. Null-Terminated Strings
Representing text as bare pointers terminated by a zero byte made every length check O(n), prevented embedded zeros, and turned buffer overflows into the default failure mode of an entire industry. Eight bytes for a length field would have prevented billions of dollars in security incidents.

*C4's answer:* Kill magic `string` and replace it with an honest four-rung ladder (`str`, `Text` slice, `[..N]byte utf8`, `String` in heap) with `len` (bytes) vs. `cnt` (scalars) and explicit encoding adjectives (Chapter 7).

### 8. Inverted `switch` Fall-Through
Ninety-nine percent of `switch` arms want to stop at the end of the case. C made falling through the default and breaking opt-in, planting a permanent source of silent control-flow bugs.

*C4's answer:* Keep `switch` for scalar and enum dispatch with fall-through disabled by default (write explicit `continue` to fall through), and pair `tunion` with exhaustive `match` (Chapter 6).

### 9. Treacherous Integer Promotions
In C, `unsigned char` silently promotes to `signed int`, and comparing signed with unsigned silently converts the signed value to unsigned, making `-1 > 1u` evaluate to true. The "usual arithmetic conversions" are a hidden trap table that passes routine tests and fails on boundary values.

*C4's answer:* Explicit bit widths and interpretation adjectives (`signed`, `unsigned`, `float`), zero silent signed/unsigned flips, and a static compile-time number tower (`integer` to `rational` to `decimal` to `float` to `complex`) where every promotion is static and queryable via `--show-resolved` (Chapters 3 and 8).

### 10. Weak `typedef` Aliases
`typedef int meters; typedef int seconds;` creates no type safety in C. You can add meters to seconds and pass either where kilograms are expected with zero diagnostics.

*C4's answer:* Distinct nominal `type ... is ...` definitions, `where` refinement predicates governed by the Violation Law (Chapter 7), and F#-style erased compile-time units of measure with dimensional cancellation and zero runtime cost (Chapter 8).

### 11. Complex Sequencing Rules and Precedence Traps
Alongside sequence-point traps, C's 15-level precedence table hides three mistakes that still catch experienced programmers: `a & b == c` parses as `a & (b == c)`, `1 << 14 + 256` parses as `1 << (14 + 256)`, and `if (x = 5)` silently assigns instead of comparing.

*C4's answer:* A completely rebuilt fifteen-tier monotonic precedence ladder (Chapter 4), splitting `=` (equality) from `:=` (assignment), eliminating the comma operator in favor of `progn` blocks (Lisp's name for a block that evaluates statements in sequence and returns the value of the last one), and defining evaluation order (Chapter 5).

### 12. Overloaded `volatile` and Broken Reentrancy
C invented `volatile` for memory-mapped I/O, then went thirty-eight years without a concurrency memory model, causing embedded code everywhere to misuse `volatile` as an atomic primitive. Meanwhile, mutable file-scope globals (`errno`), hidden function statics (`strtok`), and undocumented signal safety made reentrancy (a function's ability to be safely paused mid-execution by an interrupt or signal and called again before finishing) fragile.

*C4's answer:* Model memory-mapped I/O (MMIO, hardware device registers accessed at special memory addresses) registers as pinned views (`mmio`), place C11 memory orderings directly in the type (`atomic u32 acquire`), add a fifth sharedness axis (`local`, `shared`, `atomic`, `mmio`), and make reentrancy and context-safety (`signal_safe`, `interrupt_safe`, `fork_safe`) checkable facts (Chapters 6 and 13).

## §1.2

Before designing a new language, we checked whether an existing C successor had already solved the list.

- **D** came surprisingly close: it fixed ten of the twelve warts cleanly (left-to-right types, fat slices, `static if` and CTFE (compile-time function evaluation), explicit `goto case` fall-through, defined evaluation order, `shared`). Then D tripped over two deal-breakers: a garbage collector baked into its standard library (making `@nogc` a second-class dialect) and C++-scale template error walls.
- **Zig** nailed cross-compilation, explicit allocators, and calling conventions inside function pointer types (`callconv`), eliminating `libffi` shims for FFI (Foreign Function Interface, calling code across languages such as C) callbacks. Yet Zig kept awkward shift/bitwise traps, lacked refinement types, layout-explicit tagged unions, and a number stack, and began drifting toward Haskell-style mandatory `Io` capability threading.
- **Rust** solved memory safety without a GC, at the price of a borrow checker that fights everyday low-level data structures, `unsafe` raw-pointer UB rules stricter than C's, and angle-bracket generic soup (`Vec<HashMap<K, V>>`).
- **C3, Odin, and Hare** each solved slices of the problem (C3's scoped temporary allocator even mirrored newLISP's One-Reference-Only evaluation-level scopes, a key observation from July 2025), without unifying physical representation, operator precedence, disciplined overlays, and ABI transparency into one coherent whole.

The space was still wide open for a direct evolution of C with no GC, no UB, no forced monadic plumbing, honest representation in the type, and an operator ladder that reads like mathematics.

<!-- web-nav-bot -->
---

[← Introduction: Where Did the Fun and Power Go?](00-intro.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 2 →](02-principles.html)
<!-- /web-nav-bot -->
