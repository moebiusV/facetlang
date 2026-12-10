<!-- web-nav-top -->
[← Chapter 11](11-abi-linkage.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 13 →](13-modules-concurrency-debug.html)

---
<!-- /web-nav-top -->

# Chapter 12

*Seguing directly from Chapter 11: once the ABI, register slots, and layouts are first-class compiler facts, inline assembly stops being a blind string literal.*

## §12.1

Every systems programmer who has written GCC extended inline assembly (`__asm__ volatile ("..." : "=r"(out) : "r"(in), "m"(*ptr) : "rax", "rdx", "memory")`) knows the misery of C's representation floor. You write instructions inside quoted string literals that the compiler cannot parse, cannot format, and cannot understand. Then you hand-maintain a cryptic constraint string telling the compiler which registers you clobbered. Forget one register or one `"memory"` barrier, and the program passes every debug test and corrupts state under `-O2`.

GCC had to build a brick wall around `asm` because C's compiler treated assembly as an opaque text paste. Compare reading the x86-64 timestamp counter in GCC vs. C4:

```c
// GCC C: quoted string black box + cryptic manual constraints; miss one clobber -> -O2 bug
uint64_t cycle_count(void) {
    uint32_t lo, hi;
    __asm__ volatile ("rdtsc" : "=a"(lo), "=d"(hi) : : "cc");
    return ((uint64_t)hi << 32) | lo;
}
```

In Chapter 11, C4 already made the entire ABI transparent: exact struct layouts, byte offsets, register conventions, and callee effect signatures are first-class compiler data. Chapter 12 uses that exact same infrastructure to tear down the brick wall and build a **cooperative semantic assembler** right into the language.

## §12.2

Inline assembly in C4 is architecture-tagged and requires a portable fallback when targeting multiple platforms:

```c4
pub define cycle_count() u64 {
    asm (x86_64)  {
        rdtsc;
        shl rdx, 32;
        or  rax, rdx;
    }
    asm (aarch64) {
        mrs x0, cntvct_el0;
    }
    else {
        return soft_counter();
    }
}
```

Blocks accept optional ISA extensions (`asm (x86_64 avx)`), compose cleanly with `compile_if`, and are structured syntax blocks rather than raw strings, so code formatters and syntax tools handle them natively. If no `asm (arch)` block matches the build target and no `else` fallback is provided, compilation fails loudly instead of silently emitting broken code.

## §12.3

Inside an `asm` block, two simple rules replace GCC's entire constraint mini-language:

1. **Names are addresses:** Writing a bare C4 variable name (`hi`, `buf`) refers directly to its address; writing a function name refers directly to its entry point; CPU registers are named directly (`mov [hi], edx`). There is no `%0`, `%1`, `"=r"`, or `"+m"` translation puzzle.
2. **Effects and clobbers are inferred from opcode semantics:** The compiler backend already contains a machine-readable description of every instruction on the target CPU (the same tables LLVM TableGen or a native assembler uses for scheduling and register allocation). C4 exposes that opcode semantics model to the `asm` front end, so the compiler automatically infers every register read, every register written, every flag modified, every memory barrier, every trap, and every control transfer directly from the instructions you wrote.

You never manually list `"rax", "rdx", "cc"` after `rdtsc` because the compiler already knows what `rdtsc` writes.

## §12.4

Three everyday conveniences make real low-level code clean to write without giving up instruction-level control:
- **Symbolic scratch registers (`%scratch0`, `%scratch1`):** You can mix explicit named registers with symbolic scratch registers in the same block. The register allocator binds `%scratch0` to a free physical register and adds it automatically to the inferred clobber set.
- **Implicit compile-time immediate folding:** Expressions like `mov eax, (N * 4 + 1)` fold implicitly at compile time; placing a runtime value in an immediate-only operand slot is caught as a compile error.
- **Regular function calls inside `asm`:** Calling a C4 or C function from inside an `asm` block reads the callee's exact ABI record from Chapter 11 (`.facet.iface`), propagating the callee's effect signature and the architecture's caller-saved register set straight into the block's inferred clobbers automatically.

## §12.5

Modern C compilers split low-level programming into two ugly worlds: inline `asm` strings on one side and thousands of compiler-magic intrinsic builtins (`_mm256_fmadd_ps`, `__atomic_fetch_add`) on the other.

C4 collapses that split completely. SIMD vectors (`v8xf32`) and atomic primitives are first-class types whose operations are written as ordinary, readable standard-library `inline` `asm` functions that inline straight down to single machine instructions. No magic compiler builtins are needed to understand how a vector operation compiles.

Finally, for the rare cases where an instruction touches state the opcode model cannot fully predict (such as a custom kernel hypercall, an opaque computed pointer, or an external DMA device), C4 provides an **additive-only `clobbers` escape hatch**:
- You may enlarge the inferred effect set (`clobbers (memory, r11)`).
- You may **never** shrink it: under-declaring any register or effect that the opcode model proves is modified is a hard compile error.
- For opaquely computed pointer arithmetic (which conservatively widens to a full memory clobber), you can narrow the effect back down cleanly by attaching an explicit view borrow to the block.

<!-- web-nav-bot -->
---

[← Chapter 11](11-abi-linkage.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 13 →](13-modules-concurrency-debug.html)
<!-- /web-nav-bot -->
