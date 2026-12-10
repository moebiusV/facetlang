# Juxtaposed Initializers: `a int 0` Without `:=`

**Status:** proposal for discussion. Parse verified; no implementation change
made pending a decision.
**Affects:** §3.2-equivalent binding syntax (`let`/`var` … `:=`), §3.4 (struct
field syntax, which already uses the shape), §3.5 (parameter defaults, listed
UNSPECIFIED, which this would settle for free).
**Contains** a small defect report against report v2 at §6.

---

## 1. The proposal

Declare with pure juxtaposition — name, type, initial value — and no
connecting operator:

```
a int 0;                    instead of   let a int := 0
count u16 nowrap 1;         instead of   var count u16 nowrap := 1
```

---

## 2. It parses, and the reason is already in the language

Two existing properties make this unambiguous:

- **Adjectives are reserved words** (§3.1), so a type's adjective run
  terminates at the first token that is not an adjective. In `a u16 be nowrap 0`
  the type ends at `nowrap` and `0` is the initializer. In `a int f(x)` the type
  ends at `int`.
- **Facet has no juxtaposition operator**, so `IDENT IDENT …` in statement
  position cannot be an expression and can only be a declaration.

Neither property is new; §3.1 already leans on the first for the type grammar,
and the second is why the loop-header proposals work.

Note the reserved-word rule closes what looks like the obvious hole: you cannot
write `a u16 view` meaning "initialise `a` from the variable `view`", because
`view` is an adjective and gets absorbed into the type. But `view` is a reserved
word, so no such variable can exist. The hole is not reachable.

---

## 2.1 This is a revival, not an invention

The juxtaposed initializer is genuinely pre-K&R C. Before `=` became the
standard spelling, C wrote initializers the same way this proposal does:

```
int x 3;            /* V6-era initializer: no `=' */
```

Ritchie's own PDP-11 compiler carries the form in its source — `struct optab
optab[] { ... }` and `char revbr[] { ... }` sit in V7's `c20.c` — and the
facetlang C front end already models it as a dialect feature
(`juxtaposed_initializer=True` for the V6 dialect in `dialect.py`).

Counted across the corpus, the form is real, widely used, and declining as
`=` displaced it:

```
V5    28 occurrences
V6    86 occurrences
V7    39 occurrences
32V   18 occurrences
```

ANSI C finally removed it. So this proposal is not novel syntax; it is
recovering a shape C itself once had, in a language whose syntax already
favours the name-first, delimiter-free forms it resembles.

The two recoveries are not independent, which is worth saying plainly. The
reason the form died is its readability limit (§4.3), and reviving it buys
the exact thing §3 identifies — a single uniform shape across fields,
parameters and bindings — for the exact cost that is being reopened. The
note's recommendation in §7 depends on judging that trade honestly rather
than on the historical precedent, which cuts neither way by itself.

---

## 3. The consistency argument, which is the strongest one

**Facet already uses `name type` juxtaposition, with no operator, in two
places.** Struct fields (§3.4):

```
struct Header {
    version u8
    flags   u8
}
```

Name, then type, no connective — and no commas either, just newlines. And
parameters:

```
define add(a, b bit32 signed)
```

So `a int 0` is not a new shape. It is the existing field/parameter shape with a
third juxtaposed element, and a reader who can parse a struct body can already
parse it.

### 3.1 It also settles §3.5's open question for free

Parameter defaults are recorded as UNSPECIFIED. Under this rule they need no new
syntax at all — the third element simply becomes the default:

```
define f(a int 0, b u8 nowrap 255)
```

One rule, three positions: fields, parameters, bindings.

---

## 4. Three costs, in increasing order of seriousness

**4.1 The definitional marker disappears.** The report is deliberate that `is`
is the definitional connective and `:=` is assignment. Bare juxtaposition
signals neither, so nothing on the line says "something is being brought into
existence here."

**4.2 Mutability goes unstated.** `let` (immutable) versus `var` (mutable) is a
core distinction, and `a int 0` declares neither. See §5 for a fix.

**4.3 The type/value boundary is invisible to a reader.** This is the real
objection. The *parser* can find the boundary because adjectives are reserved.
A *human* reading

```
a Foo bar
```

cannot tell whether `bar` is an adjective of `Foo` or the initializer without
having memorised the reserved-word list. Compare:

```
a u16 be nowrap in heap 0
let a u16 be nowrap in heap := 0
```

The second has a visible seam; the first does not. This cuts directly against
the founding law — the fact is knowable to the compiler but not by looking, and
"knowable by looking" is the property the whole language is organised around.

### 4.4 Why fields and parameters do not suffer this

The consistency argument of §3 has a limit worth stating. Struct fields and
parameters appear **inside delimiters** — `{ }` or `( )` — with newline or comma
separation, so each juxtaposed group is bounded on both sides. A free-standing
binding is bounded only by the `;` at the far end. The same syntax is
meaningfully easier to read in a delimited context than in an open one, which is
why the shape can be right for fields and still be marginal for statements.

---

## 5. A version that answers 4.2

Make the unmarked form immutable and mark only the exception:

```
a int 0;            immutable — the common case, unmarked
var a int 0;        mutable — the exception, marked
```

Immutable-by-default is the right polarity independently, and this spends a
keyword only where something notable is happening. §4.1 and §4.3 remain.

The honest mitigation for §4.3 is that `:=` stays available: use juxtaposition
for simple types, and the explicit form when adjectives accumulate and the seam
needs to be visible. That is a style rule rather than a grammar rule, which is a
weaker answer than making the problem unrepresentable, and it should be
acknowledged as such.

---

## 6. Defect found while checking this: report v2 line 447

The §3.4 anonymous-field example contains:

```
p.version = 1             // reaches into the anonymous header directly
```

`=` is **equality** in Facet, so as written this is a comparison whose result is
discarded, not an assignment. It should be:

```
p.version := 1
```

This is worth more than a typo fix. It is the specification itself falling into
exactly the hazard the `=`/`:=` split exists to prevent, in a document arguing
for that split — which is the strongest possible evidence that the C reflex is
deep enough to be worth designing against. A grep of the rest of the report
found no other instances; the remaining bare `=` occurrences are prose or
legitimate equality tests such as `target.arch = .x86_64`.

---

## 7. What is being asked of the spec

1. **Decide whether juxtaposed initializers are adopted.** The parse is sound;
   the question is entirely whether §4.3's invisible seam is acceptable.
2. **If adopted, decide the mutability default** (§5 recommends unmarked =
   immutable, `var` for mutable).
3. **If adopted, note that §3.5's parameter defaults are settled by the same
   rule** and no longer need separate syntax.
4. **Fix line 447** regardless of the outcome of 1–3.
