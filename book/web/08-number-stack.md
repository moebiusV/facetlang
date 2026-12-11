<!-- web-nav-top -->
[← Chapter 7](07-refinements-storage-strings.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 9 →](09-functional.html)

---
<!-- /web-nav-top -->

# Chapter 8

*Warts solved: Silent integer promotions (Wart #9) and weak `typedef` without decimal, unit, or algebraic safety (Wart #10).*

Systems programmers do not live on `int` and `double` alone. Real software moves money (where binary floating-point loses pennies), drives physics and control hardware (where mixing meters and seconds crashes spacecraft), rotates 3D frames with quaternions, and solves linear systems with LAPACK (Linear Algebra Package, the standard numerical matrix library) matrices. C left all four domains to fragile macros, `typedef` comments, and manual scaling factors. C4 builds a clean, zero-overhead **Number Stack** directly into the type system.

## §8.1

C4 **forbids ad-hoc user operator overloading.** You never have to wonder whether `a + b` allocates a socket or prints to stdout. Instead, numeric operators work cleanly over a **static compile-time Scheme-inspired number tower**:

**`integer` -> `rational` -> `decimal` -> `float` -> `complex`**

Four strict rules keep the tower systems-safe:
1. **Static lattice, never runtime tag-switching:** Mixed operands join statically at compile time, and `--show-resolved` prints every single promotion. There is no hidden runtime boxing or dynamic tag dispatch.
2. **Fixed-width integers stay fixed-width:** Two fixed-width integers join to a fixed-width integer (`a / b` truncates cleanly, keeping classic C and V7 Unix behavior untouched). Exact rational division occurs only when a rational participates in the expression.
3. **`promote` on the semantics axis:** Alongside `wrap`, `trap`, and `sat`, `u16 promote` statically widens the result type to the next tower rank instead of wrapping or trapping.
4. **Visible allocators and zero-cost opt-in:** Unbounded `bignum` and `rational` always require a visible allocator in the type; arbitrary fixed-width inline integers (`u256`, `u4096`) need none. An exact unbounded compile-time tower is available in every build (even freestanding kernels) for constant folding (`2^100`), while runtime tower support is opt-in per module (zero bytes in the binary if unused via guaranteed DCE). Explicit `exact` and `inexact` casts prevent silent lossy contagion.

The layout axis applies across the entire tower: limb width, endianness, and sign representation for bignums; normalized vs. unnormalized positive-denominator layouts for rationals; interleaved (`re,im` or `im,re`) vs. split-array layouts for complex numbers.

## §8.2

COBOL solved commercial and financial representation sixty years ago, then wrapped it in punch-card syntax. C4 adopts COBOL's **five sound representation features** while discarding display-editing pictures (`Z`, `*`, `$`, `CR`/`DB`) and opaque positional PIC strings:

1. **Exact decimal fixed-point rank:** Packed BCD (Binary-Coded Decimal, storing two decimal digits per byte so base-10 money stays exact), zoned decimal, and IEEE 754 `decimal64`/`decimal128`.
2. **Scale in the type:** Readable Ada `delta`/`digits`-style precision and implied-zero scaling (`decimal(9, 2)`), generalizing bit width to radix-dependent precision and scale.
3. **Non-two's-complement sign encodings:** Sign-magnitude, ones'-complement, and leading/trailing separate or overpunched signs for exact legacy and wire interop.
4. **Length tied to a sibling struct field (`OCCURS DEPENDING ON`):** Checkable slice bounds whose runtime count lives in a named sibling field of the same record.
5. **88-level condition names:** Named boolean predicates declared right beside the field they constrain.

**Rounding modes live on the semantics axis**, generalizing overflow policy to *"what happens when the exact mathematical result is not representable"*, and participate in the module's source-interface hash:

```c4
type Money is decimal(18, 2) round_half_even; // bankers' rounding
type Tax   is decimal(18, 2) round_half_up;   // jurisdiction-mandated rounding
type Exact is decimal(18, 2) trap;            // never silently lose a cent

// COBOL OCCURS DEPENDING ON + 88-level condition names on a binary record:
pub struct OrderBatch {
    status   u8 where is_open := (self = 1), is_filled := (self = 2), is_cancel := (self = 3);
    n_items  u16 be;
    items    [n_items]Money;   // length tied to sibling field `n_items`!
}
```

## §8.3

Modeled on F# (not runtime unit wrappers like Frink), C4 checks physical dimensions at compile time via an exponent vector over base dimensions (`m / s * s = m`; addition requires identical vectors) and **erases the dimensions completely before codegen** for zero runtime cost.

Two C4 upgrades go beyond F#:
- **Rational dimension exponents:** `sqrt(area) = length` works directly in the type system instead of restricting exponents to integers.
- **Scale kept in the type:** While dimensions erase, scale factors (`cm` = dimension `length` with scale `10^-2`) remain in the type, reusing the decimal fixed-point rescale machinery and surfacing cleanly in `--show-resolved`. Pure dimensionless cancellations pass straight into `sin`, `log`, and `exp`.

```c
// C: typedef int meters; typedef int seconds; catches ZERO unit errors!
typedef double meters;
typedef double seconds;
meters bad = dist + elapsed;   // compiles silently -> Mars Climate Orbiter bug!
```
```c4
// C4: dimensions checked at compile time and erased to raw f64 instructions at runtime
let v f64 m/s := dist / elapsed;       // OK: m / s
let d f64 m   := v * dt;               // OK: (m/s) * s cancels to m
let err       := dist + elapsed;       // COMPILE ERROR: cannot add m and s!

// Sugar -> Desugaring (static `promote`, fixed-point decimal, and erased units):
//   let a u16 promote := 50000; let b u16 promote := 50000; let sum := a + b;
let sum u32 := (a as u32) + (b as u32);   // widened statically at compile time

//   let total Money := price + tax;      // decimal(18, 2) scaled by 10^-2
let total_raw i64 := price_raw + tax_raw; // single integer ADD; scale is compile-time

//   let d f64 m := v * dt;               // dimensions erased completely before codegen
let d_raw f64 := v_raw * dt_raw;          // single hardware FMUL, zero unit wrapper!
```

## §8.4

Complex numbers, quaternions, octonions, polynomials, vectors, and matrices unify under a single parameterized construct: **shape + product rule + element type drawn from the tower**:

```text
complex    = shape [2]    product complex
quaternion = shape [4]    product hamilton
octonion   = shape [8]    product cayley_dickson   // 64 structure entries unrolled at comptime
polynomial = shape [n]    product convolution
vector     = shape [n]    product none
matrix     = shape [n, m] product matmul
```

Split-complex numbers, dual numbers (forward-mode automatic differentiation), and Clifford algebras fall out of the exact same construct for free.

Crucially, every algebra carries **algebraic law flags** (`commutative`, `associative`, `alternative`, `has_inverse`, `ordered`). The optimizer consults each type's laws instead of global compiler flags, so it never illegally reorders quaternion products or reassociates octonions or IEEE floats. Division `/` is left undefined on non-commutative algebras (requiring explicit left/right inverse or a named matrix solve). Physical layout choices (`row_major`/`col_major`, `w,x,y,z` vs. `x,y,z,w`, SIMD-padded (Single Instruction, Multiple Data: CPU vector instructions operating on multiple numbers in parallel) `vec3` with 3 logical components in 16 bytes) live cleanly on the layout axis:

```c4
// Quaternions: associative, NOT commutative -> optimizer preserves order, forbids q1 / q2
let rot   quaternion(f32) := q_yaw * q_pitch * q_roll;
let back  quaternion(f32) := rot * inv(q_roll);          // explicit right-inverse

// Matrices: shape checked statically; row/col layout on Axis 2
let a matrix[4, 3](f64) col_major := ...;
let b matrix[3, 2](f64) col_major := ...;
let c matrix[4, 2](f64) col_major := a * b;              // compiles to BLAS (Basic Linear Algebra Subprograms) / SIMD kernel
```

<!-- web-nav-bot -->
---

[← Chapter 7](07-refinements-storage-strings.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 9 →](09-functional.html)
<!-- /web-nav-bot -->
