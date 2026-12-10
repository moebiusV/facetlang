#!/usr/bin/env python3
"""Post-process buildabook's resolved Markdown chapters in book/web/ for GitHub Pages.

Adds Prev / Contents / PDF / Next navigation bars to every chapter page and builds
book/web/README.md so GitHub Pages renders each chapter as its own linked HTML page.
"""
import os
import re
import sys

BOOK_DIR = os.path.dirname(os.path.abspath(__file__))
WEB_DIR = os.path.join(BOOK_DIR, "web")
FILEMAP = os.path.join(BOOK_DIR, "filemap.txt")
CHAPTERS_DIR = os.path.join(BOOK_DIR, "chapters")


def read_order():
    entries = []
    with open(FILEMAP) as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            uid, fname = line.split(":", 1)
            entries.append((uid.strip(), fname.strip()))
    return entries


def read_title(md_path):
    with open(md_path) as f:
        for line in f:
            if line.startswith("# "):
                return line[2:].strip()
    return os.path.basename(md_path)


def read_tagline(fname):
    desc_path = os.path.join(CHAPTERS_DIR, fname + ".desc")
    if not os.path.exists(desc_path):
        return ""
    with open(desc_path) as f:
        for line in f:
            if line.startswith("Tagline:"):
                return line.split(":", 1)[1].strip()
    return ""


def strip_nav(text):
    # Remove any previous nav block if re-run idempotently
    text = re.sub(r"\A<!-- web-nav-top -->.*?<!-- /web-nav-top -->\n+", "", text, flags=re.S)
    text = re.sub(r"\n+<!-- web-nav-bot -->.*?<!-- /web-nav-bot -->\s*\Z", "\n", text, flags=re.S)
    return text


def main():
    entries = read_order()
    pages = []
    for uid, fname in entries:
        md_path = os.path.join(WEB_DIR, fname)
        if not os.path.exists(md_path):
            print(f"ERROR: missing resolved chapter {md_path}", file=sys.stderr)
            sys.exit(1)
        title = read_title(md_path)
        stem = fname[:-3] if fname.endswith(".md") else fname
        pages.append((uid, fname, stem + ".html", title, read_tagline(fname)))

    for i, (uid, fname, html_name, title, tagline) in enumerate(pages):
        md_path = os.path.join(WEB_DIR, fname)
        body = strip_nav(open(md_path).read()).rstrip() + "\n"
        parts = []
        if i > 0:
            parts.append(f"[← {pages[i-1][3]}]({pages[i-1][2]})")
        parts.append("[Contents](./)")
        parts.append("[PDF](../the-design-of-c4.pdf)")
        parts.append("[Repo Home](../../)")
        if i + 1 < len(pages):
            parts.append(f"[{pages[i+1][3]} →]({pages[i+1][2]})")
        nav_line = " | ".join(parts)
        top = f"<!-- web-nav-top -->\n{nav_line}\n\n---\n<!-- /web-nav-top -->\n\n"
        bot = f"\n<!-- web-nav-bot -->\n---\n\n{nav_line}\n<!-- /web-nav-bot -->\n"
        with open(md_path, "w") as f:
            f.write(top + body + bot)

    # Write book/web/README.md (GitHub Pages index at /facetlang/book/web/)
    toc_lines = [
        "# The Design of C4",
        "",
        "*Explosively powerful. Give me back my portable assembler.*",
        "",
        "Read the book online chapter by chapter below, or download the typeset "
        "[**PDF (the-design-of-c4.pdf)**](../the-design-of-c4.pdf) or single-file "
        "[**HTML**](../the-design-of-c4.html). "
        "Back to [Project Facet / C4 Home](../../).",
        "",
        "## Chapters",
        "",
    ]
    for uid, fname, html_name, title, tagline in pages:
        if tagline:
            toc_lines.append(f"- [**{title}**]({html_name}): {tagline}")
        else:
            toc_lines.append(f"- [**{title}**]({html_name})")
    toc_lines.append("")
    with open(os.path.join(WEB_DIR, "README.md"), "w") as f:
        f.write("\n".join(toc_lines))
    print(f"Built {len(pages)} linked GitHub Pages chapter files in {WEB_DIR}/")


if __name__ == "__main__":
    main()
