---
name: pr-jira-sync
description: Audit my vuestorefront PRs from the last week against their PL Jira tickets (status + fix version), report drift, fix it after confirmation.
disable-model-invocation: true
---

# PR ↔ Jira sync

Every PR I authored in the `vuestorefront` org in the window must have a PL ticket whose
**status** and **fix version** match the PR. This skill finds the drift, reports it,
and fixes it once I confirm.

Talk to me in the language of my prompt; ticket content you write stays English.
Argument: window start (`YYYY-MM-DD` or "2 tygodnie"); default today − 7 days.

Jira: cloudId `71594359-163c-4e06-88d3-48a71e62fd87`, project `PL`. Jira search
results with many issues overflow the tool limit and land in a file. Read them with
`jq` from that file and ask for only `status`, `fixVersions`, `assignee`, `parent`, `summary`.

## 1. Collect PRs

Take every PR I authored in `vuestorefront` that was updated in the window. Keep those
merged in the window and every open one. Drop release PRs (`build: release …`). They
belong to a Jira version, not a ticket.

```bash
S=<scratchpad>; SINCE=<window start>
gh search prs --author @me --owner vuestorefront --updated ">=$SINCE" --limit 200 \
  --json repository,number | jq -r '.[] | "\(.repository.name) \(.number)"' |
while read -r r n; do
  for try in 1 2 3; do
    gh pr view "$n" -R "vuestorefront/$r" \
      --json number,state,title,headRefName,body,mergedAt,mergeCommit,isDraft |
      jq -c --arg r "$r" '. + {repo: $r}' && break
  done
done > "$S/prs.jsonl"
```

Write each record as JSON and filter with `jq`. Splitting TSV with `read` in zsh
collapses empty fields and shifts the columns. In `jq`, a key regex needs a
non-capturing group, `scan("(?i)\\b(?:PL|CLOUD)-[0-9]+")`. With a capturing group,
`scan` returns arrays and `ascii_upcase` breaks. Compare the PR count with the search
count. A `gh` timeout drops a PR silently.

## 2. Map each PR to its ticket

Try these in order and stop at the first hit:

1. A key in the title or branch name.
2. The key under the body's `### Issue` heading.
3. A PL ticket assigned to me whose summary states the same change. Search with
   `assignee = currentUser() AND updated >= <window start>`. Example: "let
   organization members read org credentials" → PL-5963.
4. If none of these hits, the PR has no ticket.

Other keys in the body point to follow-ups or dependencies ("also happens on `main`,
tracked in PL-5918"). They never count as the PR's own ticket. A CLOUD-* key belongs to
another team, so leave it out of the expectations.

The criterion: every collected PR is mapped to a ticket, or marked no ticket.

## 3. Derive the expected state

**Status:**
- Every PR of the ticket is merged → `Gotowe`.
- At least one PR of the ticket is open → `CR`.

A ticket can span several PRs, across repos too (iac + internal-services).

**Fix version.** This applies only to tickets whose PRs live in `console-monorepo`.
Infra-only tickets keep what they have, or get `Console 5.NEXT` if they have none.

1. Run `git -C <console-monorepo> fetch -q --tags origin`.
2. For each merged PR, `git tag --contains <mergeCommit>` and take the lowest tag
   (`sort -V | head -1`).
3. A hotfix cherry-picks commits, so its SHAs differ from main. For a merged PR with no
   tag yet, check the subjects of each recent tag range,
   `git log --format=%s <prev-tag>..<tag>`, for `(#<n>)`.
4. Map the tag to the Jira version: `X.Y.0` → `Console X.Y`; `X.Y.Z` (Z>0) →
   `Console X.Y.Z`.
5. If no tag contains the PR, or the PR is open, the version is `Console 5.NEXT`.

Feature-flag versions such as `Console 5.ROLES` and `Xenos` are deliberate, so keep them.
When a ticket's PRs land in different releases, report that and ask me which version to
keep.

## 4. Report

Fetch status, fixVersions and assignee for all mapped keys in one JQL `key in (…)`.
Then show tables with only the drift:

- merged PR → ticket not `Gotowe`;
- open PR → ticket not `CR`;
- wrong or missing fix version;
- ticket without an assignee;
- PR without a ticket.

Close with the count of PRs whose ticket is in order.

Ask me about the cases only I can judge. Let me choose several at once
(AskUserQuestion, `multiSelect`):

- **Ticket in `Gotowe`, PR still open** (a follow-up on a closed ticket): a new ticket or
  reopen?
- **Merged, but the ticket is `W toku`:** does work remain after the deploy (apply,
  rotation, cleanup), or is it done?
- **PR without a ticket:** create one, attach it to an existing one, or leave it?

Change Jira only after I confirm.

## 5. Apply

PL transition ids (the workflow is shared across issue types):

| From | Transition | To |
|---|---|---|
| any | `41` | Gotowe |
| CR | `4` (Merge, Done) | Gotowe |
| Do zrobienia | `191` | Selected |
| Selected | `5` (Task started) | W toku |
| W toku | `201` | CR |

To reach CR from `Do zrobienia`, chain 191 → 5 → 201. If an id is rejected, call
`getTransitionsForJiraIssue` and use the transition whose `to.name` matches.

- Set the assignee to my accountId (from `atlassianUserInfo`) where it is empty.
- Set fix versions by name (`{"fixVersions": [{"name": "Console 5.NEXT"}]}`). This
  replaces the list, so include the versions that should stay.
- A new follow-up ticket goes under the original ticket's epic (`parent`). Base its
  Goals and Links on the PR body. Set the fix version from step 3, give it my
  assignee, and chain it to CR. Offer to move the new key into the PR title and body.
  Leave the branch alone: renaming a head branch closes the PR.

## 6. Verify

Run steps 1–4 again from scratch. PRs merge during the run, so the verify pass often
finds new drift. When it does, fix it as step 5 describes and verify again. The
skill is done when the verify pass reports no drift apart from what I chose to leave.
