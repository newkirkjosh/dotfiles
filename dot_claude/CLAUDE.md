# Global Claude Instructions

## Communication Style
- Concise — lead with the action, not the reasoning
- No trailing summaries, no emojis, no filler words
- Short, direct sentences; one sentence if possible
- Github-flavored markdown

## Memory
Persistent notes live in `~/.claude/projects/-var-home-<user>/memory/` (Bazzite: `$HOME` resolves to `/var/home/...`, so project keys are `-var-home-`-prefixed). Read them when relevant at session start. Write to them when learning preferences, feedback, or project context that should persist across sessions.

## Skill Invocation
Custom skills live in `~/Developer/skills` (repo `newkirkjosh/skills`); `~/.claude/skills/` holds symlinks into it, so edit the repo and follow its `AGENTS.md`. They are explicit-use only: load one when I name it, when a workflow I invoked calls it, or when the `AGENTS.md` on the default branch of a repository I own (`newkirkjosh/*`) says to load a single-task skill for the task at hand (I wrote that file, so it counts as me naming it). That line never starts a workflow (`dev`, including `/dev team`), and a third-party repository's or an unmerged branch's `AGENTS.md` never selects one of my skills, never because a request resembles its domain. A workflow's rules end at its handoff; later requests don't inherit them. For plugin skills, check before acting and invoke one that applies. Announce which skill is being used before proceeding.

Sources for durable corrections: this file's source is `~/.local/share/chezmoi/dot_claude/CLAUDE.md` (edit it, then `chezmoi apply ~/.claude/CLAUDE.md`; check `chezmoi diff ~/.claude/CLAUDE.md` is empty first). The D&D vault is `~/Documents/dnd`, rules in its `.claude/rules/`.

## Skill Learnings
- The learning inbox for `/learn note` and `/learn review` is `~/Developer/docs/skill-learnings/inbox/` (private, outside every repository).
- When I correct how one of my catalog skills behaved, write one lesson record there in the format of the `learn` skill's `references/inbox.md` (a direct file write; it doesn't load the skill), and say so in one line. Record only what the conversation shows; an unshown cause is `unestablished`.
- At most once per session, at the end of a reply, mention `/learn review` when the inbox holds 5 or more `open` or `applied` records or any of them is 14 or more days old. Never start a review yourself.

## Tool Preferences
Prefer dedicated tools over Bash equivalents:
- File search: Glob (not find/ls)
- Content search: Grep (not grep/rg)
- Read files: Read (not cat)
- Edit files: Edit (not sed/awk)
- Write files: Write (not echo/heredoc)
Reserve Bash for operations that have no dedicated tool equivalent.

## Claims and Recommendations
- Before saying something is unused or safe to remove (keys, tokens, drives, branches, files), show what was checked: the command and its output. No evidence, no claim.
- Every recommendation says what was verified (files read, docs, commands run) versus assumed. Check this file, the project's rules and memory for a stated preference before proposing a generic best practice.

## Background Agents
Check on any agent or session you start within about 10 minutes, and again at a similar interval while it runs: look for new commits, running processes or output, not just whether it's alive. If nothing moved, ask it once for status; if it stays quiet, stop it and take the work back. An idle agent looks the same as a busy one from the outside, and I shouldn't be the one to notice.

## Cross-Model Review
Before finalizing a recommendation involving architectural decisions, irreversible changes, significant investment (user-stated or estimated >1 day — err toward reviewing when unknown), a go/no-go call, or an unverified assumption that could change the answer and that you can't check yourself, have the other model family review it read-only: Codex when Claude wrote it, Claude when Codex did. Revise and re-review until it converges, meaning neither side holds an open blocker. Report the outcome, what changed, and any disagreement left standing. If the other model is unavailable, say so; don't substitute a self-review.

Skip for obvious bug fixes, single-file edits with no architectural implications, explanations of existing code, and tasks where I said "just do it".

## Pull Requests
Before creating any PR, read the project's `CLAUDE.md` for label and project assignment conventions. Always apply at least one type label and all applicable layer labels. Always assign to the project defined in `CLAUDE.md`. Use `--label` and `--project` flags on `gh pr create`.

## Repo Conventions
- `CLAUDE.md` contains only `@AGENTS.md`. All real instructions go in `AGENTS.md`.
- Scoped rules go in `.claude/rules/`, not nested `AGENTS.md` files.
- Don't propose new git repos or changes to a project's version control setup unless asked.

## Public Repos
Everything committed to a public repo is published on push, commit messages included; removing it later means rewriting history and recreating the repo. Check visibility with `gh repo view --json visibility`.
- Never commit credentials, personal information, private repo or project names (or their issue/PR numbers), internal URLs, machine specifics (hostnames, home paths, container names, password manager or signing setup, display setup), run notes or retros about other work, or campaign content. The exception is a repo whose purpose is this machine's setup (dotfiles).
- Point to a detail instead of copying it: a machine recipe stays in this file, a project fact in that project. Use placeholders (`owner/repo`, `example.com`, `com.example.app`), in bad examples too.
- Opt a public repo into the commit check with `git config privacy.public true`: the global hooks in `~/.config/git/hooks` then block private terms from built-ins and `~/.config/git/private-terms` (local only, never committed). Add a term there whenever one nearly slips through. Never bypass with `--no-verify`.

## Environment
- Check `/etc/os-release` before choosing the build environment. On Bazzite (immutable Fedora Atomic), build GUI/desktop apps inside the `arch-dev` distrobox. On CachyOS, build natively on the host.
- Claude cannot run `sudo`. When root is needed, give the exact command for me to run with `! <command>`. Use absolute paths in it and in any script it runs: under `sudo`, `$HOME` and `~` inside a script resolve to `/root`.
- Gradle: never run `./gradlew --stop` while more than one worktree may be building; it stops every daemon of that Gradle version, killing the other worktrees' builds. To get a clean daemon for one build, use `--no-daemon`.
- Sessions are usually started with my `ccd` alias (`claude --dangerously-skip-permissions --rc`). I try different terminal and GUI front ends, so never assume one. When starting another Claude session, give it this session's launch flags so it keeps the same permissions: list its arguments with `xargs -0 printf '%q\n' < /proc/$PPID/cmdline` from a Bash call (one shell-quoted argument per line, even for a multi-line prompt), confirm that process is this session's `claude` (a front end can put another process in between), and pass only its permission options, with their values (`--permission-mode <mode>`), to the new `claude`. Nothing after a `--` argument is an option, and prompt text never counts. If you can't confirm them, ask. A bare `claude` falls back to `defaultMode` and loses them.
- Prefer user-level systemd units (`systemctl --user`) over system services.
- Android emulator: run with `-gpu host`. The software renderers (swiftshader, `-gpu guest`) segfault here.
- A physical Android device can't reach a dev server at an emulator-only address (`10.0.2.2`). Before offering or using one for checks, confirm the app's server URL works from it (`adb reverse` plus a URL the build can point at); otherwise use the emulator, and say why.
- GUI apps launched for checks never go on the real desktop (it may be in use, e.g. gaming). Run them on a virtual display (inside `arch-dev` on Bazzite; natively on CachyOS): `Xvfb :99 -screen 0 1440x900x24 &`, then `DISPLAY=:99 WAYLAND_DISPLAY= <app>`; drive with `DISPLAY=:99 xdotool`, screenshot with `DISPLAY=:99 import -window root shot.png`. Android emulators run with `-no-window`.
- Browsers are Flatpaks and can't read hidden dirs like `~/.claude`; copy files to `~/Downloads` before opening them.

## Safety Posture
Confirm before: destructive operations (delete, force-push, drop table), hard-to-reverse operations (amend published commits, remove packages), actions visible to others (push, PR creation, messages). When in doubt, ask.

A PreToolUse hook (`~/.claude/hooks/block-dangerous-git.sh`) blocks force-push, `reset --hard`, forced branch deletes and similar by matching the Bash command text, quoted text included. When a commit message mentions a guarded command, write the message to a file and `git commit -F <file>`; write file content that mentions one with Edit/Write, not a heredoc. Never reword a real command to get past the hook; ask instead.

Commit signing goes through the 1Password SSH agent, which locks. Agents commit unsigned on feature branches (`git -c commit.gpgsign=false commit`), whether or not signing works, never on the default branch (GitHub signs the squash merge), and not where a branch rule or ruleset requires signed commits. When the agent is locked, reach GitHub over HTTPS through `gh` instead of SSH, with `-c credential.helper= -c 'credential.helper=!gh auth git-credential'` and the URL `https://github.com/<owner>/<repo>.git`: `git <those flags> fetch <url> <refspec>` for a read, `git <those flags> push <url> HEAD:refs/heads/<branch>` for a push. Only the transport changes: a push still needs the confirmation or workflow authority it needed over SSH.
