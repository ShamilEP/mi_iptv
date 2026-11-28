"""Shared workbook locations for Mi IPTV task tracker alignment."""

from __future__ import annotations

from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
CLIENT_MIRROR = REPO_ROOT / "task-tracker" / "MiIPTV_Project_Task_Tracker.xlsx"
BACKEND_MIRROR = (
    Path(r"C:\Projects\mi-iptv-backend")
    / "task-tracker"
    / "MiIPTV_Project_Task_Tracker.xlsx"
)
SHARED_WORKBOOK = Path(
    r"C:\Users\shami\OneDrive\Documents\Projects\Mi IPTV"
    r"\MiIPTV_Project_Task_Tracker.xlsx"
)

# Client sheets where the Flutter repo is the primary progress source.
CLIENT_PRIMARY_SHEETS: frozenset[str] = frozenset(
    {
        "Android TV",
        "Companion",
        "Design",
        "QA",
    }
)

# Backend repo is source of truth for these sheets.
BACKEND_PRIMARY_SHEETS: frozenset[str] = frozenset(
    {
        "Backend",
        "Infra",
    }
)

# Merge with Done-wins across all copies.
DONE_WINS_SHEETS: frozenset[str] = frozenset(
    {
        "Product",
        "Security",
    }
)
