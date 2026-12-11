<!-- web-nav-top -->
[← Afterword: From Chronicle to Compiler](14-afterword.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../)

---
<!-- /web-nav-top -->

# Quick Reference Card: C4 for C Programmers

Keep this sheet beside your keyboard when reading or writing **C4** (the language of Project Facet). Everything assumes standard C99/PCC as the baseline, showing only where C4 repairs or replaces C.

## 1. Governing Rule & C-to-C4 Side-by-Side Table

> **Start from standard C, then modify it to fit the C4 specification.** Mandatory `;`, `{ }`, `//` / `/* */`, `while`, `for`, `switch`, `break`, `continue`, `goto`, `struct`, `union`, `enum`, `++`, `--`, and `(Type){ ... }` carry straight over from C.

| Concept | Standard C | C4 (Project Facet) |
|---|---|---|
| Equality test | `x == y` | `x = y` (`==` is forbidden!) |
| Inequality test | `x != y` | `x <> y` or `x ≠ y` (`!=` is forbidden!) |
| Assignment (expression) | `x = y` | `x := y` or `x ← y` |
| Compile-time def / alias | `#define N 64`, `typedef ...` | `const N is 64;`, `type Port is u16 be;` |
| Immutable / mutable local | `const int x = 5; int y = 0;` | `let x i32 := 5;` (or `let x i32 5;`), `var y i32 := 0;` |
| Bitwise XOR | `a ^ b` | `a &| b` or `a ⊕ b` |
| Exponentiation | `pow(a, b)` (returns `double`!) | `a ^ b` (right-assoc, typed `facet_pow*`) |
| Logical AND / XOR / OR / NOT | `&&`, `(a != 0) ^ (b != 0)`, `\|\|`, `!` | `and`, `xor`, `or`, `not` (keywords only!) |
| Bitwise NOT | `~x` | `~x` or `¬x` |
| Address-of / Dereference | `&x`, `*p` | `@x`, `!p` (prefix! references auto-deref) |
| Conditional expression | `c ? a : b` | `if c then a else b` (`?:` forbidden; `?` reserved) |
| Statement sequencing | `(a, b, c)` (comma operator) | `{ a; b; c; }` (`progn` block yields last expr!) |
| Inclusive / half-open range | manual comparisons | `0..255` (incl.), `0...len` (excl.), `x in a..b` |
| Compound assign (mini-fold) | `x += e` | `x op= e`, `x ^= n`, `x &\|= mask`, `x += a, b, c` |
| Function decl / type | `int (*f)(int)` (spiral rule) | `define f(x i32) i32`, type `define(i32) i32` |
| Indirect call / fn address | `&f`, `(*fp)(x)` | bare `f` is address, `fp(x)` is sole call syntax |
| `switch` fall-through | implicit fall-through (`break` opt) | stops by default (`continue` opts in!) |
| Tagged sum & bit overlay | `enum` + unsafe `union` | `tunion ... layout { ... }` + exhaustive `match` |
| Arrays / bounded buffers | `u8 buf[16]` (decays to ptr!) | `[16]u8` / `[..16]u8` (pinned), `[1..]u8` / `[..]u8` (movable) |
| Strings | NUL-terminated `char *` | `str`, `Text` slice, `[..N]byte utf8`, `String` (`in heap`) |
| Conditional compile | `#ifdef DEBUG` (rots unused arm) | `if (DEBUG)` (guaranteed DCE) or `compile_when` |
| Modules | `#include "foo.h"` + header guards | `module`, `import`, `use foo { a, b }`, `.facet.iface` |
| Inline assembly | `__asm__ volatile("..." : ...)` | `asm (x86_64) { ... } else { ... }` (clobbers inferred!) |

## 2. The Fifteen-Tier Precedence Ladder

Shape mnemonic: **high-school BEDMAS** -> **BERLDMAS** (shifts = base-2 exp) -> **Multiply/Add** -> **Bitwise GF(2)** -> **Range** -> **Comparison seam (chainable)** -> **Boolean floor** -> **Assignment mini-folds**.

| Tier | Role | Operators (ASCII / Unicode) | Assoc |
|---|---|---|---|
| 1 | Postfix | `f(...)`, `a[...]`, `.field`, `as T`, `x++`, `x--` | Left |
| 2 | Unary (ALL tight) | `~`/`¬`, `not`, `@`, `!`, `-`, `+`, `++x`, `--x` | Right |
| 3 | Exponent | `^` (`a^b^c = a^(b^c)`) | **Right** |
| 4 | Shift (`* 2^n`) | `<<`, `>>` | Left |
| 5 | Multiplicative | `*`, `/`, `%` | Left |
| 6 | Additive | `+`, `-` (`x - y` is `x + (-y)`) | Left |
| 7 | Bitwise AND | `&` (GF(2) product) | Left |
| 8 | Bitwise XOR | `&\|`, `⊕` (GF(2) sum mod 2) | Left |
| 9 | Bitwise OR | `\|` (GF(2) join) | Left |
| 10 | Range | `..` (inclusive), `...` (exclusive) | Non-assoc |
| 11 | Comparison | `=`, `<>`/`≠`, `<`, `<=`/`≤`, `>`, `>=`/`≥`, `in` | **Chain** |
| 12 | Logical AND | `and` (short-circuit) | Left |
| 13 | Logical XOR | `xor` (evaluates both sides) | Left |
| 14 | Logical OR | `or` (short-circuit) | Left |
| 15 | Assignment & Folds | `:=`/`←`, `+= -= *= /= %= <<= >>= ^= &= \|= &\|=` | **Right** |

**Six instant sanity checks:**
- `1 << 2 + 3` = `(1 << 2) + 3 = 7` (not C's `32`)
- `x & FLAG = FLAG` = `(x & FLAG) = FLAG` (not C's `x & (FLAG == FLAG)`)
- `base + offset & ~7` = `(base + offset) & (~7)` (alignment + flag tests both need zero parens!)
- `-3^2` = `(-3)^2 = 9` (write `-(3^2)` for `-9`)
- `-7 >> 1` = `(-7) >> 1 = -4` (matches C arithmetic right shift!)
- `0 <= x <= 100` = `(0 <= x) and (x <= 100)` (`x` evaluated once, never C's `(0 <= x) <= 100`!)

## 3. The Five Orthogonal Type Axes & Shorthands

Every type carries up to five independent properties (default: native host order, `wrap` integers, stack/pinned when bounded, `local`):

| Axis | Adjectives & Forms |
|---|---|
| **1. Base / Width** | `bitN`, `u8..u64`, `i8..i64`, `f32`/`f64`, `bool`, `void`, `codepoint`, `decimal(p,s)`, `rational`, `bignum`, `version` |
| **2. Layout** | `le`, `be`, `pdp`/`me`, `bytes(...)`, `align(N)`, `packed`, `layout { ... }` |
| **3. Semantics** | `wrap`, `nowrap`, `sat`, `trap`, `promote`, rounding (`round_half_even`), `where ... else ...` |
| **4. Storage** | `[N]T`, `[..N]T`, `[1..N]T`, `[1..]T`, `[..]T`, `pinned`, `movable`, `in static \| heap \| arena(a)` |
| **5. Sync** | `local`, `shared`, `atomic relaxed \| acquire \| release \| seq_cst`, `mmio` |

```c4
u8  is bit8  unsigned;   i32 is bit32 signed;   f64 is bit64 float;
type Port   is u16 be nowrap where self in 1..65535;
type Sensor is u16 { order = big, align = 4, on_overflow = saturate, range = 0..1000 };
```

## 4. Sugar -> Desugaring Cheat Sheet

```c4
// 1. Comparison chaining (middle term evaluated ONCE; GOTCHA: `a <> b <> c` is NOT pairwise-distinct!):
0 <= f() <= 100          // -> { let _t := f(); (0 <= _t) and (_t <= 100); }
a <> b <> c              // -> { let _t := b; (a <> _t) and (_t <> c); }  // true for 1 <> 2 <> 1!

// 2. Range membership:
next_byte() in 'a'..'z'  // -> { let _c u8 := next_byte(); ('a' <= _c) and (_c <= 'z'); }

// 3. Compound assignment mini-folds & single-evaluation lvalue:
x += a, b, c;            // -> x := fold(+, x, a, b, c)  ->  x := ((x + a) + b) + c
crc &|= b0, b1, b2;      // -> crc := fold(&|, crc, b0, b1, b2)
table[next_slot()] += 1; // -> { let _p @u32 := @table[next_slot()]; !_p := !_p + 1; }

// 4. Hardware-honest arithmetic / bitwise identities:
x - y                    // -> x + (-y)  =  x + (~y + 1)   (inherits + overflow rule!)
a &| b                   // -> (a & ~b) | (~a & b)
~x                       // -> x &| (~0)
not x                    // -> 1 &| or_reduce(x)

// 5. Declarations, auto-deref, and control-flow sugar:
let n u32 5;             // -> let n u32 := 5;            (K&R juxtaposed init)
a := b;                  // -> !a := !b;                  (explicit prefix ! on @T refs)
if match Ok(fd) := expr { use(fd); }   // -> match expr { Ok(fd) => { use(fd); }, _ => {} }

// 6. Zero-allocation functional pipelines & stackless generators:
xs |> reject(p) |> map(f) |> reduce(+) // -> fused single-pass register loop (0 alloc!)
lazy define gen() yield u64 { ... }    // -> lazy unfold(init_state, step_fn) (flat struct!)
```

## 5. Copy-Paste Idioms Skeleton

```c4
facetver v1.0.0
module net.frame;
import io;
use io { struct PacketHeader };

type Pct is u8 nowrap where self in 0..100 else clamp;

pub tunion WireFrame layout {
    struct PacketHeader;              // Plan 9 promotion: `frame.version` works directly
    tag at bit 0..2 in flags : u8;
    Ack  when tag = 0 (u16 be);
    Data when tag = 1 { seq u16 be; body []u8; };
}

pub define inspect_packet(raw []u8) {
    let port u16 be view := raw[0..1] as u16 be;    // checked linear view; zero strict-aliasing UB
    let stats := for b in raw fold total := 0u64, hi := 0u8 {
        total += b as u64;
        if (b > hi) { hi := b; }
    };
    asm (x86_64) { rdtsc; shl rdx, 32; or rax, rdx; }
    asm (aarch64) { mrs x0, cntvct_el0; }
    else { let _ := soft_counter(); }
}
```

## 6. Forbidden C Traps (Hard Errors)

- `==` (use `=`), `!=` (use `<>` or `≠`), `&&` / `||` (use `and` / `or`).
- `?:` ternary (use `if ... then ... else`; `?` is reserved for future `tunion` propagation).
- Comma sequence operator `,` in expressions (use `{ ... }` `progn` blocks).
- V6 C `=op` compound spelling: `x =- 4;` is a **hard syntax error** (write `x -= 4;` or `x := -4;`).
- Whitespace collapse: `- -x` is two unary `-` tokens, **never** `--x`.
- Silent `else ignore` on refinements (violates the Violation Law) and silent `switch` fall-through (write `continue`).

## 7. Unicode Aliases & Inspection Commands

**Unicode operator aliases** (strictly identical to ASCII; lookalikes `∧` and `∨` are banned so `^` stays unambiguous):

| ASCII | Unicode | Code Point | Meaning |
|---|---|---|---|
| `:=` | `←` | `U+2190` | Assignment |
| `<>` | `≠` | `U+2260` | Inequality |
| `<=` / `>=` | `≤` / `≥` | `U+2264` / `U+2265` | Ordering |
| `&\|` | `⊕` | `U+2295` | Bitwise XOR |
| `~` | `¬` | `U+00AC` | Bitwise NOT |

**Inspection commands** (Principle 2 and Principle 6, *Debuggable, Not Preventive*):
- `c4 build --show-resolved file.c4`: print all inferred widths, byte orders, overflow rules, and number-tower promotions.
- `c4 explain fn foo`: print parameter registers, `sret` slots, padding bytes, DCE blocks, and pipeline fusion proofs from `.facet.iface`.
- `c4 abi-diff old.a new.a`: compare source-interface hashes vs. lowered-ABI hashes directly from compiled binaries.
- `c4 graph writers global_name` / `c4 graph effects fn_name`: query the compiler-persisted codebase call and side-effect graph.

<!-- web-nav-bot -->
---

[← Afterword: From Chronicle to Compiler](14-afterword.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../)
<!-- /web-nav-bot -->
