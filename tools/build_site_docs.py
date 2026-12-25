#!/usr/bin/env python3
"""Builds site/docs.html from the Markdown guides in docs/.

Usage: python3 tools/build_site_docs.py   (needs `pip install markdown`)
Edit the Markdown, never site/docs.html by hand.
"""
import html
import re
from pathlib import Path

import markdown

ROOT = Path(__file__).resolve().parent.parent
GH = "https://github.com/PrometheanForgeStudio/aion/blob/main/"
PAGES = [
    ("getting-started", "Getting started"),
    ("user-guide", "User guide"),
    ("controls", "Controls"),
    ("configuration", "Configuration"),
    ("development", "Development"),
    ("troubleshooting", "Troubleshooting & FAQ"),
]
PAGE_IDS = {p for p, _ in PAGES}

# Take the nav header from index.html so both pages always match.
index = (ROOT / "site/index.html").read_text()
HEADER = re.search(r'<header class="nav">.*?</header>', index, re.S).group(0)
HEADER = HEADER.replace('href="#top"', 'href="index.html"')
HEADER = re.sub(r'href="#(features|myth|faq|support)"', r'href="index.html#\1"', HEADER)
FOOTER = re.search(r"<footer>.*?</footer>", index, re.S).group(0)


def gh_slug(text):
    text = re.sub(r"<[^>]+>", "", text).strip().lower()
    text = re.sub(r"[^\w\- ]", "", text)
    return text.replace(" ", "-")


def rewrite_links(md_text, page):
    def repl(m):
        label, target = m.group(1), m.group(2)
        if target.startswith(("http://", "https://", "mailto:")):
            return m.group(0)
        path, _, anchor = target.partition("#")
        if not path:  # same-page anchor
            return f"[{label}](#{page}-{anchor})"
        stem = path[:-3] if path.endswith(".md") else None
        if stem in PAGE_IDS:
            return f"[{label}](#{stem}-{anchor})" if anchor else f"[{label}](#{stem})"
        # anything else points into the repository
        norm = (Path("docs") / path).as_posix()
        norm = str(Path(norm)).replace("\\", "/")
        parts = []
        for seg in norm.split("/"):
            if seg == "..":
                parts.pop()
            else:
                parts.append(seg)
        return f"[{label}]({GH}{'/'.join(parts)})"

    return re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", repl, md_text)


body, side = [], []
for page, title in PAGES:
    src = rewrite_links((ROOT / f"docs/{page}.md").read_text(), page)
    md = markdown.Markdown(
        extensions=["tables", "fenced_code", "toc"],
        extension_configs={
            "toc": {
                "baselevel": 2,
                "slugify": lambda v, s, p=page: f"{p}-{gh_slug(v)}",
            }
        },
    )
    out = md.convert(src)
    # The H1 becomes the section heading; give it the page id.
    out = re.sub(r'<h2 id="[^"]+">', f'<h2 id="{page}-top">', out, count=1)
    body.append(f'<article class="doc" id="{page}">\n{out}\n</article>')
    subs = []
    for h1 in md.toc_tokens:
        for h in h1["children"]:
            subs.append(f'<a class="s" href="#{h["id"]}">{h["name"]}</a>')
    side.append(f'<a class="top" href="#{page}">{html.escape(title)}</a>' + "".join(subs))

page_html = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Aion documentation</title>
<meta name="description" content="Documentation for Aion, the controller-first Android launcher for emulated games: setup, user guide, controls, configuration, development and troubleshooting.">
<meta name="theme-color" content="#0b0f19">
<link rel="icon" href="favicon.svg" type="image/svg+xml">
<link rel="stylesheet" href="style.css">
</head>
<body>
{HEADER}
<main id="top">
<div class="wrap docs">
<nav class="docnav" aria-label="Documentation">
<a class="top" href="#overview">Overview</a>
{chr(10).join(side)}
</nav>
<div class="docbody">
<article class="doc" id="overview">
<h2>Aion documentation</h2>
<p>Aion is a controller-first Android launcher for emulated games. These guides cover setup, every screen, configuration and development. The same text lives in the <a href="https://github.com/PrometheanForgeStudio/aion/tree/main/docs">docs folder</a> of the repository.</p>
<blockquote><p><strong>Status:</strong> Aion is in development and has no public release. Feature descriptions reflect the current source.</p></blockquote>
<ul>
{chr(10).join(f'<li><a href="#{p}">{html.escape(t)}</a></li>' for p, t in PAGES)}
</ul>
</article>
{chr(10).join(body)}
</div>
</div>
</main>
{FOOTER}
</body>
</html>
"""
(ROOT / "site/docs.html").write_text(page_html)
print("wrote site/docs.html", len(page_html), "bytes")
