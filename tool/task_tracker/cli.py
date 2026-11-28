#!/usr/bin/env python3
"""CLI for the Mi IPTV Excel task tracker adapter."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

# Allow `python cli.py` from this directory or via absolute path.
_SYS_DIR = Path(__file__).resolve().parent
if str(_SYS_DIR) not in sys.path:
    sys.path.insert(0, str(_SYS_DIR))

from models import TaskStatus  # noqa: E402
from paths import BACKEND_MIRROR, CLIENT_MIRROR, SHARED_WORKBOOK  # noqa: E402
from selection import select_next_task  # noqa: E402
from sync_shared import mirror_shared_to_repos, sync_shared_workbooks  # noqa: E402
from updates import (  # noqa: E402
    TrackerUpdateError,
    append_note,
    claim_task,
    mark_blocked,
    mark_done,
    mark_in_review,
    set_status,
)
from workbook import (  # noqa: E402
    DEFAULT_WORKBOOK,
    load_tasks,
    open_workbook,
    resolve_workbook_path,
)


def _task_dict(task) -> dict:
    return {
        "id": task.id,
        "sheet": task.sheet,
        "row": task.row,
        "epic": task.epic,
        "title": task.title,
        "status": task.status,
        "owner": task.owner,
        "phase": task.phase,
        "priority": task.priority,
        "depends_on": task.depends_on,
        "details": task.details,
        "refs": task.refs,
        "origin": task.origin,
        "estimate": task.estimate,
        "notes": task.notes,
    }


def cmd_list_ready(args: argparse.Namespace) -> int:
    path = resolve_workbook_path(args.workbook)
    workbook = open_workbook(path, read_only=True)
    try:
        tasks = load_tasks(workbook)
    finally:
        workbook.close()

    result = select_next_task(tasks)
    payload = {
        "workbook": str(path),
        "selected": _task_dict(result.task) if result.task else None,
        "reason": result.reason,
        "ready_count": len(result.ready),
        "ready": [_task_dict(t) for t in result.ready[: args.limit]],
        "heuristic_blockers": [
            {
                **_task_dict(t),
                # Recompute reason via selection helper for visibility.
            }
            for t in result.blockers[: args.limit]
        ],
    }
    if args.json:
        print(json.dumps(payload, indent=2, ensure_ascii=False))
    else:
        print(f"Workbook: {path}")
        print(f"Reason: {result.reason}")
        print(f"Ready ({len(result.ready)}):")
        for task in result.ready[: args.limit]:
            print(
                f"  {task.id:10} | {task.phase:10} | {task.priority:8} | "
                f"{task.sheet:12} | {task.title}"
            )
        if result.blockers:
            print(f"Heuristic blockers ({len(result.blockers)}):")
            for task in result.blockers[: args.limit]:
                print(f"  {task.id:10} | {task.sheet:12} | {task.title}")
    return 0


def cmd_show(args: argparse.Namespace) -> int:
    path = resolve_workbook_path(args.workbook)
    workbook = open_workbook(path, read_only=True)
    try:
        tasks = load_tasks(workbook)
    finally:
        workbook.close()
    task = tasks.get(args.task_id)
    if task is None:
        print(f"Task not found: {args.task_id}", file=sys.stderr)
        return 1
    print(json.dumps(_task_dict(task), indent=2, ensure_ascii=False))
    return 0


def _save(workbook, path: Path, *, dry_run: bool) -> None:
    if dry_run:
        print(f"DRY-RUN: not writing {path}")
        return
    workbook.save(path)
    print(f"Saved: {path}")
    # Keep local mirrors aligned when writing the canonical shared workbook.
    try:
        if path.resolve() == SHARED_WORKBOOK.resolve() and SHARED_WORKBOOK.is_file():
            mirror_shared_to_repos()
            print(f"Mirrored to: {CLIENT_MIRROR}")
            print(f"Mirrored to: {BACKEND_MIRROR}")
    except OSError as exc:
        print(f"Warning: could not mirror shared workbook: {exc}", file=sys.stderr)


def cmd_sync_shared(args: argparse.Namespace) -> int:
    try:
        result = sync_shared_workbooks(
            shared_path=Path(args.shared),
            client_path=Path(args.client),
            backend_path=Path(args.backend),
            dry_run=args.dry_run,
        )
    except (FileNotFoundError, OSError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1

    payload = {
        "shared": str(result.shared_path),
        "client_mirror": str(result.client_mirror),
        "backend_mirror": str(result.backend_mirror),
        "backup": str(result.backup_path) if result.backup_path else None,
        "dry_run": result.dry_run,
        "shared_write_ok": result.shared_write_ok,
        "shared_write_error": result.shared_write_error,
        "change_count": len(result.changes),
        "status_upgrades_by_sheet": result.status_upgrades_by_sheet,
        "changes": [
            {
                "id": c.task_id,
                "sheet": c.sheet,
                "field": c.field,
                "before": c.before,
                "after": c.after,
                "source": c.source,
            }
            for c in result.changes[: args.limit]
        ],
    }
    if args.json:
        print(json.dumps(payload, indent=2, ensure_ascii=False))
        return 0

    mode = "DRY-RUN" if result.dry_run else "SYNC"
    print(f"{mode}: shared={result.shared_path}")
    if result.backup_path:
        print(f"Backup: {result.backup_path}")
    print(f"Changes: {len(result.changes)}")
    for sheet, count in sorted(result.status_upgrades_by_sheet.items()):
        print(f"  status updates [{sheet}]: {count}")
    for change in result.changes[: args.limit]:
        print(
            f"  {change.task_id:10} | {change.sheet:12} | {change.field:8} | "
            f"{change.before!r} -> {change.after!r} (from {change.source})"
        )
    if len(result.changes) > args.limit:
        print(f"  ... {len(result.changes) - args.limit} more")
    if not result.dry_run:
        print(f"Mirrored to: {result.client_mirror}")
        print(f"Mirrored to: {result.backend_mirror}")
        if result.shared_write_ok:
            print("Shared OneDrive write: ok")
        else:
            print(
                "Shared OneDrive write: FAILED "
                "(mirrors updated; close Excel / unlock OneDrive, then re-run sync-shared)"
            )
            if result.shared_write_error:
                print(f"  reason: {result.shared_write_error}")
    return 0


def cmd_claim(args: argparse.Namespace) -> int:
    path = resolve_workbook_path(args.workbook)
    workbook = open_workbook(path)
    try:
        claim_task(workbook, args.task_id, owner=args.owner)
        _save(workbook, path, dry_run=args.dry_run)
    except TrackerUpdateError as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1
    finally:
        workbook.close()
    return 0


def cmd_set_status(args: argparse.Namespace) -> int:
    path = resolve_workbook_path(args.workbook)
    workbook = open_workbook(path)
    try:
        if args.status == TaskStatus.IN_REVIEW.value:
            mark_in_review(
                workbook,
                args.task_id,
                report=args.note or "Implementation complete; awaiting approval.",
                owner=args.owner,
            )
        elif args.status == TaskStatus.BLOCKED.value:
            mark_blocked(
                workbook,
                args.task_id,
                reason=args.note or "No reason provided",
                owner=args.owner,
            )
        elif args.status == TaskStatus.DONE.value:
            mark_done(
                workbook,
                args.task_id,
                note=args.note or "Approved by human reviewer.",
            )
        else:
            set_status(
                workbook,
                args.task_id,
                args.status,
                owner=args.owner,
                note=args.note,
            )
        _save(workbook, path, dry_run=args.dry_run)
    except TrackerUpdateError as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1
    finally:
        workbook.close()
    return 0


def cmd_append_note(args: argparse.Namespace) -> int:
    path = resolve_workbook_path(args.workbook)
    workbook = open_workbook(path)
    try:
        append_note(workbook, args.task_id, args.note)
        _save(workbook, path, dry_run=args.dry_run)
    except TrackerUpdateError as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1
    finally:
        workbook.close()
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Mi IPTV Excel task tracker adapter (OpenPyXL)",
    )
    parser.add_argument(
        "--workbook",
        default=str(DEFAULT_WORKBOOK),
        help=f"Path to xlsx (default: {DEFAULT_WORKBOOK})",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    list_ready = sub.add_parser(
        "list-ready",
        help="List ready in-scope tasks and the selected next task (read-only)",
    )
    list_ready.add_argument("--json", action="store_true")
    list_ready.add_argument("--limit", type=int, default=25)
    list_ready.set_defaults(func=cmd_list_ready)

    show = sub.add_parser("show", help="Show one task as JSON (read-only)")
    show.add_argument("task_id")
    show.set_defaults(func=cmd_show)

    claim = sub.add_parser("claim", help="Set task to In progress")
    claim.add_argument("task_id")
    claim.add_argument("--owner", default="Cursor Agent")
    claim.add_argument("--dry-run", action="store_true")
    claim.set_defaults(func=cmd_claim)

    set_status_cmd = sub.add_parser(
        "set-status",
        help="Update status (In review / Blocked / Done / …)",
    )
    set_status_cmd.add_argument("task_id")
    set_status_cmd.add_argument(
        "status",
        choices=[s.value for s in TaskStatus],
    )
    set_status_cmd.add_argument("--note", default=None)
    set_status_cmd.add_argument("--owner", default=None)
    set_status_cmd.add_argument("--dry-run", action="store_true")
    set_status_cmd.set_defaults(func=cmd_set_status)

    note_cmd = sub.add_parser("append-note", help="Append a stamped Notes entry")
    note_cmd.add_argument("task_id")
    note_cmd.add_argument("note")
    note_cmd.add_argument("--dry-run", action="store_true")
    note_cmd.set_defaults(func=cmd_append_note)

    sync_cmd = sub.add_parser(
        "sync-shared",
        help=(
            "Merge client + backend mirrors into the OneDrive canonical workbook, "
            "then copy shared back to both mirrors"
        ),
    )
    sync_cmd.add_argument("--shared", default=str(SHARED_WORKBOOK))
    sync_cmd.add_argument("--client", default=str(CLIENT_MIRROR))
    sync_cmd.add_argument("--backend", default=str(BACKEND_MIRROR))
    sync_cmd.add_argument("--dry-run", action="store_true")
    sync_cmd.add_argument("--json", action="store_true")
    sync_cmd.add_argument("--limit", type=int, default=50)
    sync_cmd.set_defaults(func=cmd_sync_shared)

    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
