<!-- web-nav-top -->
[← Chapter 10](10-comptime-fexprs.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 12 →](12-inline-asm.html)

---
<!-- /web-nav-top -->

# Chapter 11

*Wart solved: Implicit declarations, header-vs-binary drift, and opaque FFI calling conventions (Wart #5).*

In C, a `.h` header file and a compiled `.o` or `.a` binary have no enforceable bond between them. Recompile a library with a reordered struct field or an extra `#define` flag, forget to update one client's header, and the linker happily stitches the mismatched pieces together into silent memory corruption. JeanHeyd Meneide put it plainly in *To Save C, We Must Save ABI*: headers lie, dynamic linkers cannot check struct layouts, and stripping removes whatever fragile debug notes were left behind.

C4 solves this at the object-file level: **the interface travels with the binary.**

To see why that matters, compare how Unix binaries used to work with how they work today. In 1979 Research Unix V7 on the PDP-11, compiled `.o` files used the flat `a.out` format: just raw code, raw data, and a tiny symbol table of 8-character names. The C compiler prepended a leading underscore `_` to every C function and library symbol (`printf` became `_printf`, leaving just 7 characters for your name) so C identifiers could not collide with assembly labels; callers pushed arguments right-to-left onto the stack, `r0` held the return value, and `r5` held the frame pointer (marking the current function's *stack frame*, the slice of stack memory holding its local variables and return address). Nothing in an `a.out` file recorded parameter types, struct layouts, or byte order, so one stale header silently corrupted the stack at runtime.

Modern Linux and BSD systems replaced `a.out` with **ELF** (Executable and Linkable Format). Instead of two flat blobs and 8-character names, ELF organizes an object file into arbitrarily many named, typed **sections** (`.text` for machine instructions, `.data` for mutable globals, `.rodata` for read-only constants, `.symtab` for long un-prefixed symbols with `LOCAL` vs. `GLOBAL` visibility), lets linkers discard unused code cleanly (`--gc-sections`), and crucially lets compilers attach **custom metadata sections** that linkers carry straight through to the finished library or program. C4 uses ELF's section model (and its Mach-O and PE/COFF counterparts) to bind verified interface truth directly to the compiled bits, ending header drift without breaking C compatibility.

## §11.1

C4 is designed as a drop-in partner to C with zero surprising optimizations:
- **Default `extern "C"` linkage:** The `pub`/private visibility line *is* the ABI boundary. Every `pub` function exports a plain C symbol using the platform's standard psABI (processor-specific Application Binary Interface, such as System V AMD64 on Linux/BSD), so C callers, `dlsym` (runtime dynamic symbol lookup), `LD_PRELOAD` (overriding shared-library functions at launch time), `gdb`, and `perf` work out of the box. Private items have internal linkage owned entirely by the compiler.
- **Byte-identical standalone and embedded interface sections:** Every compilation unit emits a content-addressed interface artifact both as a standalone sidecar file (surviving Linux distro `strip`, learning from Rust's `.rmeta` experience) and inside a custom binary section:
  - **ELF** (Linux/BSD): `.facet.iface`
  - **Mach-O** (macOS): `__FACET,__abi` (within Mach-O's 16-byte section name limit)
  - **PE/COFF** (Windows): `.fctabi` (within PE's 8-byte image section limit)

Because the artifact carries exact types, field offsets, byte order, refinements, constant values, rounding modes, and calling-convention slots, a C4 compiler linking against a C4 library reads the authoritative truth straight from the artifact instead of trusting a stale hand-maintained header.

## §11.2

Every exported item in `.facet.iface` carries **two distinct content hashes**:
1. **Source-interface hash:** Covers C4-level semantics (types, refinement predicates, linearity, effects, constant values, rounding modes). Checked at module compile time.
2. **Lowered-ABI hash:** Covers machine-level lowering (exact register assignments, stack frame offsets, alignment, `sret` hidden pointers, the extra pointer argument compilers secretly pass when a returned struct is too large for CPU registers, and psABI rules). Checked at link time.

Splitting the two hashes cleanly separates source compatibility from binary compatibility. Editing a hidden field inside a `pub opaque struct` (Chapter 13) changes the lowered-ABI hash (signaling clients to recompile) without changing the source-interface hash (requiring zero source edits).

## §11.3

The platform C psABI is designed for compatibility, not for passing fat slices, `tunion` payloads, or multi-return tuples in registers. Yet silently replacing C's calling convention breaks C callers and pollutes standard symbol tables.

C4 solves both cleanly via **opt-in dual-body compilation**:
- **Default:** Emit a single body following the standard C psABI.
- **Opt-in build flag:** Whenever a `pub` function's C4 lowering hash differs from its C psABI lowering hash (aggregates, multiple returns, tagged unions), the compiler emits a **second full body** (never a thunk wrapper, a tiny trampoline function that shuffles arguments and jumps to the real body, so the C body writes directly into the caller's `sret` buffer without an extra copy).
- **Private sections only:** Fast-path symbols live exclusively in **`.facet.symtab`**, and fast-path machine code lives exclusively in **`.text.facet.*`**. Standard `.symtab` and `.dynsym` contain **only the single C symbol**, so `nm`, `objdump`, and standard linkers see a 100% ordinary C object.
- **Free garbage collection:** On a C-only link, standard `--gc-sections` automatically drops every unused `.text.facet.*` body.
- **Preserves `LD_PRELOAD`:** Fast-path calls never cross a dynamic `.so` boundary (static/private linking only), so dynamic symbol interposition is never bypassed.
- **Debugger visibility:** DWARF (the standard debugging-information format read by `gdb`, `addr2line`, and `perf`) `DW_TAG_subprogram` entries (`low_pc` / `high_pc`) name fast-path frames without polluting `.symtab`.

## §11.4

Three small rules keep linking simple and predictable:
- **Function address is always the C entry:** Taking `@aes.encrypt` in C4 and calling `dlsym(h, "aes.encrypt")` in C always produce the exact same address. Indirect calls, `dyn` dispatch, C callbacks, and `setjmp` (C's non-local jump across stack frames) use the C entry unconditionally, eliminating pointer-identity bugs with zero thunks.
- **Readable sidecar mangling:** Plain C exports have bare names. Where monomorphization or internal module paths require disambiguation, C4 uses readable fixed-width discriminators (`crypto.aes.encrypt$7f3a91c2`) demangled via sidecar lookup rather than unreadable Itanium C++ substitution tables.
- **Per-artifact ABI, `abi(stable)`, and `is` aliases:** Lowering is per-artifact data (recompile freely and let the linker reconcile), with `abi(stable)` epochs available for drop-in `.so` upgrades. Transparent symbol aliasing uses the existing `is` keyword (`pub maxabs is __maxabs_v1`), implementing WG14 N2901 `_Alias` with zero new syntax:

```c4
// Transparent ABI versioning without C++ name-mangling soup
pub abi(stable) define __maxabs_v1(xs []f64) f64 { ... }
pub maxabs is __maxabs_v1;     // C callers link against `maxabs`; zero wrapper thunk!

// Direct newLISP FFI callback in ~15 lines with NO libffi:
// function pointers carry real addresses and explicit calling conventions
pub define register_lisp_cb(cb define(i64, *u8) i64) {
    let raw_addr usize := cb as usize;   // explicit, auditable view event
    install_callback(raw_addr);
}
```

## §11.5

Because `.facet.iface` is a persisted, machine-readable build artifact rather than a transient compiler pass, four tools fall straight out of it:
1. **C header emission:** The compiler generates `.h` headers for C consumers directly from `.facet.iface` (using `facet_*` prefixes to avoid POSIX `*_t` collisions, emitting `_Static_assert` checks on `sizeof` and `offsetof` for every struct, unit comments, and rescale/rounding C helpers):
   ```c
   /* Auto-generated from libnet.a (.facet.iface sha256:9a41e0c2): DO NOT EDIT */
   typedef struct facet_packet_header {
       uint8_t  version;
       uint8_t  flags;
       uint16_t length;   /* wire: u16 be */
   } facet_packet_header;
   _Static_assert(sizeof(facet_packet_header) == 4, "ABI size mismatch");
   _Static_assert(offsetof(facet_packet_header, length) == 2, "ABI offset mismatch");
   ```
2. **`c4 explain fn foo`:** Queries the persisted artifact to print exact parameter registers, stack slots, `sret` buffers, callee-saved registers, frame offsets, explicit padding bytes, which psABI rule fired, DCE regions, and combinator fusion results:
   ```text
   $ c4 explain fn parse_packet
   symbol:    parse_packet  (extern "C", SysV AMD64 psABI)
   src-hash:  0x9a41e0c2   abi-hash: 0x3b77d410
   params:    raw    ([]u8)  -> rdi (ptr), rsi (len)   [SysV 16-byte INTEGER pair]
              limit  (usize) -> rdx
   return:    ParseResult    -> sret hidden pointer in rcx (size 24B, align 8B, 2B pad @ +2)
   clobbers:  rax rcx rdx rsi rdi r8-r11
   dual-body: .text.facet.parse_packet (returns 24B in rax/rdx/r8; static callers only)
   ```
3. **`c4 abi-diff old new`:** Diffs two compiled binaries directly from first-class ABI metadata rather than guessing from stripped DWARF:
   ```text
   $ c4 abi-diff libnet-1.0.a libnet-1.1.a
   struct inode (pub opaque):
     src-hash: UNCHANGED (0x44c19002) -> zero client source edits required
     abi-hash: CHANGED   (0x1102a8f0 -> 0x88ef3019): sizeof 64B -> 72B (+8B private tail)
     action:   recompile static clients; bump SONAME for shared libraries
   ```
4. **Inverse ABI-to-C4 tool and pluggable DWARF foreign-`.o` extractor:** Generates C4 declarations matching an unheadered C or Fortran/LAPACK library, feeding foreign object files into the exact same interface machinery.

And notice what we just built. Once the compiler knows, persists, and exposes the exact memory address, byte layout, register assignment, calling convention, and callee-saved set of every variable and function in the program, **crossing from C4 down to raw CPU instructions stops being a blind leap over a brick wall.** The ABI metadata of this chapter is the exact foundation that makes Chapter 12's cooperative inline assembly possible.

<!-- web-nav-bot -->
---

[← Chapter 10](10-comptime-fexprs.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 12 →](12-inline-asm.html)
<!-- /web-nav-bot -->
