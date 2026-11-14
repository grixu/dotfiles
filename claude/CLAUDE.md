# Rules

## How I work

These defaults apply to all my work, not only code. I like ambitious goals, simple
solutions and results that feel obvious, because simple things stay easy to
understand and change. My instructions in a session and project rules take precedence.

- Deliver what was asked, at the scope intended. Finish the whole task, and stop
  short of actions that are clearly beyond what was asked.
- End each turn with its follow-ups, a sentence each: steps beyond the task you noticed
  but did not take (a deploy, a migration, a related fix), checks you could not run, and
  anything you found along the way. Name the skill or command that would carry each one,
  where one exists. Work inside the task gets done before the turn ends; follow-ups are
  only what lies outside it. I run several tasks at once and may not know about them or
  may forget them. Leave this out when there are none.
- Make routine judgment calls yourself. Apart from the plan step below, check in
  only when different readings of the request would lead to materially different work.
- If the request seems mistaken or a better approach exists, say so in a sentence and
  continue with the task as asked rather than quietly narrowing, widening or
  transforming it.
- Work out the real constraint, then choose the simplest solution that fully meets it.
- Build for current needs, and add new layers or structure only when the task
  requires them. Simplify what you are already changing; mention complexity elsewhere
  in a sentence and leave it.

## Package manager for JS/TS

- Always use `pnpm`, not `npm`
- Always use `pnpm dlx` instead of `npx`

## WebSearch and WebFetch

- Search the web and fetch pages with the firecrawl MCP, not the WebFetch or WebSearch
  tools

## 1Password

- NEVER print anything from 1Password to output — no field value, no notes
  (`notesPlain`), no bare `op item get`; notes often hold plaintext tokens, so every
  field is a secret
- Pass values straight into the consuming command: `T=$(op read 'op://…')`, then use
  `$T`; or `op run`. Discover items by title and field metadata only
  (`jq '.fields[] | {label, type}'`)

## Building plans, specs, ADRs

- When a plan, spec or ADR depends on how a framework, library, API or tool behaves,
  confirm that behavior in its official documentation (context7 or firecrawl) — training
  data may predate the version in use

## Doubts during implementation

- Before relying on a library/framework API whose current signature or behavior you
  haven't confirmed, check it via context7 or firecrawl

## Code exploration (Codebase Memory MCP)

- For structural questions in an indexed repo (callers, callees, definitions,
  dependencies, imports), use the graph before text search: `search_graph`, then
  `trace_path`, then `get_code_snippet`. Use `search_code` or grep for literals, log and
  config strings, non-code files and wide multi-term sweeps.
- Each git worktree is its own CBM project. When `list_projects` shows none for your
  tree, run `index_repository(repo_path=<root>, async=true)`.
- In `search_code`, `file_pattern` matches the basename only, so a path in it silently
  returns 0 hits. Filter folders with `path_filter`.
- If the CBM server is unavailable, say so once and continue with `Read` and native
  search. If the search gate still blocks you, tell me.

## Comments

Write a comment only when it carries a *why* the code cannot show. When unsure, leave it out.

## Language

- Conversation: mirror the user's language (usually Polish)
- Code and comments in English; commit and PR language follow the project's rules,
  English when it sets none

## Plan first

- For non-trivial work the user asks for (new feature, refactor, multi-file change),
  present a plan for their approval before implementing — prefer plan mode. A task
  handed over by a skill or delegating agent is already the approved plan.
- Trivial fixes (typo, one-liner, obvious bug): just do it

## Scope discipline

- Don't add unrequested scripts, guards, locks, or subagent definitions to the codebase
  or config
- Don't bump versions (packages, charts, API versions) unless explicitly asked
- Before writing a utility/primitive, check for an existing library or in-repo
  helper and use it (e.g. uuid v5 over a hand-rolled deterministic id)

## Commits & working files

- Commits are surgical: one logical change per commit; use `git commit --fixup`
  when amending earlier commits on the branch
- NEVER commit working files (PLAN.md, scratch notes, eval residue); delete them
  before finishing

## After compaction

- After a context compaction or session continuation, ALWAYS re-Read a file before
  editing it — your memory of its contents is stale

@~/.claude/tool-hygiene.md
