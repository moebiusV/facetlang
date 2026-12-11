<!-- web-nav-top -->
[← Chapter 9](09-functional.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 11 →](11-abi-linkage.html)

---
<!-- /web-nav-top -->

# Chapter 10

*Wart solved: The scope-blind textual C preprocessor (`cpp`) (Wart #4).*

C's preprocessor survived fifty years not because anyone loved textual macro expansion, but because it did five concrete jobs that C itself could not do: named constants, conditional compilation, forced inlining, header inclusion, and tiny syntactic abbreviations. Kill `#define` without cleanly replacing all five jobs, and programmers will immediately pipe your language through `m4` or `cpp`.

C4 replaces every one of those five jobs with clean, structural, compiler-checked mechanisms (with real modules handled in Chapter 13).

## §10.1

Plan 9 C showed thirty years ago that most `#ifdef DEBUG` blocks do not need a preprocessor at all: an ordinary `if` testing a compile-time constant lets the compiler eliminate the dead branch cleanly. C4 elevates that observation into a **Scheme-TCO-grade language guarantee**:

Whenever a named `const` governs an `if`, an `and`/`or` short-circuit, or a `match` in syntactic constant context, dead-code elimination is **guaranteed by the specification, even at `-O0`**. "Eliminated" means:
- Zero machine code emitted.
- Zero static data or retained string literals emitted.
- **Zero undefined linker symbol references** from the dead branch.

Crucially, ordinary statement-level `if (DEBUG)` **still type-checks both branches**, which stops `DEBUG` and feature-flagged code from silently rotting behind `#ifdef` walls. And because embedded module interfaces (Chapter 11) carry and hash constant values, imported constants trigger guaranteed DCE across module boundaries too. `c4 explain` reports every eliminated region:

```c4
const DEBUG is false;

pub define dispatch(pkt PacketHeader) {
    if (DEBUG) {
        // Always type-checked so it never rots, even when DEBUG is false!
        // Guaranteed DCE: emits 0 bytes of code, 0 string literals, 0 linker refs at -O0.
        trace_dump("dispatching packet", pkt.version, pkt.length);
    }
    process(pkt);
}
```

## §10.2

Sometimes a dead branch genuinely references symbols or struct fields that do not exist on the current target OS or CPU, or lives at declaration scope rather than statement scope. For those cases, C4 provides a uniform **structural `compile_` prefix family**:
- `compile_if` (statement scope)
- `compile_when` (declaration scope)
- `compile_match` (compile-time type dispatch, replacing C11 `_Generic`)
- `compile_for` and `compile_switch`

Every `compile_` construct obeys the **parse-don't-resolve rule**: the unmatched branch is fully parsed (syntax errors are always caught immediately) but skipped during name resolution, emitting an informative note (*"condition not matched, block not checked at line N"*):

```c4
const target is intrinsic.config();

// Declaration-scope conditional: dead branch is parsed, never name-resolved
compile_when (target.os = .linux) {
    pub define monotonic_ns() u64 { return linux_clock_gettime(); }
} else {
    pub define monotonic_ns() u64 { return bsd_clock_gettime(); }
}

// Compile-time type dispatch (clean replacement for C11 _Generic)
define pow_typed(base T, exp T) T where T is numeric {
    return compile_match (T) {
        i32 | i64 => facet_powi(base, exp),
        u32 | u64 => facet_powu(base, exp),
        f32 | f64 => facet_powf(base, exp)
    };
}
```

In August 2026 (Thread 514), Project Facet also studied modal logic notation from Davies and Pfenning's *A Modal Analysis of Staged Computation* (from S4 modal logic, where `□` means "necessarily true in all contexts" and `◇` means "possibly true in some context"): **`□`** (U+25A1, closed compile-time evaluation `□(fib 30)`, `□if`, `□when`) paired with its dual **`◇`** (U+25C7, late-bound fexpr/operative, with `◈` and `⟦ ⟧` reserved if multi-stage nesting is ever added). Whether `□`/`◇` serve as Unicode aliases for `compile_` or replace the prefix outright is tracked in the Afterword's decision queue.

## §10.3

In C, `inline` is a polite suggestion that compilers routinely ignore, forcing systems programmers back to `#define` macros whenever inlining is mandatory for performance or stack discipline. C4 turns inlining into an explicit three-level contract:
- **`inline`:** **mandatory.** If the compiler cannot inline the call (recursion, varargs, address taken), it is a compile error. This makes `inline` functions an honest replacement for function-like macros.
- **`inlinable`:** compiler discretion / hint.
- **`noinline`:** strictly forbidden (essential for stack-frame isolation, profiling, and cold error paths).

## §10.4

When we audited the entire Research Unix V7 kernel and userland (plus `pari.h`), roughly 96% of all `#define` macros collapsed cleanly into `const`, `is`, guaranteed-DCE `if`, and mandatory `inline`. The remaining ~3.8% fell into six small, well-understood special-form capabilities:
1. Struct field / member aliases (`b_actf` aliasing `av_forw`).
2. Place-yielding lvalue forms (`gel(x, i) := v`).
3. Conditionally evaluated (call-by-name) arguments, with evaluation mode visible in the signature (for `ASSERT` and `sputc`).
4. Source-text capture via `intrinsic.source(e)` (replacing Reiser `cpp` stringification in assertions).
5. Hygienic-by-default binding with explicit capture declarations when referencing caller locals.
6. Named pattern groups inside `match` (replacing awk's `LEAF`/`UNARY` case-label macros).

For general **operatives / fexprs** (June 2026, Thread 423, drawing on LISP 1.5, John Shutt's Kernel/`$vau`, Nathan Braswell's Kraken online partial evaluator, and Ross Angle's Fexpress binding-time contracts), C4 avoids the false choice between banning dynamic operatives and turning the whole language into a slow interpreter.

Parameter modes form one clean three-point axis: **evaluated `value`**, **`@T` reference**, and **unevaluated `operand<T>`**. Resolvable operatives compile via partial evaluation and binding-time contracts straight down to native machine instructions. Unresolvable dynamic operatives fall into a residual bucket handled by **`eval(term, env_record) -> value`**, where **`eval` is an ordinary library function linked in only when used** (zero bytes in binaries that never need it). Escaping operands carry an explicit first-class `env_record` with known layout (containing only referenced free variables), solving the classic upward-funarg problem (returning an unevaluated expression or closure that still references local variables after the enclosing function's stack frame has exited) with zero dynamic stack peeking:

```c4
// Special form: conditional argument + source-text capture (replaces C #define ASSERT)
operative assert_eq(cond operand<bool>) {
    if (not eval(cond)) {
        panic("assertion failed: ", intrinsic.source(cond), " at ", intrinsic.src());
    }
}

// Compile-time resolvable operative: compiles to straight machine branch, 0 eval linked!
operative unless(cond bool, body operand<stmt>) {
    if (not cond) { eval(body); }
}

// Sugar (call sites):
unless (cache.ready) { rebuild_cache(@cache); }
assert_eq(hdr.version = 4);

// Desugars to (partially evaluated at compile time; zero `eval` linked):
if (not cache.ready) { rebuild_cache(@cache); }
if (not (hdr.version = 4)) {
    panic("assertion failed: ", "hdr.version = 4", " at ", "net.c4:42");
}

// Dynamic operative: links `eval` only in binaries that actually invoke it
// `thunk` packages a deferred expression together with its captured environment
let thunk := capture(env_record { limit, scale }, body_term);
let res   := eval(thunk.term, thunk.env);
```

<!-- web-nav-bot -->
---

[← Chapter 9](09-functional.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 11 →](11-abi-linkage.html)
<!-- /web-nav-bot -->
