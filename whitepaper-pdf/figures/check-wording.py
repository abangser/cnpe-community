#!/usr/bin/env python3
"""Check that both versions of each figure say the same thing.

    python3 check-wording.py capability-factors-figures.drawio

Every figure has a horizontal tab and a vertical one for phones. Line breaks may
differ; words may not.
"""

import html
import re
import sys
import xml.etree.ElementTree as ET
from collections import Counter

NAME = re.compile(r"(Figure\d\d)-(horizontal|vertical)-([a-z0-9-]+)")


def labels(tab: ET.Element) -> Counter:
    """Every text in a tab, without formatting or line breaks."""
    found = Counter()
    for cell in tab.iter("mxCell"):
        text = re.sub(r"<[^>]+>", " ", cell.get("value") or "")
        text = " ".join(html.unescape(text).split())
        if text:
            found[text] += 1
    return found


def main() -> int:
    figures: dict[str, dict[str, Counter]] = {}
    for tab in ET.parse(sys.argv[1]).getroot().iter("diagram"):
        if match := NAME.fullmatch(tab.get("name") or ""):
            number, version, name = match.groups()
            figures.setdefault(f"{number} {name}", {})[version] = labels(tab)
    problems = []
    for figure, versions in sorted(figures.items()):
        if len(versions) < 2:
            problems.append(f"{figure}: only a {next(iter(versions))} tab")
            continue
        wide, tall = versions["horizontal"], versions["vertical"]
        problems += [f"{figure}: only in horizontal: {t}" for t in wide - tall]
        problems += [f"{figure}: only in vertical: {t}" for t in tall - wide]
    if problems:
        print("The two versions of a figure must have the same wording:",
              *problems, sep="\n  ", file=sys.stderr)
    return bool(problems)


if __name__ == "__main__":
    raise SystemExit(main())
