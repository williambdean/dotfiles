---
name: search-sessions
description: >
  Search opencode's local session history (past conversations) for a term,
  within the current project or across all projects. Use when you need to
  recall what was discussed, find a previous session, or recover context
  from prior work. Examples: "find the session where we fixed the oauth
  bug", "search my sessions for payments", "which project discussed X".
---

# Search OpenCode Sessions

Recall and locate past opencode conversations stored in the local SQLite
database. Covers **all** sessions — active, archived, and historical —
across every project on this machine.

## Data source

- Database: `~/.local/share/opencode/opencode.db` (SQLite, WAL mode, ~26 GB)
- Preferred interface: `opencode db "<sql>"` (`--format json|tsv`; `opencode db path` for the location)
- Relevant tables and columns:

| Table   | Key columns                                                                     |
| ------- | ------------------------------------------------------------------------------- |
| `part`  | `id`, `session_id`, `message_id`, `time_created`, `data` (JSON)                |
| `message` | `id`, `session_id`, `time_created`, `data` (JSON, `.role`)                   |
| `session` | `id`, `project_id`, `title`, `directory`, `time_created`, `time_updated`, `time_archived`, `agent`, `model` |
| `project` | `id`, `worktree` (absolute project directory), `name`                         |

- Join path: `part.session_id → session.id → session.project_id → project.id`
- Text content lives in `part.data`:
  - `json_extract(data,'$.type') = 'text'` → `json_extract(data,'$.text')`
- Project directory: `project.worktree` (absolute path)
- Session title: `session.title`
- Archived: `session.time_archived IS NOT NULL` (4 archived sessions as of Aug 2026)

## Coverage notes

- Queries hit the **full** `opencode.db` — active, archived, and compacted sessions.
- The TUI's `opencode session list` hides archived sessions, but SQL does not.
- Even very old sessions (Oct 2025) retain their full `part` transcripts.

## Performance note

The `part` table is large (millions of rows). `LIKE '%term%'` scans it fully.
To keep queries fast:
- Add a **project filter** (`p.worktree = '<path>'`) to narrow the scan.
- Add a **time filter** (`part.time_created > ...`) to limit the time window.
- If you only remember a topic, try **title search** (recipe 4) first — it hits
  the small `session` table and is instant.

---

## Detecting the current session

There is no guaranteed programmatic way to detect which session the user is
currently in, especially with multiple opencode instances open. Two heuristics:

**Heuristic A — most recently updated session in current directory (best guess):**

```sql
SELECT s.id, s.title, s.directory, s.agent, s.model,
       datetime(s.time_updated / 1000, 'unixepoch', 'localtime') AS updated
FROM session s
JOIN project p ON p.id = s.project_id
WHERE p.worktree = '<pwd>'
ORDER BY s.time_updated DESC
LIMIT 1;
```

**Heuristic B — `$OPENCODE_PID` (gives the session that spawned this agent):**

```bash
ps -p "$OPENCODE_PID" -o args= 2>/dev/null | grep -oE 'ses_[a-zA-Z0-9]+'
```

Limitation: Heuristic B returns the session that **spawned the current agent**,
which may differ from the user's active session (e.g. subagents, forks, or
multiple TUI windows). Prefer heuristic A when in doubt.

---

## Recipes

### 1. Recent sessions (orient yourself)

```sql
SELECT s.id, s.title, p.worktree,
       datetime(s.time_updated / 1000, 'unixepoch', 'localtime') AS updated
FROM session s
JOIN project p ON p.id = s.project_id
ORDER BY s.time_updated DESC
LIMIT 20;
```

### 2. Search text — across all projects

```sql
SELECT s.id AS session_id, s.title, p.worktree AS project,
       datetime(part.time_created / 1000, 'unixepoch', 'localtime') AS when,
       substr(json_extract(part.data, '$.text'), 1, 300) AS snippet
FROM part
JOIN session s ON s.id = part.session_id
JOIN project p ON p.id = s.project_id
WHERE json_extract(part.data, '$.type') = 'text'
  AND json_extract(part.data, '$.text') LIKE '%TERM%'
ORDER BY part.time_created DESC
LIMIT 50;
```

### 3. Search text — current project only

Replace `<pwd>` with the result of `pwd` (the project root).

```sql
SELECT s.id AS session_id, s.title,
       datetime(part.time_created / 1000, 'unixepoch', 'localtime') AS when,
       substr(json_extract(part.data, '$.text'), 1, 300) AS snippet
FROM part
JOIN session s ON s.id = part.session_id
JOIN project p ON p.id = s.project_id
WHERE json_extract(part.data, '$.type') = 'text'
  AND json_extract(part.data, '$.text') LIKE '%TERM%'
  AND p.worktree = '<pwd>'
ORDER BY part.time_created DESC
LIMIT 50;
```

### 4. Search titles

```sql
SELECT s.id, s.title, p.worktree AS project,
       datetime(s.time_updated / 1000, 'unixepoch', 'localtime') AS updated
FROM session s
JOIN project p ON p.id = s.project_id
WHERE s.title LIKE '%TERM%'
ORDER BY s.time_updated DESC
LIMIT 50;
```

### 5. Drill into a session (full transcript)

```sql
SELECT json_extract(part.data, '$.type') AS type,
       substr(json_extract(part.data, '$.text'), 1, 2000) AS content
FROM part
WHERE part.session_id = 'ses_XXXX'
ORDER BY part.time_created;
```

Or export the whole session as JSON:
```bash
opencode export ses_XXXX
```

### 6. Search text — archived sessions only

```sql
SELECT s.id AS session_id, s.title, p.worktree AS project,
       datetime(part.time_created / 1000, 'unixepoch', 'localtime') AS when,
       substr(json_extract(part.data, '$.text'), 1, 300) AS snippet
FROM part
JOIN session s ON s.id = part.session_id
JOIN project p ON p.id = s.project_id
WHERE json_extract(part.data, '$.type') = 'text'
  AND json_extract(part.data, '$.text') LIKE '%TERM%'
  AND s.time_archived IS NOT NULL
ORDER BY part.time_created DESC
LIMIT 50;
```

---

## Workflow

1. **Orient** — Run recipe 1 to see recent sessions and confirm project paths.
2. **Search** — Recipe 2 (all projects) or 3 (current project) for message text; recipe 4 for titles (fastest).
3. **Deep-dive** — Once you have a `session_id`, use recipe 5 or `opencode export` to read it.
4. **Archived only** — Recipe 6 if you specifically need old/removed sessions.
