"""Merge client + backend tracker progress into the OneDrive canonical workbook."""

from __future__ import annotations

import os
import shutil
import tempfile
import time
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from tempfile import TemporaryDirectory

from openpyxl import Workbook

from models import COL_EST, COL_NOTES, COL_OWNER, COL_STATUS, Task, TaskStatus
from paths import (
    BACKEND_MIRROR,
    BACKEND_PRIMARY_SHEETS,
    CLIENT_MIRROR,
    CLIENT_PRIMARY_SHEETS,
    DONE_WINS_SHEETS,
    SHARED_WORKBOOK,
)
from workbook import find_task_row, load_tasks, open_workbook, save_workbook

STATUS_RANK: dict[str, int] = {
    TaskStatus.NOT_STARTED.value: 0,
    TaskStatus.IN_PROGRESS.value: 30,
    TaskStatus.IN_REVIEW.value: 40,
    TaskStatus.BLOCKED.value: 50,
    TaskStatus.DONE.value: 100,
}


@dataclass(frozen=True)
class FieldChange:
    task_id: str
    sheet: str
    field: str
    before: str
    after: str
    source: str


@dataclass(frozen=True)
class SyncResult:
    shared_path: Path
    client_mirror: Path
    backend_mirror: Path
    backup_path: Path | None
    changes: tuple[FieldChange, ...]
    dry_run: bool
    shared_write_ok: bool = True
    shared_write_error: str | None = None

    @property
    def status_upgrades_by_sheet(self) -> dict[str, int]:
        counts: dict[str, int] = {}
        for change in self.changes:
            if change.field != "status":
                continue
            counts[change.sheet] = counts.get(change.sheet, 0) + 1
        return counts


def _copy_to_temp(src: Path, dest_dir: Path, name: str) -> Path:
    dest = dest_dir / name
    shutil.copy2(src, dest)
    return dest


def _load_from_path(path: Path) -> dict[str, Task]:
    workbook = open_workbook(path, read_only=True)
    try:
        return load_tasks(workbook)
    finally:
        workbook.close()


def _pick_done_wins(
    shared: Task,
    client: Task | None,
    backend: Task | None,
) -> tuple[str, str, str, str, str]:
    """Return status, owner, estimate, notes, source_label."""
    candidates: list[tuple[str, Task]] = [("shared", shared)]
    if client is not None:
        candidates.append(("client", client))
    if backend is not None:
        candidates.append(("backend", backend))

    done = [c for c in candidates if c[1].status == TaskStatus.DONE.value]
    if done:
        # Prefer the Done row with the richest notes, then stable source order.
        label, task = max(
            done,
            key=lambda item: (len(item[1].notes), item[0] != "shared"),
        )
        return task.status, task.owner, task.estimate, task.notes, label

    blocked = [c for c in candidates if c[1].status == TaskStatus.BLOCKED.value]
    if blocked:
        label, task = blocked[0]
        return task.status, task.owner, task.estimate, task.notes, label

    label, task = max(
        candidates,
        key=lambda item: (STATUS_RANK.get(item[1].status, 0), len(item[1].notes)),
    )
    return task.status, task.owner, task.estimate, task.notes, label


def _pick_client_primary(
    shared: Task,
    client: Task | None,
    backend: Task | None,
) -> tuple[str, str, str, str, str]:
    base = client if client is not None else shared
    source = "client" if client is not None else "shared"

    # Done-wins: never leave a client sheet Not started if another copy is Done.
    for label, task in (("backend", backend), ("shared", shared)):
        if task is None:
            continue
        if task.status == TaskStatus.DONE.value and base.status != TaskStatus.DONE.value:
            return task.status, task.owner, task.estimate, task.notes, label

    # Preserve Blocked from any copy if primary is still Not started.
    if base.status == TaskStatus.NOT_STARTED.value:
        for label, task in (("client", client), ("shared", shared), ("backend", backend)):
            if task is not None and task.status == TaskStatus.BLOCKED.value:
                return task.status, task.owner, task.estimate, task.notes, label

    return base.status, base.owner, base.estimate, base.notes, source


def _pick_backend_primary(
    shared: Task,
    backend: Task | None,
) -> tuple[str, str, str, str, str]:
    if backend is None:
        return shared.status, shared.owner, shared.estimate, shared.notes, "shared"
    return backend.status, backend.owner, backend.estimate, backend.notes, "backend"


def resolve_merged_fields(
    shared: Task,
    client: Task | None,
    backend: Task | None,
) -> tuple[str, str, str, str, str]:
    """Pick editable fields for one task ID according to sheet policy."""
    if shared.sheet in BACKEND_PRIMARY_SHEETS:
        return _pick_backend_primary(shared, backend)
    if shared.sheet in DONE_WINS_SHEETS:
        return _pick_done_wins(shared, client, backend)
    if shared.sheet in CLIENT_PRIMARY_SHEETS:
        return _pick_client_primary(shared, client, backend)
    # Unknown sheet: keep shared.
    return shared.status, shared.owner, shared.estimate, shared.notes, "shared"


def _apply_fields(
    workbook: Workbook,
    task: Task,
    *,
    status: str,
    owner: str,
    estimate: str,
    notes: str,
    source: str,
    changes: list[FieldChange],
) -> None:
    sheet, row = find_task_row(workbook, task.id)
    mapping = {
        "status": (COL_STATUS, task.status, status),
        "owner": (COL_OWNER, task.owner, owner),
        "estimate": (COL_EST, task.estimate, estimate),
        "notes": (COL_NOTES, task.notes, notes),
    }
    for field, (column, before, after) in mapping.items():
        if before == after:
            continue
        # Never demote Done.
        if field == "status" and before == TaskStatus.DONE.value and after != before:
            continue
        sheet[f"{column}{row}"] = after if after else None
        changes.append(
            FieldChange(
                task_id=task.id,
                sheet=task.sheet,
                field=field,
                before=before,
                after=after,
                source=source,
            )
        )


def _copy_bytes(src: Path, dest: Path) -> None:
    """Binary copy that avoids WinError 2 from CopyFile2 on OneDrive paths."""
    dest.parent.mkdir(parents=True, exist_ok=True)
    data = src.read_bytes()
    # Sibling temp without a leading-dot name (OneDrive often rejects those).
    stamp = datetime.now(timezone.utc).strftime("%H%M%S%f")
    tmp_dest = dest.with_name(f"{dest.stem}.partial-{stamp}{dest.suffix}")
    try:
        tmp_dest.write_bytes(data)
        os.replace(tmp_dest, dest)
    finally:
        if tmp_dest.is_file():
            try:
                tmp_dest.unlink()
            except OSError:
                pass


def _copy_bytes_with_retry(src: Path, dest: Path, *, label: str, attempts: int = 5) -> None:
    last_exc: OSError | None = None
    for attempt in range(1, attempts + 1):
        try:
            _copy_bytes(src, dest)
            return
        except OSError as exc:
            last_exc = exc
            if attempt < attempts:
                time.sleep(0.5 * attempt)
    raise OSError(f"{label}: copy failed {src} -> {dest}: {last_exc}") from last_exc


def _backup_shared(shared_path: Path) -> Path:
    """Backup shared workbook to the local client mirror backups folder."""
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    backup_dir = CLIENT_MIRROR.parent / "backups"
    backup = backup_dir / f"{shared_path.name}.bak.{stamp}"
    _copy_bytes(shared_path, backup)
    return backup


def _safe_copy(src: Path, dest: Path, *, label: str) -> None:
    if not src.is_file():
        raise FileNotFoundError(f"{label}: source missing: {src}")
    _copy_bytes_with_retry(src, dest, label=label)


def sync_shared_workbooks(
    *,
    shared_path: Path = SHARED_WORKBOOK,
    client_path: Path = CLIENT_MIRROR,
    backend_path: Path = BACKEND_MIRROR,
    dry_run: bool = False,
) -> SyncResult:
    """Merge mirrors into the shared workbook, then copy shared back to both mirrors."""
    for path in (shared_path, client_path, backend_path):
        if not path.is_file():
            raise FileNotFoundError(f"Workbook not found: {path}")

    # Persist merged output in local temp (not OneDrive) before replace.
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    merged_out = Path(tempfile.gettempdir()) / f"mi_iptv_merged_{stamp}.xlsx"

    backup_path: Path | None = None
    changes: list[FieldChange] = []

    try:
        with TemporaryDirectory(prefix="mi_iptv_sync_") as tmp:
            tmp_dir = Path(tmp)
            shared_tmp = _copy_to_temp(shared_path, tmp_dir, "shared.xlsx")
            client_tmp = _copy_to_temp(client_path, tmp_dir, "client.xlsx")
            backend_tmp = _copy_to_temp(backend_path, tmp_dir, "backend.xlsx")

            # Backup the pre-merge shared snapshot from the local temp copy
            # (avoids re-reading a locked OneDrive file later).
            if not dry_run:
                stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
                backup_path = (
                    CLIENT_MIRROR.parent
                    / "backups"
                    / f"{shared_path.name}.bak.{stamp}"
                )
                _copy_bytes(shared_tmp, backup_path)

            shared_tasks = _load_from_path(shared_tmp)
            client_tasks = _load_from_path(client_tmp)
            backend_tasks = _load_from_path(backend_tmp)

            working = open_workbook(shared_tmp, read_only=False)
            try:
                for task_id, shared_task in shared_tasks.items():
                    status, owner, estimate, notes, source = resolve_merged_fields(
                        shared_task,
                        client_tasks.get(task_id),
                        backend_tasks.get(task_id),
                    )
                    _apply_fields(
                        working,
                        shared_task,
                        status=status,
                        owner=owner,
                        estimate=estimate,
                        notes=notes,
                        source=source,
                        changes=changes,
                    )
                if dry_run:
                    return SyncResult(
                        shared_path=shared_path,
                        client_mirror=client_path,
                        backend_mirror=backend_path,
                        backup_path=None,
                        changes=tuple(changes),
                        dry_run=True,
                    )
                save_workbook(working, shared_tmp)
            finally:
                working.close()

            _safe_copy(shared_tmp, merged_out, label="stage-merged")

        # Update local mirrors first (usually unlocked), then canonical OneDrive.
        _safe_copy(merged_out, client_path, label="mirror-client")
        _safe_copy(merged_out, backend_path, label="mirror-backend")

        shared_write_ok = True
        shared_write_error: str | None = None
        try:
            _safe_copy(merged_out, shared_path, label="write-shared")
        except OSError as exc:
            # OneDrive folders are often reparse-points / locked by Excel.
            # Mirrors still hold the merged result for continued work.
            shared_write_ok = False
            shared_write_error = str(exc)

        return SyncResult(
            shared_path=shared_path,
            client_mirror=client_path,
            backend_mirror=backend_path,
            backup_path=backup_path,
            changes=tuple(changes),
            dry_run=False,
            shared_write_ok=shared_write_ok,
            shared_write_error=shared_write_error,
        )
    finally:
        if merged_out.is_file():
            try:
                merged_out.unlink()
            except OSError:
                pass


def mirror_shared_to_repos(
    *,
    shared_path: Path = SHARED_WORKBOOK,
    client_path: Path = CLIENT_MIRROR,
    backend_path: Path = BACKEND_MIRROR,
) -> None:
    """Copy canonical shared workbook onto both local mirrors."""
    if not shared_path.is_file():
        raise FileNotFoundError(f"Shared workbook not found: {shared_path}")
    client_path.parent.mkdir(parents=True, exist_ok=True)
    backend_path.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(shared_path, client_path)
    shutil.copy2(shared_path, backend_path)
