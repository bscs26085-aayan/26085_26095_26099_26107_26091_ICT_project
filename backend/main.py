"""Small Python API for the Gridlock student project.

The SQLite database is created beside this file when the API first starts.
This development API has no sign-in; do not expose it publicly as-is.
"""

from __future__ import annotations

import json
import sqlite3
from collections import Counter, defaultdict
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

BASE_DIR = Path(__file__).resolve().parent
DATABASE = BASE_DIR / "gridlock.db"
COLLECTIONS = {"jam-reports", "observations", "surveys"}

app = FastAPI(title="Gridlock API", version="1.0.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["*"],
)


def connect() -> sqlite3.Connection:
    db = sqlite3.connect(DATABASE)
    db.row_factory = sqlite3.Row
    return db


def initialize_database() -> None:
    with connect() as db:
        db.execute(
            """CREATE TABLE IF NOT EXISTS entries (
                collection TEXT NOT NULL,
                entry_id TEXT NOT NULL,
                payload TEXT NOT NULL,
                created_at TEXT NOT NULL,
                PRIMARY KEY (collection, entry_id)
            )"""
        )


@app.on_event("startup")
def on_startup() -> None:
    initialize_database()


def validate_collection(collection: str) -> None:
    if collection not in COLLECTIONS:
        raise HTTPException(status_code=404, detail="Unknown data collection")


@app.get("/api/health")
def health() -> dict[str, str]:
    initialize_database()
    return {"status": "ok", "service": "Gridlock API"}


@app.get("/api/{collection}")
def list_entries(collection: str) -> list[dict[str, Any]]:
    validate_collection(collection)
    with connect() as db:
        rows = db.execute(
            "SELECT payload FROM entries WHERE collection = ? ORDER BY created_at DESC",
            (collection,),
        ).fetchall()
    return [json.loads(row["payload"]) for row in rows]


@app.post("/api/{collection}")
def save_entry(collection: str, payload: dict[str, Any]) -> dict[str, Any]:
    validate_collection(collection)
    entry_id = payload.get("id")
    if not isinstance(entry_id, (str, int)) or not str(entry_id).strip():
        raise HTTPException(status_code=422, detail="A non-empty id is required")
    entry_id = str(entry_id)
    timestamp = str(
        payload.get("reportedAt")
        or payload.get("observedAt")
        or payload.get("submittedAt")
        or datetime.now(timezone.utc).isoformat()
    )
    with connect() as db:
        db.execute(
            """INSERT INTO entries(collection, entry_id, payload, created_at)
               VALUES (?, ?, ?, ?)
               ON CONFLICT(collection, entry_id) DO UPDATE SET
                 payload = excluded.payload, created_at = excluded.created_at""",
            (collection, entry_id, json.dumps(payload), timestamp),
        )
    return payload


def parse_time(value: Any) -> datetime | None:
    if not isinstance(value, str):
        return None
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
        if parsed.tzinfo is None:
            parsed = parsed.replace(tzinfo=timezone.utc)
        return parsed
    except ValueError:
        return None


def suggestion(cause: str) -> str:
    normalized = cause.lower()
    if "parking" in normalized or "one-way" in normalized or "one way" in normalized:
        return "Enforcement"
    if "junction" in normalized:
        return "Improve traffic-light timing"
    if "peak" in normalized or "rush" in normalized:
        return "Traffic warden during peak hours"
    if "accident" in normalized:
        return "Faster incident response and safe clearance"
    if "road work" in normalized or "construction" in normalized:
        return "Coordinate work hours and provide clear detours"
    return "Collect more observations before choosing a fix"


@app.get("/api/dashboard")
def dashboard() -> dict[str, Any]:
    reports = list_entries("jam-reports")
    observations = list_entries("observations")
    surveys = list_entries("surveys")

    road_counts: Counter[str] = Counter()
    cause_counts: Counter[str] = Counter()
    hour_counts: Counter[int] = Counter()
    road_causes: dict[str, Counter[str]] = defaultdict(Counter)
    for report in reports:
        road = str(report.get("roadName") or "Unknown road").strip()
        cause = str(report.get("cause") or "Other").strip()
        road_counts[road] += 1
        cause_counts[cause] += 1
        road_causes[road][cause] += 1
        report_time = parse_time(report.get("reportedAt"))
        if report_time:
            hour_counts[report_time.hour] += 1

    impact_values = [
        float(item["travelImpact"])
        for item in surveys
        if isinstance(item.get("travelImpact"), (int, float))
    ]
    observation_by_road: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for item in observations:
        road = str(item.get("roadName") or "Unknown road").strip()
        observation_by_road[road].append(item)

    worst_roads = []
    for road, count in road_counts.most_common(5):
        main_cause = road_causes[road].most_common(1)[0][0]
        observations_for_road = observation_by_road.get(road, [])
        speed_ratios = [
            float(item["averageSpeed"]) / float(item["freeFlowSpeed"])
            for item in observations_for_road
            if isinstance(item.get("averageSpeed"), (int, float))
            and isinstance(item.get("freeFlowSpeed"), (int, float))
            and float(item["freeFlowSpeed"]) > 0
        ]
        ratio = sum(speed_ratios) / len(speed_ratios) if speed_ratios else None
        level = (
            "High" if ratio is not None and ratio < 0.4
            else "Medium" if ratio is not None and ratio <= 0.7
            else "Low" if ratio is not None
            else "Needs more speed observations"
        )
        worst_roads.append(
            {"roadName": road, "reports": count, "mainCause": main_cause,
             "congestion": level, "speedRatio": ratio}
        )

    now = datetime.now(timezone.utc)
    recent_reports = [
        item for item in reports
        if (reported := parse_time(item.get("reportedAt")))
        and now - reported <= timedelta(hours=8)
        and now >= reported
    ]
    hot_spots = [
        {key: item.get(key) for key in ("id", "roadName", "cause", "severity", "reportedAt", "latitude", "longitude")}
        for item in recent_reports
        if isinstance(item.get("latitude"), (int, float))
        and isinstance(item.get("longitude"), (int, float))
    ]
    suggested_fixes = [
        {"cause": cause, "reports": count, "suggestion": suggestion(cause)}
        for cause, count in cause_counts.most_common()
    ]
    return {
        "jamReportCount": len(reports),
        "observationCount": len(observations),
        "surveyCount": len(surveys),
        "worstRoads": worst_roads,
        "peakHours": [
            {"hour": hour, "reports": count}
            for hour, count in hour_counts.most_common(5)
        ],
        "mainCauses": [
            {"cause": cause, "reports": count}
            for cause, count in cause_counts.most_common(5)
        ],
        "averageImpact": sum(impact_values) / len(impact_values) if impact_values else None,
        "suggestedFixes": suggested_fixes,
        "hotSpots": hot_spots,
    }
