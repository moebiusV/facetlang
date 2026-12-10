# Brace Literals in Header Position: an Unstated Rule §3.4 Needs

**Status:** defect report against report v2. No implementation change proposed;
this is a gap in the specification.
**Affects:** §3.4 (aggregate and sum types, `if match` / `while match`), and any
future loop construct.
**Severity:** the construct §3.4 already specifies cannot be parsed
unambiguously as written.

---

## 1. The problem in one line

§3.4 specifies both `T { ... }` brace syntax and constructs where an
**unparenthesized expression is immediately followed by a brace-delimited
body**. Those two features collide, and the report does not say how.

---

## 2. Both halves are already in §3.4

Brace syntax for aggregates, in pattern position:

```
match packet {
    Packet { version: 4, payload }   => parse_v4(payload)
    Packet { version: 6, payload }   => parse_v6(payload)
}
```

And expression-then-body constructs, in the single-arm sugar:

```
if match Ok(fd) := open("config.toml") {
    use(fd)
}

while match Some(item) := queue.pop() {
    process(item)
}
```

In both of those, the scrutinee is an unparenthesized expression and the very
next token begins the body. If value construction mirrors the pattern syntax —
as it does in Rust, and as §3.4 gives no reason to doubt — then:

```
if match Some(x) := make_thing() { ... }     unambiguous: scrutinee ends in a call
if match Some(x) := Packet{v: 1} { ... }     AMBIGUOUS
```

In the second line, `{` after `Packet` may open a struct literal that belongs
to the scrutinee, or the body of the `if match`. Nothing in the grammar
decides it.

Note the pattern side is safe: patterns appear only in match arms and to the
left of `:=`, never in the position a body-brace could follow. **The
ambiguity is specifically about constructor literals in scrutinee or condition
position.**

---

## 3. This is not hypothetical — Go and Rust both hit it

Both languages have expression-then-brace-body constructs and brace literals,
and both were forced to add a restriction:

- **Go** forbids composite literals in the header of `if`, `for` and `switch`
  unless parenthesised. The spec carves this out explicitly.
- **Rust** has the same restriction and a dedicated diagnostic, *"struct
  literal not allowed here"*, which suggests wrapping in parentheses.

Neither considers it a feature. Both regard it as a wart they cannot remove
without breaking source compatibility. Facet is in the rare position of being
able to choose before anything is written.

---

## 4. Why this is coming up now

A four-slot loop form has been proposed in which the header slots are blocks:

```
for({a := 1; b := 10}; a < b < 100; {a++; b++}) { body }
for({init} test {iter}) { body }                  -- no separators needed
for {init} {test} {iter} {body}                   -- fully uniform
```

These are attractive because Facet has **no juxtaposition operator and `{` is
never a binary operator**, so an expression provably terminates where a `{`
begins. That was verified against a working expression parser: given
`a < b < 100 { c }`, the parser completes `(a < b) && (b < 100)` and stops
exactly at the brace.

That reasoning is sound *today*, and it stops being sound the moment a
constructor literal can end an expression. **The loop proposal does not create
the problem — §3.4 already has it — but it multiplies the positions where it
bites.**

---

## 5. Three resolutions

### 5.1 Restrict, as Go and Rust do

Forbid constructor literals in header position unless parenthesised.

- *For:* keeps `T { ... }` construction symmetric with `T { ... }` patterns,
  which is the reason both languages chose it.
- *Against:* a special case in the grammar, a diagnostic to write, and a rule
  every user eventually meets by surprise. Both prior languages regret it.

### 5.2 Require a distinguishing prefix on construction

Spell construction `(T){ ... }` — C's compound-literal shape — while patterns
keep `T { ... }`.

- *For:* the ambiguity becomes **unrepresentable** rather than restricted. No
  special case, no diagnostic, no surprise. The leading `(` also makes the
  construction visible at a glance, which suits a language whose founding law
  is that facts should be knowable by looking. It is already standard C, so
  the C lowering is the identity.
- *Against:* constructors and patterns no longer look identical, which is a
  real ergonomic and teaching cost.

### 5.3 Require parentheses around every header

Make the header of `if match`, `while match` and any loop parenthesised, as C
does, so a brace can only ever be a body.

- *For:* one uniform rule, no restriction on literals anywhere.
- *Against:* gives up the paren-free style §3.4 has already adopted, and the
  §4 loop proposals above are motivated partly by removing that punctuation.

---

## 6. Recommendation

**§5.2**, on the grounds that it is the only option that removes the ambiguity
instead of legislating around it. Facet's stated principle in §4.11 — *"no
silent grouping where reasonable readers disagree"* — argues for making the
bad parse unconstructable rather than diagnosable, which is exactly what §5.2
does and §5.1 does not.

If §5.1 is chosen instead, the restriction must be written into §3.4 rather
than left to the implementation, because it changes what is legal Facet and
not merely what a parser accepts.

---

## 7. What is being asked of the spec

1. **§3.4 — state the rule.** As written, `if match Some(x) := Packet{v: 1} {`
   has no defined parse. This is a defect regardless of what happens to the
   loop proposals.
2. **§3.4 — say whether construction mirrors pattern syntax.** The report shows
   `Packet { version: 4, payload }` as a *pattern* and never shows a
   constructor. If constructors are spelled differently, §5.2 may already be
   the intended design and only needs to be written down.
3. **Decide before any loop construct is specified**, since a paren-free loop
   header depends on the answer. §6.1 of the grammar handoff notes Facet has no
   loop construct at all yet, so the ordering is fortunate: this can be settled
   first.
