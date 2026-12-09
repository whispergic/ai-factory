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
  - `sh4r-common` — first target repository (stack: TBD).
- Organization rulesets aren't enforced on the Free plan → the ruleset is applied to each
  repository separately. Source of truth: `policies/github/rulesets/main-protection.json`.
- Rules for `main`: changes only via PR, squash-merge only, linear history,
  no force-push, no branch deletion. PR title = commit message on `main`.
  Branches are deleted automatically after merge.

## Who makes changes
- A separate bot account, `whispergic-bot` (machine user with Write access to the
  repositories), pushes branches and opens PRs.
- The human (organization owner) reviews, approves and merges.
- The bot's token lives in `~/.whispergic-bot.token` and is used only for push/PR:
  `GH_TOKEN=$(cat ~/.whispergic-bot.token) <command>`.
- Clones use HTTPS, with `gh auth setup-git` configured. Bot commit author:
  `whispergic-bot <whispergic-bot@users.noreply.github.com>`.

## Git flow
- Trunk-based: `main` is always working; branches are short-lived.
- Branches: `agent/<task>-<slug>` for the bot; `feat/…`, `fix/…`, `chore/…` for humans.
- Commit messages and PR titles follow Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:` …).

## Plan and status
- [ ] Step 1. Ruleset on `main` in both repositories; a direct push to `main` is rejected.
- [ ] Step 2. `whispergic-bot` account created and invited to the organization; its token works
      (`GH_TOKEN=… gh api user --jq .login` → `whispergic-bot`).
- [ ] Step 3. First bot PR made by hand, no AI; the human approves and merges.
      After that, the ruleset requires 1 approval.
- [ ] Step 4. Claude Code makes a change locally; push and PR come from the bot.

## Deferred (not now)
Factory CLI in Bun, multi-repository tasks, containers/sandboxes, GitHub App,
release-please and releases, packs/plugins, other agents (Codex, Antigravity).

## Rules for Claude in this repository
- Never push to `main` and never merge PRs.
- Run `git push` and `gh pr create` only when the human explicitly asks.
- Never read, print or copy the bot's token.
- Before each step, say briefly what will be done and how to check the result.
