# Excel task tracker adapter

Python (OpenPyXL) CLI used by the Cursor skill `/execute-next-task` to read and safely update the Mi IPTV task tracker.

**Canonical workbook (OneDrive):**
`C:\Users\shami\OneDrive\Documents\Projects\Mi IPTV\MiIPTV_Project_Task_Tracker.xlsx`

Local gitignored mirrors (refreshed by `sync-shared` and after shared writes):
- `task-tracker/MiIPTV_Project_Task_Tracker.xlsx` (this repo)
- `C:\Projects\mi-iptv-backend\task-tracker\MiIPTV_Project_Task_Tracker.xlsx`

If OneDrive is locked/read-only (Excel open, Files On-Demand), `sync-shared` still updates both mirrors and the CLI falls back to the writable local mirror until OneDrive accepts writes again.

The adapter preserves formulas (`data_only=False`) and only writes Status / Owner / Est. / Notes.

## Setup

```powershell
cd C:\Projects\mi_iptv
python -m venv tool\task_tracker\.venv
tool\task_tracker\.venv\Scripts\pip.exe install -r tool\task_tracker\requirements.txt
```

## Commands

```powershell
$py = "tool\task_tracker\.venv\Scripts\python.exe"
# Defaults to the OneDrive canonical workbook when present.
& $py tool\task_tracker\cli.py list-ready
& $py tool\task_tracker\cli.py list-ready --json
& $py tool\task_tracker\cli.py show DSN-006
& $py tool\task_tracker\cli.py claim DSN-006 --dry-run
& $py tool\task_tracker\cli.py set-status DSN-006 "In review" --note "…" --dry-run

# Merge client + backend progress into OneDrive, then mirror both repos.
& $py tool\task_tracker\cli.py sync-shared --dry-run
& $py tool\task_tracker\cli.py sync-shared
```

## Status labels

Use exact Excel values: `Not started`, `In progress`, `In review`, `Blocked`, `Done`.

## Safety

- Refuses to modify rows already `Done`
- `Done` is only allowed from `In review` (human approval path)
- Selection is limited to Android TV, Companion, Design, QA, Security with a client-implementable heuristic
- `active_claim` only considers in-scope sheets (Backend/Infra In review does not block the client queue)
