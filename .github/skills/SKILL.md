---
name: update-changelog
description: Update a repository CHANGELOG.md from git commits, diffs, pull requests, or release notes. Use when asked to add an Unreleased entry, prepare release notes, document recent changes, or reconcile a changelog with repository history. Do not use for generating commit messages or modifying source code unrelated to changelog maintenance.
---

# Update Changelog

Maintain a clear, user-focused changelog based on verifiable repository changes.

## Goals

- Update the existing changelog without rewriting unrelated history.
- Describe externally meaningful changes, not implementation noise.
- Preserve the repository's current changelog format and tone.
- Never invent changes, issue numbers, dates, versions, or compatibility claims.

## Inputs to inspect

Use the best available evidence, in this order:

1. User-provided release scope, version, date, or commit range.
2. Existing `CHANGELOG.md`, `CHANGES.md`, `HISTORY.md`, or release-note conventions.
3. Git diff and commit history for the requested range.
4. Pull request titles, issue references, and release metadata available in the repository.
5. Tests and documentation only when needed to understand user-visible behavior.

If no range is supplied, determine a conservative range:

- For an `Unreleased` update, inspect changes since the latest version tag.
- For a release entry, inspect changes between the previous release tag and the target revision.
- If tags are unavailable, use the commits clearly associated with the current task and state the limitation.

## Workflow

### 1. Detect the changelog convention

Find the primary changelog file and inspect its structure before editing.

Identify:

- whether it follows Keep a Changelog, chronological notes, or a custom format;
- heading levels;
- version and date syntax;
- category names and ordering;
- link-reference conventions;
- whether entries end with periods;
- whether newest entries appear first.

Preserve these conventions. Do not impose a new format unless the user explicitly requests one.

### 2. Establish the comparison range

Use explicit revisions when provided. Otherwise inspect tags and history with commands such as:

```bash
git tag --sort=-version:refname
git log --oneline --decorate --no-merges <base>..HEAD
git diff --stat <base>..HEAD
git diff --name-status <base>..HEAD
```

Include merge commits when they contain the only useful pull request context. Do not assume every commit belongs in the changelog.

### 3. Classify meaningful changes

Prefer user-visible outcomes. Common categories include:

- Added
- Changed
- Deprecated
- Removed
- Fixed
- Security

Map repository-specific categories to their existing equivalents.

Usually omit:

- formatting-only changes;
- dependency lockfile churn without a meaningful effect;
- internal refactors with no observable behavior change;
- test-only changes unless they represent a notable reliability improvement;
- CI or tooling maintenance unless maintainers are the intended changelog audience;
- duplicate descriptions of the same change.

Include internal or operational changes only when the existing changelog consistently documents them or the user asks for them.

### 4. Write entries

Each bullet should:

- begin with a strong verb or concise noun phrase;
- explain what changed and why it matters;
- be understandable without reading the commit or pull request;
- avoid raw commit-message wording when it is vague;
- avoid marketing language and unsupported claims;
- mention breaking behavior prominently;
- include issue or pull request references only when verified.

Prefer:

```markdown
- Added retry support for interrupted uploads.
- Fixed incorrect timezone conversion in scheduled reports.
- Changed the configuration loader to reject unknown keys with a clear error.
```

Avoid:

```markdown
- Misc fixes.
- Refactored uploader.
- Updated stuff from PR #123.
```

### 5. Edit minimally

- Modify only the relevant section.
- Preserve existing entries and reference links.
- Avoid reflowing unrelated text.
- Do not create an empty category.
- Merge duplicate bullets when multiple commits implement one user-visible change.
- Keep an existing `Unreleased` section unless the repository convention removes it during release.

For a release:

1. Move applicable `Unreleased` entries into the new version section.
2. Add the verified release date, if supplied or available.
3. Leave a fresh `Unreleased` section only if that matches the existing convention.
4. Update comparison links when the changelog uses them and the repository URL and tags are verifiable.

### 6. Validate

Before finishing:

- compare every new bullet against a commit, diff, PR, issue, or user-provided fact;
- confirm version and date formatting;
- confirm category ordering;
- check Markdown structure and links;
- inspect `git diff -- CHANGELOG.md`;
- ensure no unrelated changelog content changed.

Run repository lint or formatting checks only when they are inexpensive and relevant. Do not run broad destructive commands.

## Ambiguity rules

- If the requested version or range is ambiguous, use the narrowest evidence-backed interpretation and state it.
- If a change appears breaking but is not clearly documented, describe the behavior neutrally and flag the uncertainty rather than labeling it breaking.
- If there are no changelog-worthy changes, do not add filler. Report that no user-visible entries were found.
- If no changelog exists, create `CHANGELOG.md` only when the user asked for one or repository conventions strongly indicate it is appropriate. Use `references/default-template.md` as a fallback.

## Final response

Summarize:

- which changelog section or release was updated;
- the source range reviewed;
- the categories added or changed;
- any uncertainty or omitted items that need maintainer judgment.

Do not claim a release was published, tagged, or deployed unless that action was actually completed.
