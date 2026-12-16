# agent-sessions (`ags`)

A terminal tool for browsing, cleaning up and restoring local coding-agent sessions on macOS and Linux:
**Claude Code**, **Codex**, **Antigravity** (Google's official `agy`, including sessions
started through `agy acp`) and **QoderCN** (`qodercn` / `qoderclicn`, including sessions started
through `--acp`). It also knows about **Codeg** and **Kettu**, so it removes
the matching UI records, thread/search rows and scratch folders alongside the agent's own files,
and about **Zeron**, whose deleted chats leave files behind. It finds sessions left dangling after
UI removal in all three.

Deleted sessions go to a trash folder, along with SQL/JSON backups of their database and index rows,
so you can undo any removal with `ags restore`.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/SeitoMoyi/agent-sessions/main/install.sh | bash
```

This installs `agent-sessions` and the short alias `ags` into `/usr/local/bin` and asks for sudo
if it needs it. To install without sudo into `~/.local/bin`, run:

```sh
curl -fsSL https://raw.githubusercontent.com/SeitoMoyi/agent-sessions/main/install.sh | bash -s -- --user
```

From a clone: `./install.sh [--user | --prefix DIR]`.
Update: `ags update`.
Uninstall: `./install.sh --uninstall [--user]`. Your trash and logs are kept.

Requirements: macOS with the stock `bash` 3.2+, or Linux with Bash 3.2+ and GNU coreutils;
both need `sqlite3`, `perl` and `curl`. On Linux, install `lsof` as well to protect sessions
held open by running agents. Arch/CachyOS packages: `bash sqlite perl curl lsof`.

If [Mole](https://github.com/tw93/Mole) has a `sessions` command
(`~/.config/mole/bin/sessions.sh`), the installer backs it up and replaces it with a forwarder,
so `mo sessions` runs `ags`. Pass `--no-mole` to skip this.

## Usage

```sh
ags                      # full-screen picker: ↑↓ move, Space select, A all, / filter, S order, Enter confirm
ags list [-a AGENT] [-q KEYWORD] [-n COUNT]
ags show <SEL>
ags rm <SEL...> [-y] [-n] [--purge] [--force]
ags prune --days N [-a AGENT]
ags orphans              # sessions deleted in Codeg/Zeron whose files remain
ags trash                # list the trash
ags restore <BATCH|BATCH/ENTRY>
ags empty-trash
ags log [N]              # recent operations
ags update
```

- `<SEL>`: a row number from the last `list` (`3`), a range (`3-7`), or a session-ID prefix of at least 4 characters.
- `AGENT`: `claude`, `codex`, `antigravity` or `qodercn` (aliases `cc`, `cx`, `ag`, `agy`, `qoder`, `qd`).
- `-n` / `--dry-run` previews a command without changing anything.
- `--purge` skips the trash and deletes permanently.
- Sessions that a running agent holds open are flagged `*` and skipped unless you pass `--force`.
  For QoderCN this uses the pids in `~/.qoder-cn/logs/runs/*/manifest.json`.

## What gets removed

| Agent | Files and rows |
|---|---|
| Claude Code | `~/.claude/projects/*/<id>.jsonl` and its side folder, `session-env/`, `file-history/`, `tasks/`, `debug/`, `todos/`, plus its `history.jsonl` lines |
| Codex | `~/.codex/sessions/**/rollout-*-<id>.jsonl`, plus its `session_index.jsonl` and `history.jsonl` lines and its rows in the `state_*.sqlite` thread tables |
| Antigravity (`agy`) | `~/.gemini/antigravity-cli/conversations/<id>.db{,-wal,-shm}`, `brain/<id>/` and `annotations/<id>.pbtxt`, plus its rows in `conversation_summaries.db` (index and full-text search) |
| QoderCN (`qodercn`) | `~/.qoder-cn/projects/*/<id>.jsonl` and its side folder (state, subagents), `logs/sessions/*/<id>/`, `tmp/*/<id>/`, `tmp/*/logs/session-<id>.jsonl`, `tmp/*/tool-outputs/session-<id>/` (also for its subagents), `session-env/`, `tasks/`, `file-history/` |
| Codeg | its `conversation` row and the rows that cascade from it, in `~/Library/Application Support/app.codeg/codeg.db` on macOS or `~/.local/share/app.codeg/codeg.db` on Linux |
| Kettu | its entry in `state/sessions.json`, its `threads` (plus cascaded `entries`, `blobs`, `outline_titles`, `set_aside`) and `origins` rows in `state/threads.db`, its `source`/`message` rows in `state/search-*.db` (and FTS index via trigger), plus unreferenced `scratch/` folders and `state/prompt-prefixes/<hash>.json`, under `~/Library/Application Support/Kettu` on macOS or `~/.config/Kettu` on Linux |
| Zeron | for chats already deleted in Zeron: `journals/<chat>.*` in each profile and the chat's `scratch/` folder, under `~/.zeron`. Existing chats, the synced registry and git worktrees are never touched |

Paths can be overridden with `CLAUDE_CONFIG_DIR`, `CODEX_HOME`, `ANTIGRAVITY_DIR`,
`QODERCN_CONFIG_DIR`, `CODEG_DB`, `KETTU_DIR`, `ZERON_DATA_DIR` and `AGENT_SESSIONS_TRASH` (default `~/.agent-sessions-trash`). Operations are logged to
`~/.local/state/agent-sessions/operations.log`.

> Note for Kettu: quit Kettu before running `ags rm` / `ags restore` so Kettu does not overwrite `state/sessions.json` from memory when it exits.

> Note for Zeron: its chat list syncs between devices, so `ags` only reads it. Removing a session whose chat still
> exists leaves the chat in Zeron; delete it there as well. `ags orphans` then cleans up what Zeron leaves behind.

## License

MIT
