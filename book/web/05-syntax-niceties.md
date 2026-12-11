<!-- web-nav-top -->
[← Chapter 4](04-precedence.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 6 →](06-tunion-overlays.html)

---
<!-- /web-nav-top -->

# Chapter 5

*Warts solved: Spiral-rule declarations (Wart #2), `++`/`--` sequencing (Wart #3), implicit declarations (Wart #5), and `=`/`==`/comma traps (Wart #11).*

C4 does not invent new punctuation for novelty. Every syntactic departure from standard C earns its rent by closing an ambiguity, eliminating an ancient bug class, or making everyday systems code readable on the first pass.

## §5.1

C overloaded `=` for assignment and invented `==` for equality, then spent fifty years emitting compiler warnings for `if (x = 5)`. C4 splits three distinct concepts into three distinct tokens:

```c4
const LIMIT is 1024;             // compile-time definition
type  Port  is u16 be nowrap;    // compile-time type definition

let x u32 := 10;                 // runtime immutable binding
var y u32 := 0;                  // runtime mutable binding
y := x + 1;                      // mutation (Unicode alias: ←)

if (x = 10) { ... }              // equality comparison (always boolean)
if (line := read_line()) <> null // explicit assign-and-test, never mistaken for =
```

There is no `==` in C4. `=` is never permitted as an assignment or initializer.

## §5.2

Once compound assignment claims `/=` for divide-assign, `!` is prefix dereference, and `~` is bitwise NOT, the clean ASCII spelling for not-equal is Pascal, Modula-2, and SQL's **`<>`** (paired with Unicode **`≠`**, U+2260). The lexer rejects `!=` outright so C muscle memory never silently misparses.

Humans read `0..255` as covering every value of a `u8`. C4 therefore makes **`..` inclusive** by default and reserves **`...`** for the rarer half-open exclusive range (`0...len`). Membership tests use the keyword **`in`** at the comparison tier:

```c4
type BytePct is u8 where self in 0..100;
if (c in 'a'..'z' or c in 'A'..'Z') { ... }
for i in 0...buf.len { ... }

// Sugar -> Desugaring for `in` range membership (subject evaluated ONCE):
//   next_byte() in 'a'..'z'   (inclusive ..)
{
    let _c u8 := next_byte();
    ('a' <= _c) and (_c <= 'z');
}
//   idx in 0...buf.len        (half-open ...)
{
    let _i usize := idx;
    (0 <= _i) and (_i < buf.len);
}
```

## §5.3

A *pointer* or *reference* simply holds the memory address where a value lives; *address-of* gets that memory location, and *dereferencing* follows the address to read or write the value stored there. Because `*` means multiplication and `&` means bitwise AND, C4 frees both characters from pointer duty:
- **`@x`** takes the address of `x` (Pascal and Delphi precedent).
- **`@T`** is the reference type (`define swap(a @T, b @T) where T is pod`, where `pod` means Plain Old Data: raw copyable bytes with no hidden destructors).
- **References auto-deref** on ordinary use, keeping pointer-heavy code free of sigil clutter.
- **Prefix `!r`** explicitly dereferences `r` when you need to name the pointee directly (matching C's prefix `*r`, avoiding Swift's postfix force-unwrap `x!`, and intentionally inverted from FORTH's `@` fetch and `!` store).

Built-in compiler intrinsics moved off `@` into the `intrinsic.` namespace (`intrinsic.typeinfo`, `intrinsic.src`, `intrinsic.config`, `intrinsic.build`, `intrinsic.source`) so `@` belongs cleanly to references.

## §5.4

Every braced block `{ ... }` is an expression with **Lisp `progn` semantics**: it evaluates each statement in sequence and yields the value of its final expression, whether or not a trailing semicolon is present:

```c4
// Sugar (progn block and expression-valued if ... then ... else):
let computed u32 := {
    let tmp u32 := acc * 2;
    tmp + 1;
};
let grade u8 := if score >= 90 then 'A' else 'B';

// Desugars to (PCC / GNU C statement-expression lowering):
uint32_t computed = ({
    uint32_t tmp = acc * 2;
    tmp + 1;
});
uint8_t grade = ({
    uint8_t _res;
    if (score >= 90) { _res = 'A'; } else { _res = 'B'; }
    _res;
});
```

C4 explicitly rejects Rust's trailing-semicolon trap, where adding `;` silently discards the block's result. GNU statement expressions `({ a; b; c })` cease to be a special extension because they fall straight out of parenthesizing an ordinary block expression.

Two C warts vanish as a direct consequence:
1. **No comma sequence operator:** `{ a; b; c }` already sequences expressions cleanly, so `,` is purely a separator (call arguments, mini-fold arguments, `where` clauses).
2. **No `?:` ternary operator:** `if cond then a else b` (and expression-valued block `if`) handles conditionals cleanly, leaving **`?` reserved** for future `tunion` error propagation (`f()?`).

## §5.5

Historic Research Unix V4, V5, and V6 C wrote initializers without `=` (`int rflg 1;`). At bare `let`/`var`/`const` declarations (and function parameter defaults), C4 permits K&R juxtaposed initializers alongside `:=`:

```c4
// Sugar (pre-V5 K&R juxtaposed initializers):
let x u32 5;
var count 0;
define connect(port u16 be 80, retries u8 3) { ... }

// Desugars to (canonical := bindings and defaults):
let x u32 := 5;
var count := 0;
define connect(port u16 be := 80, retries u8 := 3) { ... }
```

Pattern-matching bindings (`if match Ok(fd) := open(path)`) always require `:=`.

For aggregate construction, Rust and Go suffer from a notorious header-brace ambiguity (`if match Some(x) := Packet { v: 1 } { ... }` collides with the `if` body's `{`). C4 eliminates that ambiguity structurally by adopting **C99's compound-literal shape `(Type){ ... }`** for construction while keeping `Type { ... }` for patterns:

```c4
let hdr PacketHeader := (PacketHeader){
    .version: 4,
    .flags:   0,
    .length:  64
};
```

## §5.6

C's "declaration mirrors use" principle is the sole cause of the spiral rule (`int (*(*fp)(int))[10]`). C4 drops that principle outright:
- Functions use `define` (or `fn`), grouped same-type parameters, no `->`, and native multiple return values:
  ```c4
  pub define divmod(a, b i32) (i32, i32) {
      return (a / b, a % b);
  }
  ```
- **A bare function name is its address** (a one-word copyable value; no `@` needed because a function has no by-value form, matching the "names are addresses" rule of inline assembly in Chapter 12).
- **`()` is the sole call applicator** (`fp(x)`, never `(*fp)(x)`).
- **A function type is `define(params) ret`** (the definition minus name and body).

Compare declaring a callback pointer that takes an `i32` and returns a pointer to an array of 10 `i32`s, plus writing a generic `swap`:

```c
// C: the spiral rule + pointer dereference clutter at every call site
int (*(*handler)(int))[10];
int (*arr)[10] = (*handler)(42);
```
```c4
// C4: left-to-right type; bare name is address; () is sole applicator
let handler define(i32) *[10]i32 := get_handler();
let arr *[10]i32 := handler(42);

// Sugar: newLISP-faithful call-site reference visibility (@ points at, auto-deref reads through)
define swap(a, b @T) where T is pod {
    let t T := a;
    a := b;
    b := t;
}
swap(@x, @y);   // call site visibly shows x and y are passed by reference

// Desugars to (explicit prefix ! dereference of each pointee):
define swap(a, b @T) where T is pod {
    let t T := !a;
    !a := !b;
    !b := t;
}
```

Because function types are written as types rather than mirrors of calls, the spiral rule never forms. Indirect calls gain type-precise forward-edge CFI (Control-Flow Integrity, ensuring an indirect call can only jump to a valid function with a matching signature) automatically, and forging a function pointer from an integer requires an explicit, auditable view event.

## §5.7

Because C4's edition path evolves tokens cleanly under the **two-edition rule** (free a token as a hard error in edition k+1 before reassigning it in k+2), any source file may open with a per-file edition directive before its first statement (comments allowed above it):

```c4
facetver v1.0.0
```

That directive rests on a **first-class `v`-prefix semantic version type** usable directly in expressions (`v1`, `v1.2`, `v1.2.3`, with undotted pre-release suffixes like `v1.2-rc1` or `v1.2-mat3`). Versions support `<`, `<=`, `>`, `>=`, `=`, `<>` under a **PEP 440 plus natural digit-run hybrid** ordering (`dev < a/alpha < b/beta < rc/c/pre < custom tag < release < post`, zero-padded release segments so `v1 = v1.0.0`, and numeric digit-run comparison so `v1.2-rc9 < v1.2-rc10` and `v1.2-mat3 < v1.2-mat4`).

<!-- web-nav-bot -->
---

[← Chapter 4](04-precedence.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 6 →](06-tunion-overlays.html)
<!-- /web-nav-bot -->
