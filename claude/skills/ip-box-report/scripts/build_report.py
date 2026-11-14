#!/usr/bin/env python3
"""Turn a classified list of work items into the IP-box evidence CSV plus per-month percentages.

The judgement calls (creative vs not, duplicates, which month the code was written in)
happen upstream in the agent. This script only validates, sorts, writes and counts, so
the arithmetic is identical every time the report is regenerated.

Input JSON: either a bare array of items or {"items": [...]}. One item:

  {
    "month": "2026-07",              # YYYY-MM, the month the work was performed
    "source": "Jira" | "GitHub",
    "ref": "PL-5433" | "PR #3465",   # unique per item
    "type": "Backend Task",
    "status": "Gotowe",
    "title": "...",
    "creative": true,                # code or documentation was produced
    "work_in_period": true,          # false = only administratively closed in the period
    "note": "why it was classified this way / evidence"
  }
"""

import argparse
import csv
import json
import re
import sys
from collections import Counter, OrderedDict

FIELDS = ["month", "source", "ref", "type", "status", "title", "creative", "work_in_period", "note"]
MONTH_RE = re.compile(r"^\d{4}-(0[1-9]|1[0-2])$")


def main():
    args = parse_args()
    items = normalize(load_items(args.input))
    report_problems(items)

    items.sort(key=lambda i: (i["month"], not i["creative"], i["source"], i["ref"]))
    write_csv(items, args.out)

    print(render_summary(items))
    print(f"\nCSV: {args.out}  ({len(items)} pozycji)")


def parse_args():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("input", help="path to the classified items JSON")
    p.add_argument("--out", required=True, help="path of the CSV to write")
    return p.parse_args()


def load_items(path):
    with open(path) as fh:
        data = json.load(fh)
    return data["items"] if isinstance(data, dict) else data


def normalize(raw):
    items = []
    for index, item in enumerate(raw):
        missing = [f for f in FIELDS if f not in item]
        if missing:
            die(f"item #{index} ({item.get('ref', '?')}) is missing: {', '.join(missing)}")
        if not MONTH_RE.match(str(item["month"])):
            die(f"item {item['ref']} has month={item['month']!r}, expected YYYY-MM")
        items.append({**item, "creative": as_bool(item["creative"]), "work_in_period": as_bool(item["work_in_period"])})
    return items


def as_bool(value):
    if isinstance(value, bool):
        return value
    return str(value).strip().upper() in ("TAK", "TRUE", "YES", "1")


def report_problems(items):
    if not items:
        die("no items to report on")
    duplicates = [ref for ref, n in Counter(i["ref"] for i in items).items() if n > 1]
    if duplicates:
        # The same code counted twice would silently skew the ratio, so refuse rather than warn.
        die(f"duplicate refs: {', '.join(sorted(duplicates))}")


def write_csv(items, path):
    with open(path, "w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=FIELDS)
        writer.writeheader()
        for item in items:
            writer.writerow({**item,
                             "creative": "TAK" if item["creative"] else "NIE",
                             "work_in_period": "TAK" if item["work_in_period"] else "NIE"})


def render_summary(items):
    months = sorted({i["month"] for i in items})
    variants = OrderedDict([
        ("B — tylko pozycje z pracą w okresie (rekomendowany)", [i for i in items if i["work_in_period"]]),
        ("A — wszystko, łącznie z ticketami zamkniętymi administracyjnie", items),
    ])

    out = []
    for label, subset in variants.items():
        out.append(f"\n## Wariant {label}\n")
        out.append("| Okres | Twórcze | Nietwórcze | Razem | % |")
        out.append("|---|---|---|---|---|")
        for month in months:
            out.append(row(month, [i for i in subset if i["month"] == month]))
        if len(months) > 1:
            out.append(row("**Łącznie**", subset))
    return "\n".join(out)


def row(label, subset):
    if not subset:
        return f"| {label} | 0 | 0 | 0 | — |"
    creative = sum(1 for i in subset if i["creative"])
    total = len(subset)
    return f"| {label} | {creative} | {total - creative} | {total} | **{100 * creative / total:.2f}%** |"


def die(message):
    sys.exit(f"build_report: {message}")


if __name__ == "__main__":
    main()
