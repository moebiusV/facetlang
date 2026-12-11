<!-- web-nav-top -->
[← Chapter 2](02-principles.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 4 →](04-precedence.html)

---
<!-- /web-nav-top -->

# Chapter 3

*Warts solved: Weaponized integer overflow (Wart #1), silent integer promotion traps (Wart #9), and weak `typedef` aliases (Wart #10).*

When you parse a network header or program a disk controller in C, five real facts describe a single 16-bit field: it is 16 bits wide, unsigned, big-endian on the wire (most significant byte stored first, the reverse of x86's little-endian order), aligned to 2 bytes, and must not silently wrap past 65,535. C lets you write `uint16_t` and forces you to hide the remaining four facts in comments and scattered `ntohs()` calls. Miss one `ntohs()` and the code compiles cleanly and corrupts live traffic on every little-endian host.

C4 puts every one of those physical facts straight onto the type, organized across five orthogonal axes.

## §3.1

At the floor of the type system sits raw, uninterpreted storage: `bit8`, `bit16`, `bit32`, `bit64`, and arbitrary fixed inline widths (`bitN`, `u256`, `u4096`). A bare `bit32` is thirty-two raw bits in a register or wire slot. You can shift it, mask it, or copy it without pretending those bits are already a signed integer.

Attaching an **interpretation adjective** tells the compiler what arithmetic means on those bits:
- `signed` (two's complement `tc` by default; extensible to sign-magnitude `sm` and ones'-complement `oc` for historic or wire-format hardware).
- `unsigned`.
- `float` (IEEE 754 binary floating-point, the standard hardware format for `float` and `double`).
- Exact decimal fixed-point (Chapter 8).

If you only ever wrote Python or JavaScript, two terms here deserve concrete numbers right away. An **`unsigned`** N-bit integer uses every bit for non-negative values (`u8` holds `0..255`). A **`signed`** N-bit integer uses the same N bits to hold both negative and non-negative numbers (`i8` holds `-128..127`). Three hardware encodings exist in computing history for 8 bits:

| Value | Two's Complement (`tc`) | Ones'-Complement (`oc`) | Sign-Magnitude (`sm`) |
|---|---|---|---|
| `+1` | `00000001` | `00000001` | `00000001` |
| `0` | `00000000` (unique) | `00000000` or `11111111` (`-0`) | `00000000` or `10000000` (`-0`) |
| `-1` | `11111111` (flip bits + 1) | `11111110` (flip bits) | `10000001` (sign bit + 1) |
| `-128` | `10000000` | not representable | not representable |

1970s C had to run on ones'-complement and sign-magnitude computers (each burdened with two distinct zeros, `+0` and `-0`), which is why early C left signed overflow unspecified. Modern CPUs are universally **two's complement**, where one unique zero exists and a single hardware adder circuit handles both addition and subtraction (`x - y = x + (~y + 1)`).

Familiar systems type names are exact, zero-magic aliases:

```c4
u8  is bit8  unsigned    i32 is bit32 signed    f64 is bit64 float
u16 is bit16 unsigned    i64 is bit64 signed    usize, isize
```

## §3.2

Every C4 type occupies a point across five independent dimensions:

| Axis | Adjectives and Forms | Default |
|---|---|---|
| **1. Base / Width** | `bitN`, `u8..u64`, `i8..i64`, `f32`/`f64`, `bool`, `void`, `codepoint`, `decimal(p,s)`, `rational`, `bignum`, `version` | Explicit |
| **2. Layout** | `le`, `be`, `pdp` (`me`), `bytes(3,4,1,2)`, `align(N)`, `packed`, `layout { ... }` | Native host |
| **3. Semantics** | `wrap`, `nowrap`, `sat`, `trap`, `promote`, rounding (`round_half_even`, `round_half_up`, `truncate`), `where ... else ...` | `wrap` (integers) |
| **4. Storage** | `[N]T`, `[..N]T`, `[1..N]T`, `[1..]T`, `[..]T`, `pinned`, `movable`, `in static \| heap \| arena(a)` | Stack / pinned when bounded |
| **5. Sharedness / Sync** | `local`, `shared`, `atomic relaxed \| acquire \| release \| seq_cst`, `mmio` | `local` |

Because the axes are orthogonal, combining them requires no combinatorial explosion of special library types. Big-endian saturating 16-bit integers aligned to 4 bytes are simply `u16 be sat align(4)`.

Two physical terms on Axes 2 and 4 shape every struct you write:
- **Alignment and padding:** CPUs load a 4-byte `u32` fastest when its memory address is a multiple of 4 (`align(4)`), so compilers normally insert invisible **padding** gap bytes between struct fields unless `packed` forbids gaps.
- **Stack, heap, and static storage:** `stack` memory lives inside the current function's call frame and vanishes automatically on return; `heap` memory is explicitly requested from an allocator and lives until freed; `static` memory sits at one fixed program-lifetime address.

## §3.3

Endianness is a property of the data, not a comment for the reader. C4 supports little-endian (`le`), big-endian (`be`), PDP-11/VAX middle-endian (`pdp` or `me`, laying out `0x12345678` as `34 12 78 56`), and arbitrary byte permutations via `bytes(...)` (covering mixed-endian formats like Microsoft GUIDs and legacy disk superblocks). Storing the 4-byte hexadecimal number `0x12345678` at byte offsets `+0` through `+3` looks like this in memory:

| Byte Order | Offset +0 | +1 | +2 | +3 | Where Used |
|---|---|---|---|---|---|
| Big-endian (`be`) | `12` | `34` | `56` | `78` | Network packets, human reading order (most significant byte first) |
| Little-endian (`le`) | `78` | `56` | `34` | `12` | x86-64, AArch64, RISC-V (least significant byte first) |
| Middle-endian (`pdp`/`me`) | `34` | `12` | `78` | `56` | Historic PDP-11 and VAX 32-bit words |
| Custom (`bytes(3,4,1,2)`) | `56` | `78` | `12` | `34` | Mixed wire formats (such as Microsoft GUIDs) |

```c4
pub struct PacketHeader {
    version u8;
    flags   u8;
    length  u16 be;                 // big-endian network order
    stamp   u32 pdp;                // PDP-11 / VAX middle-endian
    guid0   u32 bytes(3, 4, 1, 2);  // arbitrary byte permutation
}
```

On an x86-64 host, reading `hdr.length` automatically emits the byte swap at the load boundary; on a big-endian host it compiles to a plain load. Compare the C code everyone writes by hand against C4:

```c
// C: byte order lives in a comment; forget one ntohs() and wire traffic silently corrupts
struct packet_hdr {
    uint8_t  version;
    uint8_t  flags;
    uint16_t length;   /* WARNING: network byte order! remember ntohs() everywhere! */
};
uint16_t n = ntohs(hdr->length);
```
```c4
// C4: byte order is enforced by the type; forgetting to swap is impossible
let n u16 := hdr.length;   // host-order load; byte-swap emitted automatically on LE hosts
hdr.length := n + 1;       // host-order store; byte-swap emitted on store boundary

// Desugars to (on a little-endian host such as x86-64 or aarch64):
let n u16 := bswap16(load_raw_u16(@hdr.length));
store_raw_u16(@hdr.length, bswap16(n + 1));
// On a big-endian host, bswap16 compiles away to a direct load/store.
```

You cannot forget `ntohs()` because the byte order lives in the type.

## §3.4

C made signed integer overflow undefined behavior so compilers could prove loop termination and hoist index arithmetic, then quietly broke decades of defensive checks like `if (a + b < a)`.

C4 separates honesty from optimization by putting overflow policy on Axis 3:
- **`wrap`** (default): arithmetic wraps modulo 2^N, defined everywhere with zero UB. Like a car odometer rolling past `999999` back to `000000`, on an 8-bit `u8`, `255 + 1` wraps cleanly to `0`, and on a signed `i8`, `127 + 1` wraps to `-128`.
- **`nowrap`**: the programmer explicitly promises overflow will not occur. Debug builds trap on violation; release builds may optimize using the promise.
- **`sat`**: saturating arithmetic clamping at the type's minimum and maximum (indispensable for DSP (digital signal processing), audio, and control systems).
- **`trap`**: faults deterministically on overflow in every build mode.
- **`promote`**: result type statically widens to the next rank in the number tower (Chapter 8).

Optimizers keep every fast-loop proof they actually need, while ordinary integer math never turns into an invisible miscompilation trap.

## §3.5

C4 bans angle brackets `<>` outside comparisons. Instead of `be<nowrap<u16>>`, adjectives sit beside the base noun in natural English order (order-free to the parser; conventionally *noun, layout, semantics, storage*):

```c4
// Sugar (shorthand base + juxtaposed adjectives):
type Port  is u16 be nowrap where self in 1..65535;
type Frame is u32 le wrap align(4);

// Desugars to (canonical five-axis descriptor / curly aspect block):
type Port is bit16 unsigned {
    order       = big,
    align       = 2,
    on_overflow = nowrap,
    range       = 1..65535,
    storage     = stack,
    sync        = local
};
```

When a type stacks many parameterized attributes and predicates, **curly aspect blocks** provide a clean verbose escape hatch that desugars to the exact same internal descriptor:

```c4
type Sensor is u16 {
    order       = big,
    align       = 4,
    on_overflow = saturate,
    range       = 0..1000
};
```

## §3.6

Unlike C's `typedef`, `type Meters is u32;` creates a distinct nominal type (identified by its declared name rather than just its underlying bit width). You cannot silently add `Meters` to `Seconds`, nor pass an unvalidated `u16` where a `Port` is expected.

C4 reinforces this clarity with a strict three-way split between compile-time definitions, equality checks, and runtime mutation:
- **`is`** defines compile-time types, constants, and symbol aliases (`type Port is u16 be;`, `const BUFSZ is 4096;`).
- **`=`** tests equality only, never assignment and never initialization.
- **`:=`** (Unicode `←`) initializes and mutates runtime bindings (`let` immutable, `var` mutable).

Whenever you want to verify what defaults the compiler supplied, `--show-resolved` prints the fully expanded five-axis type of every variable and expression.

<!-- web-nav-bot -->
---

[← Chapter 2](02-principles.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 4 →](04-precedence.html)
<!-- /web-nav-bot -->
