<!-- web-nav-top -->
[← Chapter 5](05-syntax-niceties.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 7 →](07-refinements-storage-strings.html)

---
<!-- /web-nav-top -->

# Chapter 6

*Warts solved: Strict-aliasing UB (Wart #1), inverted `switch` fall-through (Wart #8), and overloaded `volatile` for MMIO (Wart #12).*

## §6.1

Before strict aliasing arrived in ANSI C, earliest C (Research Unix V4, V5, and V6) handed systems programmers a remarkable tool: you could lay multiple structured faces directly over the same bytes with zero copies, read shared header fields straight off a buffer pointer, pack tag bits inside an existing control word, or view an IEEE float as a 32-bit integer word.

Earliest C also brought genuine warts: flat global struct-member namespaces (where `0177770->r` worked on an arbitrary integer), silent wrong-face reads when a manual tag drifted out of sync with a `union`, and later C/C++ active-member UB that let optimizers miscompile union punning altogether.

C4 keeps **every ounce of early C's overlay power** and leaves **every single wart** behind.

## §6.2

C4 carries four aggregate constructs with clean, non-overlapping roles:
1. **`struct` (Product Type + Plan 9 Anonymous Promotion):** Standard C record layout extended with Plan 9's scope-promotion rule for anonymous `struct` and `union` fields. An unnamed `struct Header;` keeps its exact bytes at its exact offset while promoting `version` and `flags` directly into the enclosing struct's scope (`pkt.version`).
2. **`enum` (Tag-Only Sum):** Named integer constants with zero payload overhead.
3. **`tunion` (Tagged Sum + Disciplined Early-C Overlay):** Pronounced like *onion* (contracted from "tagged union"), covering both high-level algebraic sums and bit-exact wire, disk, and register overlays.
4. **`union` (Quarantined C-ABI Overlap):** Retained strictly for C-ABI interop and untracked external layouts, with **explicitly defined raw-bit reinterpretation semantics** (writing member `a` and reading member `b` is defined bit-level access as in earliest C and C99, never C++-style active-member UB).

## §6.3

For ordinary application types, `tunion` works like an ML or Rust algebraic sum where the compiler chooses tag width and placement:

```c4
pub tunion Result(T, E) {
    Ok(T);
    Err(E);
}
```

When you are mapping a wire protocol, an on-disk filesystem block, a NaN-boxed Lisp cell (packing type tags and pointers into the unused payload bits of an IEEE floating-point Not-a-Number value), or a hardware descriptor, adding **`layout`** turns `tunion` into a bit-exact, zero-overhead early-C overlay:

```c4
pub tunion WireFrame layout {
    struct PacketHeader;                   // shared prefix: frame.version works directly
    tag at bit 0..2 in flags : u8;         // tag lives inside existing header bits
    Ack  when tag = 0 (u16 be);
    Data when tag = 1 {
        seq  u16 be;
        body []u8;
    };
    Nak  when tag = 3 (u16 be);
}
```

Four rules keep this both as expressive as V6 C and completely sound:
1. **Explicit bit/byte tag placement and niches:** Put the discriminant at any bit or byte offset (`tag at bit 0..2`, `tag at byte 3`), bind explicit discriminant values (`when tag = 0`), or declare niche encodings (reusing bit patterns a type can never legitimately hold, such as the low zero bits of an aligned pointer, to store the tag for free). The compiler verifies bit widths, alignment, non-overlap, and niche soundness with zero wasted tag bytes.
2. **Shared prefix headers:** Anonymous headers (`struct PacketHeader;`) declared on the `tunion` are readable directly (`frame.version`, `frame.flags`) without matching every variant, while remaining properly scoped and offset-verified (never V6's global flat member namespace).
3. **Tag-checked normal access:** Reading variant-specific fields requires `match`, making accidental wrong-face reads impossible.
4. **Explicit zero-copy cross-face reinterpretation:** When you deliberately want to inspect the raw bits of a float, packet, or `tunion` without copying, you cross through an explicit linear `as` view (`val as u32 le view` or `val as bit32`).

Compare the C99/C++ way of reading an IEEE float's bit pattern (or dispatching a packet header) against C4:

```c
// C / C++: pointer cast is strict-aliasing UB; union punning is UB in C++;
// so you end up writing a memcpy ritual just to inspect four bytes!
uint32_t bits;
memcpy(&bits, &val, sizeof(bits));

// C manual tagged union: nothing stops reading msg.u.data when msg.kind == MSG_ACK!
struct msg { enum msg_kind kind; union { uint16_t ack; struct data_s data; } u; };
```
```c4
// C4: zero-copy checked linear view (zero UB, compiles to a single register move)
let bits u32 := val as u32;

// C4: layout-explicit tunion checks the tag at compile time with zero extra tag bytes
match frame {
    Ack(seq)           => handle_ack(frame.version, seq),
    Data { seq, body } => handle_data(frame.version, seq, body),
    Nak(seq)           => retry_from(seq)
}

// Desugars to (Plan 9 anonymous header promotion + bit-tag mask + checked overlay):
//   frame.version   -> frame.__anon_PacketHeader.version   (offset 0)
//   tag at bit 0..2 -> (frame.flags >> 0) & 0x07
{
    let _tag u8 := (frame.flags >> 0) & 0x07;
    switch (_tag) {
        case 0: handle_ack(frame.__anon_PacketHeader.version,
                           bswap16(frame.__payload.ack));
        case 1: handle_data(frame.__anon_PacketHeader.version,
                            bswap16(frame.__payload.data.seq),
                            frame.__payload.data.body);
        case 3: retry_from(bswap16(frame.__payload.nak));
    }
}

// Pointer-tag niche: low 2 alignment bits store the tag inside a 64-bit aligned pointer!
// Total size: exactly 8 bytes, zero hidden tag word.
pub tunion TaggedPtr layout {
    tag at bit 0..1 : u2;
    Null  when tag = 0;
    Int   when tag = 1 (i62);
    Cons  when tag = 2 (*Cell align(4));
    Sym   when tag = 3 (*Symbol align(4));
}
// Desugars tag test to `(ptr_bits & 0x3)` and pointer recovery to `(ptr_bits & ~0x3) as *Cell`.
```

## §6.4

C invented strict aliasing so optimizers could assume a `float*` and an `int*` never pointed to the same memory, then broke decades of real systems code that cast byte buffers to typed headers.

C4 dissolves strict aliasing with **linear lexical views**:

```c4
let raw [4]u8 := read_wire_bytes();
{
    let port u16 be view := raw[0..1] as u16 be;
    // `raw` is suspended under its prior view for this block.
    // The compiler knows `port` has exclusive provenance
    // (record of which variable owns access to those bytes) over those bytes.
    use_port(port);
}
// When `port` leaves scope, `raw` resumes cleanly.
```

The view lattice classifies every transition statically: dominating refinements are free, layout-compatible reinterpretations are free and recorded, and bit-incompatible reinterpretations are compile errors. There is no strict-aliasing UB, no `-fno-strict-aliasing` flag, and no `memcpy` ritual just to read a big-endian port number out of a packet.

The same mechanism fixes hardware I/O: **MMIO registers are modeled as pinned views (`mmio`) over fixed physical addresses** with declared width and byte order. Memory access ordering follows the pinning and MMIO rule directly, eliminating C's overloaded `volatile` roulette without dropping into inline assembly:

```c4
pub struct UartRegs {
    data   u32 le mmio;     // offset 0x00: TX/RX FIFO
    status u32 le mmio;     // offset 0x04: bit 0 = RX ready, bit 5 = TX full
    ctrl   u32 le mmio;     // offset 0x08: enable & baud divisor
}

pub define uart_putc(base usize, ch u8) {
    let uart @UartRegs pinned := base as @UartRegs mmio;
    while (uart.status & (1 << 5) <> 0) { }   // ordered MMIO load, never hoisted!
    uart.data := ch as u32;                   // ordered MMIO store, zero `volatile` UB
}
```

## §6.5

C4 keeps C's `switch` alongside `match` in a clean 2x2 pairing:

| Construct | Dispatches On | Key Semantics |
|---|---|---|
| **`enum` / `switch`** | Scalars and enums | **Implicit fall-through disabled.** Every arm stops automatically; write explicit `continue` to fall through. |
| **`tunion` / `match`** | Tagged sums, structs, values | Variant, literal, range (`0..9`), nested (`Ok(Some(x))`), struct (`Packet { version: 4, payload, .. }`), guards (`where`), or-patterns (`'a' \| 'e'`), `if match`, `while match`. |

`match` enforces **compile-time exhaustiveness** as a hard error, warns when a wildcard `_` hides newly added named variants, and flags unreachable arms. Adding one variant to a `tunion` immediately surfaces every dispatch site across the codebase that must handle it:

```c4
// C-row `switch`: implicit fall-through disabled; explicit `continue` opts in
switch (op_code) {
    case 0x01:
        log_deprecated();
        continue;              // explicit fall-through into 0x02
    case 0x02:
        exec_read();           // stops automatically; no forgotten `break` bugs!
    default:
        exec_invalid();
}

// C4-row `match`: nested, range, struct, guard, and or-patterns
match tok {
    Digit(d) where d in 0..9   => push_digit(d),
    Char('a' | 'e' | 'i')      => count_vowel(),
    Packet { version: 4, .. }  => handle_v4(tok),
    Ok(Some(val))              => return val,
    Err(code)                  => return fail(code)
}

// Sugar (`if match` and `while match`):
if match Ok(fd) := open(path) { read_all(fd); }
while match Some(t) := next_token(@lex) { emit(t); }

// Desugars to (ordinary exhaustive `match` + `loop`):
match open(path) {
    Ok(fd) => { read_all(fd); },
    _      => { }
}
loop {
    match next_token(@lex) {
        Some(t) => { emit(t); },
        _       => { break; }
    }
}
```

<!-- web-nav-bot -->
---

[← Chapter 5](05-syntax-niceties.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 7 →](07-refinements-storage-strings.html)
<!-- /web-nav-bot -->
