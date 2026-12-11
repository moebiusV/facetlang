<!-- web-nav-top -->
[← Chapter 8](08-number-stack.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 10 →](10-comptime-fexprs.html)

---
<!-- /web-nav-top -->

# Chapter 9

Systems programmers want higher-order data pipelines (`map`, `filter`, `fold`, `reduce`) for the exact same reason mathematicians do: they replace off-by-one index loops with clear, composable intent. The reason C programmers distrust them in higher-level languages is simple: in most languages, pipelines secretly allocate intermediate arrays, copy accumulators quadratically, or silently reassociate floating-point sums.

C4 delivers clean functional programming with **zero hidden allocation, guaranteed single-pass fusion, and bracketless generics.**

## §9.1

C4's generics eliminate both `void*` casts and C++/Rust's ugly `<T: Trait>` bracket soup. A capitalized name in a function signature is a type-hole if and only if it is introduced and constrained by a trailing `where` clause:

```c4
define sum(a T, b T) T where T is integer {
    return a + b;
}

define swap(a @T, b @T) where T is pod {
    var t T := a;
    a := b;
    b := t;
}

define combine(a T, b U) T where T is integer and sized(4), U is pod {
    ...
}
```

The compilation model combines the best of C++ and ML: functions are **monomorphized** per concrete type (generating a dedicated, unboxed machine-code copy for each concrete type used, inheriting the instantiated type's exact overflow and rounding policy), while constraints (`pod`, `integer`, `signed`, `unsigned`, `float`, `sized(n)`, `be`) are **checked at the definition site** so errors point cleanly to the offending line rather than dumping a forty-line template backtrace.

## §9.2

Every combinator in C4 keeps one conventional name and one crisp meaning:

- **`map(xs, f)`:** `f : T -> U` must be **compiler-checked pure** (enabling fusion and parallelization) and preserves array shape in the type. Companion **`map_in_place(@xs, f)`** mutates in place when `T = U`; **`each`** and **`inspect`** handle deliberate side effects.
- **`filter(xs, p)`**, complement **`reject(xs, p)`** (mirroring newLISP's `clean`), and **`compact(xs)`** (drops empty/`none`): **never silently allocate.** On shaped arrays they return a lazy view, write into a caller-supplied buffer, or accept a visible allocator.
- **`fold(xs, init, f)`:** Strict left-to-right accumulation with `init` required and `f : (A, T) -> A` (`fold_right` for right-to-left). The accumulator is **passed by move** using `swap` linearity so appending stays O(1) amortized in place (avoiding Python's quadratic fold trap). `c4 explain` reports whether the accumulator moved in place or copied.
- **`reduce(xs, op)`:** `op : (T, T) -> T` **must be declared associative**, licensing tree, SIMD, and parallel reduction. Without an identity element, `reduce` returns an option `tunion`; if `op` is a declared monoid (an associative operation paired with an identity element: `0` for `+`, `1` for `*`), it returns a plain `T`. Because IEEE floating-point `+` is *not* associative, `reduce` on inexact types falls back to strict left-to-right order unless the programmer writes an explicit per-expression reassociation opt-in.
- **Full standard family:** `zip`, `enumerate` (never arity-overloaded index arguments on `map`/`filter`), `scan`, `partition`, `take`, `drop`, `take_while`, `drop_while`, `find`, `position`, `flat_map`, `unfold`, `windows`, `chunks`, named-axis reduction (`sum(m, axis: rows)`), separate in-place vs. copying `sort`, `swap`, and specialized reducers with defined empty-input and unit rules (`sum`, `product`, `min`, `max`, `argmin`, `argmax`, `count`, `any`, `all`, `concat`).

**Guaranteed Pipeline Fusion:** Like Scheme's tail-call promise, pure combinator pipelines (`map(filter(xs, p), f)`) are **guaranteed to fuse into a single pass with zero intermediate storage**, or emit a compile-time diagnostic. `c4 explain` reports either *"fused into one pass over xs"* or the exact rule that prevented fusion:

```c4
// Sugar: fused pure combinator pipeline (zero intermediate arrays, zero heap allocation!)
let total i64 := xs
    |> reject(fn(x) => x < 0)
    |> map(fn(x) => x * x)
    |> reduce(+);

// Desugars to (guaranteed single-pass register loop):
var total i64 := 0;
for (var _i usize := 0; _i < xs.len; _i += 1) {
    let _x i64 := xs[_i];
    if (not (_x < 0)) {
        total += _x * _x;
    }
}

// Exact integers parallelize cleanly with associative `reduce`;
// IEEE floats stay strict left-to-right unless explicitly opted into reassociation:
let exact_sum i64 := reduce(counts, +);                  // SIMD / tree reduction OK
let ieee_sum  f64 := fold(prices, 0.0, fn(a, x) => a + x); // strict left-to-right
let col_means []f64 := sum(matrix_m, axis: rows) / n;    // named-axis reduction
```

## §9.3

Many real systems loops compute three or four aggregates in one pass (min, max, sum, count) where nested `fold` tuples become unreadable. C4 adopts an Awk/Racket-inspired **`for ... fold`** accumulation loop:

```c4
// Sugar (multi-accumulator fold loop):
lo, hi, total, n := for x in xs
    fold lo := +inf, hi := -inf, total := 0, n := 0
{
    lo    := min(lo, x);
    hi    := max(hi, x);
    total := total + x;
    n     := n + 1;
};

// Desugars to (compiler verifies enclosing bindings stay read-only inside body):
var lo f64 := +inf;
var hi f64 := -inf;
var total f64 := 0;
var n usize := 0;
for (var _i usize := 0; _i < xs.len; _i += 1) {
    let x f64 := xs[_i];
    lo    := min(lo, x);
    hi    := max(hi, x);
    total := total + x;
    n     := n + 1;
}
```

The compiler enforces one sharp safety rule: the body may assign **only** to the declared `fold` variables; all enclosing scope bindings remain read-only inside the loop.

The same syntax extends uniformly to list comprehensions (`for ... yield`) where reading order matches execution order:

```c4
// Sugar (comprehension into bounded buffer):
squares := for x in xs if x > 0 yield x * x;

// Desugars to:
var squares [..N]i64 := {};
for (var _i usize := 0; _i < xs.len; _i += 1) {
    let x i64 := xs[_i];
    if (x > 0) { squares.push(x * x); }
}
```

Three final discipline rules keep costs visible:
- **Eager by default; opt-in `lazy` and `collect`:** `lazy xs` or `lazy unfold(...)` marks a lazy view in the type; unbounded `unfold` streams and stackless `yield` generators (pausable iterators that store their state in a flat struct rather than allocating a separate call stack, compiling to `unfold` with zero hidden heap) are legal only in `lazy` form and materialize explicitly via `collect(v, @buf)` or `collect(v, alloc)`.
- **Standard C loops remain first-class:** `while`, `for`, `loop`, `break`, `continue`, `goto`, and `foreach (x in xs)` stay right where C programmers expect them.
- **Tail calls:** Eliminated on a best-effort basis by default (`c4 explain` reports eliminated or why-not), with an opt-in call-site `tail` marker that guarantees tail-call elimination or fails compilation:

```c4
// Sugar (stackless `yield` generator):
lazy define fibs() yield u64 {
    var a u64 := 0;
    var b u64 := 1;
    loop {
        yield a;
        let next u64 := a + b;
        a := b;
        b := next;
    }
}

// Desugars to (`lazy unfold` over a compiler-generated state struct; zero hidden heap):
struct __fibs_state { a u64; b u64; }
let fibs := lazy unfold(
    (__fibs_state){ .a: 0, .b: 1 },
    fn(st __fibs_state) => Some((st.a, (__fibs_state){ .a: st.b, .b: st.a + st.b }))
);

// Materialized explicitly into a caller stack buffer:
var out [..32]u64 := {};
collect(take(fibs, 32), @out);

// Guaranteed tail-call state machine (compile error if TCO cannot apply)
define fsm_step(st State, input []u8, pos usize) Result {
    if (pos >= input.len) { return Done(st); }
    let next State := transition(st, input[pos]);
    return tail fsm_step(next, input, pos + 1);
}
```

<!-- web-nav-bot -->
---

[← Chapter 8](08-number-stack.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 10 →](10-comptime-fexprs.html)
<!-- /web-nav-bot -->
