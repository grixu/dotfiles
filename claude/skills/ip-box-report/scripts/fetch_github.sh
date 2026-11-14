#!/usr/bin/env bash
# Collect the GitHub side of the IP-box evidence for one date range.
#
#   ./fetch_github.sh 2026-07-01 2026-07-31 [author] [repo]
#
# Prints three sections: merged PRs in the main repo, release PRs (with author, so you
# can tell which releases were actually run by the author), and PRs in every other repo.
# Cross-repo results include personal repos — drop anything outside the work org by hand.

set -euo pipefail

FROM="${1:?usage: fetch_github.sh FROM TO [author] [repo]}"
TO="${2:?usage: fetch_github.sh FROM TO [author] [repo]}"
AUTHOR="${3:-grixu}"
REPO="${4:-vuestorefront/console-monorepo}"

echo "=== merged PRs by ${AUTHOR} in ${REPO} (${FROM}..${TO}) ==="
gh pr list --repo "$REPO" --author "$AUTHOR" --state all --limit 300 \
  --search "merged:${FROM}..${TO}" \
  --json number,title,mergedAt,url \
  --jq '.[] | [.mergedAt[0:10], "PR #\(.number)", .title] | @tsv' | sort

echo
echo "=== open / unmerged PRs by ${AUTHOR} created in the range (work delivered but not merged yet) ==="
gh pr list --repo "$REPO" --author "$AUTHOR" --state all --limit 300 \
  --search "created:${FROM}..${TO}" \
  --json number,title,createdAt,mergedAt,state \
  --jq '.[] | select(.mergedAt == null) | [.createdAt[0:10], "PR #\(.number)", .state, .title] | @tsv' | sort

echo
echo "=== release PRs in the range, ALL authors (count only the ones by ${AUTHOR}) ==="
gh pr list --repo "$REPO" --state merged --limit 300 \
  --search "release in:title merged:${FROM}..${TO}" \
  --json number,title,author,mergedAt \
  --jq '.[] | [.mergedAt[0:10], "PR #\(.number)", .author.login, .title] | @tsv' | sort

echo
echo "=== PRs by ${AUTHOR} in other repos (infra, IaC, enterprise, ...) ==="
gh search prs --author "$AUTHOR" --created "${FROM}..${TO}" --limit 100 \
  --json repository,number,title,createdAt \
  --jq '.[] | [.createdAt[0:10], .repository.nameWithOwner, "#\(.number)", .title] | @tsv' \
  | grep -v "$(basename "$REPO")" | sort
