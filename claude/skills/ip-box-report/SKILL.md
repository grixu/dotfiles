---
name: ip-box-report
description: Computes the IP-box creative-work percentage (% pracy twórczej) for the Alokai Console project from Jira (PL + ES boards) and GitHub for one or more months, and writes a per-ticket evidence CSV to the IP.BOX documentation folder. Use this whenever the user asks to "policz IP box", "% pracy twórczej", "ewidencja IP Box", "ile było twórczej w lipcu", asks for a creative-vs-non-creative split of their tickets, wants the evidence CSV regenerated or an earlier month recomputed — and also when they just name a month or range in an IP-box/tax context ("zrób lipiec", "czerwiec i lipiec", "za sierpień"), without spelling out what to do.
---

# IP-box report

Produces, per month: **% of tickets that are creative work**, plus a CSV listing every
ticket with its classification and the evidence behind it. The unit is the ticket, not
time spent — the ratio is a headcount of work items.

Definition the user works with: **creative = some code or documentation was produced.**
Everything else (releases, verification-only QA, pure customer support) is not.

The user typically gives nothing but a month. Fill in the rest from the defaults below
and get to a number; ask only if something genuinely can't be resolved from the data.

## Defaults

| | |
|---|---|
| Person | Mateusz Gostański — Jira accountId `6422b41b2cee496759ece233`, GitHub `grixu` |
| Jira cloudId | `71594359-163c-4e06-88d3-48a71e62fd87` (alokai.atlassian.net) |
| Boards | `PL` (Console Team) and `ES` (support) |
| Main repo | `vuestorefront/console-monorepo` |
| CSV output | `/Users/mateusz/Library/CloudStorage/GoogleDrive-mateusz.gostanski@gmail.com/Mój dysk/!!FIRMA_MG/IP.BOX/Dokumentacja/ip-box-<YYYY-MM>[-<YYYY-MM>]-mateusz-gostanski.csv` |
| Working files | the session scratchpad, never the repo |

Year defaults to the current one when the user names a bare month. Polish month names
are the normal input ("lipiec" → `2026-07`).

## Step 1 — Pull Jira

One JQL, widened by a week on each side so work that straddles the boundary is visible:

```
assignee was "6422b41b2cee496759ece233" AND updated >= "<start-7d>" AND updated <= "<end+7d>" ORDER BY updated DESC
```

Use `mcp__jira__searchJiraIssuesUsingJql` with `fields: [summary, status, issuetype, created, updated, resolutiondate, project, assignee]` and `maxResults: 100`. The response is
far too large for context and gets written to a file — that is expected, not an error.
Extract with jq instead of reading it, and page through `nextPageToken` until
`hasNextPage` is false:

```bash
jq -r '.issues.nodes[] | [.key, .fields.project.key, .fields.issuetype.name,
  .fields.status.name, (.fields.assignee.displayName//"-"),
  (.fields.resolutiondate//"-")[0:10], .fields.created[0:10], .fields.updated[0:10],
  .fields.summary] | @tsv' <saved-file>
```

This window finds most of the month's work but cannot find all of it — tickets whose code
shipped this month but which close much later fall outside it. Step 2's reconciliation
pass exists to pull those in, so treat this set as a starting point, not the final list.

Keep an issue when any of these holds — the third catches issues closed without a
resolution date, which the obvious filter silently drops:

- resolution date inside the month, or
- status is in progress (`W toku` / `Work in progress`) and it was updated inside the month, or
- status is `Gotowe` with **no** resolution date and it was updated inside the month.

Then drop:

- **Epics** — they aggregate children that are already counted; keeping them inflates the total.
- **Cancelled** issues (`Anulowano`) — nothing was produced.
- Issues assigned to someone else (the `assignee was` operator returns tickets that have since moved on).

## Step 2 — Pull GitHub

```bash
scripts/fetch_github.sh <start> <end>
```

GitHub matters for three separate reasons:

1. **Releases have no tickets.** Count each release PR run by the user as one
   non-creative item. The script prints all authors so you can see which were theirs.
2. **Some work has no Jira ticket at all** — CI fixes, tooling, dependency surgery. Such a
   PR counts as its own creative item. A PR that implements a ticket never does; it is
   evidence for that ticket's month instead (Step 5).
3. **PR dates say when the code was actually written**, which is what Step 5 needs.

Cross-repo results include personal repos (`grixu/*`, side projects) — exclude those, they
are not Alokai Console work. Infra repos (`cloud-terraform-internal-services`,
`cloud-monorepo`, `vsf-hosting-platform-iac`, `enterprise`) are in scope, and their PRs
usually map onto a PL ticket that is already counted.

### Reconcile every PR against a ticket before classifying

Resolve each PR to the ticket it implements — the key sits in the branch name, the title
(`feat(PL-5527): …`), the body or the commits. Three outcomes:

- **Ticket already in the Step 1 set** → the PR is evidence. It fixes that ticket's month
  and belongs in its note. It is not a separate item.
- **Ticket not in the set** → fetch it by key (`key in (PL-1234, PL-5678)`) and add it.
  This is the case Step 1 structurally cannot see: a window built on `updated` misses a
  ticket whose PR merged inside the month but which was closed weeks later. Without this
  pass the item set depends on when somebody happened to click Done, and two runs of this
  skill over the same month legitimately disagree.
- **No ticket at all** → the PR is its own item.

Do this before classifying. Skip it and the same work gets booked twice — once as a loose
PR, once as its ticket.

## Step 3 — Classify

Creative, because code or documentation comes out of them:

- Backend / Frontend / Infra / Design / Automated Testing tasks
- Bugs — a fix is code
- Spikes and research — the deliverable is a document or ADR
- Generic `Zadanie` covering skills, AI context, docs
- PRs with no ticket

Not creative:

- Releases
- QA tasks that only verify something on stage/prod
- Support/operational work where nothing was written — a customer answer, a DB poke, a
  config toggle in an external system
- Rehearsals and dry runs that leave no artifact behind — a demo run-through for a
  marketing recording is work, but nothing was authored, so it does not count

The test that resolves most borderline items: **name the artifact.** If you can point to
the commit, the document or the diagram it produced, it is creative. If the answer is "a
meeting happened" or "it was checked", it is not. Record that artifact in the note field —
a classification you cannot justify in one line is one an accountant cannot defend either.

## Step 4 — Verify the support tickets, don't assume

Support tickets are the one category where the issue type lies in both directions. Read
the description **and all comments** on every ES ticket (and every PL ticket whose title
starts with `SUPPORT`) before classifying:

```bash
jq -r '.issues.nodes[] | "== \(.key) \(.fields.status.name)\n\(.fields.summary)\n"
  + ([.fields.comment.comments[]? | "  [\(.created[0:10])] \(.author.displayName): \((.body|tostring)[0:400])"] | join("\n"))' <saved-file>
```

What to look for: a comment like "I have the fix already", "I released a patch", "added X
to the bootstrapper", or a linked PR means code was produced → creative. An answer to a
question, a password reset, or "this endpoint already exists" means it was not.

Then **deduplicate against the PL board**. A customer-reported bug usually exists twice:
once on ES and once as the PL ticket that carried the fix. Count the pair once — keep the
PL one, drop the ES twin, and note the duplicate in the CSV note field. Counting both
would credit the same code twice and the number stops being defensible.

Support tickets that were only *closed* in the month, with the actual work months
earlier, get `work_in_period: false` rather than being deleted. The script reports with
and without them so the user can pick.

## Step 5 — Attribute each item to the month the work happened

**The ticket is the unit of work, and it owns every PR that implemented it.** A PR becomes
an item of its own only when no ticket covers it. Get this backwards and the same code is
counted twice — once as a loose PR in the month it was merged, once as its ticket in the
month that ticket closed — which is exactly the kind of double count that makes the whole
number indefensible.

Attribute each ticket to the month **its PR was merged**, not the month it was closed.
Resolution date is a decent default and a bad rule: teams close backlogs in bulk, and in
one observed month 40+ tickets created in April were all closed on the same July day.

Order of preference:

1. The merge date of the PR that carried the work — this is when the code was written.
2. Resolution date.
3. For work still in progress: the last-updated date.

Two cases this settles, both seen in practice:

- **Code in May, ticket closed in June.** The ticket belongs to May, on its PR date. Do
  not also count the PR separately, and do not let the ticket reappear in June.
- **Ticket still marked "to do" but its PR is merged.** It counts, in the PR's month. A
  lagging status is a bookkeeping artifact, not evidence that nothing was built.

Set `work_in_period = false` only on **positive** evidence that the work predates the
month: the ticket was created well before it, carries the bulk-close signature, and has no
PR inside the month. A missing PR on its own proves nothing — plenty of work never lands
in these repos. A ticket created and closed inside the same month is in-period work by
default, PR or no PR. Getting this backwards quietly deletes real work from the headline
number.

Items marked false still appear in the evidence trail, and the two variants in Step 6 show
the user what they cost either way.

Cross-check anything whose resolution date clusters on a single day with many other
tickets, and anything created more than a month before it was resolved.

## Step 6 — Build the report

Write the classified items to `items.json` in the scratchpad (schema documented at the top
of the script — one object per item with `month`, `source`, `ref`, `type`, `status`,
`title`, `creative`, `work_in_period`, `note`), then:

`ref` identifies the item and is what duplicate detection keys on, so write it the same
way every time — `PL-5433` / `ES-2720` for tickets, `PR #3465` for the main repo, and
`<repo-name> #2841` for anything else. Improvised abbreviations make two months' reports
impossible to reconcile.

```bash
python3 scripts/build_report.py <scratchpad>/items.json --out "<csv-path>"
```

It refuses to run on duplicate refs, sorts the rows, writes the CSV and prints both
variants as markdown tables:

- **B — only items with work in the period.** The headline number.
- **A — everything, including tickets merely closed in the period.** The conservative floor.

Put the note field to work: it is the audit trail. "duplicate of PL-5436", "PR #3468 +
patch release 5.42.1", "QA verification only", "work Feb, only closed in period" — a year
from now that column is the only thing that explains a classification.

## Step 7 — Report back

Lead with the percentages per month, then the small number of things that shaped them:
which support tickets turned out to contain code, which duplicates were collapsed, which
items were moved to a different month than their resolution date, and what is in the
non-creative bucket. Give the CSV path and confirm it landed in the IP.BOX folder.

Keep both variants visible. The user files this with an accountant, so the reasoning
behind a number matters as much as the number, and a defensible 91% beats a 95% that
falls apart under a question.
