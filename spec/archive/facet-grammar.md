# Facet — Grammar for Implementors

**Scope.** Everything a lexer and parser need to build an AST. No type
checking, no name resolution, no lowering. Where the design report leaves a
construct unspecified, this document says so under **UNSPECIFIED** rather than
inventing syntax; those are decisions the language owner must make before the
parser is finished.

**Source.** Derived from the Facet design report, sections 3, 4, 5, 6, 7, 9,
10, 11, 12, 13. Section references below point there.

**Notation.** EBNF. `"x"` is a literal token. `[x]` optional, `{x}` zero or
more, `(x|y)` alternation. Lexical rules use `/.../` for regex.

---

## 1. Lexical structure

### 1.1 Encoding and whitespace

Source is UTF-8. Facet admits Unicode operator spellings alongside ASCII
digraphs (§4.9), so the lexer cannot assume single-byte input.

### 1.2 Comments

```
line_comment  = "//" { any_char_except_newline }
```

Only line comments appear in the report. **UNSPECIFIED:** block comments, and
whether they nest. Recommend deciding both; if block comments exist, nesting
is the safer choice for a systems language where commenting out a region is
routine.

### 1.3 Statement termination — **UNSPECIFIED, decide first**

The report is inconsistent, and this is the single largest open lexical
question. Section 5 examples terminate with semicolons:

```
let raw  octet[2]    := recv(sock, 2);
let port u16 be view := raw as u16 be;
```

Section 4.4 and section 12 examples do not:

```
let x := read()
var y := 0
type Port is u16 be
```

Three options, with consequences for the lexer:

1. **Mandatory semicolons.** Simplest lexer, no newline sensitivity.
2. **Newline-terminated, semicolon optional as a separator.** Requires the
   lexer to emit newline tokens and the parser to skip them inside brackets;
   also requires an automatic-semicolon rule for lines ending in an operator
   or an open bracket.
3. **Newline-terminated with explicit continuation.** Rejected by most modern
   designs; noted only for completeness.

The grammar below is written **termination-agnostic**: `terminator` is a
nonterminal to be bound to whichever rule is chosen. Note that option 2
interacts with the parameter-list and adjective rules in §3.3 below, because
a type is a juxtaposed word sequence with no closing delimiter.

### 1.4 Identifiers

```
ident = /[A-Za-z_][A-Za-z0-9_]*/
```

**UNSPECIFIED:** whether non-ASCII identifiers are permitted. Given the design
admits Unicode operators, an explicit decision is needed — recommend UAX #31
or ASCII-only, stated either way.

### 1.5 Numeric literals (§3.3)

```
int_lit    = dec_lit | hex_lit | bin_lit | oct_lit
dec_lit    = /[0-9][0-9_]*/
hex_lit    = /0[xX][0-9A-Fa-f_]+/
bin_lit    = /0[bB][01_]+/
oct_lit    = /0[oO][0-7_]+/

float_lit  = /[0-9][0-9_]*\.[0-9_]+([eE][+-]?[0-9]+)?/
           | /[0-9][0-9_]*[eE][+-]?[0-9]+/
```

The second `float_lit` alternative is deliberate: **`3e5` and `3e-6` are legal
without a decimal point** (§3.3). Do not require `3.0e5`.

**UNSPECIFIED:** whether `_` digit separators are permitted. They are shown
nowhere in the report; the regexes above include them as a suggestion, and
should be removed if the answer is no.

**Lexing hazard.** `0...len` is a range with an exclusive `...` operator
(§6). The lexer must not tokenize `0.` as the start of a float. Maximal-munch
on `...` and `..` before float scanning, or a lookahead that refuses `.` when
followed by another `.`.

### 1.6 String literals (§8)

```
str_lit      = '"' { char | escape } '"'
raw_str_lit  = '"""' { any_char } '"""'
```

Triple-quoted raw strings appear in `asm` blocks (§10). **UNSPECIFIED:** the
escape set, whether ordinary string literals may span lines, and whether raw
strings interpret escapes (they should not).

A `"..."` literal has type `str` (§8) — this is a type-checker fact, not a
lexer one, but the AST node should carry the literal's byte length since it is
compile-time known.

### 1.7 Operator tokens and Unicode alternates (§4.9)

The lexer maps each Unicode form to the same token as its ASCII digraph. These
pairs are exhaustive as given in the report:

| ASCII | Unicode | Codepoint | Token           |
|-------|---------|-----------|-----------------|
| `:=`  | `←`     | U+2190    | ASSIGN          |
| `/=`  | `≠`     | U+2260    | NE              |
| `<=`  | `≤`     | U+2264    | LE              |
| `>=`  | `≥`     | U+2265    | GE              |
| `&\|` | `⊕`     | U+2295    | XOR             |
| `~`   | `¬`     | U+00AC    | BNOT            |
| `^`   | —       | —         | POW (ASCII only)|
| `\|`  | —       | —         | BOR (ASCII only)|

Remaining operator tokens:

```
+  -  *  /  %  ^  <<  >>  &  |  <  >  =  @  !  .  ..  ...  ->  =>  ::=?
(  )  [  ]  {  }  ,  ;  $
```

**Note `=` is equality, not assignment** (§4.4). Assignment is `:=`. There is
no `==` token.

**Maximal munch ordering** matters for: `...` before `..` before `.`;
`<<` before `<=` before `<`; `>>` before `>=` before `>`; `:=` before `:`;
`&|` before `&`; `/=` before `/`.

**UNSPECIFIED:** whether `$` is a lexical token at all. It appears only in
mangled symbol names (§13.2, `core.swap$3f9a1c07`), which are linker output
rather than source, so it is probably not needed in the lexer.

### 1.8 Keywords

Reserved, from the report. **Adjective keywords must be reserved** — §3.1
states parsing is unambiguous *because* they are, and the parser depends on it
(see §3.3 below).

```
Declarations:  define let var const type pub
Control:       if then else match return
Comptime:      compile_when compile_if
Inlining:      inline inlinable noinline
Types/refine:  is where self in as try dyn erase
Logical ops:   and or xor not
Assembly:      asm clobbers
```

**Adjectives** (reserved; §3, §5, §7, §8):

```
Interpretation:  signed unsigned float
Layout:          be le packed align volatile
Semantics:       wrap nowrap sat trap range
View/storage:    view static heap arena
Text:            utf8
```

Base type nouns are ordinary identifiers resolved by the type checker, not
keywords: `u8 u16 u32 u64 i8 i16 i32 i64 f32 f64 bit8 bit16 bit32 bit64 bitN
byte octet char bool str unit`. `u32` is sugar for `bit32 unsigned` (§3), a
resolution-time fact the parser need not know.

**UNSPECIFIED:** whether `pod`, `integer`, and similar words in `where T is
pod` (§6, §12) are keywords or ordinary identifiers naming type classes.
Recommend ordinary identifiers, so the constraint vocabulary is extensible
without touching the lexer.

---

## 2. Precedence and associativity (§4)

Tightest to loosest. This table **is the language**, not a convention — §4
argues it at length and the parser must implement exactly it.

| Tier | Operators        | Assoc | Notes                                  |
|------|------------------|-------|----------------------------------------|
| 1    | postfix `()` `[]` `.` `!` | left | application, index, field, deref |
| 2    | prefix `-` `~`/`¬` `not` `@` | right | unary                       |
| 3    | `^`              | right | exponent, `a^b^c` = `a^(b^c)`          |
| 4    | `<<` `>>`        | left  | shift; **same band as `^`, below it**  |
| 5    | `*` `/` `%`      | left  | co-tier                                |
| 6    | `+` `-`          | left  | co-tier                                |
| 7    | `&`              | left  | bitwise AND                            |
| 8    | `&\|`/`⊕`        | left  | bitwise XOR                            |
| 9    | `\|`             | left  | bitwise OR                             |
| 10   | `=` `/=` `<` `<=` `>` `>=` | see §2.2 | co-tier, chainable        |
| 11   | `and`            | left  |                                        |
| 12   | `xor`            | left  |                                        |
| 13   | `or`             | left  |                                        |

Departures from C worth flagging to anyone porting a C precedence table:
shift is **above** multiplication, not below addition; the entire bitwise band
is **above** comparison, not below; `^` is exponent, not xor; `=` is equality.

### 2.1 Parenthesization required — parse error, not resolution (§4.11)

**A unary minus immediately left of `^` is a syntax error.** `-2^2` must be
rejected with a diagnostic instructing the programmer to write `(-2)^2` or
`-(2^2)`. Do not resolve it either way.

This is currently the only instance of the rule, but the parser should
implement it as a named check rather than a special case, since §4.11 states
the rule generalizes to future operator pairs.

### 2.2 Comparison chaining (§4.3)

Comparison operators chain. `a < b < c` parses to a chain node, then desugars
to `(a < b) and (b < c)`, **with the middle operand evaluated once**. A
naive desugaring that duplicates the AST node for `b` is wrong: `a < f() < c`
must call `f` exactly once.

Recommended AST shape — keep the chain flat and let a later pass introduce the
temporary:

```
ChainCompare { operands: [Expr], ops: [CompOp] }   // len(ops) == len(operands)-1
```

Mixed directions are legal (`a < b > c` desugars mechanically); a linter may
warn, the parser does not.

---

## 3. Declarations

```
program     = { declaration }

declaration = [ "pub" ] ( const_decl
                        | type_decl
                        | fn_decl
                        | alias_decl )
            | compile_when
```

**UNSPECIFIED:** module and import syntax. §9 states the model — everything
private by default, `pub` exports, qualified access, explicit import — but
gives no surface syntax for declaring a module or importing one. The report
defers to "a module system, specified in full elsewhere." An implementor needs
this before writing a real front end.

### 3.1 Constants and type definitions (§4.4)

```
const_decl  = "const" ident "is" expr
type_decl   = "type" ident "is" type [ refinement ]
alias_decl  = ident "is" ident              // §13.7 versioning alias
```

`is` is the definitional connective and is never assignment. Examples:

```
const N is 64
type Port is u16 be nowrap
pub maxabs is __maxabs_v1
```

### 3.2 Bindings (§4.4)

```
binding     = ( "let" | "var" ) ident [ type ] ":=" expr
```

`let` is immutable, `var` mutable, `const` is compile-time. The type is
optional and **unparenthesized, undelimited** — see §3.3.

```
let x := read()
var y := 0
let port u16 be view := raw as u16 be
```

### 3.3 The adjective-juxtaposition parsing rule (§3.1) — **critical**

A type is a base noun followed by zero or more adjective words with no
separator:

```
type        = base_type { adjective } [ storage_clause ]
base_type   = ident | array_type | ref_type | fn_type | slice_type
adjective   = bool_adj | param_adj
bool_adj    = "be" | "le" | "wrap" | "nowrap" | "sat" | "trap"
            | "packed" | "signed" | "unsigned" | "float" | "view"
            | "utf8" | "volatile"
param_adj   = ( "align" | "range" ) "(" expr ")"
storage_clause = "in" ( "heap" | "static" | ident | "arena" "(" expr ")" )
```

The parse rule from §3.1: **read the base noun, then consume adjectives until
a token appears that is not an adjective keyword.** This works only because
adjectives are reserved. Adjective order is free — `be nowrap` and `nowrap be`
are the same type — so the AST should store them as an unordered set, not a
list, or normalize on construction.

The termination tokens for an adjective run, in the contexts where types
appear:

| Context                    | Type ends at                    |
|----------------------------|---------------------------------|
| `let`/`var` binding        | `:=`                            |
| function parameter         | `,` or `)`                      |
| function return type       | `{` or terminator               |
| `type ... is`              | `where` or terminator           |
| `as` cast                  | end of expression               |

The `as` case is the awkward one: `raw as u16 be` has no closing delimiter, so
the adjective run ends where a non-adjective token appears — which under
newline-termination (§1.3) means the lexer's newline handling and the type
parser interact. **This is the strongest argument for mandatory semicolons.**

### 3.4 Refinements (§6)

```
refinement  = "where" refine_expr [ "else" repair ]
refine_expr = expr                       // `self` is bound to the value
repair      = "clamp" | "exit" | expr    // fallback value or fix(self) call
```

```
type Pct  is u8 nowrap where self in 0..100
type Even is u32 where self % 2 = 0
type Pct  is u8 where self <= 100 else clamp
type Pct  is u8 where self <= 100 else 100
type Pct  is u8 where self <= 100 else fix(self)
```

`self` is a contextual keyword, bound only inside a refinement expression.

### 3.5 Functions (§2.4, §12)

```
fn_decl     = [ inline_attr ] "define" ident
              "(" [ param_list ] ")" [ return_type ]
              [ where_clause ] block

inline_attr = "inline" | "inlinable" | "noinline"

param_list  = param_group { "," param_group }
param_group = ident { "," ident } type          // grouped: shared type

return_type = type | "(" type { "," type } ")"  // tuple return

where_clause = "where" constraint { "," constraint }
constraint   = ident "is" ident
```

**Grouped parameters share a type**, Pascal-style — §2.4's example
`define add(a, b bit32 signed)` declares *two* `bit32 signed` parameters. The
parser must not treat `a` as an untyped parameter. Parse a comma-separated run
of bare identifiers, then a type, and apply it to all of them.

**UNSPECIFIED:** whether default parameter values or named arguments exist.
Nothing in the report suggests they do.

Function types (§2.4):

```
fn_type     = "define" "(" [ type { "," type } ] ")" [ type ]
```

```
define apply_twice(f define(bit32) bit32, x bit32) bit32 { return f(f(x)) }
var handler define(bit32 signed, bit32 signed) bit32 signed := add
```

Note this makes `define` both a declaration keyword and a type constructor;
the parser distinguishes by position (a `define` in type position is a
function type; at declaration position it is followed by an identifier).

### 3.6 Generics (§12)

Type parameters are **not** declared in a bracket list. A parameter type that
names an unbound identifier introduces it, and `where` constrains it:

```
define sum(a T, b T) T where T is integer { return a + b }
define swap(a, b @T) where T is pod { ... }
```

The parser therefore cannot distinguish a generic from a concrete function
syntactically — `T` is just an identifier in type position. Introduction is a
name-resolution decision, not a parse decision. The AST should record the
`where` clause and leave the binder analysis to a later pass.

---

## 4. Types

```
array_type  = "[" capacity "]" type
capacity    = int_lit                       // [16]     fixed
            | ".." int_lit                  // [..16]   0..16, inline
            | int_lit ".." int_lit          // [1..16]  inline, non-empty
            | int_lit ".."                  // [1..]    growable, non-empty
            | ".."                          // [..]     growable, may be empty

ref_type    = "@" type                      // reference to T
slice_type  = "slice" "(" type ")"
dyn_type    = "dyn"
sum_type    = type { "|" type }             // §6: `Pct | RangeError`
```

The capacity bracket **precedes** the element type, unlike C. `[..16]u8` is a
bounded inline buffer of `u8`.

**Parsing hazard:** `|` is both bitwise-or in expressions and the sum-type
separator in types. They never meet in the same position, but a parser sharing
one expression routine across both contexts must track which it is in.

**UNSPECIFIED:** struct and enum declaration syntax. The report references
structs (`intrinsic.config()` returns "a comptime struct", §9) and exhaustive
sum types (§1) but never shows a declaration for either. This is a substantial
gap — no real program can be parsed without it.

**UNSPECIFIED:** the enum-literal shorthand `.x86_64` (§9,
`if target.arch = .x86_64`). A leading-dot literal implying its type from
context is Swift/Zig-style; it needs a grammar rule and an interaction with
the `.` field-access operator (lexer: `.` followed by an identifier in operand
position is a literal; in postfix position it is field access).

---

## 5. Expressions

```
expr        = chain_compare | binary | unary | postfix | primary

primary     = int_lit | float_lit | str_lit | ident
            | "(" expr ")"
            | "self"
            | if_expr
            | match_expr
            | block

postfix     = primary { call_suffix | index_suffix | field_suffix | "!" }
call_suffix = "(" [ arg_list ] ")"
index_suffix= "[" expr "]"
field_suffix= "." ident

unary       = ( "-" | "~" | "not" | "@" ) unary | postfix

cast_expr   = expr "as" type
try_expr    = "try" expr
range_expr  = expr ".." expr        // inclusive
            | expr "..." expr       // exclusive
in_expr     = expr "in" range_expr
erase_expr  = "erase" "(" expr ")"
```

`@` in expression position is address-of; `@` in type position is the
reference constructor (§5.2). `!` is postfix dereference — §5.2 describes it
as following a reference to its value, and references auto-deref on use, so
`!` is rare in practice.

**UNSPECIFIED:** whether `!` is prefix or postfix. The report's phrasing
("follows a reference to its value") is about semantics, not position. Postfix
composes better with the other postfix operators and avoids collision with a
future prefix use; recommend postfix, but the owner should confirm.

Ranges: `..` is **inclusive** (`0..255` is the full `u8` range), `...` is
**exclusive** (`0...len`, §6). This is inverted from Rust and is a likely
source of implementor error; make the AST node carry the inclusivity flag
explicitly rather than by operator identity.

### 5.1 `if` as an expression (§9)

```
if_expr     = "if" expr "then" expr "else" expr        // expression form
if_stmt     = "if" expr block [ "else" ( if_stmt | block ) ]  // statement form
```

Both forms appear: `const buf_size is if target.arch = .x86_64 then 4096 else
512` (expression, §9) and `if x = N { ... }` (statement, §4.4). Branch chains
are right-associative (§4.3).

**UNSPECIFIED:** whether the statement form may omit `then`, as shown, while
the expression form requires it — the report shows exactly this asymmetry
without commenting on it. Recommend making the brace form and the `then` form
distinct productions as above.

### 5.2 `match` (§6)

```
match_expr  = "match" expr "{" match_arm { "," match_arm } "}"
match_arm   = pattern "=>" expr
pattern     = type ident | ident | literal | "_"
```

Only one example exists: `match p { Pct v => ..., RangeError e => ... }`. The
pattern language is otherwise **UNSPECIFIED** — no destructuring, guards,
or-patterns, or binding modes are shown. Given §1 promises exhaustive sum
types, exhaustiveness checking is expected, which constrains what patterns may
be.

---

## 6. Statements and blocks

```
block       = "{" { statement } "}"

statement   = binding
            | assignment
            | expr_stmt
            | return_stmt
            | if_stmt
            | compile_if
            | asm_block
            | block                     // §5: scoped block, view lifetime

assignment  = lvalue ":=" expr
lvalue      = ident { index_suffix | field_suffix | "!" }
return_stmt = "return" [ expr ]
```

A bare nested block is meaningful — §5 uses it to scope a view's lifetime, so
the parser must retain it as an AST node rather than flattening.

### 6.1 Control flow — **UNSPECIFIED, and the largest gap**

The report specifies **no loop constructs whatsoever**. There is no `for`,
no `while`, no `loop`, no `break`, no `continue`. Two fragments hint at the
intended direction:

- `xs.foreach(x)` — iterate a collection directly, no index, no bound (§6)
- `x in 0..255` — range membership, used in refinements and conditions

The design owner has stated that iteration over ranges and iteration over
collections are distinct constructs, and that `map`, `reduce`, `filter`,
`fold`, `sort`, and `swap` should be fundamental. None of this is yet
specified. **An implementor should build the parser with a clearly isolated
statement-level extension point and not guess.**

### 6.2 Conditional compilation (§9)

Two distinct forms with different scopes:

```
compile_when = "compile_when" expr block [ "else" ( compile_when | block ) ]
compile_if   = "compile_if" expr block [ "else" ( compile_if | block ) ]
```

`compile_when` is for conditional **declaration** at module scope; its
untaken branches are parsed but not name-resolved, so they may reference
identifiers that do not exist on the target. `compile_if` is the
**statement**-level form inside a function body, with the same
parse-but-don't-resolve property.

This is a hard requirement on the front end: **the parser must fully parse
dead branches, and the resolver must skip them.** A front end that resolves
during parsing cannot implement this.

### 6.3 Inline assembly (§10)

```
asm_block   = "asm" "(" arch_spec ")" "{" asm_body "}"
              { "asm" "(" arch_spec ")" "{" asm_body "}" }
              [ "else" block ]

arch_spec   = ident { ident }               // e.g. x86_64, aarch64, x86_64 avx
asm_body    = [ clobber_decl ] ( asm_lines | raw_str_lit )
clobber_decl= "clobbers" ident { "," ident } terminator
```

The `else` branch is a **required portable floor** when `asm` blocks are used
for a function that must build on unlisted targets (§10). Whether the parser
enforces that or the checker does is an implementation choice; the report
treats it as a language requirement.

`[name]` inside an assembly body refers to a Facet binding's address (§10,
`mov [hi], edx`). The asm body is otherwise opaque to the Facet parser —
extract bracketed references, pass the rest through.

---

## 7. Suggested AST node set

```
Module        { decls }
ConstDecl     { name, value, is_pub }
TypeDecl      { name, type, refinement?, is_pub }
AliasDecl     { name, target, is_pub }
FnDecl        { name, params, ret, where_clause?, body, inline_attr?, is_pub }
Param         { names[], type }        // names[] > 1 for grouped params
Binding       { kind: Let|Var, name, type?, init }
Assign        { lvalue, value }

Type          { base, adjectives: Set, storage?, refinement? }
ArrayType     { capacity: Fixed|Bounded|Growable, min?, max?, elem }
RefType       { pointee }
FnType        { params[], ret? }
SumType       { variants[] }

Binary        { op, lhs, rhs }
Unary         { op, operand }
ChainCompare  { operands[], ops[] }    // never desugar in the parser
Call          { callee, args[] }
Index         { base, index }
Field         { base, name }
Deref         { operand }
AddrOf        { operand }
Cast          { expr, type }
Try           { expr }
Range         { lo?, hi?, inclusive: bool }
IfExpr        { cond, then, else }
Match         { scrutinee, arms[] }
Block         { statements[] }
CompileWhen   { cond, then, else?, scope: Decl|Stmt }
AsmBlock      { variants[], fallback? }
```

---

## 8. Implementation order

1. **Resolve §1.3 (statement termination) first.** It determines whether the
   lexer is newline-sensitive, which touches every subsequent rule and is
   expensive to retrofit.
2. Lexer with the Unicode operator table and maximal-munch ordering from §1.7.
3. Precedence-climbing expression parser against the §2 table. Implement the
   `-2^2` rejection as an explicit rule.
4. Type parser with adjective juxtaposition (§3.3) — write its termination
   conditions as a table, not as ad-hoc lookahead.
5. Declarations and blocks.
6. `compile_when` / `compile_if` with parse-without-resolve.
7. Stop and get decisions on: struct/enum syntax, control flow, module and
   import syntax, and the pattern language. These four are load-bearing and
   none is currently specified.

## 9. Open questions, collected

| # | Question | §  |
|---|----------|-----|
| 1 | Statement termination: semicolon, newline, or hybrid | 1.3 |
| 2 | Block comments, and whether they nest | 1.2 |
| 3 | Non-ASCII identifiers | 1.4 |
| 4 | Digit separators in numeric literals | 1.5 |
| 5 | String escape set; multi-line ordinary strings | 1.6 |
| 6 | Struct declaration syntax | 4 |
| 7 | Enum declaration syntax and the `.variant` shorthand | 4 |
| 8 | Module declaration and import syntax | 3 |
| 9 | Loop and iteration constructs | 6.1 |
| 10 | The pattern language for `match` | 5.2 |
| 11 | `!` prefix or postfix | 5 |
| 12 | Whether type-class names (`pod`, `integer`) are keywords | 1.8 |
| 13 | Default/named function arguments | 3.5 |
