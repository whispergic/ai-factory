# ai-factory — project context (PoC)

## What this is
A factory for AI agents: a repository with no product code. It holds the rules,
scripts and (later) tooling that let an agent take a task, change one or more
repositories in the organization, verify the changes and open PRs.

## PoC principles
- Baby steps: one small step at a time; every step ends with a check you can see.
- Local laptops only. No servers, CI agents or containers at this stage.
- Claude Code on a subscription, no API keys.
- No over-engineering: don't propose anything the current step doesn't need.
  Write ideas for later under "Deferred" instead of doing them.

## GitHub
- Organization: `whispergic`, Free plan.
- Repositories:
  - `ai-factory` — this factory (policies, scripts, docs).
  - `sh4r-common` — shared building blocks: clock, logger, serializers (TypeScript + Bun).
  - `sh4r-channel` — transport-independent bidirectional channel: `IBiChannel`, factory,
    envelope, `BiChannel` base class (TypeScript + Bun).
  - `sh4r-channel-iroh` — iroh transport for `sh4r-channel` (TypeScript + Bun).
  - `sh4r-rpc` — RPC over `IBiChannel`: Zod-described services, `RpcPeer` with unary and
    streaming calls, events, OpenTelemetry (TypeScript + Bun).
- New repository checklist (owner's decisions, Claude only suggests them):
  - It needs a first commit on `main` (for example a README from the web UI). An empty repo has no
    base for a PR.
  - Apply the policies: `scripts/apply-github-policies.sh <repo>`. Only run it when the owner
    asks, because it changes live organization settings.
  - Add the repo to the list above.
- Organization rulesets aren't enforced on the Free plan → the ruleset is applied to each
  repository separately. Source of truth: `policies/github/rulesets/main-protection.json`.
- Rules for `main`: changes only via PR, squash-merge only, linear history,
  no force-push, no branch deletion. PR title = commit message on `main`.
  Branches are deleted automatically after merge.

## Who makes changes
- For the PoC everything runs under the owner's main GitHub account: Claude Code runs
  locally with the owner's `gh` login, pushes branches and opens PRs.
- The owner reviews and merges. The ruleset requires 0 approvals, because GitHub
  doesn't let you approve your own PR.
- A separate bot identity is deferred (see below).

## Working on target repositories
- Always start Claude Code in `ai-factory`, so these rules and the skills apply.
- Skills live in `.claude/skills/`. For TypeScript repos use `typescript-developer`.
- Target repositories are cloned into `workspace/<repo>`, which git ignores in `ai-factory`:
  `gh repo clone whispergic/<repo> workspace/<repo>`.
- Every git and `gh` command for a target repo runs inside its folder
  (`cd workspace/<repo>` or `git -C workspace/<repo> …`). Branches, commits and PRs go
  to that repo, never to `ai-factory`.
- Formatting and linting: one Biome config, `biome.json` in the `ai-factory` root, covers all of
  `workspace/`. Run `bun install` once in `ai-factory`, then `bun run check` / `bun run fix`
  (optionally with a path such as `workspace/<repo>`).
- Commands for all repos in `workspace/`, run from the `ai-factory` root:
  - `bun run setup`: clone the organization's repos that are missing, `bun install` everywhere.
  - `bun run test` / `bun run typecheck`: in every repo (not `bun test`, which is Bun's own runner).
  - `bun run verify`: Biome check, typecheck and tests for everything.

## Git flow
- Trunk-based: `main` is always working; branches are short-lived.
- Branches: `agent/<task>-<slug>` for changes made by Claude Code; `feat/…`, `fix/…`, `chore/…` for humans.
- Commit messages and PR titles follow Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:` …).
- A change across several repos = one branch and one PR per repo, opened in dependency order
  (`sh4r-common` first). The PR descriptions say which PRs belong together.

## Plan and status
- [x] Step 1. Ruleset on `main` in both repositories; a direct push to `main` is rejected.
- [x] Step 2. Started in `ai-factory`, Claude Code clones `sh4r-common` into `workspace/`,
      makes a small change on an `agent/…` branch, pushes it and opens a PR in `sh4r-common`;
      the owner reviews and squash-merges.

## Deferred (not now)
Separate bot identity for changes (machine user or GitHub App), factory CLI in Bun,
automated multi-repository tasks, containers/sandboxes, release-please and releases,
packs/plugins, other agents (Codex, Antigravity).

## Rules for Claude in this repository
- Never push to `main` and never merge PRs.
- Run `git push` and `gh pr create` only when the human explicitly asks.
- Before each step, say briefly what will be done and how to check the result.
