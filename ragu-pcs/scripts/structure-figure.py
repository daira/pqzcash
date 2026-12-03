#!/usr/bin/env python
"""Draw the figure of a Kishu transaction's structure on the page "What Kishu is made of":
the directed acyclic graph of its nodes, the nodes packed into steps, a later step merging the
two that it takes in, and the one masking fold.

The figure is an inline SVG inside <figure id="structure-figure"> ... </figure> in
kishu-made-of.md. This script holds its layout; edit the layout here and run

    python scripts/structure-figure.py --write

from the ragu-pcs directory to rewrite the figure in place. Without --write it checks that the
page's figure is the one this script draws, and exits 1 if not. The colours are the book
theme's variables, so the figure follows the theme. Lengths in it are not to scale.
"""

import pathlib
import re
import sys

PAGE = pathlib.Path(__file__).resolve().parent.parent / "kishu-made-of.md"
BAR = 36  # the height of a bar
# The transaction's nodes, a directed acyclic graph: each node's left edge, top, and width, and
# the edges, from a node to one that uses its output.
NODES = {
    "node 1": (20, 42, 110),
    "node 2": (20, 94, 70),
    "node 3": (250, 42, 150),
    "node 4": (520, 94, 120),
}
EDGES = (("node 1", "node 3"), ("node 2", "node 3"), ("node 2", "node 4"), ("node 3", "node 4"))
# Its steps: the left edge, the top, the title, and the parts as (class, width, label). Every
# step is 220 wide. A part's class is one of the styles below.
STEPS = (
    (20, 220, "step 1: no merge", (("node", 110, "node 1"), ("unused", 110, ""))),
    (20, 300, "step 2: no merge", (("node", 70, "node 2"), ("unused", 150, ""))),
    (
        420,
        260,
        "step 3",
        (
            ("merge", 50, "merge"),
            ("node", 85, "node 3"),
            ("node", 65, "node 4"),
            ("unused", 20, ""),
        ),
    ),
)
LEGEND = (
    ("node", "a node's circuit: digits in use"),
    ("merge", "the merge of the steps taken in"),
    ("unused", "unused positions"),
)
STYLE = (
    "#structure-figure text { fill: currentColor; } "
    "#structure-figure .small { font-size: 12.5px; } "
    "#structure-figure rect { stroke: currentColor; stroke-width: 1; } "
    "#structure-figure .node { fill: var(--table-alternate-bg, #eee); } "
    "#structure-figure .merge { fill: var(--quote-bg, #ddd); } "
    "#structure-figure .unused { fill: none; stroke-dasharray: 4 3; } "
    "#structure-figure .mask { fill: var(--links, #48c); fill-opacity: 0.25; } "
    "#structure-figure .arrow, #structure-figure .edge { fill: none; stroke: currentColor; "
    "marker-end: url(#structure-arrowhead); } "
    "#structure-figure .arrow { stroke-width: 1.2; } "
    "#structure-figure .edge { stroke-width: 0.8; }"
)
TITLE = (
    "A Kishu transaction: a directed acyclic graph of nodes, packed into steps, a step merging "
    "the two that it takes in, and one masking fold"
)
# The description that a screen reader gives in place of the drawing.
DESCRIPTION = (
    "Four nodes form a directed acyclic graph: node 3 uses the outputs of nodes 1 and 2, and "
    "node 4 uses those of nodes 2 and 3. The nodes are packed into three steps of equal length. "
    "Step 1 holds node 1 and some unused positions, and no merge. Step 2 holds node 2 and some "
    "unused positions, and no merge. Step 3 holds one merge, then nodes 3 and 4, then unused "
    "positions. Steps 1 and 2 each pass a proof and an accumulator to the merge in step 3, "
    "which folds the two accumulators into one. After step 3, the fold adds a mask as long as "
    "a step to the last accumulator, and the masked accumulator goes to the aggregator."
)
CAPTION = (
    "A transaction of four nodes in three steps. The last accumulator is one step long, and the "
    "mask has a coordinate for each of its digits, used or not. Lengths are not to scale."
)


def bar(x, y, width, style, label, corner=0):
    """One part of a bar, with its label centred in it; `corner` rounds its corners."""
    rounding = f' rx="{corner}"' if corner else ""
    out = f'<rect class="{style}" x="{x}" y="{y}" width="{width}" height="{BAR}"{rounding}/>'
    if label:
        out += f'<text x="{x + width / 2:g}" y="{y + 23}" text-anchor="middle">{label}</text>'
    return out


def text(x, y, body, small=False, anchor=None):
    attrs = (' class="small"' if small else "") + (f' text-anchor="{anchor}"' if anchor else "")
    return f'<text x="{x}" y="{y}"{attrs}>{body}</text>'


def arrow(path):
    return f'<path class="arrow" d="{path}"/>'


def edge(source, target):
    """An arrow from the right edge of one node to the left edge of another."""
    sx, sy, sw = NODES[source]
    tx, ty, _ = NODES[target]
    return f'<path class="edge" d="M{sx + sw} {sy + BAR / 2:g} L{tx - 2} {ty + BAR / 2:g}"/>'


def figure():
    rows = [
        text(20, 22, "A transaction's nodes, each with its circuit, in a directed acyclic graph")
    ]
    # A node of the graph has rounded corners; its circuit, compiled into a step, is square.
    rows += [bar(x, y, width, "node", name, corner=6) for name, (x, y, width) in NODES.items()]
    rows += [edge(source, target) for source, target in EDGES]
    rows.append(text(20, 180, "Its steps, each one committed witness of the same chosen length"))
    for left, top, title, parts in STEPS:
        rows.append(text(left, top - 8, title, small=True))
        x = left
        for style, width, label in parts:
            rows.append(bar(x, top, width, style, label))
            x += width
    # Two steps' proofs and accumulators go to the merge in the step that takes them in.
    rows += [arrow(f"M240 {y} L416 {to}") for y, to in ((238, 270), (318, 286))]
    rows.append(text(330, 222, "proofs and accumulators", small=True, anchor="middle"))
    # The fold: the last accumulator, the mask of the same length, and what is handed over.
    rows.append(arrow("M530 296 V336"))
    rows.append(text(20, 380, "The fold, once for the transaction"))
    rows.append(bar(420, 340, 220, "node", "last accumulator"))
    rows.append(text(406, 399, "+", anchor="end"))
    rows.append(bar(420, 376, 220, "mask", "mask"))
    rows.append(arrow("M530 412 V440"))
    rows.append(
        text(530, 460, "masked accumulator, to the aggregator", small=True, anchor="middle")
    )
    for row, (style, label) in enumerate(LEGEND):
        y = 416 + 20 * row
        rows.append(f'<rect class="{style}" x="20" y="{y}" width="22" height="14"/>')
        rows.append(text(50, y + 12, label, small=True))
    return (
        '<figure id="structure-figure">\n'
        '<svg viewBox="0 0 760 480" role="img" aria-labelledby="structure-title structure-description" '
        'style="width: 100%; max-width: 760px; color: var(--fg); font-size: 14.5px">\n'
        f'<title id="structure-title">{TITLE}</title>\n'
        f'<desc id="structure-description">{DESCRIPTION}</desc>\n'
        f"<style>{STYLE}</style>\n"
        '<defs><marker id="structure-arrowhead" viewBox="0 0 10 10" refX="9" refY="5" '
        'markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
        '<path d="M0 0 L10 5 L0 10 z" fill="currentColor"/></marker></defs>\n'
        + "\n".join(rows)
        + "\n</svg>\n"
        f"<figcaption>{CAPTION}</figcaption>\n"
        "</figure>\n"
    )


def main():
    page = PAGE.read_text()
    block = re.compile(r'<figure id="structure-figure">\n.*?</figure>\n', re.S)
    found = block.findall(page)
    assert len(found) == 1, "the page should hold the figure once"
    drawn = figure()
    if "--write" in sys.argv:
        PAGE.write_text(page.replace(found[0], drawn))
    elif found[0] != drawn:
        sys.exit(f"{PAGE.name}: the figure is not the one this script draws; run it with --write")


if __name__ == "__main__":
    main()
