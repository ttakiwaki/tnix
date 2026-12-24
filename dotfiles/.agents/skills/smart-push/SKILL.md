---
name: smart-push
description: Use when the user asks to commit or push changes to Git (do not trigger on general Git Q&A). Inspects recent commits and repo conventions to match commit style before committing and pushing.
---

When asked to commit and/or push changes:
1. Run `git status -sb` to inspect the current branch, tracking status, ahead/behind count, and staged/untracked files.
   - If the working tree is clean and there are local commits ahead of upstream, skip to step 5 (push only).
2. Inspect actual changes with `git diff` and `git diff --staged`. Flag potential secrets, `.env` files, build artifacts, or unrelated edits instead of staging them blindly.
3. Determine commit style:
   - Check repo conventions first if present (`CONTRIBUTING.md`, `commitlint*`, `.gitmessage`).
   - Run `git log --no-merges -F --author="$(git config user.email)" -n 25 --format="%s%n%b---"` (skip `--author` if email is unset, or fall back to `user.name`).
   - If fewer than 5 commits match, fall back to `git log --no-merges -n 25 --format="%s%n%b---"`.
   - If the repo has no commit history yet, default to concise imperative subjects (<= 72 chars).
4. Infer prefix style, casing, tense, scope usage, line length, and body format, then draft a commit message describing only the staged/intended changes.
5. Stage only the intended files (never indiscriminate `git add -A`), commit with the drafted message, and:
   - Only push if the user asked to push.
   - If no upstream tracking branch exists, set it with `git push -u origin HEAD`.
   - Ask before force-pushing, pushing directly to protected branches (`main`, `master`, `release/*`), or bypassing failed hooks (never use `--no-verify` unless explicitly requested).
