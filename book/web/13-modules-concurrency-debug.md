<!-- web-nav-top -->
[← Chapter 12](12-inline-asm.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Afterword: From Chronicle to Compiler →](14-afterword.html)

---
<!-- /web-nav-top -->

# Chapter 13

*Warts solved: Textual `#include` and header guards (Wart #4), overloaded `volatile` and fragile reentrancy (Wart #12), and spooky action at a distance.*

A systems language does not live inside one source file. Real programs span dozens of modules, link against Fortran/LAPACK and C libraries, run across multiple cores and signal handlers, and get debugged at two in the morning when an unexpected write corrupts shared state. Chapter 13 ties together C4's module system, its whole-program optimization signatures, its concurrency axis, and its compiler-persisted debuggability.

## §13.1

C4 replaces `#include`, header guards, and repeated header parsing with a clean **C-like module system** synthesizing the proven ideas of Modula-2, Ada, and SML (originally prototyped in our February 2026 newLISP module paper and refined in September 2026):

```c4
module ht : bdev;                              // module decl + SML structural interface check
import buf;                                    // static dependency -> buf.xxx
import tty is dev.tty;                         // alias + Ada-style dotted child hierarchy
use buf { struct buf, B_READ, B_ERROR };       // explicit unqualified list (NO wildcards)
const NBUF is param.NBUF;                      // renaming via is

pub struct buf { ... };                        // transparent: layout + fields exported
pub opaque struct inode { ... };               // Ada private: layout exported, fields hidden
pub struct file;                               // incomplete: pointer-only

module dir(const DIRSIZ is 14);                // parameterized module (Ada generic package)
import bigdir is dir(DIRSIZ is 255);           // deduplicated instance with own interface hash
```

Five discipline rules keep builds fast and predictable:
1. **Private by default, `pub` opt-out:** Mapped 1:1 to ELF `LOCAL` vs. `GLOBAL` symbol visibility.
2. **Three-level Ada opacity:** `pub struct` exports fields and layout; `pub opaque struct` exports size and alignment (so callers can stack-allocate and pass by value!) while hiding internal fields; `pub struct name;` is pointer-only.
3. **Two-phase cycle rule (Modula-2):** Cycles between module *implementations* are legal (Phase 1 extracts interfaces from declarations alone; Phase 2 compiles bodies); cycles between *interfaces* (such as cyclic struct sizes) are fatal.
4. **No hidden module initialization (`Pure`/`Preelaborate`):** File-scope initializers must be constant or link-time expressions, eliminating C++'s static initialization order fiasco.
5. **Headerless binary import and LSP (Language Server Protocol, powering IDE autocomplete and go-to-definition) single-pass guarantee:** Logical module names resolve along a flat search path trying standalone interface, then `.a`, then `.so` (with explicit link-name clauses on `pub` for V7 8-character `a.out` symbols or Fortran trailing underscores). Module-level `compile_if` branches must export identical interfaces, guaranteeing single-pass name resolution for language servers.

## §13.2

Fortran, COBOL, Ada, and Dennis Ritchie's PDP-11 compiler each beat modern C on specific workloads because their signatures communicate aliasing, purity, and stride facts that C's pointer model threw away. C4 exposes every one of those contracts directly in the signature and persists them inside `.facet.iface`, giving **whole-program optimization across `.a` archives without LTO (Link-Time Optimization, re-optimizing all object files together during linking)**:

- **Stride distinct from extent (`LDA`, Fortran/LAPACK's Leading Dimension of Array: the row-to-row step in memory):** Shaped arrays and matrices separate logical extent from memory stride, making submatrix views and cache tiling first-class while matching Fortran 2018's `CFI_cdesc_t` descriptor directly for zero-overhead LAPACK calls.
- **LAPACK storage formats on the layout axis:** `full`, `packed`, `band`, `tridiagonal`, and `UPLO` live in the type.
- **Same-type parameter disjointness:** Checkable at call boundaries (unlike C's unchecked `restrict` UB trap).
- **Parameter modes (`in`, `out`, `inout`):** Avoid raw pointers for out-parameters, clarify data flow for the optimizer, and prepare cleanly for a future SPARK/Why3 proof layer.
- **Compiler-verified `pure`, `Global => null`, and `Nonblocking`:** Checked against the function body, licensing CSE (Common Subexpression Elimination, computing a repeated pure expression once and reusing it), loop hoisting, and reordering safely.
- **Cross-module `aliased`:** Following Ada, taking `@x` on a local requires declaring it `aliased`, giving every non-escaping local free register promotion and SROA (Scalar Replacement of Aggregates, splitting a local struct's fields directly into CPU registers).
- **Fixed-trip-count loops, Ada RM 11.6 check-reordering permission, and address representation clauses.**

```c4
// LAPACK-compatible matrix multiply: stride (LDA) distinct from extent,
// verified `pure`, `in`/`inout` modes, and disjoint slices persisted in `.facet.iface`!
pub pure define dgemm_kernel(
    in    alpha f64,
    in    a     matrix[m, k](f64) col_major stride(lda),
    in    b     matrix[k, n](f64) col_major stride(ldb),
    in    beta  f64,
    inout c     matrix[m, n](f64) col_major stride(ldc)
) where disjoint(a, b, c) {
    ...
}
```

## §13.3

C waited thirty-eight years for a memory model, leaving `errno`, `strtok`, `fork`+threads, and `volatile` as permanent reentrancy hazards. C4 addresses SMP (Symmetric Multiprocessing, multi-core shared-memory CPUs) concurrency cleanly from day one via **Axis 5 (`sync` / sharedness)**:
1. **`local` (default, thread-private), `shared` (requires synchronization), `atomic`, and `mmio`** sit explicitly on the type.
2. **Memory ordering lives in the type:** `atomic u32 relaxed`, `atomic u32 acquire`, `atomic u32 release`, `atomic u64 seq_cst` (C11/C++11 memory model built in).
3. **`Send` and `Share`** auto-derived markers track what may safely move or alias across threads.
4. **Cross-thread view exclusivity** extends Chapter 6's linear view suspension across threads.
5. **Context-safety attributes and reentrancy-by-declaration:** Functions are reentrant by default unless their signature declares shared state; `signal_safe`, `interrupt_safe`, and `fork_safe` document and verify low-level handler safety.
6. **Structured concurrency:** Scoped task groups require an explicit detach to outlive their lexical scope.

```c4
// Lock-free SPSC (Single-Producer, Single-Consumer) ring buffer: memory orderings live right on the types
pub struct Ring(T, const N is usize) where T is Send {
    head atomic usize acquire;
    tail atomic usize release;
    buf  [N]T;
}

pub signal_safe define ring_try_push(r @shared Ring(u64, 1024), v u64) bool {
    let t usize := r.tail;
    let next usize := (t + 1) & 1023;
    if (next = r.head) { return false; }   // acquire load from r.head
    r.buf[t] := v;
    r.tail   := next;                      // release store to r.tail
    return true;
}
```

## §13.4

Finally, C4 delivers on both halves of transparency: runtime reflection and whole-codebase debuggability.

- **Per-type reflection (`intrinsic.typeinfo(T)`):** Zero-cost compile-time struct exposing name, width, layout, field offsets, byte order, predicates, and mobility. At runtime, a static per-type red-black tree is linked by default (cost scales with distinct *types*, never per instance; opt out via `-fno-reflect` or per-module `noreflect`), alongside opt-in vtable (virtual method table, a table of function pointers for runtime dynamic dispatch) erasure (`let a dyn := erase(port);`).
- **Compiler-persisted codebase graph queries (Principle 6: *Debuggable, Not Preventive*):** Instead of throwing away its call graph and data-flow graph after codegen, the compiler maintains an incremental on-disk index queryable from the IDE, debugger, REPL, and compile-time reflection:
  - `intrinsic.callers(fn)` and `intrinsic.callees(fn)` for transitive call edges.
  - `intrinsic.readers(global)` and `intrinsic.writers(global)` for every access to ambient state anywhere in the program.
  - `intrinsic.effects(fn)` for the full transitive effect closure (I/O, allocation, syscalls, shared-state writes).
  - **Warn-not-forbid annotations** that surface ambient dependencies at call sites without rejecting compilation.

```text
$ c4 graph writers global_clock_offset
  src/ntp.c4:142    ntp_slew_step()        [direct write, shared atomic]
  src/boot.c4:38    init_timebase()        [direct write, boot-only]

$ c4 graph effects parse_packet
  alloc:   arena(pkt_arena)
  globals: read(packet_stats)
  syscalls: none
  signal_safe: true
```

You keep full authority over the machine, and you can trace every single incoming edge of the graph in one query.

<!-- web-nav-bot -->
---

[← Chapter 12](12-inline-asm.html) | [Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Afterword: From Chronicle to Compiler →](14-afterword.html)
<!-- /web-nav-bot -->
