// The Design of C4 — Typst PDF template for buildabook
// Contract: book-title, running-title, fm-pages, body-pages,
//           chapter(path, token, part, toc), pgan(id), pageof(id), cmarker render.
// buildabook appends one #chapter(...) call per outline entry below the marker.

#import "@preview/cmarker:0.1.8": render

#let book-title     = "The Design of C4"
#let book-subtitle  = "Give Me Back My Portable Assembler"
#let book-tagline   = "Explosively powerful. A systems language evolved from C (Project Facet)."
#let book-author    = "David Walther"
#let book-year      = "2026"

#set document(title: book-title, author: book-author)

#let pgan(id) = [#metadata(none)#label("pg-" + id)]
#let pageof(id) = context {
  str(counter(page).at(locate(label("pg-" + id))).first())
}

#let md-title(src) = {
  let line = src.split("\n").find(l => l.starts-with("# "))
  if line != none { line.slice(2).trim() } else { "" }
}
#let md-body(src) = {
  let lines = src.split("\n")
  let idx   = lines.position(l => l.starts-with("# "))
  if idx != none { lines.slice(idx + 1).join("\n") } else { src }
}
#let md-short-title(src) = {
  let full  = md-title(src)
  let parts = full.split(": ")
  if parts.len() > 1 { parts.slice(1).join(": ") } else { full }
}

#let running-title = state("running-title", "")

#set page(
  width: 6in,
  height: 9in,
  margin: (top: 0.8in, bottom: 0.8in, inside: 0.85in, outside: 0.7in),
)
#set text(font: ("Liberation Serif", "DejaVu Serif"), size: 10pt, lang: "en")
#set par(justify: true, leading: 0.62em, spacing: 0.75em)
#set list(indent: 0.8em, body-indent: 0.5em)
#show raw: set text(font: ("DejaVu Sans Mono", "Liberation Mono"), size: 0.82em)
#show raw.where(block: true): it => block(
  width: 100%,
  fill: luma(246),
  inset: 6pt,
  radius: 2pt,
  breakable: true,
  text(size: 7.8pt, it),
)
#set table(stroke: 0.4pt + luma(150), inset: (x: 4pt, y: 3pt))
#show table: set text(size: 8.2pt)
#show table: set par(justify: false, leading: 0.48em)
#show table: set block(above: 0.85em, below: 0.85em)
#set line(stroke: 0.4pt + luma(180))
#show quote.where(block: true): it => block(
  width: 100%,
  inset: (left: 10pt, top: 6pt, bottom: 6pt, right: 8pt),
  stroke: (left: 2pt + luma(120)),
  fill: luma(249),
  breakable: true,
  text(size: 9.4pt, it.body),
)
#show link: set text(fill: rgb("#1a4f8b"))

// Chapter heading (level 1): starts a new page with a clean banner
#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  v(0.35in)
  block(
    width: 100%,
    below: 0.28in,
    stroke: (bottom: 1.2pt + luma(60)),
    inset: (bottom: 7pt),
    text(size: 17pt, weight: "bold", tracking: 0.01em, it.body),
  )
}
#show heading.where(level: 2): it => block(
  above: 1.3em,
  below: 0.5em,
  sticky: true,
  text(size: 12pt, weight: "bold", it.body),
)
#show heading.where(level: 3): it => block(
  above: 1.05em,
  below: 0.4em,
  sticky: true,
  text(size: 10.6pt, weight: "bold", it.body),
)
#show heading.where(level: 4): it => block(
  above: 0.9em,
  below: 0.35em,
  sticky: true,
  text(size: 10pt, style: "italic", weight: "bold", it.body),
)

#let body-pages(doc) = {
  set page(
    header: context {
      let n = counter(page).at(here()).first()
      set text(size: 8pt, tracking: 0.04em, fill: luma(80))
      if calc.odd(n) {
        align(right, smallcaps(running-title.at(here())))
      } else {
        align(left, smallcaps(book-title))
      }
    },
    footer: context {
      align(center, text(size: 9pt, str(counter(page).at(here()).first())))
    },
    numbering: "1",
  )
  doc
}

#let fm-pages(doc) = {
  set page(
    header: none,
    footer: context {
      align(center, text(size: 9pt, counter(page).display("i")))
    },
    numbering: "i",
  )
  doc
}

#let chapter(path, token: none, part: false, toc: true) = {
  let src = read(path)
  running-title.update(md-short-title(src))
  heading(level: 1, outlined: toc, numbering: none)[#md-title(src)]
  if token != none { pgan(token.split(":").last()) }
  render(
    md-body(src),
    h1-level: 1,
    scope: (render: render, pgan: pgan, pageof: pageof),
  )
}

// Title page
#page(header: none, footer: none, numbering: none)[
  #v(1.9in)
  #align(center)[
    #text(size: 26pt, weight: "bold", tracking: 0.01em, book-title)
    #v(0.55em)
    #text(size: 13pt, style: "italic", book-subtitle)
    #v(1.0em)
    #line(length: 2.2in, stroke: 0.5pt + luma(100))
    #v(1.0em)
    #text(size: 9.8pt, tracking: 0.02em, book-tagline)
    #v(2.6em)
    #text(size: 12.5pt, book-author)
    #v(0.35em)
    #text(size: 10pt, fill: luma(90), book-year)
  ]
]

// Copyright & edition page
#page(header: none, footer: none, numbering: none)[
  #v(1fr)
  #set text(size: 9pt)
  #set par(first-line-indent: 0em, leading: 0.7em)
  Copyright #sym.copyright #book-year #book-author. Licensed under the ISC License.

  Compiled with `buildabook` and typeset with Typst. Drawn from the complete May 2025 to December 2026 design chronicle of Project Facet and the C4 programming language.
]

#show: fm-pages
#counter(page).update(1)
#v(0.15in)
#align(center, text(size: 13pt, tracking: 0.16em, upper[Contents]))
#v(0.2in)
#show outline.entry.where(level: 1): set text(weight: "bold")
#show outline.entry: set par(first-line-indent: 0em, leading: 0.78em)
#outline(title: none, depth: 2, indent: 1.1em)

// {{FRONT-MATTER}}

#show: body-pages
#counter(page).update(1)

// Chapter list appended below by buildabook — DO NOT EDIT BELOW THIS LINE
