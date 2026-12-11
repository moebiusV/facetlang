<!-- web-nav-top -->
[Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 1 →](01-twelve-warts.html)

---
<!-- /web-nav-top -->

# Introduction: Where Did the Fun and Power Go?

If you wrote C in the 1970s or 1980s, you remember why people fell in love with it. C was a portable assembler. You looked at a struct, and you knew the byte offsets. You looked at an integer, and you knew which register (a tiny, ultra-fast storage slot inside the CPU) held it. You wrote a tight loop over a wire buffer or laid two interpretations over the same packet header, and the compiler translated what you wrote into machine instructions without second-guessing your motives. There was no runtime nanny standing between you and the CPU, no stop-the-world garbage collector (GC) stalling at the wrong millisecond, and no forty-line wall of template error noise when a single line went wrong. You had direct contact with the machine, and that direct contact is what made systems programming both powerful and fun.

Somewhere over the past thirty years, both the fun and the power got hollowed out from two opposite directions.

From one direction, C itself broke its own contract without ever holding a vote. The original contract of C was plain and honest: *the machine does whatever the machine does.* If two signed integers overflowed on a two's-complement CPU (the standard binary encoding where negative numbers flip all bits and add 1), they wrapped. If you wrote one member of a union and read another, you read the bytes back out. If you dereferenced an unaligned address, the hardware either fetched the word (the CPU's native 4- or 8-byte memory chunk) or raised a bus fault. Modern optimizing compilers quietly inverted that contract into *the optimizer does whatever the optimizer wants.* Signed overflow became a license to delete your bounds check. Strict aliasing (the rule letting a compiler assume pointers of different types never refer to the same memory) turned classic zero-copy buffer reinterpretation into silent miscompilation. A null check placed after a speculative load vanished completely because the optimizer proved to itself that the pointer could never have been null. C kept every single 1972 footgun in its surface syntax while stripping away the straightforward hardware honesty that had made those footguns worth tolerating.

From the other direction, the modern successors offered a different bargain: *we will save you from yourself, provided you surrender control.* D fixed ten of C's twelve classic warts cleanly, then wired a garbage collector into the center of its standard library, shutting itself out of hard real-time and bare-metal systems. Rust delivered memory safety without a GC, at the cost of a borrow checker that turns ordinary systems structures (intrusive lists, arena graphs, raw hardware overlays) into a running battle with lifetime annotations and `unsafe` undefined behavior (UB: situations where the language standard sets no rules at all, freeing compilers to assume they never happen and optimize away surrounding code) rules that are even less forgiving than C's. Haskell, and lately even Zig's capability-threaded `Io`, moved toward threading every ambient effect through function parameters until a simple market-data loop drags fourteen plumbing arguments down the call stack.

The language-design mainstream spent three decades optimizing for *making bad things impossible*, and paid for it by making many useful, ordinary systems patterns awkward or forbidden.

This book documents a different path. The research effort behind it started under the working name **Project Facet** (bits are a fixed crystal; every typed view is a facet on those bits). The language that emerged from that work is **C4**: explosively powerful, directly descended from standard C, and built to give you back your portable assembler.

C4 starts from a simple premise: **keep the power, fix the warts, and refuse to surrender either the machine or your ergonomics.**

- Every fact about physical representation (bit width, byte order, alignment, overflow policy, rounding mode, storage location) belongs in the type, knowable on demand without forcing noise onto every line.
- The operator precedence ladder is rebuilt from first principles so expressions like `status & READY = READY`, `1 << 4 + 1`, and `0 <= idx < len` mean what every human being thinks they mean.
- Early C's zero-copy overlays return inside a disciplined `tunion` with optional `layout` clauses, shared headers, and linear `as` views, without bringing back silent wrong-face reads or strict-aliasing UB.
- The compiled binary carries its own interface metadata, and that same calling-convention and register knowledge segues straight into cooperative inline assembly where names are addresses and clobbers (the CPU registers and flags an instruction overwrites) are inferred.
- When you want to read a global, grab the kernel clock from a signal handler, or write a log line without threading an `Io` capability through forty callers, C4 lets you do it, and hands you a compiler-persisted codebase graph showing every caller, reader, and writer across the entire program so nothing is ever hidden.

This book is drawn from the complete design chronicle of Project Facet (May 2025 through December 2026): the historical Unix compiler forensics, the C warts audit, the precedence debates, the dead ends, and the settled solutions. Chapter 1 begins where C4 itself began: with the twelve warts of C.

<!-- web-nav-bot -->
---

[Contents](./) | [PDF](../the-design-of-c4.pdf) | [Repo Home](../../) | [Chapter 1 →](01-twelve-warts.html)
<!-- /web-nav-bot -->
