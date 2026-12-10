# CLAUDE.md — Facet Repository Instructions

## Scope

This repository currently holds the **Facet language specification (`spec/`) and HyperBNF grammars (`grammars/`)** — modeled on `9Frank`. Do not add ad-hoc C transpilers, unrelated Unix/C corpora, or sprawling status notes here. Later phases will wire the parsed AST directly to LLVM and to HyperBNF's `languages/` pipeline.

## Authority & Precedence

1. **Governing rule:** Standard C (modern PCC dialect), modified to fit the Facet specification. Where the spec is silent, C wins; where the spec speaks, it wins.
2. **Canonical spec:** [`spec/facet-v4.md`](spec/facet-v4.md) is the **single authoritative specification**. [`spec/facet-chronicle-log.md`](spec/facet-chronicle-log.md) is the chronological provenance record. Do not treat retired snapshots in `spec/archive/` as authoritative.
3. **Roadmap:** `ROADMAP.md` is the single roadmap file — update it in place rather than creating extra TODO/plan markdown files.
4. **Grammars:** All parsers in this repository are generated from HBNF grammars in `grammars/` (`hbnf grammars/facet0.hbnf --backend=c`). Run `sh tests/check.sh` after any grammar change.
5. **License:** ISC (`LICENSE`).
