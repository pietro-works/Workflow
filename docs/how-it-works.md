# How it works

The mechanics behind the hook gate and the installer, plus what the setup does not cover. Everything here was read from the scripts in [`pacs/pacs-hooks/hooks/`](../pacs/pacs-hooks/hooks) and from [`install.sh`](../install.sh).

## The gate, step by step

The logic lives in one script, `pacs-gate.sh`. The three files the hooks point at are thin wrappers that call it with a mode.

| Script | Event | Behavior |
| :--- | :--- | :--- |
| `pacs-reset-marker.sh` | `SessionStart` | Forgets which registries this session has read |
| `pacs-mark-read.sh` | `PostToolUse` on `Read` | Records a registry as read when the read returned the whole file |
| `pacs-enforce-read.sh` | `PreToolUse` on `Edit`, `Write`, `MultiEdit` | Exits 2 with an instruction on stderr while the registry governing the edited file is unread |

Exit code 2 is the blocking signal for a `PreToolUse` hook. Claude Code stops the tool call and feeds the stderr text back as the reason, so the agent is told exactly which file to read.

### Which registry governs a file

The gate starts from the file being edited, not from the session's working directory. It climbs from that file's folder to the nearest `AGENTS.md` holding at least one `PACS####:` entry, and stops after the first folder that holds a `.git`. A nested repo or worktree is therefore a project of its own, and a file with no registry between it and its repo root, or the filesystem root outside a repo, is never gated. Paths are resolved physically, so a symlinked prefix and the real path land on the same registry. A file in a folder that doesn't exist yet is resolved from its nearest existing parent.

### What counts as a read

- The file read has to be the governing `AGENTS.md` itself. Reading another project's registry, or a nested one with no entries, records nothing for this one.
- The read has to return the whole file: it starts at line 1, returns every line, and wasn't cut by the token cap. When the hook payload carries no response details, a read with `limit` or `offset` doesn't count.
- A path containing a newline never counts.

Reads are kept per session id in `~/.cache/pacs/`, outside every project, so one session's read never opens the gate for another session in the same project. Set `PACS_STATE_DIR` to keep them somewhere else.

### When the gate stays out of the way

`pacs-enforce-read.sh` lets the edit through when no `AGENTS.md` with entries governs the file, when the payload has no file path or can't be parsed, or when `jq` is missing. A fresh repo with an empty registry is never deadlocked, and a global install costs nothing where PACS isn't used. Only a positive "registry exists and is unread" blocks.

### Why compaction is covered

`SessionStart` fires on compaction as well as on a fresh start. The reset doesn't try to detect a summary. It forgets the session's reads every time, so the next edit needs a real `Read` of the registry again.

## Why the registry sits in the project's AGENTS.md

Per-project rules and the registry live in each project's own `AGENTS.md`, and the global rules live in `CLAUDE.md`. The global `~/.claude/AGENTS.md` is only a pointer to `CLAUDE.md` and has no registry, so it never governs a file.

## The installer

`install.sh` works in four steps, and each one is safe to rerun.

1. **Hooks.** It substitutes the bundle's absolute path into [`hooks/settings.hooks.json`](../hooks/settings.hooks.json) and merges the result into `settings.json` with `jq`. An entry is skipped only when the same matcher and command are already present, so existing hooks stay and reruns add nothing. PACS hooks wired from a different location are reported, not removed. An empty `settings.json` is treated as `{}`, invalid JSON is refused, and the file mode is kept.
2. **Commands.** It links `pacs` and `clog` into the bin directory. If something is already there pointing elsewhere, it leaves it alone and says so.
3. **Instructions.** It appends the `## PACS` section of `CLAUDE.md` only when the target file exists and has no such heading. Without that file the agent never learns to write notes, so create an empty one first.
4. **headroom.** It runs `headroom init -g claude` only with `--with-headroom`, and only if `headroom` is on the PATH.

Each modified file is copied to `<file>.bak.<UTC timestamp>` first. The dry run prints the same plan and writes nothing.

The commands land in `~/.local/bin`, or wherever `--bin-dir` points. That folder has to be on your PATH, or the shell won't find `pacs`.

`pacs init` creates an `AGENTS.md` and stops if the project already has one. In that case, paste the registry block from [`pacs/templates/AGENTS.md.template`](../pacs/templates/AGENTS.md.template) into yours. The gate starts working once the registry has its first entry.

## Uninstall

1. Remove the three entries whose command ends in `pacs-reset-marker.sh`, `pacs-mark-read.sh` and `pacs-enforce-read.sh` from `~/.claude/settings.json`, or restore the `settings.json.bak.<timestamp>` file.
2. Delete the `pacs` and `clog` links in `~/.local/bin`.
3. Remove the PACS section from `~/.claude/CLAUDE.md`.
4. Delete `~/.cache/pacs`, where the gate keeps its read records.

## Known limits

- **The gate proves a read, not understanding.** It makes sure the registry was opened. The report line at the end of a change, naming the rows opened and where the touch-points were confirmed, is what makes the work checkable.
- **Hook commands are unquoted.** A bundle path with spaces would break them, so the installer refuses to `--apply` from one. The scripts also run directly, so they need their executable bit, which a copy through a synced folder can drop.
- **Subagents share the session.** A subagent carries its parent's session id, so it passes on the parent's read. A subagent's own compaction fires `SessionStart` without an agent id, so it resets the whole session and the parent reads again.
- **Only the three PACS hooks are installed by default.** headroom's entries come from headroom's own installer. [`hooks/headroom.hooks.json`](../hooks/headroom.hooks.json) is a reference copy.
- **Proxy routing is not managed here.** headroom runs a local proxy, and pointing Claude Code at it is a settings matter the installer doesn't read or write.
- **`jq` is required at hook time, on the hook's PATH.** Without it the gate lets every edit through. Reports in the Claude Code issue tracker say the desktop app's PATH often lacks Homebrew, so check that `jq` resolves in your hook environment.
- **Only some write paths are covered.** The matcher is `Edit|Write|MultiEdit`. Per the hooks reference, `NotebookEdit`, shell redirects, `sed -i` and MCP file tools bypass it.
- **Tested from the shell, not inside a live session.** `pacs/test/run_tests.sh` covers `pacs check`. [`pacs/test/run_hook_tests.sh`](../pacs/test/run_hook_tests.sh) covers the gate in 36 checks: which registry governs a file, what counts as a full read, sessions, and failing open. [`tests/run.sh`](../tests/run.sh) runs the installer and the gate in a throwaway HOME. CI runs all of it on Linux and macOS.

## What is published here

[`instructions/CLAUDE.md`](../instructions/CLAUDE.md) is the file the setup runs on, minus a personal style section, the names of two internal dashboards and the parts that only apply to one machine. [`pacs/`](../pacs) is a snapshot of [pietro-works/PACS](https://github.com/pietro-works/PACS) at commit `cb2842e`. The content pipeline, scheduled tasks and personal settings aren't here. [headroom](https://github.com/headroomlabs-ai/headroom) is a separate project and optional.

How this compares with what other people building with agents publish is in [trends.md](trends.md).
