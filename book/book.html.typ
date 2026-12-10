// The Design of C4 — HTML template for buildabook

#import "@preview/cmarker:0.1.8": render

#let book-title     = "The Design of C4"
#let book-subtitle  = "Give Me Back My Portable Assembler"
#let book-tagline   = "Explosively powerful. A systems language evolved from C (Project Facet)."
#let book-author    = "David Walther"
#let book-year      = "2026"
#let book-isbn      = ""

#set document(title: book-title, author: book-author)
#set text(lang: "en")

#html.elem("style")[
  :root { color-scheme: light dark; }
  body { max-width: 48rem; margin: 2rem auto; padding: 0 1rem; font: 1.05rem/1.6 Georgia, serif; }
  h1, h2, h3 { line-height: 1.25; }
  h1 { font-size: 1.9rem; margin: 3.5rem 0 1.2rem; border-bottom: 1px solid currentColor; padding-bottom: .35rem; }
  h2 { font-size: 1.45rem; margin: 2.5rem 0 .9rem; }
  h3 { font-size: 1.15rem; margin: 1.8rem 0 .6rem; }
  p { margin: 0 0 1rem; }
  pre, code { font-family: "DejaVu Sans Mono", "Liberation Mono", monospace; font-size: .9em; }
  pre { padding: .75rem 1rem; overflow-x: auto; background: rgba(128, 128, 128, .08); border-radius: 4px; }
  header.title-page { text-align: center; margin: 3rem 0 4rem; }
  header.title-page h1 { font-size: 2.3rem; border-bottom: none; margin-bottom: .3rem; }
  header.title-page .subtitle { font-size: 1.25rem; font-style: italic; margin: 0 0 1rem; }
  header.title-page .tagline { letter-spacing: .03em; margin: 0 0 1.5rem; }
  section.copyright { font-size: .85rem; margin: 2.5rem 0; }
  nav[role="doc-toc"] ol { list-style: none; padding: 0; }
  nav[role="doc-toc"] li { margin: .3rem 0; }
  blockquote { margin: 1.2rem 0; padding: .5rem 1rem; border-left: 3px solid currentColor; background: rgba(128, 128, 128, .08); }
  table { border-collapse: collapse; width: 100%; margin: 1.2rem 0; font-size: .92rem; }
  th, td { border: 1px solid rgba(128, 128, 128, .4); padding: .35rem .5rem; text-align: left; }
  a { color: inherit; }
]

#let pgan(id) = html.elem("span", attrs: (id: "pg-" + id))[]
#let pageof(id) = html.elem("a", attrs: (href: "#pg-" + id))[here]

#let md-title(src) = {
  let line = src.split("\n").find(l => l.starts-with("# "))
  if line != none { line.slice(2).trim() } else { "" }
}
#let md-body(src) = {
  let lines = src.split("\n")
  let idx   = lines.position(l => l.starts-with("# "))
  if idx != none { lines.slice(idx + 1).join("\n") } else { src }
}

#let chapter(path, token: none, part: false, toc: true) = {
  let src        = read(path)
  let full-title = md-title(src)
  let body       = md-body(src)
  let stem       = if path.ends-with(".md") { path.slice(0, path.len() - 3) } else { path }
  let id         = "ch-" + stem.replace(regex("[^A-Za-z0-9_-]"), "-")
  let level      = if part { 1 } else { 2 }
  [#heading(level: level, outlined: toc, numbering: none)[#full-title]#label(id)]
  if token != none { pgan(token.split(":").last()) }
  render(
    body,
    h1-level: if part { 1 } else { 2 },
    blockquote: it => html.elem("blockquote", it),
    scope: (render: render, pgan: pgan, pageof: pageof),
  )
}

#html.elem("header", attrs: (class: "title-page"))[
  #html.elem("h1")[#book-title]
  #if book-subtitle != "" { html.elem("p", attrs: (class: "subtitle"))[#book-subtitle] }
  #if book-tagline != "" { html.elem("p", attrs: (class: "tagline"))[#book-tagline] }
  #if book-author != "" { html.elem("p")[#book-author] }
]

#html.elem("section", attrs: (class: "copyright"))[
  Copyright #sym.copyright #book-year #book-author. Licensed under the ISC License.
]

#html.elem("h2")[Contents]
