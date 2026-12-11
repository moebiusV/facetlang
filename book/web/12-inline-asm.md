<!-- web-nav-top -->
[← Chapter 11](11-abi-linkage.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 13 →](13-modules-concurrency-debug.html)

---
<!-- /web-nav-top -->

# Chapter 12

*Seguing directly from Chapter 11: once the ABI, register slots, and layouts are first-class compiler facts, inline assembly stops being a blind string literal.*

## §12.1

Every systems programmer who has written GCC extended inline assembly knows the misery of C's representation floor. You stuff instructions into quoted string literals that the compiler cannot parse, cannot format, and cannot analyze. Then you hand-maintain a cryptic constraint string listing every input, output, and clobbered register. Forget one register or one `"memory"` clobber, and the code passes every `-O0` test and silently corrupts state under `-O2`:

```c
// GCC C: quoted string black box + cryptic manual constraints; miss one clobber -> -O2 bug
uint64_t cycle_count(void) {
    uint32_t lo, hi;
    __asm__ volatile ("rdtsc" : "=a"(lo), "=d"(hi) : : "cc");
    return ((uint64_t)hi << 32) | lo;
}
```

GCC built that brick wall because C treated assembly as opaque text. In Chapter 11, C4 already made the entire ABI transparent: exact struct layouts, byte offsets, register conventions, and callee effect signatures are first-class compiler data. Chapter 12 uses that exact same infrastructure to tear down the brick wall and build a **cooperative semantic assembler** straight into the language.

## §12.2

Inline assembly in C4 is architecture-tagged, accepts ISA (Instruction Set Architecture, the CPU's native instruction family) feature extensions (`avx2`, `sse4_2`, `crc`, `zbb`), and requires a portable `else` fallback when targeting multiple platforms. If no `asm (arch)` block matches the build target and no `else` fallback exists, compilation fails loudly instead of silently emitting broken code.

### Multi-Architecture Hardware Timestamp Counter
```c4
pub define cycle_count() u64 {
    asm (x86_64) {
        rdtsc;
        shl rdx, 32;
        or  rax, rdx;
    }
    asm (aarch64) {
        mrs x0, cntvct_el0;
    }
    asm (riscv64) {
        rdcycle a0;
    }
    else {
        return soft_counter();
    }
}
```

### Multi-Architecture Hardware CRC32C With ISA Extension Dispatch
Notice how ISA feature tags (`x86_64 sse4_2`, `aarch64 crc`) compose cleanly with a portable C4 table-free fallback:

```c4
pub define crc32c_u64(crc u32, word u64) u32 {
    asm (x86_64 sse4_2) {
        mov   eax, [crc];
        crc32 rax, [word];
        mov   [crc], eax;
    }
    asm (aarch64 crc) {
        ldr    w0, [crc];
        ldr    x1, [word];
        crc32cx w0, w0, x1;
        str    w0, [crc];
    }
    else {
        var acc u32 := crc &| (word as u32);
        for (var i u32 := 0; i < 64; i += 1) {
            let lsb u32 := acc & 1;
            acc := (acc >> 1) &| (0x82F63B78 * lsb);
        }
        return acc;
    }
    return crc;
}
```

Because `asm (arch) { ... }` is a structured block rather than a string literal, code formatters, linters, and syntax highlighters understand it directly.

## §12.3

Inside an `asm` block, two simple rules replace GCC's entire constraint mini-language:

1. **Names are addresses:** A bare C4 variable name (`crc`, `buf`, `hi`) refers directly to its address; a function name refers directly to its entry point; CPU registers are named directly (`mov [hi], edx`). There is no `%0`, `%1`, `"=r"`, or `"+m"` translation puzzle.
2. **Effects and clobbers are inferred from opcode semantics:** Every compiler backend already carries a machine-readable instruction semantics table (the same tables LLVM TableGen or a native assembler uses for scheduling and register allocation). C4 exposes that opcode model to the `asm` front end, so the compiler automatically infers every register read, register written, CPU flag modified, memory barrier, trap, and control transfer straight from the instructions themselves.

Compare swapping two 64-bit words and accumulating a carry in GCC vs. C4:

```c4
// C4: names are addresses; flags, rax, rdx, and memory writes are inferred automatically
pub define add128(lo @u64, hi @u64, add_lo u64, add_hi u64) {
    asm (x86_64) {
        mov rax, [add_lo];
        mov rdx, [add_hi];
        add [lo], rax;       // compiler sees read+write of *lo AND carry flag CF written
        adc [hi], rdx;       // compiler sees CF read + read+write of *hi
    }
    asm (aarch64) {
        ldr  x0, [lo];
        ldr  x1, [hi];
        ldr  x2, [add_lo];
        ldr  x3, [add_hi];
        adds x0, x0, x2;     // sets NZCV carry flag
        adc  x1, x1, x3;     // consumes carry flag
        str  x0, [lo];
        str  x1, [hi];
    }
    else {
        let old u64 := !lo;
        lo := old + add_lo;
        let carry u64 := if !lo < old then 1 else 0;
        hi := !hi + add_hi + carry;
    }
}
```

You never hand-list `"rax", "rdx", "cc", "memory"` because the compiler already knows what `add`, `adc`, `adds`, and stores touch.

## §12.4

Three everyday mechanisms make real low-level routines comfortable to write while preserving exact instruction control:

### 1. Symbolic Scratch Registers (`%scratch0`, `%scratch1`)
You can mix explicit architectural registers with symbolic scratch registers inside the same block. The register allocator binds `%scratch0` to any free register and records it in the inferred clobber set automatically:

```c4
const STRIDE is 8;

pub define scale_store(dst @u64, val u64) {
    asm (x86_64) {
        mov %scratch0, [val];
        imul %scratch0, %scratch0, (STRIDE * 4 + 1);  // comptime immediate folded to 33
        mov [dst], %scratch0;
    }
    asm (aarch64) {
        ldr %scratch0, [val];
        mov %scratch1, #(STRIDE * 4 + 1);
        mul %scratch0, %scratch0, %scratch1;
        str %scratch0, [dst];
    }
    else {
        dst := val * (STRIDE * 4 + 1);
    }
}
```

### 2. Implicit Compile-Time Immediate Folding
Constant expressions such as `(STRIDE * 4 + 1)` fold implicitly in immediate operand positions; placing a runtime variable into an immediate-only slot produces an immediate compile error.

### 3. Calling Regular C4 or C Functions Straight From Inside `asm`
Because Chapter 11 persists every function's exact calling convention, register slots, and effect set inside `.facet.iface`, you can call a normal C4 or C function directly from inside an `asm` block. The compiler looks up the callee's ABI record and automatically unions the callee's effects and architecture caller-saved registers into the `asm` block's clobber set:

```c4
noinline define on_counter_wrap(tag u32, last_val u64) {
    log_wrap_event(tag, last_val);
}

pub define fast_tick(counter @u64, tag u32) u64 {
    asm (x86_64) {
        mov rax, [counter];
        add rax, 1;
        mov [counter], rax;
        jnc .done;                  // hot path: 4 instructions, zero spills
        mov edi, [tag];             // SysV AMD64 arg 1 from Chapter 11 ABI
        mov rsi, rax;               // SysV AMD64 arg 2
        call on_counter_wrap;       // compiler unions callee clobbers + caller-saved regs!
    .done:
    }
    asm (aarch64) {
        ldr  x0, [counter];
        adds x0, x0, #1;
        str  x0, [counter];
        b.cc .done;
        ldr  w0, [tag];             // AAPCS64 arg 1
        mov  x1, x0;                // AAPCS64 arg 2
        bl   on_counter_wrap;       // compiler unions AAPCS64 caller-saved x0-x18, lr!
    .done:
    }
    else {
        let next u64 := !counter + 1;
        counter := next;
        if (next = 0) {
            on_counter_wrap(tag, next);
        }
        return next;
    }
    return !counter;
}
```

Notice how cleanly Chapter 11 and Chapter 12 interlock: the hot path stays four straight instructions, and the cold path calls a normal C4 logger without a single manual clobber list or assembly-wrapper file.

## §12.5

Modern C compilers split hardware programming into two messy worlds: quoted `asm` strings on one side and thousands of compiler-magic intrinsic builtins (`_mm256_fmadd_ps`, `__atomic_fetch_add`) on the other.

C4 collapses that split completely. SIMD vectors and atomics are first-class types whose operations are readable standard-library `inline asm` functions that inline straight down to single instructions:

```c4
pub inline define fmadd8(a, b, c v8xf32) v8xf32 {
    asm (x86_64 avx2 fma) {
        vmovaps   ymm0, [a];
        vfmadd213ps ymm0, [b], [c];
        vmovaps   [a], ymm0;
    }
    asm (aarch64 neon) {
        ld1  {v0.4s, v1.4s}, [a];
        ld1  {v2.4s, v3.4s}, [b];
        ld1  {v4.4s, v5.4s}, [c];
        fmla v4.4s, v0.4s, v2.4s;
        fmla v5.4s, v1.4s, v3.4s;
        st1  {v4.4s, v5.4s}, [a];
    }
    else {
        for (var i usize := 0; i < 8; i += 1) {
            a[i] := a[i] * b[i] + c[i];
        }
    }
    return a;
}

pub inline define atomic_add_u32(ptr @atomic u32 seq_cst, delta u32) u32 {
    asm (x86_64) {
        mov  eax, [delta];
        lock xadd [ptr], eax;
        mov  [delta], eax;
    }
    asm (aarch64 lse) {
        ldr     w1, [delta];
        ldaddal w1, w0, [ptr];
        str     w0, [delta];
    }
    asm (riscv64) {
        lw           t0, [delta];
        amoadd.w.aqrl t1, t0, [ptr];
        sw           t1, [delta];
    }
    else {
        return soft_atomic_add(ptr, delta);
    }
    return delta;
}
```

Finally, for instructions whose side effects go beyond what the opcode table alone can see (kernel syscalls, hypercalls, DMA (Direct Memory Access, hardware devices writing directly to RAM) doorbells, or opaquely computed pointer arithmetic), C4 provides an **additive-only `clobbers` escape hatch**:

```c4
// Syscall: kernel clobbers rcx, r11, and potentially arbitrary memory
pub define linux_write(fd i32, buf *u8, len usize) isize {
    var ret isize := 0;
    asm (x86_64) clobbers (rcx, r11, memory) {
        mov rax, 1;          // SYS_write
        mov edi, [fd];
        mov rsi, [buf];
        mov rdx, [len];
        syscall;
        mov [ret], rax;
    }
    asm (aarch64) clobbers (memory) {
        mov x8, #64;         // SYS_write
        ldr w0, [fd];
        ldr x1, [buf];
        ldr x2, [len];
        svc #0;
        str x0, [ret];
    }
    else {
        return posix_write(fd, buf, len);
    }
    return ret;
}
```

Two strict rules protect that escape hatch:
- **Additive only:** You may enlarge the inferred clobber set, never shrink it. Attempting to omit a register that the opcode semantics model proves is modified is a hard compile error.
- **View-borrow narrowing:** When opaquely computed pointer math forces the compiler to assume a conservative full-memory clobber, attaching an explicit linear view borrow over the target slice narrows the memory effect right back to that buffer.

<!-- web-nav-bot -->
---

[← Chapter 11](11-abi-linkage.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 13 →](13-modules-concurrency-debug.html)
<!-- /web-nav-bot -->
