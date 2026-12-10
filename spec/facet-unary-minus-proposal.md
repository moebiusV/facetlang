# Unary Minus: Proposed Amendment to §4.1, §4.11 and §4.12

**Status:** proposal, with a working implementation and empirical results.
**Affects:** design report §4.1 (the ladder), §4.11 (no silent grouping),
§4.12 (unary operators as binaries with an implicit identity).
**Prepared from:** report v2, plus measurements taken against a working
Facet expression front end (`faceparser/`) that implements the §4 ladder.

---

## 1. Summary of the proposal

**Move unary `-` and `+` up to bind tighter than every binary operator, with
the other unaries, and delete §4.7's exception for them.** The reading is
function application: `-x` is `neg(x)`.

```
    -a^3      is   neg(a)^3     =  (-a)^3
    -(a^3)    is   neg(a^3)     =  -(a^3)
    -3^2      is   9
    -(3^2)    is   -9
    -a >> b   is   (-a) >> b               agrees with C
```

The parentheses do exactly the work they already do for any function call,
so there is nothing new to learn. Nothing depends on whitespace.

**This is a simplification of the spec, not an addition to it.** §4.7 states
that *"Unary operators all bind tighter than everything binary, as in every
language: bitwise complement `~`, logical negation `not`, the address-of
operator `@`, and the dereference operator `!`"* — and then has to add
*"Arithmetic `-` and `+` are conspicuously absent from this list."* This
proposal removes that carve-out. All six unary operators behave alike.

The change originates in a defect (§2), is scoped by measurement (§3), and
incidentally exposes a separate error in §4.1's justification (§4). §6.3
gives the positive argument; §5.3 records a whitespace-based alternative
that was implemented, tested, and set aside in favour of this one.

---

## 2. What prompted it: `-a >> b`

Under report v2, unary minus sits at the additive tier, so `-a >> b` groups
as `-(a >> b)` because shift binds tighter. C groups the same text as
`(-a) >> b`. These give different answers:

```
a = 7, b = 1

    Facet   -(7 >> 1)   =  -3
    C       (-7) >> 1   =  -4
```

Unlike `-2^2`, **there is no mathematical convention backing Facet's
reading here**, because mathematics has no shift operator. The §4.12
argument — that Python, Java, C++, Fortran, Julia, Lua and Wolfram all give
`-3^2 = -9` — has no analogue for `>>`. Every one of those languages, and C,
gives `(-a) >> b`. Facet would be alone, silently, with no authority to cite.

---

## 3. How large is the problem? Exactly one operator

Only operators binding **tighter than the additive tier** can capture an
operand away from a spaced unary minus. Everything at or below that tier
(`+`, `-`, `&`, `&|`, `|`, comparison, `and`/`xor`/`or`) already binds
looser, so unary minus takes its operand first in both languages and no
divergence is possible.

That leaves six operators. Tested exhaustively over
`a ∈ {±1, ±3, ±6, ±7, ±255}`, `b ∈ {1,2,3,4}`, comparing `-(a op b)`
against `(-a) op b`:

| Operator | Tier | Result |
|---|---|---|
| `*` | 11 | **agree everywhere** — negation distributes over multiplication |
| `/` | 11 | **agree everywhere** — C truncates toward zero, so sign factors out |
| `%` | 11 | **agree everywhere** |
| `<<` | 12 | **agree everywhere** — left shift is exact multiplication by 2ⁿ |
| `>>` | 12 | **DIVERGES** — first at `a=7, b=1`: `-3` vs `-4` |
| `^` | 13 | diverges — but this is the *intended* math convention (`-3^2 = -9`) |

**`>>` is the sole unintended divergence in the entire operator set.** The
problem is not the placement of unary minus in general; it is one operator.

---

## 4. A separate defect this exposes in §4.1

§4.1 justifies seating shift at the exponent tier on this ground:

> *"A shift is exponentiation too: `x << n` is `x * 2^n` and `x >> n` is
> `x / 2^n`, multiplication or division by a power of two."*

**The claim about `>>` is false for negative operands.** Arithmetic right
shift rounds toward −∞; division rounds toward zero.

```
    (-7) >> 1  =  -4        (floor)
    (-7) /  2  =  -3        (truncate)
```

`<<` has no such problem, because multiplication is exact. So the gradient
argument holds for `<<` and holds for `>>` only on non-negative values.

This is worth a sentence in §4.1 regardless of what happens to the unary
minus question — the ladder's central justification currently overstates
itself, and `>>` diverging from every other operator in §3 above is a direct
consequence of it.

If the spec would rather remove the exception than document it, the
alternatives are: define `>>` as truncating division by 2ⁿ (which costs the
one-instruction mapping §4.10 asks for), split arithmetic from logical shift
into distinct spellings, or restrict `>>` to unsigned operands where floor
and truncate coincide.

---

## 5. The proposed rule, precisely

One rule, replacing §4.12's tier placement:

> A prefix `-` or `+` applies to the operand that follows it and nothing
> more, binding tighter than every binary operator — identically to `~`,
> `not`, `@` and `!`.

Position still decides fixity, as it always did: a sign following a complete
operand is infix. So `a - b`, `a-b` and `a -b` are all subtraction, and
`x-3` and `x - 3` remain identical. **§4.12's objection to
whitespace-sensitive parsing is satisfied trivially, because nothing here is
whitespace-sensitive.**

What §4.12 loses is its role as the *justification for placement*. The
implicit-identity account — `-x` is `0 - x`, `~x` is `all-ones ⊕ x` —
survives intact as a description of what the operators MEAN. It simply stops
determining where they bind. That separation is worth making explicitly,
because the identity was never a rewrite a parser could perform: `a ^ - 3 * b`
does not become `a ^ 0 - 3 * b`, which is a different expression entirely.
§4.12 already concedes as much when it calls the desugarings *"not competing
definitions but redundant proofs"* — proofs are semantics, not grammar.

### 5.1 Why fixity ordering matters: it answers §4.12's own objection

§4.12 already rejected whitespace-sensitivity, and was right to, on the
grounds it gave:

> *"Facet's numeric literals go the other way — `-3` is always two tokens
> (unary `-` and literal `3`), not an atomic negative-three literal —
> because otherwise `x-3` and `x - 3` would parse differently, which is
> worse than the small inelegance of deriving negative values through the
> operator."*

That objection is fatal to the design §4.12 considered — an *atomic negative
literal* — because `x-3` would then lex as `x` followed by `-3`, two
adjacent operands. **It does not apply to this proposal**, because rule 1
runs first: in `x-3` the sign follows a complete operand, so it is infix
before adjacency is ever consulted. Verified:

```
    a - b   ->  a - b            x - 3   ->  x - 3
    a-b     ->  a - b            x-3     ->  x - 3
    a -b    ->  a - b
```

All five parse identically. The proposal is compatible with the reasoning
§4.12 used to reject its predecessor.

### 5.2 Nothing depends on whitespace

Under this rule `-b^2`, `- b^2` and `-  b  ^  2` all parse identically, as
`(-b)^2`. Spacing carries no meaning anywhere in the language.

---

### 5.3 The whitespace alternative, and why it was set aside

An earlier form of this proposal made the binding depend on adjacency: `-b`
tight binding tighter than everything, `- b` spaced keeping the additive
tier, so that both readings were spellable without parentheses. It was
implemented and tested and it worked, including the subtlety that a comment
counts as whitespace (`-/*c*/b ^ 2` taking the spaced reading), matching
Swift's SE-0037.

It was set aside because the function-application rule is strictly simpler
and achieves the same goals:

| | whitespace rule | function rule |
|---|---|---|
| fixes `-a >> b` | yes | yes |
| `-3` atomic, as in `a^-3` | yes | yes |
| both readings spellable | yes, without parens | yes, `-3^2` vs `-(3^2)` |
| rules to state | two, ordered | one |
| §4.7 exception for `-`/`+` | remains | **deleted** |
| whitespace load-bearing | yes | no |
| §6.4 open question | unresolved | does not arise |

The deciding considerations were that whitespace-sensitive *precedence* has
no precedent in any mainstream language (§6), that semantically significant
whitespace is invisible in review and vulnerable to reformatting, and that
the function rule removes a special case from the spec where the whitespace
rule would have added one.

The cost is that the operator reading now requires parentheses: `-(3^2)`
rather than `- 3^2`. Given §6.3, that is the right cost to pay — mathematics
also requires parentheses to disambiguate this, and for the same reason.

## 6. Precedent for the set-aside alternative

This section bears only on the whitespace variant recorded in §5.3; the
proposed function-application rule needs no precedent, since binding all
unary operators tighter than all binary ones is what almost every language
already does.

**Swift** determines operator **fixity** from surrounding whitespace:
whitespace on both sides or neither means infix; on the left only, prefix;
on the right only, postfix. `(`/`[`/`{` before an operator, `)`/`]`/`}`
after, and `,`/`;`/`:` all count as whitespace, as do comments (SE-0037).
`1 +2` is consequently an error in Swift.

**That precedent is weaker than it appears, and this is why the whitespace
variant was set aside.** Swift uses whitespace to select *which operator a
token is*. Its **precedence is never whitespace-dependent** — that comes
from `precedencegroup` declarations. The whitespace variant would have used
adjacency to select *binding tightness*, for which no mainstream language
offers precedent.

---

### 6.1 The appeal to mathematical convention is weaker than it looks

§4.12 rests its case on mathematics: *"Facet sides with math and with the
programming-language majority."* That authority deserves scrutiny, because
**mathematics never had to answer this question.**

Mathematical notation is two-dimensional. In `3²` the grouping is *seen*,
not inferred — the exponent visibly rides on the 3, and no precedence rule
is being applied by the reader. Linear `3^2` throws that information away
and forces a rule to reconstruct it.

The consequence is that **to write "negative three, squared," mathematics has
no choice but `(-3)²`.** The unparenthesized superscript form is simply
incapable of expressing it. So in algebra as practised — substituting
`x = -3` into `x²`, for instance — a negative quantity is parenthesized
before exponentiation every time, because the notation demands it.

Two things follow:

- **The convention being cited belongs to a notation that never faced the
  ambiguity.** `-3^2` is an artifact of linearizing a 2D notation. Citing
  Python, C++, Fortran and Wolfram is really citing *other linearizations
  that each made a choice*, not citing mathematics. They are evidence of a
  common convention among linearizations, which is a weaker claim than
  "math says so", and §4.12 should say the weaker thing.
- **The unparenthesized linear form is rare in practice.** Because algebra
  always parenthesizes a negative before exponentiating, `-3^2` is largely a
  textbook trap rather than something written deliberately. Whichever
  reading Facet adopts, very little real code is affected — which lowers the
  stakes of §7 considerably.

### 6.2 The characterisation of spreadsheets should be withdrawn

§4.12 accounts for the dissenters this way:

> *"Excel's divergence was almost certainly an accommodation to accountancy
> and business-arithmetic audiences who did not learn the algebraic
> convention — squaring a `-3` cell value returns 9 by intuition — and
> Google Sheets followed for compatibility."*

The parenthetical concedes the argument it is dismissing. It grants that the
intuition returns 9, then attributes that to people who "did not learn" a
convention which — per §6.1 — governs a notation spreadsheets do not use.

A spreadsheet cell holds `-3` as a **value**: an atomic negative quantity.
Squaring a value gives 9. That is not ignorance of algebra; it is a
different and defensible answer to a question algebra's own notation never
posed, reached by treating the sign as part of the number rather than as an
operator applied to it. §4.12 already supplies the supporting frame two
paragraphs later: *"In balanced ternary, the digits are literally
`{-1, 0, +1}`, and `-1` is a single-digit atomic value with intrinsic
sign."* Excel is reading `-3` exactly that way.

Note precisely what does and does not agree. Excel and algebra agree on
`(-3)²` = 9, trivially. They **disagree** on the bare form: algebra's `-3²`
is −9 and Excel's `-3^2` is 9. Excel did not reproduce algebra's bare-form
convention; it selected the other available algebraic reading as the default
for a spelling algebra does not have.

This matters because the two camps are not "mathematics" versus "people who
got it wrong." They are the **operator reading** (a sign applied to a power)
and the **atomic reading** (a negative quantity raised to a power). Both are
coherent, both are widely held, and the linear notation is ambiguous between
them precisely because it discarded the dimension that used to disambiguate.
The recommendation is that §4.12 drop the accountancy explanation and name
the two readings instead.

It also follows that neither camp should be declared the winner. If the
atomic reading simply wins, the spaced form has no purpose and Facet has
merely switched sides; if the operator reading wins, the tight form does.
The proposal's value is that it requires no winner at all.

---

### 6.3 `a^-3` already treats a negative as a unit — in mathematics

The decisive evidence that the atomic reading is not a spreadsheet
peculiarity is that **mathematics itself already uses it**, in the one
position where the ambiguity cannot arise.

`a⁻³` is ordinary notation: *a* raised to the power negative three. The
superscript contains the entire `-3`, visibly one quantity. The linear form
`a^-3` is read the same way by every language that has an exponent operator,
and by every reader. Nobody parses it as anything else.

So a negative number **already functions as an atomic unit in exponent
position, in mathematics, with no controversy whatsoever.** The atomic
reading of `-3` is not a business-arithmetic accommodation; it is the
established reading wherever the notation makes it unambiguous.

The fair objection is that in `a⁻³` the `-3` occupies a *delimited slot* —
the superscript brackets it — whereas in `-3²` it opens an expression with
nothing delimiting it. That objection is correct, and it is exactly what
this proposal answers: **tightness supplies the delimiter.** `-3` written
tight is the bracketed unit that the superscript provided for free, restored
to a notation that lost it in linearisation.

Stated compactly: mathematics reads `-3` as a unit when the notation
delimits it, and as an operator applied to a power when it does not. The
proposal reproduces exactly that behaviour, using adjacency as the
delimiter.

### 6.4 An open question the function rule closes

An earlier draft flagged that the report does not say how a low-tier prefix
sign behaves in *operand* position after a tighter-binding operator —
whether `a ^ - 3 * b` reads as `a ^ (-(3*b))` or should be rejected outright.

**Under the proposed rule the question does not arise.** A prefix sign takes
the operand that follows it and stops, so `a^-3 * b` is `(a^-3) * b`
unconditionally, with or without spaces. This is a second special case the
proposal deletes rather than answers.

It also disposes of a related confusion: §4.12's identity is not a rewrite
rule. `a ^ - 3 * b` does not become `a ^ 0 - 3 * b` — that is
`(a^0) - (3*b)`, an entirely different expression. The identity is a
semantic account, and treating it as grammar was the source of the
difficulty.

---

## 7. Consequence for §4.12: the conclusion inverts

§4.12 currently concludes:

> *"The literature is settled on this reading, spreadsheets excepted.
> Python, Java, C++, Fortran, Julia, Lua, Wolfram Alpha, and every serious
> computer algebra system give `-3^2 = -9`. Excel and Google Sheets give
> `9`... Facet sides with math and with the programming-language majority."*

Under this proposal `-3^2` gives **9** — the Excel reading the section
explicitly sides against — and the −9 reading is written `-(3^2)`.

**This is the change the spec maintainer must actually rule on.** Two ways
to frame it:

- *As a reversal:* Facet no longer sides with the majority; it hands the
  choice to the author, and the tight spelling defaults to the minority
  reading.
- *As a resolution:* the disagreement between the algebra convention and the
  spreadsheet convention is a genuine one, both camps are large, and neither
  is wrong — they are reading different things. `-3` as an atomic negative
  quantity squares to 9; negation applied to `3^2` gives −9. Facet is the
  first language to let both be written unambiguously instead of picking one
  and forcing the other to use parentheses.

The second framing is the stronger one. It fits §4.12's existing argument
that "the multiple desugarings are not competing definitions but redundant
proofs" — this extends that pluralism to the surface syntax — and it follows
from §6.1: if mathematics never had to choose because its notation made the
question unaskable, then a linear notation inherits no obligation to choose
either, only an obligation to let the author say which they mean.

§4.12's prose must change either way; it currently argues for a single
answer on authority that §6.1 shows is narrower than claimed.

### 7.1 §4.11 stays empty

§4.11 notes it has no entries and exists for future cases. `-` meeting `>>`
was a candidate; this proposal resolves it by making both readings
spellable, so **§4.11 still has no entries** and the parenthesization-required
mechanism remains unused. That is a better outcome than adding the first
entry, since a parse error would have rejected text that has an obvious
intended meaning.

---

## 8. Empirical results

Implemented in `faceparser/` and verified by compiling and executing the
generated C. `a = 7`, `b = 3` where variables appear. The `^` rows are shown
lowered to an exact integer power helper for readability.

| Facet source | Lowered C | Note |
|---|---|---|
| `-3^2` | `facet_powi(-3, 2)` | 9 — the atomic reading |
| `-(3^2)` | `-facet_powi(3, 2)` | −9 — the operator reading |
| `(-3)^2` | `facet_powi(-3, 2)` | same as `-3^2`, as expected |
| `-a >> b` | `-a >> b` | **agrees with C**; the §2 defect is closed |
| `-(a >> b)` | `-(a >> b)` | the additive reading, still available |
| `-a * b` | `-a * b` | |
| `a^-3` | `facet_powi(a, -3)` | negative exponent, the §6.3 case |
| `a^-3 * b` | `facet_powi(a, -3) * b` | §6.4 no longer ambiguous |
| `-a[i]`, `- -a` | `-a[i]`, `- -a` | postfix and repetition |
| `a - b`, `a-b`, `a -b` | `a - b` | all subtraction, spacing irrelevant |

Spacing changes nothing anywhere: `-b^2`, `- b^2` and `-  b  ^  2` all
produce `(-b)^2`.

The full regression suite (32 cases, including golden outputs for every
tier of the §4 ladder) passes with this rule in place.

---

## 9. Implementation note

The change is a deletion. In a precedence-climbing parser, `-` and `+` move
out of the operand routine and join `~`, `not` and `@` in the prefix routine,
recursing on the unary level. No lexer change, no lookahead, no adjacency
test, and one fewer code path than the current tier placement requires.

---

## 10. What is being asked of the spec

1. **§4.7** — delete the sentence carving `-` and `+` out of the
   bind-tighter-than-binary rule. All six unary operators become uniform.
2. **§4.12** — retain the implicit-identity framing as a semantic account of
   what the unary operators mean; remove its role as the justification for
   where they bind, and state explicitly that the identity is not a rewrite
   rule (§6.4).
3. **§4.12** — replace the single-answer conclusion about `-3^2`. Both
   readings remain expressible, as `-3^2` and `-(3^2)`.
4. **§4.12** — drop the accountancy explanation of spreadsheets and name the
   two readings instead: the **operator reading** (a sign applied to a power)
   and the **atomic reading** (a negative quantity raised to a power). §6.1
   through §6.3 give the argument.
5. **§4.1** — add the rounding caveat: `x >> n` is not `x / 2^n` for negative
   `x`, because arithmetic right shift floors while division truncates. This
   is independent of everything else here and should be fixed regardless.
6. **§4.11** — confirm it remains empty. The `-`/`>>` candidate is resolved
   by binding, not by requiring parentheses.

Item 5 is a factual correction. Items 1, 2 and 6 are simplifications that
remove special cases. Items 3 and 4 are the substantive language decision,
and §7 sets out the two ways to frame it.
