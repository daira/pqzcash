#!/usr/bin/env python3
"""mdBook preprocessor: links out of the book into the repository, and links between the
repository's files that the book includes as chapters.

A chapter may link a file of the repository that lies outside `book/src` by a relative path,
such as `../../../ragu-pcs/pareto-model.py`, which works where the Markdown is read in place:
an editor, or GitHub's view of the source tree. The rendered book has no such files, so this
rewrites those links to the repository on GitHub, `blob/main` for a file and `tree/main` for a
directory (a path ending in `/`). Links that stay inside `book/src` are left alone.

A chapter whose source is an `{{#include}}` of a repository file outside `book/src`, such as the
study's notes under `ragu-pcs/`, has its relative links read from that file's directory, so that
a note links its neighbours as `scripts/x.py` or `other-note.md#section`, which is right where
the file lives. A target that is itself included as a chapter becomes a link to that chapter,
fragment kept, unless the link's text is a code span, which names the file itself and so links
it on GitHub; `ragu-pcs/pareto-template.html` counts as the frontier chapter, which includes the
page generated from it. Any other target inside the repository becomes a GitHub link, and a
target that does not exist fails the build.

A link whose text is the title of the section or chapter that it points to is set as the titles
are: its text is wrapped in a span of class `title-ref`, which `custom.css` gives the headings'
typeface. The text counts as the title if it is the heading's text but for case, begins with a
capital, and has more than one word, so that a scheme's name used as a word in a sentence, which
may also be a section's whole title, is left as it is.
"""

import json
import os
import re
import sys
from pathlib import Path

REPOSITORY = "https://github.com/zcash/pqzcash"
SRC = Path(__file__).resolve().parent / "src"
REPO = SRC.parent.parent
INCLUDE = re.compile(r"\{\{#include\s+([^}\s:]+)")
LINK = re.compile(r"\[([^\]]*)\]\(([^)\s#]+)?(#[^)\s]*)?\)")
SCHEME = re.compile(r"^[a-z][a-z0-9+.-]*:")
# Repository files that stand for a chapter although no chapter includes them directly.
ALIASES = {
    REPO / "ragu-pcs/pareto-template.html": "proof-systems/pcs-frontier.md",
    REPO / "ragu-pcs/REGENERATING.md": "proof-systems/regenerating.md",
}


def included(chapter_path):
    """The repository file outside `book/src` that the chapter's source includes, or None."""
    source = SRC / chapter_path
    if not source.exists() and source.name == "index.md":
        source = source.with_name("README.md")  # mdBook reports README.md as index.md
    if not source.exists():
        return None
    for m in INCLUDE.finditer(source.read_text()):
        target = (source.parent / m.group(1)).resolve()
        if not target.is_relative_to(SRC):
            return target
    return None


def rewrite(content, chapter_path, chapters):
    """Rewrite the chapter's relative links as the module docstring says."""
    source = SRC / chapter_path
    base = included(chapter_path)
    base_dir = base.parent if base else source.parent

    def sub(m):
        text, path, fragment = m.group(1), m.group(2), m.group(3) or ""
        if not path or SCHEME.match(path) or path.startswith("/"):
            return m.group(0)
        target = (base_dir / path).resolve()
        # A link whose text is a code span names the file itself; a title names the chapter.
        if target in chapters and not text.startswith("`"):
            rel = Path(
                os.path.relpath(SRC / chapters[target], source.parent)
            ).as_posix()
            return f"[{text}]({rel}{fragment})"
        if target.is_relative_to(SRC):
            # A book page, which an included note reaches as `../book/src/…`: from the chapter.
            rel = Path(os.path.relpath(target, source.parent)).as_posix()
            return f"[{text}]({rel}{fragment})"
        if not target.is_relative_to(REPO):
            return m.group(0)
        if not target.exists():
            sys.exit(
                f"{chapter_path}: a link to {path}, which is not in the repository"
            )
        kind = "tree" if path.endswith("/") or target.is_dir() else "blob"
        rel = target.relative_to(REPO).as_posix()
        return f"[{text}]({REPOSITORY}/{kind}/main/{rel}{fragment})"

    return LINK.sub(sub, content)


HEADING = re.compile(r"^(#{1,6})[ \t]+(.+?)[ \t]*$", re.M)
HTML_HEADING = re.compile(r'<h[1-6][^>]*\bid="([^"]+)"[^>]*>(.*?)</h[1-6]>', re.S)
TAG = re.compile(r"<[^>]+>")


def plain(text):
    """A heading's or a link's text for comparison: no markup, single spaces, no case."""
    text = TAG.sub("", text).replace("\\", "")
    text = re.sub(r"[`*_]", "", text)
    return " ".join(text.split()).casefold()


def heading_id(title):
    """mdBook's id for a heading: its text in lower case, punctuation dropped, spaces as hyphens."""
    text = TAG.sub("", title).lower()
    return "".join(
        "-" if c.isspace() else c for c in text if c.isalnum() or c in "-_ \t"
    )


def titles_of(chapter):
    """(the chapter's own titles, {heading id: title}) for a chapter, all as `plain` gives them."""
    content = chapter["content"]
    by_id = {
        heading_id(m.group(2)): plain(m.group(2)) for m in HEADING.finditer(content)
    }
    by_id |= {m.group(1): plain(m.group(2)) for m in HTML_HEADING.finditer(content)}
    first = HEADING.search(content)
    own = {plain(chapter["name"])} | ({plain(first.group(2))} if first else set())
    return own, by_id


def style_title_links(content, chapter_path, titles):
    """Wrap the text of each link that is its target's title in a span of class `title-ref`."""
    source = SRC / chapter_path

    def sub(m):
        text, path, fragment = m.group(1), m.group(2), m.group(3) or ""
        if path and (SCHEME.match(path) or path.startswith("/")):
            return m.group(0)
        target = chapter_path
        if path:
            resolved = (source.parent / path).resolve()
            if not resolved.is_relative_to(SRC):
                return m.group(0)
            target = resolved.relative_to(SRC).as_posix()
        if target not in titles:
            return m.group(0)
        own, by_id = titles[target]
        wanted = {by_id.get(fragment[1:])} if fragment else own
        said = plain(text)
        if said not in wanted or not text[:1].isupper() or " " not in said:
            return m.group(0)
        return f'[<span class="title-ref">{text}</span>]({path or ""}{fragment})'

    return LINK.sub(sub, content)


def walk(items):
    """Every chapter with a path, in reading order."""
    for item in items:
        chapter = item.get("Chapter") if isinstance(item, dict) else None
        if not chapter:
            continue
        if chapter.get("path"):
            yield chapter
        yield from walk(chapter.get("sub_items", []))


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "supports":
        sys.exit(0)
    book = json.load(sys.stdin)[1]  # after the preprocessor context
    # mdBook 0.5 calls the book's top-level list `items`; earlier versions called it `sections`.
    chapters = list(walk(book.get("items", book.get("sections", []))))
    by_source = dict(ALIASES)
    for chapter in chapters:
        source = included(chapter["path"])
        if source:
            by_source[source] = chapter["path"]
    for chapter in chapters:
        chapter["content"] = rewrite(chapter["content"], chapter["path"], by_source)
    titles = {chapter["path"]: titles_of(chapter) for chapter in chapters}
    for chapter in chapters:
        chapter["content"] = style_title_links(
            chapter["content"], chapter["path"], titles
        )
    json.dump(book, sys.stdout)


if __name__ == "__main__":
    main()
