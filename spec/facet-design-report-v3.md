# Facet: A Systems Language That Keeps Representation in the Type

## *Give Me Back My Portable Assembler*

*A design report. Working title; the name is provisional.*

## Abstract

C's type system does two unrelated jobs with one mechanism. It describes the
physical layout of bytes in memory, and it describes an abstract contract the
optimizer is allowed to assume. Over thirty years the second job has quietly
eaten the first: signed overflow became undefined rather than wrapping, strict
aliasing made byte reinterpretation a hazard, and the standard refused to pin
integer widths. The result is a language that still looks like a portable
assembler but no longer behaves like one, and that gives you the obligations of
a high-level type system with none of its guarantees.

Facet is a design that goes the other way. It treats exact representation --
width, byte order, alignment, wrap behavior, capacity, mobility -- as the
non-negotiable core of the type, and layers modern type theory on top of that
core rather than hiding the bytes underneath it. The organizing rule is single
and strict: every fact about representation is knowable from the type, and any cost in
bytes or cycles must be visible in the type. From that one rule the whole
design falls out: an adjective grammar for specializing base types, a single
operator-precedence ladder that extends grade-school BEDMAS downward through
shift, bitwise, and comparison so that grouping is guessable from each
operator's arithmetic meaning, a view system that makes bit-level
reinterpretation a tracked event instead of undefined behavior, refinement
predicates checked once at a boundary and then trusted, a capacity bracket that
unifies fixed, bounded, and growable storage, the deletion of the `string`
abstraction, the replacement of the C preprocessor by compile-time evaluation
and conditional declaration, three-level inlining control that can compel or
forbid as well as hint, an inline-assembly floor that stays analyzable because
the compiler models the opcodes, generics that parameterize over
representation-classes with their bounds stated in the same `where` clause as
refinements, and a reflection facility whose cost is one table entry per distinct
type.

A single goal runs through all of it: Facet has no undefined behavior. Where C
left a hole -- signed overflow, byte reinterpretation, oversized shifts, reads of
indeterminate storage -- Facet either defines the result, makes the operation a
typed and checked event, or rejects it at compile time. Eliminating undefined
behavior is not a feature bolted on; it is the same refusal-to-hide that drives
the representation core, applied to semantics.

Nothing here is individually novel. The contribution is the intersection and
the ergonomics. The nearest semantic neighbor is ATS; the nearest surface
neighbor is Zig; the layout language is Dargent's idea made first-class. No
shipping language occupies the exact point Facet describes.

## 1. The Two Jobs, and Why They Fight

A type in C means two things at once, and they want opposite things from the
compiler.

The first meaning is representation. A type is a set of bit patterns with a
size and a layout. This is what you need when you serialize a struct, parse a
network frame, write to a memory-mapped register, or move bytes across a
protocol boundary. Representation typing wants types to be transparent: you can
see the bytes, you can reinterpret them, you can agree on a wire format with a
peer written in another language. Transparency is the whole point.

The second meaning is abstraction. A type is a set of values plus the
operations legal on them, with the representation deliberately hidden so that
code cannot depend on it. This is what buys you parametric polymorphism (a
function `forall a. a -> a` has exactly one implementation because it cannot
inspect the representation of `a`), exhaustive sum types, and the ability to
make illegal states unrepresentable. Abstraction typing wants types to be
opaque. Opacity is its whole point.

Transparency and opacity are direct opposites, and C chose transparency in
1972: structs, unions, casts, pointer arithmetic, a thin veneer over the
machine. That choice was its superpower and the reason it is bad at the second
job. The trouble is that C never committed to the choice. The standards
committee, under pressure from optimizing compilers, gradually reinterpreted
the type system as a description of an abstract machine carrying semantic
invariants -- in the interest of optimization and portability -- while the
syntax kept looking like a description of this machine's memory.

Three drifts capture it. First, the standard specifies integer widths as "at
least," never "exactly," which is hostile to representation precision and is
why `stdint.h` had to be bolted on as an apology. Second, strict aliasing
(C99) makes a pointer's declared type decide whether the compiler believes two
accesses can overlap, so reinterpreting bytes through a different type is
undefined; the language forbade your bit-banging to protect an alias analysis
it could not otherwise justify. Third, undefined behavior loaded semantic
promises onto representations that never asked for them: `signed int` stopped
meaning "two's complement that wraps the way the hardware does" and started
meaning "a value that promises never to overflow," and the compiler optimizes
on the promise.

That third drift is the precise source of the discomfort that motivates this
work. You get the constraints of an abstract type system without its safety,
and you lose your grip on the representation you actually came to C for. Facet
is what you get if you refuse the drift and instead pay for the second job
honestly, as opt-in structure layered over a representation that never lies.

Stated as a project rather than a critique: Facet is an attempt to correct the
ergonomics of C without abandoning what C was for. The complaint is not limited
to the type system. It extends to the preprocessor, a separate untyped language
stapled to the front of the compiler; to an operator-precedence table no one
recalls correctly; to inline assembly that is a black box to the compiler and a
footgun to the programmer; and to the long tail of smaller annoyances and traps
that a working systems programmer routes around daily. Facet takes each of these
in turn and asks what the honest, analyzable version looks like. The unifying
demand, the one a frustrated C programmer actually voices, is to be given back
the portable assembler: a language in which the bytes are exactly what they
appear to be, every operation has a defined result, and the tooling can see what
the code does -- without surrendering the type checking, the sum types, and the
safety that fifty years of language research have to offer. The sections that
follow work through that demand piece by piece, and the throughline tying them
together is the elimination of undefined behavior, which is simply the
refusal-to-hide of the representation core carried into the semantics.

## 2. The One Law

Facet has a single governing principle, and every feature in the rest of this
report is a consequence of it.

> Every fact about representation is knowable from the type, and any cost in
> bytes or cycles is visible in the type.

The first clause is transparency: width, byte order, alignment, wrap policy,
capacity, mobility, and encoding are all type-level facts you can read, place,
and reason about. "Knowable" is the precise word: a fact does not have to be
*written* in the source to be knowable, it has to be *recoverable* from the
resolved type. Defaults exist -- a bare `let x := 5` resolves to a default
integer type with default width and default wrap semantics -- but those defaults
are part of the spec, not the compiler's whim, and the compiler can emit them
on request so the resolved type is never a mystery. A `--show-resolved` mode
emits the inferred type next to every binding and expression, turning the type
system from a checker into a viewer when a programmer wants to know what the
compiler decided. Duck-typing-style ease of writing is allowed; magic is not.

The second clause is the anti-abstract-machine clause: nothing that costs memory
or time is allowed to look free. A growable buffer must name where its memory
comes from. A string's byte length and its character count are different fields
because counting characters costs a walk. Reflection metadata is admitted only
because its cost is one entry per type, and that cost is stated. The law is
what keeps the type system from quietly becoming the abstract machine again
under a friendlier name.

A note on notation, worth stating explicitly because the paper spends its length
enumerating departures. Facet's surface language is C's, modified. Everything
not enumerated below reads as C: semicolons terminate statements, curly braces
delimit blocks, `if`/`else`/`while`/`for`/`return`/`break`/`continue` mean what
they mean in C, function calls use parentheses, arrays and indexing use square
brackets, `struct` and `union` and `enum` carry over as section 3.4 describes
with Plan 9 extensions, comments are `//` and `/* */`, string literals are
double-quoted, and so on. The enumerated departures are: how types are spelled
(section 3), operator precedence and the `=`/`:=`/`is` split (section 4), the
Unicode allowances (section 4.8), function syntax as described just below,
references (`@`/`!` rather than `&`/`*`, section 4.9), Plan 9-style anonymous
struct and union promotion (section 3.4), the addition of `tunion` for tagged
sums with `match` for pattern matching (section 3.4), `switch` keeping its
keyword but dropping C's fall-through-by-default (an arm ends at the next
`case` label; write `continue` for explicit fall-through), and the compile-time
conditional constructs `compile_if`/`compile_when` (section 9). Everything else
is C, and a C programmer reading Facet code should recognize the surface at
first pass.

Local bindings follow Go and Lua rather than Rust: name then type, no colon,
the type in Facet's adjective form, as in `let p u16 be := buf as u16 be` and
`var hi u32`. The keywords `let` (immutable), `var` (mutable), and `const`
(compile-time) carry the meaning; the colon earns nothing once the type sits
where Go puts it, so it is gone.

A word on tokenization, worth stating because it is not always obvious.
Whitespace between tokens is significant for separation: adjacent
identifier-like or operator-like characters run together to form a single
token under maximal-munch tokenization, and whitespace breaks them apart.
`- -x` is two tokens (`-`, `-x`, i.e., subtract-negation) and does not
collapse to `--x` (decrement); `+ +x` similarly stays two tokens. The
non-operator punctuation `(`, `)`, and `;` are always their own tokens and
also serve as separators, so `x -3` reads as three tokens (`x`, `-`, `3`)
and `x(-3)` reads as four (`x`, `(`, `-3`, `)`) without needing spaces to
disambiguate. This is not a departure from C, which behaves the same way; it
is worth stating because Facet has more operators built from digraph
combinations of C-familiar characters (`:=`, `<>`, `&|`, `/=`, etc.) than C
does, and the discipline that keeps the tokenization unambiguous is that
whitespace is always allowed as a separator and never affects meaning except
by breaking a longer token into shorter ones. The single exception is
adjacent-string-literal concatenation, inherited from C: two string literals
separated only by whitespace and comments concatenate into one literal, so
`"s1" "s2"` is the same token as `"s1s2"`. This is the only place in Facet
where whitespace composes rather than separates.

Function syntax, by contrast, is decided, and it follows Go rather than C,
because C's type-on-the-left declarator fights Facet's type-on-the-right
adjective grammar -- a three-word type like `u16 be nowrap` reads badly in front
of a name and worse inside a function-pointer declarator. The keyword is
`define`. Parameters are written name-then-type in the Facet type vocabulary,
same-typed parameters may be grouped, and the return type follows the parameter
list with no arrow; multiple returns are native, as in Go.

```
define add(a, b bit32 signed) bit32 signed { return a + b }
define divmod(a, b bit32 signed) (bit32 signed, bit32 signed) { ... }
```

The function-pointer footgun is removed by abandoning C's "declaration mirrors
use" principle. A bare function name evaluates to its address, a first-class
value of function type -- the same names-are-addresses rule the assembly floor
uses (section 10), and unlike a data variable it needs no `&`, because a function
has no by-value form for the name to mean instead. Application is the `()`
operator and nothing else: a postfix `()` immediately following a primary calls
it, while a `()` in operand position groups, so the two uses never collide, and
the type system requires the called primary to have function type. Assigning one
function variable to another copies the address, since a function value is one
word. The only machinery required is a spelling for the function type, which is
the definition syntax minus the name and body, `define(params) ret`. Because the
type is written as a standalone type rather than as a mirror of a call, the
spiral rule never forms.

```
define apply_twice(f define(bit32) bit32, x bit32) bit32 { return f(f(x)) }

var handler define(bit32 signed, bit32 signed) bit32 signed := add
handler(3, 4)        // 7 -- handler holds add's address, () applies it
```

Making function names first-class addresses costs nothing in security, because
the protections that matter operate on the binary, not the source: address-space
randomization, non-executable data, control-flow integrity, and symbol stripping
are unaffected by how the source spelled a call. If anything the strong typing
helps. An indirect call through `define(bit32) bit32` is known to target only
functions of that exact type, so the compiler can emit forward-edge control-flow
integrity keyed on a far finer equivalence class than C, which has erased the
type by call time, could manage. Forging a function pointer from an integer is a
reinterpretation, hence a checked view event (section 5) rather than a silent
cast, which closes the usual way bogus call targets enter a program. And a
proprietary build strips as opaque as any C binary: ordinary symbol stripping
removes the names, and `-fno-reflect` (section 11) removes the per-type metadata
table, so the joy of the source survives into a shipped artifact that gives a
reverse engineer nothing extra.

## 3. Four Orthogonal Axes

C fused several independent concerns into the single word "type." Facet
separates them into four axes that compose freely. The base type is a noun; the
other three are adjectives or storage qualifiers attached to it.

| Axis       | Carries                         | Examples                       |
|------------|---------------------------------|--------------------------------|
| width/base | the storage, the noun           | `u8` `u16` `u32` `f64` `char`  |
| layout     | how bits sit in memory          | `be` `le` `align(n)` `packed`  |
| semantics  | how operations behave           | `wrap` `sat` `trap` `range(n)` |
| storage    | how size and position can vary  | `[16]` `[..16]` `[1..]` `[..]` |

These are genuinely independent. Byte order does not touch the value set;
wrap policy does not touch byte positions; capacity does not touch either.
Keeping them on separate axes is what makes each one analyzable in isolation
and what makes the syntax legible.

The width/base column hides one more honesty, and it is really two axes wearing
one name. There is bitwidth -- `bit8`, `bit16`, `bit32`, `bit64`, `bitN`, a count
of bits with no meaning attached -- and there is interpretation, the adjective
that says what arithmetic those bits obey. `signed` makes them a two's-complement
integer that can go negative, `unsigned` makes them a non-negative integer,
`float` makes them an IEEE floating-point number, and the door is open for others
where a domain needs them. So `u32` is sugar for `bit32 unsigned`, `i32` for
`bit32 signed`, and `f64` for `bit64 float`. Interpretation is distinct from
bitwidth, which is just storage, and distinct again from the overflow semantics
of the next axis: `signed` says these bits are a signed integer, while `wrap`,
`sat`, and `trap` say what that integer does at its limits. Separating the three
is what lets `bit32` alone be a meaningful type -- thirty-two bits you have not
yet decided how to read, the natural type for a register or a wire field -- onto
which you later layer an interpretation, a byte order, and an overflow rule. The
familiar `u32`, `i32`, `f64` spellings remain because they are what people type,
but they name points in the adjective space, not primitives of their own.

### 3.1 Adjective syntax

The attributes are an unordered set of orthogonal adjectives on a base noun, so
the syntax is adjective juxtaposition, exactly as English and C's own `unsigned
long int` already do it. Function-call syntax was rejected because parentheses
with commas imply positional, ordered arguments, and `be nowrap` must mean the
same as `nowrap be`. Angle brackets were rejected as noise.

```
type Port  is u16 be nowrap
type Frame is u32 le wrap align(4)

let p u16 be := buf as u16 be        // one-off, inline, no alias needed
```

Parsing is unambiguous when the attribute words are reserved keywords: the
parser reads the base noun, then consumes adjectives until it hits a token that
is not one. Boolean attributes (`be`, `le`, `wrap`, `nowrap`, `sat`, `trap`,
`packed`) stand alone; parameterized ones take their argument in parentheses
right there (`align(4)`, `range(0..256)`), so the argument's extent is never in
doubt. By convention attributes are written noun, then layout, then semantics,
so a reader scans storage, memory shape, behavior in that order; the grammar
does not require the order, the style guide does.

This is Ada's separation of a logical type from its representation clause,
compressed into a surface that does not hurt to type.

The byte-order values on the layout axis merit a note because the family is
larger than the modern binary. `be` and `le` (big-endian and little-endian) are
the two survivors, but historical hardware used other orderings and current
software formats occasionally do too. PDP-11 stored a 32-bit integer as two
little-endian 16-bit halves in swapped word order -- the integer 0x12345678 in
memory as `34 12 78 56` rather than `78 56 34 12` -- and VAX inherited the
pattern. Microsoft's UUID/GUID wire format uses little-endian for the first
three groups and big-endian for the last two, which is why a printed GUID looks
different from its on-disk representation. Facet names these as first-class
layout values: `pdp` (or the more general `me` for middle-endian) for the
PDP-11 / VAX pattern, and a generic `bytes(order)` construct for arbitrary
byte-permutations, where `order` is a comptime tuple naming which source byte
occupies each memory position. `u32 bytes(3, 4, 1, 2)` would spell PDP-endian
explicitly for those who prefer to see the permutation, while `u32 pdp` reads
the same layout by its historical name. The general `bytes(...)` form covers
Microsoft-GUID and any future exotic layout without further language
extension. The point of naming these is representation transparency: an ABI
that uses a nonstandard byte order should be spellable in the type, not
worked around with manual byte-swapping.

### 3.2 Honest integers

The default integer is the honest one. `u32` wraps at 2^32, always, defined, no
undefined behavior. The aggressive optimization C made the silent default is
available, but you ask for it by name:

```
u32           wraps at 2^32, defined
u32 nowrap    you promise no overflow; compiler may assume it; traps in debug
i32 sat       saturates at the bounds
i32 trap      overflow faults
```

The compiler never silently upgrades a wrapping integer into a proof
obligation. The abstract-machine semantics still exist as a tool; they are a
type you select, not a tax levied on the plain type. This single inversion
removes the most damaging of C's drifts.

Two paragraphs of background, because the next decision rests on a representation
that twenty years of "signed overflow is undefined, don't worry about it" has
taught a generation to avoid thinking about. Two's complement is the universal
representation for signed integers on modern hardware, and has been for forty
years. An n-bit signed integer represents values from -2^(n-1) to 2^(n-1) - 1.
Positive numbers carry their ordinary binary representation, and a negative value
x is stored as 2^n - |x|, which has the effect of leaving the high bit set on
every negative number and clear on every non-negative one. In eight bits the
encoding runs 0 as 00000000, 1 as 00000001, up to 127 as 01111111, then -128 as
10000000, -127 as 10000001, down through -1 as 11111111. Negation is mechanical:
flip every bit and add one, so `-x = (~x) + 1`. That identity is the whole reason
the ALU has no subtractor -- it inverts the bits of the operand to subtract, adds
one, and feeds the result into the adder, so subtraction is addition of the
negation by construction in the gates. Modern instruction sets do carry a `SUB`
opcode, but it is a control-line setting on the same adder, not a separate
subtractor circuit, so the fact that the hardware has no subtractor is what makes
the `SUB` instruction free; the two surfaces describe the same physics.

Two's complement was not the only representation tried, and the others are worth
naming so the reader understands the world C grew up in. Sign-magnitude stores a
sign bit and the absolute value, so `-3` is the bits of `+3` with the high bit
flipped on. One's complement represents `-x` by flipping every bit of `x`, so
negation is just `~x` with no add-one. Both schemes have two zeros, `+0` and
`-0`, which is the inconvenience that mostly killed them. The three encodings
side by side in 8 bits:

```
   Value    Sign-Magnitude   One's Complement   Two's Complement
   -----    --------------   ----------------   ----------------
    +3         00000011         00000011           00000011
    +1         00000001         00000001           00000001
     0         00000000         00000000           00000000
    -0         10000000         11111111           (no -0)
    -1         10000001         11111110           11111111
    -3         10000011         11111100           11111101
   -127        11111111         10000000           10000001
   -128         (none)            (none)            10000000
```

C left signed overflow undefined out of respect for these machines: the standard
could not name one wrap behavior without picking favorites among the IBM 7090s,
the CDCs, and the UNIVAC 1100s of the world, each of which would have wrapped
differently. The wisdom of the choice in 1989 became the curse of the language
by 2009, once two's complement had been universal for decades and optimizers
realized "undefined" was permission to assume "never happens" -- the cascade of
miscompiled overflow checks and security holes that followed is the cost paid
for portability to machines that no longer exist. Facet pays no such cost,
because the entire toolchain target list is two's complement. The history is
preserved here out of respect, but the representations themselves are not.

Two consequences shape Facet directly. First, two's complement is what makes
"no undefined behavior" achievable for signed integers, for the reason the
preceding paragraph just made plain. Every CPU Facet targets is two's-complement,
the wrap is the same on every one of them, and the type can say so. Second,
bitwise operators on signed types are well-defined and identical to their
unsigned counterparts, because signed and unsigned share the same bit pattern
and differ only in interpretation; `&`, `|`, `⊕`, `~`, and shift produce
identical bit patterns regardless of signedness, and the only thing the
signed-versus-unsigned tag changes is how you read the result. That single fact
is why the bitwise band is one band in the ladder rather than two.

Subtraction is defined, not primitive: `x - y` means `x + (-y)`. This is not a
parsimony affectation, it is what the silicon does -- a two's-complement ALU has
no subtractor and computes `x - y` as `x + (~y + 1)`, the addition of the
negation -- so defining it that way is the spec telling the truth about the
hardware. The surface keeps the familiar infix `-`; only the meaning is derived.
The payoff is that subtraction needs no overflow rule of its own. Whatever the
operand type chose for addition -- `wrap`, `sat`, `trap` -- subtraction inherits,
because it *is* an addition, including the unsigned case where `-y` is the
defined two's-complement negation rather than undefined behavior. One rule at the
limits, specified once for `+`, and it is the rule the machine already follows.

### 3.3 Literal forms

Numeric literals follow the conventions every reader knows -- `123` is decimal,
`0x7B` is hexadecimal, `0b1111011` is binary, `0o173` is octal, and `3.14` is a
float -- with one small departure worth stating: scientific notation does not
require a decimal point before the exponent marker. `3e5` is a perfectly good
name for 300000, and `3e-6` for 0.000003, and the rule "you must write `3.0e5`"
was always typographic etiquette borrowed from print, not a language constraint.
C, Python, JavaScript, Go, and most modern languages already allow the
no-decimal form; Facet does the same.

### 3.4 Aggregate and sum types

C's aggregate constructs -- `struct`, `union`, `enum` -- carry over as the
starting point, with Plan 9's ergonomic extensions and one addition Facet makes
because C never did. In type-theory notation the four constructs are `struct` as
product (`a × b`, all fields present), `union` as untagged overlap (same bytes,
different views, no runtime tag), `enum` as tag-only sum (every variant is
unit), and Facet's `tunion` as proper tagged sum (`a + b`, exactly one variant
active, discriminant tracked).

`struct` is C's product type, taken over unchanged in semantics with Plan 9's
scope rule for anonymous fields. A struct field whose type is an unnamed
`struct` or `union` promotes its inner fields into the enclosing scope for
access, so an outer struct can reach directly into an inner one without
threading the intermediate name:

```
struct Header {
    version u8
    flags   u8
}
struct Packet {
    struct Header;        // anonymous field: no name needed
    payload [..]byte
}

let p := parse_packet(...)
p.version = 1             // reaches into the anonymous header directly
p.payload[0]              // sibling access at the same level
```

The promotion is a scope rule, not a memory rule: the anonymous `Header` still
occupies its own bytes at its own offset, and reading `p.version` compiles to
the same load as `p.Header.version` would in a named-field version. Plan 9's
kernel uses this pervasively for device registers and protocol headers where
the enclosing scope wants direct access without repeatedly naming the inner
struct; C11 adopted a limited form, and Facet takes the full Plan 9 semantics.
Anonymous unions get the same promotion.

`union` is C's untagged overlap, taken over unchanged: the same bytes viewed as
several types, no runtime discriminant, no compiler-enforced safety about
which alternative is currently valid. The programmer takes responsibility for
tracking which face is live -- typically through a discriminant carried
elsewhere or through knowledge of protocol structure. `union` is the right tool
whenever the type situation genuinely is "these bytes have multiple
simultaneous identities and the correlation is my problem": ABI interop with C
libraries, protocol structures where a header discriminates the payload's
shape, pure memory-layout equivalence with no tag overhead. Anonymous unions
get the same field-promotion treatment as anonymous structs. `union` is
distinct from Facet's typed-reinterpretation discipline -- the `as` operator
and the sound reinterpretation rules described in section 5 -- because a
`union` is not a reinterpretation event; it is a storage declaration that
several types share bytes at the same offset, permanently, with no per-access
check. Both mechanisms have their place: `union` for untracked overlap, `as`
for tracked transition.

`enum` is C's tag-only enumeration, kept unchanged: `enum Color { Red, Green,
Blue }` is a named integer, one identifier per value, no payloads, no
discriminant bookkeeping, no runtime cost beyond the integer itself. This is
the degenerate case of a sum type in which every variant is unit, and it is
the case C got right, so it stays as it is.

`tunion` is Facet's proper tagged sum type, the construct C never provided and
that modern systems code writes constantly by hand as a `struct` containing an
`enum` discriminant and a `union` payload, correlated by convention with no
compiler help. The name is contracted from "tagged union," the standard English
term for the construct since the 1970s -- predating ML's `datatype`, Haskell's
`data`, and Rust's overloaded `enum` -- and the pronunciation lands near
"onion" and sticks for it.

```
type Result(T, E) is tunion {
    Ok(T)
    Err(E)
}

type Message is tunion {
    Ping                                // variant with no payload
    Pong(u64)                           // variant with one payload
    Data { src u32, body [..]byte }     // variant with a struct payload
}
```

The parenthesized type parameters `(T, E)` introduce type-holes exactly as they
do for generic functions in section 12, with the same `where` clauses available
to constrain them; instantiation is `Result(i32, Text)` using parens for type
application, parallel to how functions use parens for value application. The
tag is stored alongside the payload, sized to hold the number of variants
present. Access to the payload requires proving the variant is current, which
is what pattern matching does.

The pattern-matching construct is `match`, taking its name from OCaml, Rust,
Swift, Scala, and F# rather than the older `case` of ML and Haskell (Lisp's
ancestor here is `cond`, a general multi-way conditional, not `case`, which
in Common Lisp is a narrower `eql`-dispatch construct closer to C's `switch`).
Both `case` and `match` live in mature pattern-matching languages, and `case`
is genealogically the older of the two, but Facet inherits C's `switch` in
which `case` is already a reserved label. Using `case` at the top level would
either require the parser to disambiguate two meanings by position or force
the reader to hold both in mind, and the C-descended languages that added
pattern matching (Rust, Swift, Scala) reached for the different word to
sidestep the collision. Facet does the same. The arm delimiter is `=>`, read
"goes to," and arms are separated by newlines or commas, with `{}` around
multi-statement arm bodies:

```
let r := open("config.toml")
match r {
    Ok(fd)  => use(fd)
    Err(e)  => log(e)
}
```

Every variant of the scrutinee must be covered; a missing arm is a compile
error, and payload names in the arm pattern (`Ok(fd)`, `Err(e)`) bind to the
variant's data for that arm's scope only. Attempting to use `fd` inside the
`Err` arm is a name-resolution error, not a runtime fault.

Patterns compose. They cover more than variant tags: literal values, ranges,
nested patterns, struct destructuring, alternation, and predicate guards are
all part of the same grammar, and the same `match` construct handles all of
them. The core forms:

*Literal patterns* match specific values. `match n { 0 => "zero", 1 => "one",
_ => "many" }` matches on the integer directly, making `match` a `switch`
replacement for the pattern-matching side of dispatch. *Range patterns* match
any value in a range: `match byte { 0x00..0x7F => ascii(byte), 0x80..0xFF =>
extended(byte) }` covers the byte space with two arms, and the compiler checks
the ranges for overlap and completeness. *Wildcard patterns* use `_` for "any
value, no binding," standard across all the pattern-matching languages.

*Nested patterns* let one pattern reach into another. If a `tunion` variant
contains another `tunion`, or a struct, or an option, the outer pattern names
the shape and the inner pattern destructures further:

```
match result {
    Ok(Some(x)) => use(x)
    Ok(None)    => default()
    Err(e)      => log(e)
}
```

Three arms for a `Result(Option(T), E)`, no intermediate `let` bindings. This
composition is what makes tagged sums practical beyond one level of nesting.

*Struct patterns* destructure records directly, binding fields by name. The
shorthand `payload` alone means `payload: payload` (bind the field to a
variable of the same name), and `..` means "and I don't care about the other
fields":

```
match packet {
    Packet { version: 4, payload }   => parse_v4(payload)
    Packet { version: 6, payload }   => parse_v6(payload)
    Packet { version, .. }           => unknown(version)
}
```

*Or-patterns* let multiple patterns share one arm, separated by `|`:

```
match key {
    'a' | 'e' | 'i' | 'o' | 'u'      => vowel()
    'A'..'Z' | 'a'..'z'              => consonant()
    _                                 => other()
}
```

The variables bound must have compatible types across all alternatives, so
`Ok(x) | Err(x)` is legal only if both `x`s could be given the same type.

*Guards* attach an arbitrary boolean predicate to an arm, running only if the
structural pattern matched, so you get "match this shape, and additionally
satisfy this condition":

```
match temperature {
    t if t < 0    => "freezing"
    t if t > 100  => "boiling"
    t             => "normal"
}
```

*Single-arm sugar* is `if match`, for the common situation where you want to
handle one variant and ignore the rest. Rust spells the same idea `if let`;
Facet uses `if match` (and `while match`) so the sugar reads consistently with
the full `match` construct:

```
if match Ok(fd) := open("config.toml") {
    use(fd)
}

while match Some(item) := queue.pop() {
    process(item)
}
```

Two compiler-side guarantees pull the ergonomics together. *Exhaustiveness
proof* means the compiler proves every possible variant of the scrutinee is
covered by some arm, or that the programmer used `_` explicitly. Adding a
variant to a `tunion` then reliably surfaces every `match` that needs updating,
which is what makes tagged sums scale across a codebase. *Reachability
warnings* mean the compiler warns when an arm can never match because an
earlier arm subsumes it -- reordering arms in a way that hides a case is
caught rather than tolerated. Between them, `match` plus `tunion` is
type-checked from the moment it is written and stays that way as the type
grows.

The four constructs together cover the algebraic types systems code actually
uses. `struct` for records, `union` for ABI interop, `enum` for named
constants, `tunion` for anything that is one of several alternatives with per-
variant data -- packet parsers, device state machines, `Result` and `Option`
types, expression trees, protocol messages. C forced the fourth case to be
built out of the second and third with a manual discriminant; `tunion` folds
those two constructs plus the correlation into one type the compiler
understands, at no runtime cost beyond the tag byte the hand-rolled version
was going to store anyway.

A scope note on `match`, worth stating explicitly because it comes up in
implementation. The construct described here is *runtime* dispatch on a value:
the scrutinee is evaluated, its shape is inspected against each arm's pattern
in order, and the matching arm's body runs. The patterns are value patterns
(variant tags, literals, ranges, struct destructuring, wildcards). Type-level
dispatch at compile time -- what C11 calls `_Generic`, matching on the *type*
of an expression rather than its value -- is a different construct, spelled
`compile_match` and described in section 9.2 under the `compile_` prefix
convention for compile-time constructs. Function-level type dispatch (one
compiled specialization per type) is the third route, via ordinary generics
with `where` clauses (section 12). Three constructs, three scopes: runtime
value patterns (`match`), compile-time type patterns (`compile_match`),
declaration-time type parameters (generics). A given implementation may build
these in any order, and refusing to compile one until the other is specified
is a legitimate implementation choice; the paper draws the line between them
explicitly so that split-scope questions have clean answers.

## 4. Operator Precedence by Eyeball

C's binary-operator precedence has roughly fifteen levels, and at least two of
its choices are notorious bug sources. Shift binds looser than addition, so
`1 << 2 + 3` means `1 << 5`. Bitwise `&` binds looser than equality, so
`x & 1 == 0` parses as `x & (1 == 0)`, which is `x & 0`, always zero. For
reference, C's order from tightest to loosest runs multiply/divide/modulo, then
add and subtract, then the shifts, then the relational operators, then equality,
then bitwise `&`, then `^`, then `|`, then logical `&&`, then `||`. Shift sits
below arithmetic and the bitwise operators sit below comparison, and both
placements are backwards from how the operators behave. The result is a table no
one recalls correctly and a language that cannot be read by eyeball.

Facet keeps the part of that table every programmer already knows -- grade-school
BEDMAS: brackets, then exponent, then multiply and divide, then add and
subtract -- because the principle of least astonishment says you do not
relitigate what people learned at twelve. It then fills the exponent rung with
the one power operator the language actually has, the shifts, and extends the
same ladder downward past add and subtract to the operators school never
mentioned, placing each where its own arithmetic meaning says it belongs. The
full order, tightest to loosest:

    ERL  >>  <<                shift, the exponent tier: scaling by a power of two
    DM   *  /  %               multiply, divide, modulo, co-tier
    AS   +  -                  add, subtract, co-tier
    &                          bitwise AND, the bit-level product
    ^                          bitwise XOR, the bit-level sum
    |                          bitwise OR, the bit-level join
         =  <>  <  <=  >  >=    comparison, co-tier
    and                        logical AND, the boolean product
    xor                        logical XOR, the boolean sum
    or                         logical OR, the boolean join

The ladder is too long to spell as a memorable acronym, and that does not matter,
because the structure is the mnemonic: one motif, product over sum over join,
repeated at each level of arithmetic, with shift on top as repeated product and
comparison as the seam between the value arithmetics and the boolean ones. The
comparison tier is also fairly called the predicate tier, since its role is to
produce predicates -- assertions that collapse two values down to a single truth
-- and that is the move that takes you from the value side of the ladder to the
boolean side. The paper uses "comparison" as the label because that is what a
systems programmer reads at sight, and "predicate" for the role when the role is
what is being discussed.

### 4.1 The ladder is a single monotonic gradient

The ordering is one idea applied repeatedly, and the top of it is the part worth
stating carefully, because it is where Facet departs from everyone. The exponent
rung is occupied by two operators at adjacent tiers. At the very top sits `^`,
the exponent operator -- `a ^ b` is `a` raised to the `b` -- reclaimed from C's
mistake of using the caret for xor and restored to the meaning ALGOL 60 (which
used `^`), BASIC, TeX, Knuth, and Iverson's J all settled on. Just below it,
sharing the band, sit the shifts `<<` and `>>`. A shift is exponentiation too:
`x << n` is `x * 2^n` and `x >> n` is `x / 2^n`, multiplication or division by a
power of two, base-two exponentiation folded into a scale. True exponent binds
tighter than shift because `x^n` outgrows `x * 2^n` for any base larger than two,
which is the same ordering rule the gradient applies everywhere: the more
expansive operation sits higher. The exponent operator is right-associative
(`a^b^c` means `a^(b^c)`, the tower-of-exponents reading from math), and unary
minus meeting exponent on the left binds tighter, so `-2^2` is `(-2)^2 = 4`,
the Excel reading that section 4.12 defends.

From there each tier is a weaker form of scaling than the one above. Exponent
scales by an arbitrary power, shift scales by a power of two specifically,
ordinary multiply and divide scale by anything but linearly, and add and
subtract do not scale at all, they only offset. Tighter binding tracks stronger
scaling, which is why shift belongs at the exponent tier rather than below
addition where C and, surprisingly, Python both put it. This single gradient is
the entire justification, and it means an unfamiliar expression can be grouped
correctly from the meaning of its operators with no table to consult.

Almost no one places shift this high. Python is the instructive case: it has a
real `**` operator near the top of its table, yet it still drops `<<` and `>>`
below addition exactly as C does, so having exponentiation as an operator did not
lead it to recognize shift as the same kind of thing. The closest precedents are
Lua (which has `^` at the top, like Facet, but keeps shift much lower), Go and
Nim (which lift shift only to the multiplicative level), and Algol W (which put
shift above multiplication). Seating shift directly under the true exponent, on
the ground that a shift is exponentiation by two and a true exponent is
exponentiation by any base, appears to be new, with Lua and Algol W its nearest
ancestors.

The bitwise operators continue the same gradient one band further down, and here
the motif that runs through the whole ladder becomes explicit. They are
arithmetic in the Boolean ring, restricted to act bit by bit with no carry
between positions, and that ring has a product, a sum, and a join, which order
among themselves exactly as their integer cousins do. `&` is the product: it is
multiplication in the ring, so it binds tightest of the three. `⊕` is the sum:
it is addition modulo two in each bit, addition with the carry discarded, so it
sits below the product as `+` sits below `*`. It is spelled `⊕` (U+2295) rather
than the C-familiar `^` because `^` is now exponent; the ASCII spelling is the
digraph `&|`, motivated by the Boolean identity `A ⊕ B = (A ∧ ¬B) ∨ (¬A ∧ B)`
which builds xor out of AND and OR. `|` is the join, the broadest combiner,
expressible as `a ⊕ b ⊕ (a & b)`, and it binds loosest. The whole band sits below
integer add and subtract because bit operations are the carry-free, most
restricted form of arithmetic, and within the band the order is `& > ⊕ > |`,
which is the Boolean-ring gradient. A reader who never learned the table can
still recover it: the more selective operator binds tighter, and `&` is true for
one input pair in four, `⊕` for two, `|` for three.

### 4.2 Why this fixes the `&` problem parentheses alone could not

It is tempting to conclude that `&` simply has no consistent precedence, because
two real idioms want it to group oppositely. Alignment wants
`base + offset & MASK` to mean `(base + offset) & MASK`, so `&` should be looser
than `+`. A flag test wants `x & FLAG == FLAG` to mean `(x & FLAG) == FLAG`, so
`&` should be tighter than `==`. C satisfies neither cleanly because it places
equality between arithmetic and `&`, and that is precisely its bug. The monotonic
ladder satisfies both at once by putting the entire bitwise tier below arithmetic
and the entire comparison tier below that. Then `&` is uniformly looser than `+`
and uniformly tighter than `=`, both idioms parse as intended with no
parentheses, and the apparent inconsistency was never in `&`: it was in C
wedging comparison into the middle of the arithmetic-to-bitwise descent.
Comparison belongs at the bottom because a comparison is the terminal step that
collapses computed values into a boolean. You finish the arithmetic, then you ask
the question.

### 4.3 Co-tiers and chaining

Operators that share a tier are co-equal and associate left to right, exactly as
`a - b + c` means `(a - b) + c` in ordinary arithmetic. The shifts `>>` and `<<`
share a tier; so do `*`, `/`, `%`, and so do `+` and `-`. The bitwise and logical
operators do not share a tier with their siblings -- `& > ^ > |` and
`and > xor > or` each occupy three rungs -- so `a | b & c` reads as `a | (b & c)`,
the same as C and the same as the Boolean-ring grouping, with no surprise to
unlearn. Where genuinely co-equal operators meet, left-to-right settles it; where
ordered operators meet, the order settles it; only a deliberately unusual grouping
needs parentheses.

Comparison chaining is allowed, because the way the human brain reads `a < b < c`
is not as a precedence puzzle at all: it silently doubles the middle term and
inserts a conjunction, reading "a is less than b and b is less than c." Facet
desugars exactly that way. `a < b < c` becomes `(a < b) and (b < c)`, with the
middle term `b` evaluated once even when it is an expression with cost or effects,
so `a < f() < c` calls `f` a single time and feeds the one result to both sides.
The rule is uniform across directions: `a < b > c` doubles mechanically to
`(a < b) and (b > c)`, which is well defined though rarely intended, and a linter
may warn on a direction flip without the grammar needing a special case for it.
The old worry -- that a chain means `(a < b) < c`, comparing a boolean to a value
-- never arises, because the chain is rewritten into `and` before any
comparison-of-a-comparison could form. No prohibition is needed; the desugaring
makes the bug unconstructable.

Associativity at the tier matters in one more way. Most binary operators in
Facet are left-associative, the natural sequential reading: `a - b - c` is
`(a - b) - c`, `a & b & c` is `(a & b) & c`, `a and b and c` is
`(a and b) and c`. The exceptions are a small family of operators whose natural
reading nests outward rather than chains sideways. Exponentiation, when present,
is right-associative -- `a^b^c` means `a^(b^c)`, the tower-of-exponents reading
universal in math and in every language that has an exponent operator. Branch
chains are right-associative for the same reason: `if a then b else if c then d
else e` nests as `if a then b else (if c then d else e)`, the else-branch
extending. Function arrows in type systems are right-associative because
`A -> B -> C` represents currying, "takes an A, returns a function from B to C,"
which is `A -> (B -> C)`. Cons-style list constructors, where they exist, are
right-associative because the list grows outward. The pattern is: left for
sequential operators that combine pairwise across a row; right for operators that
build a structure outward, where one end of the expression is the seed being
progressively wrapped.

### 4.4 Equality and assignment: ending the `=` / `==` thorn

C overloaded `=` for assignment and `==` for equality, and the cost has been paid
in `if (x = 5)` bugs for fifty years. Facet takes the Wirth and Pascal split and
sharpens it further. `=` means equality -- the meaning it has held in
mathematics since long before computers, the question "are these equal" -- and
that is the *only* thing it ever does anywhere in the language, so it lives in
the comparison tier at the bottom of the ladder and nowhere else. Never an
assignment, never an initializer, never a definition; equality tests only.

`:=` means assignment. It appears in the two places assignment happens: the
initial binding at a `let` or `var` declaration ("`let x u32 := 5`"), and the
mutation of an existing `var` ("`y := y + 1`"). Both read "becomes." At a
declaration, the `:=` is optional: Facet also permits the pre-V5 K&R style
of writing the initializer with no operator at all, which reads as pure
declarator-followed-by-value with no punctuation between them ("`let x u32
5`"). Both spellings mean the same thing, and a codebase can pick whichever
reads better to its authors.

`is` is the definitional connective, used both for type definitions
(`type Port is u16 be`) and for compile-time constants (`const N is 64`),
reading uniformly as "is this thing, by definition." Type-membership
constraints reuse the same `is` (`where T is integer`), because they too are
saying "T is of this kind."

The three never collide: `=` is a question about values, `:=` is a command to
a value, `is` is a statement about types and named constants. Adding "no
operator" as an alternative at declaration position does not muddy this, because
declarations have their own grammatical frame -- `let`/`var`/`const` marks the
start -- and the initializer position is unambiguously not a place where `=`
could ever be an assignment or a comparison.

```
const N is 64           // compile-time constant: N is, by definition, 64
type Port is u16 be     // type definition: Port is this type
let x u32 := read()     // runtime binding with explicit "becomes"
let x u32 read()        // same binding, K&R pre-V5 style, no operator
var y := 0              // mutable runtime binding: y becomes 0 to start
var y 0                 // same, K&R style
y := y + 1              // mutation: y becomes y + 1
if x = N { ... }        // equality test: is x equal to N
```

The classic bug becomes structurally impossible. `if x = N` is an equality test,
exactly what was meant; to mutate you write `:=`, which no reader mistakes for a
comparison and which the grammar refuses where a condition is expected. A bare
`x = y` at statement position is either an equality expression whose value is
discarded (probably a warning) or a syntax error, but never an assignment; C's
foundational bug depended on `=` being an assignment operator at expression
position, and Facet's `=` never is one anywhere.

One alternative was considered and rejected: the arrow `<-`, from R and others,
collides with comparison against a negative, since `x <- 1` and `x < -1` differ
only by a space, which is exactly the eyeball trap this language exists to
remove. The Unicode left arrow is not rejected -- Facet is UTF-8 clean, so it
stands as a first-class alternative spelling of `:=` for those who want it (4.8),
while `:=` remains the ASCII baseline every editor and keyboard can produce.

Assignment is an expression, not merely a statement, and its value is the
value assigned. This is C's original decision and Lisp's `setq`, and it enables
the compact idioms both languages get right:

```
while (line := read_line()) <> null { process(line) }
if (result := compute()) > threshold { report(result) }
x := y := z := 0                            // chained, right-associative
total := (n := calculate()) * 2              // save intermediate value
```

Chained assignment is right-associative (`x := (y := (z := 0))`), putting `:=`
in the outward-nesting family described in section 4.3 alongside exponent and
cons-style constructors. The C bug `if (x = 5)` cannot recur here because `:=`
and `=` are visually distinct glyphs -- two characters versus one, with
clearly different meanings -- so `if (x := 5)` is unambiguously "assign and
test." The visual distinction is doing the work C's shared-glyph mistake
failed to do, and assignment-as-expression can be recovered without recovering
the bug that made C give it up in the minds of many style guides.

C's compound-assignment operators (`+=`, `-=`, `*=`, `/=`, `%=`, `<<=`, `>>=`,
`&=`, `|=`) are all inherited, with Facet-specific additions for the operators
Facet adds: `^=` for exponent-assign and `&|=` for xor-assign. Each is
syntactic sugar for the pattern `x op= e` meaning `x := x op e`, with the
compiler free to compute the right-hand side once and reuse it (so `a[f()] +=
1` calls `f()` exactly once, unlike a naive `a[f()] := a[f()] + 1` expansion).
The framing worth naming is what these operators really are: **mini-folds**,
the two-element case of `x := fold(op, x, e)`, with `x` the accumulator and
`e` the sole additional argument. The generalization is legal: `x += a, b, c`
means `x := fold(+, x, a, b, c) = x + a + b + c`, so multi-argument compound
assignment folds a sequence into the accumulator in one syntactic act. This is
useful for `+=` (sum several values), `&|=` (xor several values, common in
checksums and hash construction), and any other associative operator where
folding a list is the natural act. `:=` is the identity case of this family --
`x := e` is `x := fold(identity, x, e)`, which is just `e`. The whole
assignment family lines up on this axis, from plain `:=` at one end through
the arithmetic and bitwise mini-folds.

Inequality is `<>` in ASCII and `≠` in Unicode -- not C's `!=` and not
Haskell's `/=`. C's `!=` is out because `!` is now the dereference operator, so
`!=` would sit one keystroke from a deref and invite misreading. Haskell's `/=`
was Facet's earlier choice, but adopting C-style compound assignment (`+=`,
`-=`, `/=`, etc., see the mini-folds paragraph below) claims `/=` for
divide-assign, so it cannot double as inequality without collision. `<>` from
Pascal and SQL is the ASCII rendering of `≠` with the strongest lineage and no
glyph conflicts, and it reads as "less-than-or-greater-than" for ordered
values, which is exactly what inequality means. Modula-2 and Oberon use `#`
for the same role, an even shorter spelling; Facet takes the Pascal form
because `<>` is more widely recognized outside the Wirth family.

The logical operators are spelled as keywords -- `and`, `or`, `xor` -- not as
`&&`, `||`, `^^`, and they form the boolean arithmetic at the floor, below
comparison, since they combine the booleans comparison produces. The keyword
spelling is deliberate: bitwise `&` and logical `&&` are different operators
living several rungs apart, yet they differ by a single character and read almost
alike when scanning fast. Writing the bitwise band with sigils and the logical
band with words makes the distance visible at a glance, and it matches what the
brain already does when it reads a chained comparison as "a less than b *and* b
less than c" -- it inserts the concept, not the symbol. The three order among
themselves exactly as the bitwise three do, by the same product-over-sum-over-join
gradient: `and` is the boolean product and binds tightest, `xor` the boolean sum,
`or` the broadest combiner and loosest, so `admin or active and verified` reads as
`admin or (active and verified)`, which is what a programmer expects and what
Boolean algebra requires, since `and` distributes over `or` as `*` distributes
over `+`. `and` and `or` short-circuit, and short-circuiting is control flow a
reader should see named; `xor` cannot short-circuit, because it must evaluate both
sides to know its result, but it is still a boolean-combining operator and sits in
its place between the other two.

### 4.5 Worked examples: reading the ladder

For each contested precedence decision, the case for the choice is a one-line
example where C or another convention reads one way and Facet reads the way the
programmer meant. The examples are presented top-down through the ladder; a few
duplicate material from earlier subsections because the value of seeing them
together is the value of the section.

*Shift versus addition.* The C reading of `1 << 2 + 3` is `1 << 5`, because shift
binds looser than addition. The Facet reading is `(1 << 2) + 3`, because shift is
base-2 exponentiation and lives at the top of the ladder. Both readings type-check,
but the C reading is rarely what was intended: a programmer who wrote a shift and
an addition on the same line was setting a bit pattern and then adjusting, not
adding to the shift amount. The frequency of the bug is the empirical evidence.

*Bitwise mask versus equality.* The C reading of `x & FLAG == 0` is
`x & (FLAG == 0)`, which equals `x & 0` if `FLAG` is nonzero, and is always zero.
The Facet reading is `(x & FLAG) == 0`, the flag test the programmer wrote.
Section 4.2 walks through why the gradient fixes this where parentheses alone
could not; the example matters here because it is the most common C precedence
bug and the one the ladder was built to eliminate.

*Sum-of-products in the bitwise tier.* The Facet reading of `a & b | c & d` is
`(a & b) | (c & d)`, the natural sum-of-products grouping, because the gradient
puts `&` tighter than `|`. Pascal and Lua read it the same way. Ada requires
parentheses because it makes its bitwise operators co-equal, which is safer but
denies the natural reading; Facet sides with the gradient and accepts the
expression without parens. The justification is Boolean algebra: `&` is the
Boolean product, `|` is the Boolean sum, and `a*b + c*d` is grouped as
`(a*b) + (c*d)` in every arithmetic, so it should group the same way in this one.

*Logical and tighter than or.* The Facet reading of `a or b and c` is
`a or (b and c)`, because `and` is the Boolean product and `or` is the Boolean
sum. C, Python, Pascal, and Ada all agree on this for their logical operators,
and Facet inherits the convention. The example is here only to show that the
gradient principle reaches all the way down to the keyword logical tier, where it
is the universal reading and not a Facet invention.

*Why comparison binds tighter than logical.* The Facet reading of
`0 <= x and x <= 100` is `(0 <= x) and (x <= 100)`, the range check the
programmer wrote. If `and` were tighter than comparison, this would parse as
`0 <= (x and x) <= 100`, combining `x` with itself before either comparison
could happen, which is meaningless. The general principle is "operators that
produce a type bind tighter than operators that consume it": comparison produces
booleans, logical operators consume them, so the producer must bind tighter than
the consumer or the consumer would never see the values it needs. Every
C-family language, every Pascal-family language, and ALGOL 60 agree on this
ordering, and it falls out of the ladder's gradient automatically.

*Comparison chaining.* The C reading of `0 <= x <= 100` is `(0 <= x) <= 100`,
which compares a boolean to 100, which under C's silent boolean-to-int conversion
is always true. The Facet reading is `0 <= x and x <= 100`, with `x` evaluated
once. This is Python's rule, and the case for it is the same as the case for the
bitwise/equality fix: the C reading is rarely what was meant, the alternative is
what mathematicians and beginners both read on sight, and the small cost (the
chain must desugar to two comparisons joined by implicit `and`) buys correctness.

*Not at the unary tier, with type safety.* The Facet reading of `not a = b` is
`(not a) = b`, the same grouping C's `!a == b` gets for the same precedence
reason. If `b` is not a boolean, this is a type error, and the compiler asks
the programmer to write `not (a = b)` -- whichever was meant -- rather than
picking silently. The case for this against Python's low-`not` placement is that
every other unary operator binds tight, so making `not` the one exception
requires a special rule, and the type system already carries the safety that low
precedence would have carried in a weaker language: the wrong reading is a loud
type error rather than a silent miscomputation. Section 4.7 lays out the full
argument.

*Subtraction inheriting overflow.* For a `u8` with `wrap` semantics, the
expression `5 - 7` evaluates by the rule `5 + (-7)`, where `-7` is the
two's-complement negation `249`, so `5 + 249 = 254` (mod 256). For the same `u8`
with `trap` semantics, the same expression traps on the addition. Subtraction has
no rule of its own to consult; whatever addition does at the limits, subtraction
does, because it *is* an addition. Section 3.2 derives this from the silicon; the
example is here because it is the case where the derivation pays off in the
shortest possible distance between principle and behavior.

Across the ladder, every contested call has the same shape: there is a C reading
that surprises someone, a Facet reading that surprises no one, and an underlying
principle (the gradient, the seam, the hardware-honest derivation) that picks the
second without ad-hoc rules.

### 4.6 Validating the ladder against real code

The claim that this ladder matches expectation better than C's is empirical, and
testable directly. A bracketizer -- a tool that fully parenthesizes an expression
under a given precedence table -- can be run over a large corpus of real C in two
configurations, once with C's table and once with the Facet ladder, and the
expressions where the two disagree are exactly the expressions where C's grouping
may surprise someone. Sampling those disagreements and asking programmers which
grouping they expected turns "this reads better" from an assertion into a
measurement. It is the natural way to settle the one thing a precedence design
cannot prove from first principles: what humans actually expect.

### 4.7 Unary operators, and booleans at the bottom

The binary ladder has a governing principle that also settles where the unary
operators go: booleans live at the bottom. Everything that produces or consumes a
boolean -- the comparison tier and the logical tier beneath it -- sits below all
the value arithmetic, because the natural order of a computation is to compute
values, then ask a question of them, then combine the answers. The ladder is
really two regions with a seam: value arithmetic on top (shift, multiply, add,
bitwise), comparison as the seam that collapses values into booleans, and boolean
arithmetic at the floor.

Unary operators all bind tighter than everything binary, as in every language:
bitwise complement `~`, logical negation `not`, the address-of operator `@`,
and the dereference operator `!` apply to their operand before any binary
operator sees the result, so `~x & mask` is `(~x) & mask` and `not a = b` is
`(not a) = b` --
the same grouping C gives `!a == b`, which parses as `(!a) == b` for the same
reason. Arithmetic `-` and `+` join the list: they bind tight at the top of the
ladder like the other unaries (see section 4.12), so `-2^2` is `(-2)^2 = 4`,
the Excel reading. That last grouping for `not a = b` is the surprising case
worth dwelling on: a reader
expecting `not (a = b)` will be wrong, but the wrong reading does not silently
miscompute because comparing a boolean to a non-boolean is a type error, and
the type system catches the mistake at compile time and tells the programmer
to parenthesize. So
the precedence stays consistent -- all unaries bind tight, with no special case
for `not` -- and the type system carries the safety that low-precedence `not`
would have carried in a weaker language. The refined principle is "*binary*
boolean operators live at the bottom; unary `not` lives at the top with the
other unaries," which keeps the gradient intact while putting each unary where
the unary tier wants it. Address-of is `@` rather than C's `&`, which is taken
here for bitwise-and, and dereference is `!` rather than C's `*`, which is taken
for multiply; `!` is available because logical negation is the keyword `not`. In
practice `!` is seldom written, because a reference auto-derefs on use
(section 4.9) -- it is there for when the pointee must be named explicitly.
Address-of is also where a unary operator meets the view system of section 5:
`@b[3]` produces a borrow whose validity is governed by the mobility of `b`, not
a raw pointer that outlives its target, so it is unary in syntax but a typed event
in semantics.

### 4.8 Unicode is first-class

Facet source is UTF-8, and Unicode is a first-class citizen rather than a
grudging allowance. Every operator with a standard mathematical glyph has that
glyph as an accepted alternative spelling alongside its ASCII form, and the two
are exactly equivalent to the parser:

```
:=  ←        assignment             (the arrow is U+2190)
<>  ≠        inequality
<=  ≤        less or equal
>=  ≥        greater or equal
^            exponent               (ASCII only, no Unicode alt)
|            bitwise OR             (ASCII only)
&|  ⊕        bitwise XOR            (U+2295)
~   ¬        bitwise complement     (U+00AC)
```

The mapping keeps the pattern the rest of the language follows: glyph means
bitwise, word means logical. The bitwise operators take the mathematical glyphs
as alternatives where the glyph is visually distinct enough to coexist with the
ASCII operator set, the logical operators are the keywords `and`, `or`, `xor`,
`not`, and a glyph always reads as the per-bit operator while a word always
reads as the short-circuiting one. Four details deserve a sentence each.
Bitwise AND is `&` only and bitwise OR is `|` only, with no Unicode
alternatives, because the natural math glyphs `∧` and `∨` are visually too close
to `^` (now exponent) and to each other's mirror -- the lookalike rule is
strict, and any Unicode glyph too similar to an ASCII operator is excluded to
keep reading reliable. Bitwise XOR is the awkward case: its old ASCII spelling
`^` is now exponent, the math glyph `⊕` has no ASCII keyboard form, and we
needed an ASCII sigil that reads as xor without colliding. The Boolean identity
`A ⊕ B = (A ∧ ¬B) ∨ (¬A ∧ B)` gives us a sigil composed of the operators that
build XOR: `&|`, read as "AND-OR composed," the digraph standing for the
composition the identity names. ASCII digraphs are an aesthetic cost but Facet
already has them for shift (`<<`, `>>`) and comparison (`<=`, `>=`, `<>`), so
the precedent is set, and the Unicode `⊕` remains available for code that
prefers the standard glyph. Finally, the exponent operator `^` has no Unicode
alternative because the caret already reads cleanly as "raise up" in the TeX
and BASIC tradition and adding `↑` would only multiply spellings without
clarifying meaning. The bitwise-glyph case still works the same way: a bitwise
op is the parallel-across-bits version of its logical counterpart, so `⊕` on
the bitwise operator is the same xor applied bit-wise, not a misuse.

Identifiers may also be UTF-8, so a physics routine may name a variable for what
it actually is. The one practical limit is the toolchain: a symbol that crosses a
module boundary and becomes a linker symbol is constrained by what the object
format and the surrounding tools accept, which today means the ELF symbol table
and the debuggers and profilers that read it. Facet allows Unicode in exported
names as far as the current ELF and tooling reliably permit, and treats anything
beyond that as the toolchain's limit to lift, not the language's to impose. The
ASCII
door stays open everywhere: no Facet program ever requires a non-ASCII character,
so a team that wants to stay in ASCII pays nothing, and a team that wants the
glyphs has them.

### 4.9 References, mostly invisible

The model for referencing follows newLISP faithfully: a name is a handle to a
value, everything passes by value, and to pass by reference you hand over the
address. Context decides which of three things you want -- the value, its
location, or the name itself -- and the default, by far the most common, is the
value, so a bare name yields its value with no ceremony. The other two appear
only when you actually mean them.

The location is `@x`, the address-of operator, which is newLISP's `(address sym)`
made into a sigil. It is written `@` because `&` is taken for bitwise-and and `*`
for multiply; the Pascal and Delphi lineage reads it as "at the location of," so
`@x` is a reference to `x`. The same `@` is the reference type constructor: a
parameter of type `@T` receives a reference to a `T`, exactly the symmetry C has
with `*p` and `*T`, without stealing an arithmetic glyph. Its complement is `!`,
the dereference operator that follows a reference to its value -- `@` points at,
`!` reads through -- and `!` is free precisely because logical negation is the
keyword `not`. In practice `!` is rarely written, because a reference auto-derefs
on use: you read it, index it, reach its fields, or call through it as if you held
the value, the same way a function name is callable without a dereference, so the
explicit `!` is reserved for the case where you must name the pointee rather than
let it happen silently.

One note for readers with FORTH in their bones: the two glyphs are inverted from
their FORTH meanings as a coincidence of which symbol was free. FORTH's `@` is
*fetch* -- read the value at an address, which is dereference -- and FORTH's
`!` is *store* -- write a value to an address. Facet's `@` is address-of, which
FORTH expresses by leaving the address on the stack with no operator at all,
and Facet's `!` is dereference, which is what FORTH's `@` does. The operations
exist in both languages, but the glyphs map across each other. The Pascal and
Delphi lineage for Facet's `@` is the deliberate choice; the inversion from
FORTH is a consequence of Facet's `&` and `*` being taken for arithmetic.

Both operators are *prefix*: `@x` produces a reference to `x`, `!r` dereferences
the reference `r`. Three reasons for the position. First, symmetry with each
other -- both are unary acts on a single operand, and putting them on the same
side matches how the eye scans an expression. Second, consistency with the
other unary operators, all of which are prefix in Facet (`~`, `not`,
arithmetic negate). Third, Swift's use of postfix `x!` for force-unwrap-optional
would collide semantically -- a Swift programmer reading `x!` in Facet would
expect an unwrap, and getting a dereference instead would be exactly the kind
of surprise the language exists to prevent. Prefix `!x` is unambiguous, matches
C's `*x` position, and reserves no glyph for a meaning Swift's community
already claimed.

Mutation works through the reference with `:=`. So pass-by-value is the default,
and passing for mutation is marked exactly where the surprise would be -- at the
call site, with `@` -- which is the newLISP discipline of handing a reference over
deliberately rather than having one taken behind your back. The swap that wanted
pointers writes cleanly:

```
define swap(a, b @T) where T is pod {
    let t T := a      // auto-deref: t copies the value a refers to
    a := b           // store b's value into a's location
    b := t
}

swap(@x, @y)         // the @ at the call shows x and y are passed by reference
```

This is the whole of it: reading is invisible, a reference behaves as its value,
and the one visible act -- `@` -- is both how you make a reference and how a reader
sees that a call may change the variable handed to it. A reference produced by `@`
is a borrow tracked by the view system of section 5, governed by the mobility and
exclusivity rules there, not a raw pointer that can outlive its target. The third
newLISP context, the name itself, is reflection: `intrinsic.typeinfo` and the
metadata facility of section 11 give the binding as data with no pointer involved
at all.

### 4.10 Operators mean what the hardware does

Looking back at the choices the ladder forced, a single principle keeps recurring
and is worth naming. Four operators in Facet are defined by what the silicon
already does, not declared as primitives that the spec must then justify:

```
shift            =  multiplication by a power of two       (base-2 exponent,
                                                            one rung below ^)
subtraction      =  addition with the two's-complement negation
bitwise op       =  the corresponding logical op, in parallel across the bits
NOT  (either)    =  XOR with the all-ones value of the right width
```

A shifter on the die is a barrel shifter; an ALU has no subtractor and computes
`x - y` as `x + ~y + 1`; bitwise AND, OR, and XOR are wires running the logical
operation in parallel across every bit; and inverting bits is XOR against an
immediate of all-ones, which is also how many CPUs implement `~` when they lack a
dedicated NOT instruction. The logical and bitwise cases differ only in grain
size: logical NOT first collapses the value to a single truth bit by OR-reducing
its bits (the value is true if *any* bit is set) and XORs that with one, while
bitwise NOT XORs all bits with one in parallel. Same operation, two scales.

The payoff is structural, not aesthetic. Every derivation collapses a rule the
language would otherwise have to specify separately: shift inherits its position
just under the true exponent by being a restricted form of exponentiation rather
than a sideways arithmetic operation, subtraction inherits its overflow behavior
by being an addition rather than a primitive, bitwise inherits its slot in the
gradient by being a parallel logic rather than a separate kind of operator, and
NOT collapses to a single XOR identity at both grain sizes. One rule, four
operators, all of them telling the truth about the machine.

### 4.11 No silent grouping where reasonable readers disagree

A second principle, less famous but equally load-bearing, governs the cases the
gradient cannot decide on its own. When an operator combination has no grouping
that every reasonable reader would agree on, Facet does not pick one silently;
it requires parentheses. The gradient handles most contested combinations
without ever invoking this rule -- bitwise versus comparison, the bitwise tier
internal order, the logical tier internal order, comparison versus logical --
because the gradient names a single grouping that every operand pair of the
relevant types reads the same way. The principle applies to residual cases
where two readings each carry intellectual weight and a programmer in good
faith might intend either. Facet currently has no operator pair that falls into
this category -- the classic candidate, unary minus meeting exponent on the
left, is handled unambiguously by the identity described in section 4.12 -- but
the rule is stated because any future operator addition may create such a case,
and when it does, the parser refuses and the source is forced to be explicit.

This is the same instinct that drives Ada's parenthesization requirement for
mixed `and` and `or`, and Cyclone's stricter rules around `&` with comparison
than C's. Facet uses the gradient to get those particular cases for free without
needing parens, then reserves the parens-required rule for the genuine
ambiguities that no precedence ladder or identity could decide. The two
principles -- "operators mean what the hardware does" for derivations, and "no
silent grouping where reasonable readers disagree" for residual ambiguities --
together explain every choice the operator design makes that is not the C
choice. The first rule names how Facet picks the meaning of an operator; the
second names when Facet refuses to pick the grouping of an expression.

### 4.12 Unary operators as binaries with an implicit identity

The newLISP tradition observes that most unary prefix operators are secretly
binary operators with an identity element on the left implicit. Arithmetic
negation `-x` is `0 - x`; unary plus `+x` is `0 + x`; bitwise complement `~x`
is `all-ones ⊕ x`; logical negation is XOR with one. The identity element
depends on the operation -- 0 for additive, 1 for multiplicative, all-ones for
XOR -- but the pattern is uniform: strip the implicit left operand and the
"unary" operator disappears, revealing a binary at the appropriate tier.

The identity framing is descriptive for these operators, but it is not
prescriptive for placement. Facet places the numeric prefixes `-` and `+` at
the **top of the ladder, binding tighter than every binary operator**, exactly
like `~`, `not`, `@`, and `!`. This is the Excel and Google Sheets reading:
`-3^2` is `(-3)^2 = 9`, because the unary minus binds to the `3` before the
exponent sees it. A sign that hugs its operand is part of that operand, and
the exponent applies to the already-negated value.

The two identity desugarings are not competing definitions, and neither one is
a placement rule. `-x = 0 - x` (additive identity) and `-x = -1 * x`
(multiplicative identity) both describe what negation *means*; they do not say
where the sign sits in the ladder. Where most languages let the additive
desugaring drag the sign down below exponent, Facet does not, because the sign
is a property of the operand, not an arithmetic step to be sequenced. `x - 3`
still desugars to `x + (-3)` and reduces to `x - 3` either way; that is about
the value, not the precedence.

The literature is split, and Facet takes the spreadsheet side and holds that
the other side is simply wrong. Python, Java, C++, Fortran, Julia, Lua,
Wolfram Alpha, and most computer algebra systems give `-3^2 = -9`, reading the
sign at the additive tier below exponent; Excel and Google Sheets give `9`,
treating the sign as tighter than exponentiation. The order-of-operations
literature defends the additive reading with "if we think of negation as a kind
of multiplication, -x = -1 * x, then -x² = -1 * x² = -(x²)" -- but that very
reduction is the mistake: it turns a signed value into a product and then lets
the multiplication's precedence drag the sign away from its operand. Facet
rejects that reduction for placement purposes. `-3` is one value, negative
three, and `-3^2` squares negative three. A programmer who wants the sign
applied after the exponent writes `-(3^2)` or `0 - 3^2`; the default does not
surprise them into the wrong answer.

The trit intuition is the justification. In balanced ternary, the digits are
literally `{-1, 0, +1}`, and `-1` is a single-digit atomic value with intrinsic
sign, not the negation of `1`. Similarly, complex numbers use `i` as sugar for
`sqrt(-1)`, treating a specific value as an atomic name for a derived
expression. Facet's tight unary minus recovers that atomic-negative reading:
`-3` is a signed literal, the syntactic parse of the single value "negative
three." This also keeps `x - 3` and `x -3` agreeing -- both are subtraction
with a signed right operand, because a `-` that follows a complete operand is
infix before the tight-unary reading is consulted -- and it makes `-a >> b`
group as `(-a) >> b`, matching C exactly. That last is the one place the
additive reading silently disagreed with C: arithmetic right shift rounds
toward negative infinity while division truncates toward zero, so `-(a >> b)`
is not `(-a) >> b` for negative `a`. Tight binding resolves the disagreement by
never letting the sign float above its operand.

The other unaries -- `~`, `not`, `@`, `!` -- keep their tight binding at the
top of the ladder for the same reason: a unary act applies to its operand
before any binary operator sees the result. The identity framing explains why
the tight placement is safe to read (`~x` and `not x` can be understood as
XOR-identity binaries), but it does not pull any of them down to their identity
tier, because doing so would flip ordinary expressions in surprising ways
(`~a & b` would change from `(~a) & b` to `~(a & b)`). The numeric prefixes are
no different: they keep the tight binding, and the identity framing stays
descriptive -- a way to see *why* `-x` reads as one value -- rather than a rule
for where it sits.

The credit is newLISP's, where symbols-as-references and the systematic
reduction of unary operators to binary applications are part of the language's
foundational design. Facet borrows the framing to explain what a unary sign
means, then places the sign where the trit intuition says it belongs -- bound
to its operand, tighter than every binary operator -- accepting the Excel
reading of `-3^2 = 9` in exchange for an unambiguous "negative three is one
value."

### 4.13 What is not adopted from C

The ternary `?:` operator is not in Facet. It was C's expression-form
conditional, needed because C's `if` was a statement, not an expression. In
Facet `if ... then ... else ...` is an expression -- `const buf_size is if
target.arch = .x86_64 then 4096 else 512` reads directly -- and the ternary
would be a second spelling for the same construct with less clarity. Facet
picks one. The `?` glyph stays free for a specific future use: the
error-propagation postfix operator on `tunion` values with a distinguished
error-carrying variant, in the shape Rust made popular -- `let x := f()?`
unwrapping `Ok(v)` to bind `v` and early-returning `Err(e)` to the caller.
That construct is not in this draft, but reserving the glyph for it costs
nothing and prevents a squandering on the ternary.

The comma operator (`a, b, c` evaluating each in sequence and yielding the
last) is not in Facet either, for the same reason the ternary is not: it was
C's response to needing to sequence side effects in expression contexts that
had no better mechanism, and Facet has statement blocks that sequence
directly with no operator needed. Argument lists and other genuine uses of
commas (mini-fold arguments, `where` clause constraints) are their own
grammatical positions, distinct from the C sequence operator.

Worth stating explicitly: braces in Facet delimit a block that is an
*expression*, not merely a statement scope. A block evaluates its statements
in order and its value is the value of the last expression in the block,
unconditionally. So `let x := { a; b; c }` binds `x` to the value of `c`, and
`f({ a; b; c })` calls `f` with the value of `c` as its argument. The
trailing semicolon on the last statement is not semantically significant --
`{ a; b; c }` and `{ a; b; c; }` yield the same value -- because a semicolon
in Facet terminates a statement, and terminating the last statement does not
change what the block evaluates to. This is Lisp's `progn` convention, chosen
against Rust's rule that a trailing semicolon on the last expression turns
the block's value from the expression's value into unit. Rust's rule was
meant to make "intentional value versus intentional statement" explicit at
the semicolon, but the ergonomic cost -- a common Rust compile error about
missing or unwanted trailing semicolons, and the daily need to check whether
the last line has one -- is not worth the intent-marker payoff. The `progn`
rule says the block yields its last expression's value and that is the whole
of it; the programmer who wants no value writes no final expression or
returns unit explicitly.

This means the C comma operator is redundant where Facet uses parentheses and
braces together: the parenthesized-block idiom `({ ...; expr })` that GNU C
provides as an extension is not a Facet construct, but Facet's ordinary
braces already do the same job, so a Facet expression `({ a; b; c })` parses
as parens-around-a-block-expression and yields the value of `c` -- the same
result GNU statement-expressions give, falling out of the general rule that
blocks are expressions rather than needing a distinguished parenthesized-
block form.

Pre- and post-increment/decrement (`++x`, `x++`, `--x`, `x--`) are inherited
from C without modification. The pre/post distinction is a known source of
subtlety -- `a[i++]` versus `a[++i]` differ, `x = i++` returns the old value
and `x = ++i` the new -- but it is a C operator family with real ergonomic
value in loop indexing and pointer arithmetic, and Facet is not in the
business of pruning C constructs a working programmer expects unless they
create a genuine hazard the language cannot otherwise mitigate. The operators
compose with mini-folds naturally: `i++` is the postfix form of `i += 1`
returning the old value, `++i` the prefix form returning the new. If the
subtlety proves burdensome in practice, later revisions can restrict them;
this draft keeps them.

## 5. Views: Reinterpretation Without Undefined Behavior

Bit-banging is a sequence of viewpoint changes over fixed storage. From one
point of view a region is a byte you can shift and mask; from another it is an
integer with a defined wrap; from another it is a big-endian 16-bit number. C
maintains this viewpoint as a fiction in the programmer's head and a comment in
the source. Facet makes it a tracked, first-class entity.

A region has a layout that never changes and, at any program point, exactly one
active view that determines which operations are legal. The layout is the
representation; the view is a typestate riding on top of it. The three things C
fused into "type" -- layout, view, value -- are kept distinct.

```
let raw  octet[2]    := recv(sock, 2);
let port u16 be view := raw as u16 be;   // checked: 16 bits = 2 octets
let n    u16         := port.host();      // byte-order op, defined
```

The cast is not a reinterpretation the compiler must fear. It is a declared
view transition between two layouts the compiler has just proven
bit-compatible.

### 5.1 Why this dissolves the aliasing problem

Strict-aliasing undefined behavior exists for exactly one reason. The compiler
wants type-based alias analysis -- if two pointers have unrelated types, assume
they do not overlap and reorder freely -- but C lets you cast pointers freely,
so the only way to keep the analysis sound is to declare the casting cases
undefined. The language bans the bit-banging semantically to protect an
optimization it cannot otherwise justify.

Facet inverts this. Every change of view is a declared transition with explicit
provenance, so the compiler is no longer guessing whether two accesses alias.
It knows, because the program said so: this `u16 be` view was minted from those
two octets, at this point, exclusively. Alias analysis stops being inference
over hostile evidence and becomes bookkeeping over declarations. You get the
optimization and the bit-banging at once, because the information the analysis
was trying to recover by fiat is now present in the source. This generalizes
the C committee's pointer-provenance work from pointers to bytes.

### 5.2 Linearity makes the exclusivity sound

For "exactly one active view" to be true, minting a view must suspend the views
it is built from. That is linearity, the same discipline Rust spends on memory
ownership, here redirected at representation. While a `u16 be` view over two
octets is alive, the `octet` view of those bytes is borrowed and suspended;
when the view dies, the octet view resumes.

```
let buf octet[4] := ...;
{
    let q u32 be view := buf as u32 be;   // buf suspended here
    use(q);
}                                          // q dies, buf resumes
buf[0] := buf[0] &| 0xFF;                  // octet ops legal again
```

Views form a small lattice. A transition either refines the prior view (free),
is layout-compatible (free and recorded), or is incompatible (rejected at
compile time). None of this is the abstract machine; every type names this
machine. The analysis is sound precisely because representation was never
hidden -- only the act of changing one's mind about representation was made
into a typed event.

### 5.3 Relation to Rust's borrow checker

The view system is close kin to Rust's borrow checker and shares its central
discipline: at most one mutable borrow of a region at a time, any number of
immutable borrows otherwise, no borrow outliving the region it borrows from.
Where Facet and Rust differ is the *mechanism* by which validity is enforced.
Rust answers "is this reference still valid?" with lifetimes: every borrow has
a lifetime parameter, and the checker proves the lifetime does not extend past
the lifetime of the owner. The model is built on *ownership* -- every value has
a single owner, moves transfer ownership, and lifetimes are the bookkeeping
that keeps shared and unique references consistent with ownership transfers.

Facet builds the same discipline on *mobility* instead. Storage is either
pinned (its address is stable for the duration of its existence) or movable
(its address may change, so you hold a handle or index rather than a raw
pointer). A view is a borrow tracked by the mobility of the underlying
storage: pinned storage admits raw interior pointers; movable storage admits
only handles that the runtime can rewrite when it moves. The exclusivity rule
is the same as Rust's -- a mutable view suspends the views it was built from,
and the suspension is checked at compile time -- but the *answer* to "still
valid?" is a question about whether the storage moved, not whether a lifetime
parameter outlived a region.

The two systems are equivalent in what they catch, and one can be encoded in
the other. They differ in which abstraction the programmer reasons about.
Rust's lifetimes are notation invented for the checker, learned by working
through error messages; mobility is a property programmers already think
about, because pinning, handles, and stable addresses for memory-mapped I/O
are things they were going to deal with regardless. The choice is which
vocabulary fits systems code better, and Facet picks mobility because the
systems programmer was going to reason about it anyway.

## 6. Refinement and the Violation Law

A refinement is a base type plus a pure boolean predicate over the value,
written `self`. Predicates are expressions, not statement blocks, and they
compose with `and`, `or`, `not`. The expression-only rule is not pedantry: it
is the exact enabling condition for the elision described below, because a pure
boolean over known inputs can be folded at compile time, while a predicate with
side effects must run every time and can never be elided.

```
type Pct  is u8 nowrap where self in 0..100
type Even is u32 where self % 2 = 0
type Weird is u32 where (even and positive) or sentinel
```

where `even`, `positive`, `sentinel` are named pure predicates. This is Liquid
Types in one keyword, kept cleanly distinct from the closed vocabulary of
layout and semantics flags.

### 6.1 Checked once, then trusted

The principle that ties the system together: a refinement is an obligation
discharged once, at the typing boundary, and then carried in the type so the
interior never rechecks. At a coercion from an unrefined value to a refined
type, three things can happen.

The compiler proves the predicate from the source type's own refinements, from
constant propagation, or from a dominating check earlier in the flow, and
elides the runtime test. The compiler proves it false and rejects the program.
Or the compiler cannot decide and inserts exactly one runtime check at the
coercion point; past that point the value has the type, and no downstream
operation rechecks.

```
define f(raw u8) {
    if raw in 0..100 {
        let p Pct := raw;     // elided: the `in` above already proves it
    }
    let q Pct := raw;         // here: one runtime check inserted
    use_pct(q);               // no check: q already has the type
}
```

This is the automatic decomposition that makes everything provable at compile
time disappear from the runtime, and it is why the `in` keyword (used for both
range containment and, later, region containment) is the same operator in both
roles: a range and a region are both sets a value is contained in.

### 6.2 The violation law

What happens when a refinement is violated at runtime is configurable, under
one inviolable law: every violation policy must either yield a valid inhabitant
or diverge. You may never continue with a value that fails its own type's
predicate, because the entire point was that downstream code trusts the type
and skips rechecking.

```
type Pct is u8 where self <= 100               // default: trap in debug
type Pct is u8 where self <= 100 else clamp    // repair into range
type Pct is u8 where self <= 100 else 100      // fallback value
type Pct is u8 where self <= 100 else exit     // diverge
type Pct is u8 where self <= 100 else fix(self) // your repair function: returns Pct, or never
```

`clamp`, a fallback value, and a repair function all produce a valid `Pct`;
`trap` and `exit` diverge. What you cannot write is `else ignore`, because that
hands downstream a poisoned value. When you want to treat the bad case as data
rather than repair it, the coercion is made fallible and returns a sum:

```
let p := try raw as Pct        // p is Pct | RangeError
match p { Pct v => ..., RangeError e => ... }
```

`try` never yields a `Pct` unless it is real, so no invariant is broken; the
failure is surfaced as a value instead of repaired.

## 7. Dynamic Storage: One Bracket for Four Disciplines

A growable thing is three numbers: element type, capacity, and live length.
Capacity may be fixed at compile time or itself dynamic. Facet spells all of it
with the range syntax already in the language. The bracket is
`[minlen..maxcap]`: the low number is the minimum live length, the high number
the maximum capacity.

```
[16]u8        minlen = maxcap = 16     exactly 16, fixed
[..16]u8      0..16                        at most 16, inline, may be empty
[1..16]u8     1..16                        inline, never empty
[1..]u8       1..unbounded                 growable, never empty
[..]u8        0..unbounded                 growable, may be empty
```

`[..16]` is the bounded buffer C never named cleanly: it expands and shrinks on
a fixed boundary with no allocation -- ring buffers, fixed work queues, packet
scratch. `[1..]` proves non-emptiness structurally, which is the replacement
for non-null: there is always an element zero, so `first()` returns a value
rather than an optional, and a pointer into it is valid by construction.

### 7.1 Mobility falls out of capacity

A value can move in memory exactly when its backing can be reallocated, and
that is determined by the high end of the bracket alone. Fixed maximum capacity
means the backing never reallocates, so the value is `pinned` and interior
pointers stay valid across length changes. Unbounded capacity means growth may
relocate the block, so the value is `movable` and the type system forbids
holding a raw interior pointer across a mutation; you hold a handle and
dereference through the owner.

```
let b [..16]u8 := ...;
let p := @b[3];        // ok: b is pinned, p valid across pushes
b.push(9);            // p still valid
use(p);

let v [..]u8 := ...;
let q := @v[3];        // borrows v
v.push(9);            // ERROR: q may outlive a realloc of v
use(q);
```

This is Rust's `Pin` and the handle-versus-pointer discipline, but it is not
bolted on; it is the direct consequence of whether capacity is fixed, checked
by the same linearity that suspends a view. `pinned` and `movable` are also
writable adjectives for the cases where you want to pin a heap buffer or accept
that a bounded one will be copied by its owner. A linked list is then not a
special case: it is a collection of individually allocated `pinned` nodes,
dynamic in size but stable in position, the exact opposite of the growable
array, and the type system tells them apart by node mobility rather than by the
programmer remembering which one invalidates pointers.

### 7.2 Allocation is named

An unbounded container must say where its memory comes from; hidden allocation
is the abstract machine one level down. `in` does double duty as region
containment.

```
type Line    is [..]byte utf8 in heap      // global allocator
type Scratch is [..]u8 in arena(a)         // lives in arena a
type Inbox   is [..256]Msg                  // bounded, no allocator needed
```

Bounded types need no allocator clause because their storage is inline. Where
`in` for regions reads ambiguously against `in` for ranges, `via` is reserved
for the allocator-as-mechanism (`[..]u8 via arena(a)`); both parse cleanly
because one appears in type position and the other in expression position.

### 7.3 Ranges: inclusive by default

The primary range operator is `..`, and it is always inclusive: `0..255` is the
integers zero through 255, the full `u8` range, and `1..16` is one through
sixteen. This is the grade-school reading of "1 to 10," so it is the one a reader
applies without thinking, which is the whole point, and there is no `<` hiding in
it. A second, exclusive operator `...` is provided because Ruby and Swift have
made it a de facto standard, so `0...len` is zero up to but not including `len`;
it is the rarely-needed form, and the inclusive `..` is what idiomatic code
reaches for.

```
x in 0..255        // zero through 255, the full u8 range
xs.foreach(x)      // iterate the collection directly -- no index, no bound
0...len            // exclusive, for the genuine index-arithmetic case
```

The reason the exclusive form stays rare is that idiomatic iteration is `foreach`
over a collection, which never computes an index bound at all, so the half-open
"zero to len-1" case mostly does not arise. It survives only for genuine
index arithmetic -- striding, windowing, two-pointer walks -- where `...` then
says exactly what it means. The storage brackets use inclusive `..`: `[1..16]` is
a capacity of one through sixteen, `[..16]` zero through sixteen, uniform with
every other `..` in the language. (The `...` token is unambiguous against any
variadic use, since a range is infix between two expressions while a parameter
ellipsis stands alone.)

## 8. Strings: An Honest Ladder

`string` is deleted. It was always an array of code units plus a length plus a
hidden allocator, and pretending bytes are abstract was C's largest
representation lie. Facet replaces it with a four-rung ladder, every rung
honestly an array of `byte utf8` plus a length, differing only in storage
discipline.

```
str                              // the literal type: [N]byte utf8 in static
type Text   is slice(byte utf8)   // immutable view, ptr+len, borrows
[..N]byte utf8                   // inline, bounded (N a fixed capacity), no alloc
type String is [..]byte utf8 in heap   // growable, mutable, owns its bytes
```

A literal `"bar"` has type `str`: a compile-time-length, immutable, read-only
array. It is a value, not keyword magic, and it coerces to each rung by a
defined, layout-compatible rule, so `String foo := "bar"` reads naturally:

```
const motd is "boot ok"               // str, rodata, comptime length 7
let  v Text := "boot ok"              // zero-copy view into rodata
var  b [..32]byte utf8 := "boot ok"   // copied into a 32-cap inline buffer, len 7
var  s String := "boot ok"            // allocated in heap, copied, len 7
```

The view is zero-copy and immutable. The bounded copy is compile-time-checked
that `32 >= 7`. The heap copy allocates, and the allocation is not hidden
because the type said `in heap`. A shared `byte utf8` encoding makes the
coercions total; an ASCII literal into a utf8 buffer is fine because ASCII is a
utf8 subset, and the reverse is a checked narrowing under the violation law.

The element type `byte utf8` is deliberate, and the choice matters. A UTF-8
encoded scalar value occupies one to four bytes, not a fixed unit, so calling
the element type `char` would have been the same dishonesty C committed when it
called a byte a `char` and pretended characters were a scalar type. The storage
unit is the byte, the interpretation tag is `utf8`, and the buffer length
counts bytes. When a Unicode scalar value is what you actually want as a
standalone value -- to compare against `'a'`, to read a single codepoint out of
a stream -- the type is `codepoint` (a 32-bit Unicode scalar). The two types do
not coerce silently: stepping from `byte utf8` to `codepoint` is a decode that
can fail on a malformed sequence, and Facet refuses to make a decoding look
free. This is the same honesty tax the type system imposes everywhere: the
unit you store is the unit the type names, and conversions to other units are
visible operations.

The one honesty tax follows directly from the law: `len` is code units (bytes),
`cnt` is the count of encoded units (characters). `"cafe"` with a combining
accent has a `len` larger than its `cnt`. Byte length is the cheap stored
field; character count is an explicit walk, because counting utf8 glyphs is
real work and the type refuses to make it look free.

String escape sequences are JavaScript's, chosen because they are widely known
and Unicode-friendly: the usual `\n`, `\t`, `\r`, `\\`, `\"`, `\0`, the byte
escape `\xHH`, the BMP escape `\uHHHH`, and -- the reason to prefer this set --
the full-codepoint escape `\u{...}`, which takes one to six hex digits and so
names any scalar value, `\u{1F600}` as readily as `\u{41}`. A UTF-8-clean
language wants an escape that reaches the whole of Unicode without surrogate
games, and `\u{...}` is exactly that, so adopting the JavaScript set rather than
inventing one keeps the surface familiar and the encoding honest.

## 9. Replacing the Preprocessor

Almost all of cpp dissolves into compile-time evaluation; the residue needs two
new constructs.

Every `#define` that is a value becomes a true compile-time constant, provided
`const` means compile-time-known rather than C's merely-immutable. The binding
triad is therefore fixed at the start:

```
const N is 64          // comptime-known, no storage, usable in types
let x := read()        // runtime, immutable
var y := 0             // runtime, mutable
```

`const` values are visible to the type checker, so `[N]u8`, `where self < N`,
and `[..N]` all work, and any `#define` that is a number, string, or expression
over other constants folds away. Function-like macros split three ways:
`#define SQ(x) ((x)*(x))` is an inline function (section 9.3); macros that
computed types or generated code become ordinary compile-time functions the
compiler runs during compilation; and macros that stood in for C's missing
polymorphism are subsumed by generics (section 12). Token paste and stringify
become
comptime string operations on reflected names; `__LINE__` and friends become a
`intrinsic.src()` intrinsic returning a comptime struct. `#include` and include guards die
wholesale to a module system, specified in full elsewhere, whose shape is fixed
here by two commitments. First, it is consistent with the type system rather than
a separate mechanism: a module's exported interface is expressed in the same
adjective-and-refinement vocabulary as everything else, so an exported `u16 be
nowrap` or a refined `Pct` crosses the boundary with its representation and its
predicates intact. Second, the interface is extracted automatically from the
implementation rather than written and maintained by hand. There is no header
file to drift out of sync with its source, because the compiler derives the
published contract -- the ML signature, the Ada package spec, the Modula-2
definition module, by any name -- from the `public` declarations in the code
itself. That closes an entire bug class C lives with daily, the silent
divergence of a `.h` from its `.c`. The model follows the lines of an earlier
design for a newLISP module system: explicit export and import, qualified access
always available, load-once semantics, and a dependency graph determinable
statically without executing anything. Visibility is the least-astonishing
two-level model: everything is private by default, and `pub` exports a name. That
maps directly onto what the ABI and object format already enforce, a private name
having internal linkage and a `pub` name becoming an exported ELF symbol, so the
language's privacy and the linker's visibility are the same fact rather than two
that can disagree. The richer capability-graded permission scheme considered for
newLISP is set aside here, because pub-and-private is what a systems programmer
expects and the ELF model already provides it.

### 9.1 Conditional values are just dead-code elimination

If every configuration value is a compile-time constant, then constant folding
plus dead-code elimination already is `#if`. Put the build environment into a
comptime struct the checker can see, and ordinary `if` plus DCE drops the
untaken branch from codegen:

```
const target  is intrinsic.config()     // { os, arch, endian, ptr_width, ... }
const feature is intrinsic.build()       // -D flags, as a typed struct
const buf_size is if target.arch = .x86_64 then 4096 else 512
```

### 9.2 Compile-time conditionals: the `compile_` prefix

There is one thing DCE cannot do, and it is the only reason cpp still exists: a
dead `#ifdef` branch may reference symbols that do not exist on the other
platform. Ordinary `if` requires both branches to type-check, including name
resolution, so it chokes on a Windows-only call when compiling for Linux. Facet
addresses this with a uniform convention rather than a single special keyword:
any conditional construct in the language has a compile-time variant named by
prefixing `compile_`, and the prefix means exactly one thing -- the condition
is evaluated at compile time, the matched branch is type-checked and compiled,
and the unmatched branches are parsed for syntax but not name-resolved, so they
may reference identifiers that do not exist on the current target.

`compile_when` is the form for conditional *declaration* at module scope:

```
compile_when target.os = .linux {
    define flush(fd i32) { fsync(fd) }   // fsync resolved only here
} else {
    define flush(h Handle) { FlushFileBuffers(h) }
}
```

`compile_if` is the form for conditional *execution* at statement scope:

```
define poll(fd i32) {
    compile_if target.os = .linux {
        epoll_wait(fd, ...)             // checked only on linux builds
    } else compile_if target.os = .windows {
        WaitForSingleObject(fd, ...)    // checked only on windows builds
    }
}
```

The taken branch is fully checked. Unmatched branches are parsed for syntax but
not name-resolved, so they may refer to identifiers that do not exist on the
current target. The compiler emits a note `condition not matched, block not
checked at line N` for each skipped branch, so a developer always sees which
paths were elided on a given build.

The convention generalizes to compile-time pattern dispatch as well.
`compile_match` is the compile-time variant of `match` (section 3.4), and it
covers what C11 spelled `_Generic`: type-based dispatch at compile time inside
an expression. The scrutinee is a type expression rather than a value, the
arms match on types (with the same `where`-clause vocabulary Facet uses for
generic constraints), and only the matched arm is type-checked and compiled:

```
define printf_spec(x T) str where T is any {
    compile_match T {
        int      => "%d"
        float    => "%f"
        str      => "%s"
        T where T is pod => "%p"
        _        => intrinsic.typeinfo(T).name
    }
}
```

That is the direct Facet analog of `_Generic((x), int: "%d", float: "%f", ...)`.
For the more common case where the dispatch is at the *function* level rather
than inside an expression -- when you want a whole function specialized per
type -- Facet's ordinary generics (`define ... where T is ...`, section 12) do
the same job at declaration position. Both routes reach the same destination:
one compiled specialization per type actually used. `compile_match` is for
expression-level type dispatch; declaration-level generics are for function
specialization; runtime `match` (section 3.4) is for value dispatch on
tunion variants, literals, and other value patterns. Three constructs, three
scopes, no overlap.

A note on what `compile_if` and `compile_when` do that ordinary `if` plus
dead-code elimination does not. For the common case of feature toggles, size
selection, config-flag dispatch, or anything where every branch names symbols
that exist on every target, a plain `if` with a compile-time-constant condition
does the whole job: the optimizer folds the condition, DCE removes the dead
branch, no special construct needed. The `compile_` prefix earns its keep only
in the specific situation where an unreached branch *names identifiers that do
not exist on the current target*, and ordinary type checking would fail
because it would try to resolve those identifiers. That is the parse-don't-
resolve requirement, and it is the one thing DCE cannot provide because DCE
runs after type checking. If every branch would type-check, plain `if` is the
right tool and the `compile_` prefix is unnecessary ceremony. This is why the
paper gives so much weight to the compile-time constructs while noting they are
rarely needed: they exist for the parse-don't-resolve case, which is the case
the preprocessor was actually solving in real C code and the only case DCE
cannot replace.

So: `if` and `const` for conditional values, `compile_if` and `compile_when`
for the cpp-style parse-but-don't-resolve cases, `compile_match` for
expression-level compile-time type dispatch, modules for inclusion. The
optimizer needs nothing it does not already have.

### 9.3 Inlining is a policy, not a plea

C's `inline` is a hint the compiler may ignore, and most of the time the
compiler's judgment beats the programmer's. But "usually trust the compiler" is
not "never able to insist," and the macro replacement above needs insistence: a
`#define` always expands, so the function that replaces it must always inline.
Facet makes inlining a three-valued policy with honest guarantees rather than a
single ignorable keyword.

```
inline    define f() { ... }    // mandatory: inline or the program won't compile
inlinable define g() { ... }    // permitted: the compiler decides, common case
noinline  define h() { ... }    // forbidden: always a real call, never inlined
```

The load-bearing word is `inline`, and it is a guarantee, not a request. If a
mandatory-inline function cannot be inlined at a call site -- because it
recurses, or its address is taken in a way that demands an out-of-line body --
that site is a compile error, not a silent fall back to a call. "Do it" means it
is done or you are told precisely why it cannot be, which is the
checked-once-then-trusted discipline of the rest of the language applied to code
generation. `inlinable` is the everyday setting where the compiler's judgment
wins. `noinline` is the prohibition you reach for when you need a stable call
boundary for a breakpoint, a profiler, or a patch point. A mandatory `inline`
function is then the honest replacement for a function-like macro: it always
expands, but unlike a macro it type-checks, takes real typed arguments, and
appears in a debugger as itself.

## 10. The Representation Floor: Inline Assembly

Facet has a descent. Ordinary code reasons about values. A view (section 5)
reinterprets the same fixed bits under a different lens. Inline assembly drops
one level further, to the instructions themselves. The decision that keeps the
One Law intact at the floor is that this lowest rung is still fully analyzed:
the compiler's assembler component models the semantics of every opcode it
accepts, so an asm block is never a black box, neither to the compiler nor to
the programmer. It is the lowest level of representation, not a hole in the
analysis. Transparency holds all the way down.

This inverts the usual design. C's extended asm is a string the compiler does
not read, annotated with a hand-written interface -- input and output
constraints and a clobber list -- that the compiler trusts blindly, so a wrong
clobber is silent corruption. Facet refuses string-and-trust. Because the
assembler knows what each instruction reads and writes, the interface is
inferred, not declared, and there is no clobber list to get wrong.

The architecture is not speculative. Production compiler backends already carry
exactly this information: LLVM's instruction definitions encode, per opcode, the
registers defined and used, the memory effects, and side effects such as fences
and traps. Facet's requirement is to expose that model to the asm block and use
it for analysis rather than discarding it at the assembler boundary. The cost is
real and stated plainly: each supported architecture needs a semantic model of
its instruction set, not merely a syntax table, so adding an architecture is a
modeling effort, not a parsing one. The payoff is that the floor stays
transparent and the rest of the language's analysis survives a descent into it.

### 10.1 Names are addresses, registers are named directly

Inside an asm block, a Facet name denotes its address. A variable `foo` is the
location of `foo`; a function name is its entry address. Both are given freely,
as plain addresses, never as opaque handles. Registers are written directly in
the architecture's own syntax, with standard register names. There is no
constraint-string indirection binding variables to registers; you write the
loads and stores yourself, and the compiler reads them.

```
define rdtsc() u64 {
    var hi u32
    var lo u32
    asm(x86_64) {
        rdtsc              // opcode model: writes edx, eax
        mov [hi], edx      // [hi] is hi's address; reads edx
        mov [lo], eax      // reads eax
    }
    return (hi as u64 << 32) | lo
}
```

The compiler infers from the opcode model that the block clobbers edx:eax and
writes the storage of `hi` and `lo`. Nothing is declared apart from the
instructions. Because it understands the data flow, it can also keep edx and eax
in registers and elide the memory round-trip where the call site allows -- the
same transparency that makes inline asm an optimization barrier elsewhere is
what lets the optimizer reach through it here.

Two conveniences ride on top of direct register naming without weakening it.
A symbolic scratch register, written `%scratch0`, `%scratch1`, and so on, asks
the allocator for any free register of the right class; the compiler binds it to
a real register and adds it to the inferred clobber set, so it stays exactly as
analyzable as a hardcoded register while letting a routine avoid stomping a
register the surrounding code wanted live. Explicit names and scratch registers
coexist in one block: you hardcode where exact control is the point, which is
most of why one writes asm at all, and reach for scratch only where any register
will do. Separately, any operand sub-expression built from compile-time-known
values is folded implicitly, with no `comptime` keyword, because an immediate is
inherently a compile-time quantity -- `mov eax, (N * 4 + 1)` is fine when `N` is
a `const`, while a sub-expression referencing a runtime value in an immediate
position is an error, since there is nothing to fold.

### 10.2 Effects are inferred, not declared

From the opcode model the compiler computes, for the whole block, which registers
and memory locations are read (peeked) and written (poked). That inferred effect
signature is what the rest of the compiler consumes: register allocation will not
keep a live value in a register the block destroys, and scheduling and alias
analysis know which memory the block touched. The programmer specifies none of it
separately, which is the point -- the less that is declared apart from the code,
the less there is to keep in sync when the code changes, and a wrong effect
declaration is impossible because there is no effect declaration.

The inference is exact for registers and for memory named through Facet symbols.
It degrades where an address is computed opaquely, by arithmetic the analysis
cannot follow, because then the compiler cannot say which view was touched. The
rule there is conservative: an opaquely computed store is treated as potentially
touching anything reachable, which is sound but pessimizing, and the programmer
restores precision by narrowing the block with an explicit view borrow (section
5.2). So transparency is complete when you reference named storage and falls back
to safe-but-coarse when you do pointer math the compiler cannot trace. The effect
model also carries more than read and write: an instruction may be a memory
barrier, a control transfer, or a trap to a privileged level, and those effects
pin the block in program order the way a declared barrier would.

Ordinary function calls are legal inside an asm block and compose cleanly with
the inference. A `call f` resolves `f` to its address like any other name, and
because the callee carries its own effect signature, the call contributes the
callee's effects unioned with the architecture's caller-saved set to the block's
inferred clobbers. The programmer writes the call and gets correct clobber
tracking for free -- the common case that would otherwise have demanded a
hand-written clobber list, eliminated.

### 10.3 Architecture tags compose with `compile_if`

An `asm(x86_64)` block is inherently architecture-specific, and it reuses the
machinery of section 9.2: it is implicitly guarded by its arch tag and selected
the way a `compile_if` branch is. A function with several blocks is a portable
wrapper with arch-specific bottoms, and a missing match with no fallback is a
compile error rather than a silent miscompile.

```
define cycle_count() u64 {
    asm(x86_64)  { ... rdtsc ... }
    asm(aarch64) { ... mrs cntvct_el0 ... }
    else         { return soft_counter() }   // required portable floor
}
```

### 10.4 Intrinsics are asm functions

The strong consequence is that SIMD and atomics need no separate intrinsic
mechanism. An intrinsic is an ordinary function whose body is an asm block, and
because the block's effects are inferred and its signature is typed, the function
inlines and optimizes like any other.

```
define add(a, b v8xf32) v8xf32 {
    var r v8xf32
    asm(x86_64 avx) {
        vmovaps ymm0, [a]
        vaddps  ymm0, ymm0, [b]
        vmovaps [r], ymm0
    }
    return r          // inlines to pure register ops at the call site
}
```

The standard library ships these as the canonical worked examples of how to write
asm, and they are callable from ordinary code as first-class functions. The vector
and atomic types stay first-class -- a `v8xf32`, an atomic with declared memory
ordering -- but their operations are asm-implemented in a readable library rather
than compiler magic. This collapses a distinction an earlier draft of this design
drew between intrinsics and assembly; that distinction existed only to keep
intrinsics analyzable, and once the assembler models the opcodes, assembly is
analyzable too, so there is nothing left to separate.

Memory-mapped I/O does not need asm at all: a device register is a view over a
fixed physical address with a declared layout, and the access is a typed view
read or write, pinned in order by the same rule. Assembly is reserved for what is
genuinely below the language -- privileged instructions, vendor sequences with no
library wrapper, exact-timing primitives, syscall and trap trampolines -- and
because that floor is small and transparent, it never becomes the unanalyzable
dumping ground that inline asm is in practice elsewhere.

### 10.5 The escape hatch for what cannot be inferred

Inference handles the overwhelming majority, but some facts are genuinely not
recoverable from the opcodes: an instruction whose effect the model does not
encode, a clobber that happens through a calling convention the block steps
outside of, an ordering constraint with hardware the compiler cannot see. The
language's standing habit applies, the same one that governs Hindley-Milner
inference -- infer everything possible, and give a clean place to state the
rest. An optional annotation prelude does that, and the dominant case is the
extra clobber.

```
asm(x86_64) {
    clobbers rcx, r11, memory     // additive: also these, which inference missed
    """
    syscall
    """
}
```

The annotation is additive only. It may enlarge the inferred effect set, never
shrink it, because shrinking is the C footgun that lets a programmer promise an
unclobbered register the instructions in fact destroy. Over-declaring is always
sound and merely pessimizing; under-declaring is forbidden, and where the opcode
model can see the contradiction -- a `clobbers` line that omits a register the
instructions provably write -- the compiler rejects it rather than trusting the
annotation. So the hatch can only add safety, the same asymmetry the violation
law (section 6) imposes on refinement repair: you may make a thing safer, never
quietly less safe.

## 11. Reflection at One Entry Per Type

Most reflection you want is static. A type's name, width, layout, field
offsets, byte order, predicate list, and mobility are all compile-time facts,
so `intrinsic.typeinfo(T)` is a comptime value: you query it, branch on it, and generate
code from it at zero runtime cost because the compiler folds it away. This
covers serialization, layout assertions, field-by-field walks, and debug
formatting.

For genuinely dynamic queries -- mapping a runtime string to a type, or
inspecting a value whose static type has been erased -- Facet keeps a standard
metadata table keyed by type name, organized for lookup (a balanced tree is the
obvious structure). The key cost observation, and the reason this does not
violate the One Law: reflection metadata is per type, not per instance. A
thousand `u16 be` values share one table entry. The table's size is bounded by
the program's type vocabulary, which is a few hundred to low thousands even in
a large system, is known at link time, and is trivially small against any
non-embedded target. It is on by default; a `-fno-reflect` flag (or per-module
`noreflect`) strips it for embedded targets that need the bytes back. This is
the same default-with-hatch pattern the rest of the language uses.

Type erasure is the separate, opt-in primitive. A `dyn` value carries a vtable
pointer alongside its data, the way Go's `interface{}` carries a `*rtype` and
Rust's `dyn Any` carries a `TypeId`. The name lookup exists for every type
because it is cheap; the per-value vtable cost is paid only where you write
`dyn`.

```
const ti is intrinsic.typeinfo(Port)        // comptime, free, always available
let a dyn := erase(port)          // opt-in: per-value vtable cost here
a.typename                         // "Port", at runtime
registry.lookup("Port")            // the table, by name
```

## 12. Generics: Type Parameters Bounded by `where`

Much systems code is identical across types. Swapping two values, summing two
numbers, copying a buffer -- the logic does not depend on which type it runs on,
only on what that type can do. C offers two poor ways to write such code once:
`void*` with casts, which throws away type checking, or the preprocessor, which
throws away everything. Facet's answer is a generic, a function with a type left
as a hole that is filled per use.

A type-hole is a name, conventionally a single capital like `T`, standing in for a
type supplied later. It appears wherever the concrete type would, and it is the
same hole each time:

```
define swap(a, b @T) where T is pod {
    let t T := a
    a := b
    b := t
}
```

The compiler fills the hole per call site and monomorphizes: a separate
specialized version is compiled for each type actually used, so `swap` on two
`u32`s produces real u32 code and `swap` on two `f64`s produces f64 code, at full
speed with no runtime type tag and no erasure. This is the C++ and Rust strategy
rather than ML's single erased routine, because systems code wants the
specialized machine code.

The `where` clause does two jobs, and it is the same `where` that carries
refinement predicates in section 6. It introduces the hole -- a capitalized name
mentioned in a `where` clause is a type parameter, while one never mentioned is an
ordinary type, so a typo cannot silently become a generic -- and it constrains the
hole. The constraint is the heart of the matter, because a bare "any type" can do
almost nothing: `swap` must be able to copy a `T`, which is fine for plain data
but not for a type that owns a resource, so it says `where T is pod`,
plain-old-data, copyable by its bytes. The constraint is a contract. The caller
may instantiate `swap` only with a POD type, and in return the body may assume it
can copy, so the compiler checks the promise once at the definition and rejects a
bad instantiation at the call site with a plain message, rather than failing deep
inside a stamped-out copy the way a C++ template does.

The constraints are representation-classes, which is what fits Facet's generics to
systems work: they quantify over layout and interpretation, not over abstract
interfaces. `pod` is copyable-by-bytes; `integer` is any integer of any width and
either signedness; `signed`, `unsigned`, and `float` name the interpretation;
`sized(n)` fixes the byte width. They compose with `and` and `or` exactly as
refinement predicates do, and several type parameters separate by comma. So a
function that adds any two integers of the same width is:

```
define sum(a T, b T) T where T is integer {
    return a + b
}
```

`sum` works for every integer width because `where T is integer` leaves the width
open while guaranteeing that `+` is defined. Two points repay attention. Reusing
the one hole `T` for both parameters and the return forces them to be the same
type, so adding a `u8` to a `u16` is a different signature with an explicit
promotion rule, not this one. And the overflow behavior is not fixed by `sum`; it
is inherited from whatever concrete type fills `T`, so `sum` over a `u32 wrap`
wraps and over a `u32 trap` traps. The generic carries the logic and the
instantiated type carries the semantics, which is the division of labor the whole
language is built on.

## 13. Related Work and Positioning

Every component of Facet has a literature, several of them decades old. The
contribution is the intersection and the ergonomics, not any single mechanism.

Typestate -- the idea that a value has a state beyond its type that gates the
legal operations and that the compiler tracks across the program -- is Strom and
Yemini [1], realized in Aldrich et al.'s Plaid [2]. Facet's view system is
typestate applied to representation.

Linearity is Girard's linear logic [3] and Wadler [4]. It is the machinery that
makes view exclusivity and buffer mobility sound; Rust is the famous
affine-typed systems instance, and Facet spends the same mechanism on
representation rather than on memory ownership alone.

Refinement is Freeman and Pfenning [5] and the Liquid Types line [6]. The
`where` predicates and the checked-once-then-trusted discipline are refinement
types with an explicit violation policy.

Provenance is the Cerberus project [7, 8], the formal effort to give C a memory
model in which reinterpretation is tracked rather than undefined. Facet's
declared view transitions are byte-level provenance made part of the surface
language, which is what makes the alias analysis bookkeeping instead of
inference.

The closest full assemblies already exist in the research literature. ATS [9]
sits on a C-level representation with no garbage collector, combines linear
types for resources with dependent and refinement types for value constraints,
and compiles to flat C. That is Facet's exact semantic quadrant -- transparent
layout, linearity, refinement, native compilation, no abstract machine -- and
it predates Rust. ATS's surface syntax is, however, punishing, and its proof
obligations leak into everyday code, which is why it never left academia.
Facet's contribution over ATS is entirely ergonomic, which is not a small
thing: the adjective stacking, the capacity bracket, the `compile_if` and
`compile_when` blocks, the `else` policies, the deletion of `string`.

Cogent with its Dargent extension [10, 11] is the direct hit on the layout
core. Dargent lets the programmer declaratively specify how algebraic data
types are laid out in memory, down to the bit level, while the compiler retains
a machine-checked proof that the generated C is correct; in Cogent, functions
are parametric over the layouts of types. That is Facet's layout-versus-view
split, proven sound, eliminating the hand-written marshalling code that is
exactly where C drops the ball. The difference is register: Cogent is purely
functional and aimed at a theorem prover, Facet is imperative and aimed at a
working systems programmer. Cyclone [12] was the proto-Rust safe-C dialect with
region types, and Low* [13] is "exact C layout with refinement proofs"
actually deployed in verified cryptography.

The nearest *surface* neighbor, and the one a working programmer would find
familiar in ten minutes, is Zig: compile-time evaluation as the single
metaprogramming mechanism, explicit allocators, defined per-operation overflow,
arbitrary-width integers, no hidden control flow, reflection-as-comptime. Facet
agrees with Zig more than with any other living language. Where it passes Zig
is the formal layer Zig deliberately omits -- no linearity, no refinement types,
no layout *language* in Zig -- which Facet grafts on from the ATS and Cogent
side.

The honest one-line placement: Facet is ATS's semantics with Zig's ergonomics,
a layout language from Dargent, and a violation-policy and erasure story of its
own. The common comparison to Rust, Go, and Haskell is a surface impression --
the Rust feeling is shared linearity, the Go feeling is reflection by name, the
Haskell feeling is the borrowed refinement notation -- but the spine,
transparent representation as the non-negotiable core with type theory layered
on top instead of hiding underneath, is ATS and Zig. The languages people cite
are the ones they have heard of; the two that share Facet's purpose are the two
nobody cites, which is also why the exact intersection is still unbuilt.

Ada deserves a focused comparison because Facet shares more surface choices
with Ada than with any other living language. The list is long: keyword logic and
inequality, `:=` for assignment, `is` for type definitions, keyword logical
operators, refinement-style subtypes for value ranges, generics with
constrained type parameters, a refusal to silently convert types, and a stated
preference for strong static analysis over runtime cleverness. Where the two
diverge is on what the type system is *for*. Ada types describe abstract
values with contract-like obligations attached -- a `Pct` subtype is "an
integer with the invariant 0..100," and the proof obligation is the type's
reason for existing. Facet types describe bit patterns with refinement
predicates attached -- a `Pct` is "an unsigned 8-bit integer, with no wrap, in
which the value is constrained to 0..100," and the bit-level representation is
the type's reason for existing, with the refinement layered on top. The
underlying disagreement is which job comes first: Ada types are abstractions
that happen to have a representation; Facet types are representations that
happen to support abstractions.

The ergonomic differences follow from the philosophical one. Ada's surface is
famously verbose: `procedure Foo (X : in out Integer)` against Facet's
`define foo(a @T)`, `generic ... package ... end` against Facet's inline
`where` clauses, parentheses required for every mixed logical expression
against Facet's gradient that obviates them. Ada's package and visibility
machinery is more elaborate; Facet's module system, when fully specified, will
be lighter. Ada has tasking and protected types as first-class language
constructs; Facet defers concurrency to a later revision. Ada has no concept
analogous to Facet's view system, because reinterpreting bits as a different
type is exactly what Ada was designed to *prevent* in the name of safety; the
Ada equivalent is `Unchecked_Conversion`, named to discourage its use, which
is precisely the inversion Facet rejects -- in Facet, reinterpretation is
typed, named, and routine, because pretending bit-banging does not happen is
the lie systems languages cannot afford. Ada is what Facet would look like if
it cared more about contract-like proof obligations and less about
representation transparency; Facet is what Ada would look like if it admitted
that systems code is the act of choosing representations and gave that act
first-class type support. The two languages agree on a great deal of syntactic
hygiene and disagree, fundamentally, on which side of the abstraction-versus-
representation seam the type system should sit.

## 14. Open Problems

Several pieces are sketched rather than settled. The view lattice needs a
precise definition of layout-compatibility, including how `align` and `packed`
interact with view transitions across sub-byte boundaries. The interaction of
linearity with the `dyn` erasure boundary -- whether a view can survive erasure
and what that does to exclusivity -- is unspecified. The violation law forbids
poisoned values, but the cost model of inserted runtime checks across a large
codebase, and how aggressively the compiler can prove them away in practice,
needs measurement against real systems code. The `in`-versus-`via` ambiguity
for ranges and allocators is resolved by parse position here, but a human
reader's experience of that is untested. The inline-assembly floor (section 10)
raises one of its own: the instruction-semantics model it relies on is something
any compiler backend already carries, so exposing it in the language costs
little, but memory-effect inference is precise only for storage named through
Facet symbols, so how often real assembly forces the conservative fallback
around opaquely computed addresses is an empirical question that needs
measurement. The module system is committed to in outline -- type-consistent
exports, automatically extracted interfaces, `pub`/private visibility with private
the default and mapped onto ELF symbol linkage, load-once, a statically
determinable dependency graph -- but not specified in full here; the remaining
work is the detail, chiefly how an exported refined or view-bearing type is
checked and represented across a compilation boundary, not the visibility model,
which is settled. And the
no-undefined-behavior goal is a claim that must be discharged exhaustively rather
than asserted: every construct in the language needs an audit showing it either
defines its result, checks it, or rejects it, and the corners most likely to hide
a hole are uninitialized storage, partial views over padding, and the boundary
where Facet code calls out to a C ABI that has no such guarantee. Generics
(section 12) are specified in their common form, but two questions are open: the
constraint vocabulary's completeness -- whether `pod`, `integer`, `sized`, and the
interpretation classes cover real code or whether user-defined constraints are
needed -- and whether two same-layout instantiations should share one compiled
routine or always specialize, which is the place the design meets the hardest
existing trade-off in systems generics.

## 15. Conclusion

C made a correct choice in 1972 -- transparency -- and then spent thirty years
walking it back in the optimizer's interest, ending with a language that looks
like a portable assembler and reasons like an abstract machine. Facet refuses
the walk-back. It keeps representation in the type as an inviolable core, prices
every byte and cycle into the type, and adds the genuinely useful parts of
modern type theory -- linearity, refinement, sum types, reflection -- as opt-in
structure layered over the transparent core rather than as hiding that
displaces it. The mechanisms are old and proven; the soundness was demonstrated
by ATS and Cogent years ago. What is new is the claim that this quadrant can be
made ergonomic enough for daily systems work, by wearing a surface syntax that
working programmers already read fluently. The bet of this design is that you
can ship novel semantics in familiar clothes, which is exactly how the last
successful systems language got adopted.

## References

[1] R. E. Strom and S. Yemini. Typestate: A Programming Language Concept for
Enhancing Software Reliability. IEEE Transactions on Software Engineering,
1986.

[2] J. Aldrich, J. Sunshine, D. Saini, and Z. Sparks. Typestate-Oriented
Programming. OOPSLA Onward!, 2009.

[3] J.-Y. Girard. Linear Logic. Theoretical Computer Science, 1987.

[4] P. Wadler. Linear Types Can Change the World. Programming Concepts and
Methods, 1990.

[5] T. Freeman and F. Pfenning. Refinement Types for ML. PLDI, 1991.

[6] P. Rondon, M. Kawaguchi, and R. Jhala. Liquid Types. PLDI, 2008.

[7] K. Memarian et al. Into the Depths of C: Elaborating the De Facto
Standards. PLDI, 2016.

[8] K. Memarian et al. Exploring C Semantics and Pointer Provenance. POPL,
2019.

[9] H. Xi. Applied Type System (ATS); see also Dependent Types in Practical
Programming, POPL, 1999.

[10] L. O'Connor et al. Refinement Through Restraint: Bringing Down the Cost of
Verification. ICFP, 2016 (Cogent).

[11] Z. Chen, A. Lafont, L. O'Connor, G. Keller, C. McLaughlin, V. Jackson, and
C. Rizkallah. Dargent: A Silver Bullet for Verified Data Layout Refinement.
Proceedings of the ACM on Programming Languages, 7(POPL), Article 47, 2023.

[12] T. Jim, G. Morrisett, D. Grossman, M. Hicks, J. Cheney, and Y. Wang.
Cyclone: A Safe Dialect of C. USENIX ATC, 2002.

[13] J. Protzenko et al. Verified Low-Level Programming Embedded in F*. ICFP,
2017 (Low*).

[14] A. Kelley. The Zig Programming Language. Software and language reference.
