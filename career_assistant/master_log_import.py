"""Parser for the read-only FIFA22CA_MASTER Live Editor diagnostic log."""
from __future__ import annotations

import re
from typing import Any

PREFIX = "FIFA22CA_MASTER_"

ATTRIBUTE_FIELDS = (
    "acceleration", "sprintspeed", "stamina", "strength", "agility", "balance",
    "ballcontrol", "dribbling", "crossing", "finishing", "headingaccuracy",
    "shortpassing", "longpassing", "vision", "curve", "freekickaccuracy",
    "longshots", "shotpower", "volleys", "penalties", "interceptions", "marking",
    "standingtackle", "slidingtackle", "jumping", "reactions", "composure",
    "positioning", "aggression", "gkdiving", "gkhandling", "gkkicking",
    "gkpositioning", "gkreflexes",
)


def _number(value: str | None) -> int | float | None:
    if value is None:
        return None
    try:
        n = float(value)
        return int(n) if n.is_integer() else n
    except (TypeError, ValueError):
        return None


def _truth(value: Any) -> bool:
    return str(value).strip().lower() not in ("", "0", "false", "none", "nil", "no")


def parse_master_log(text: str) -> dict[str, Any]:
    """Convert MASTER diagnostic lines into the assistant's normalized career model.

    Position codes and age are intentionally left unresolved unless the log supplies
    a verified label/date. FIFA fitness is not inferred from the base stamina attribute.
    """
    raw_players: dict[str, dict[str, Any]] = {}
    links: dict[str, dict[str, Any]] = {}
    names: dict[str, str] = {}
    contracts: dict[str, dict[str, Any]] = {}
    youth_rows: dict[str, dict[str, Any]] = {}
    season_stats: dict[str, list[dict[str, Any]]] = {}
    formation_rows: list[dict[str, Any]] = []
    meta: dict[str, Any] = {"diagnostic": "MASTER", "warnings": []}

    for original in text.splitlines():
        marker = PREFIX
        at = original.find(marker)
        if at < 0:
            continue
        payload = original[at + len(marker):].strip()
        # Live Editor prepends timestamp/process metadata; payload begins at marker.
        parts = payload.split("|")
        tag = parts[0]
        values = parts[1:]

        if tag == "CAREER" and len(values) >= 4:
            pairs = dict(zip(values[::2], values[1::2]))
            meta["team_id"] = _number(pairs.get("teamid"))
            meta["team_name"] = pairs.get("teamname")
        elif tag == "CAREER_DATE":
            meta["current_date_raw"] = "|".join(values)
            meta["warnings"].append("Дата карьеры не распознана: Live Editor вернул ссылку на объект.")
        elif tag == "TRANSFER_BUDGET" and values:
            budget = _number(values[0])
            if budget and budget > 0:
                meta["budget"] = budget
            else:
                meta["warnings"].append("Бюджет не получен: функция GetTransferBudget вернула 0.")
        elif tag == "SQUAD_LINK" and values:
            pid = values[0]
            fields = dict(zip(values[1::2], values[2::2]))
            links[pid] = fields
        elif tag == "NAME" and len(values) >= 2:
            names[values[0]] = "|".join(values[1:])
        elif tag == "PLAYER_FIELD" and len(values) >= 3:
            pid, key = values[0], values[1]
            raw_players.setdefault(pid, {})[key.lower()] = "|".join(values[2:])
        elif tag == "ROW" and len(values) >= 2:
            table = values[0]
            fields: dict[str, str] = {}
            for item in values[1:]:
                if "=" in item:
                    k, v = item.split("=", 1)
                    fields[k.lower()] = v
            if table == "career_youthplayers" and fields.get("playerid"):
                youth_rows[fields["playerid"]] = fields
            elif table == "career_playercontract" and fields.get("playerid"):
                contracts[fields["playerid"]] = fields
            elif table == "formations":
                formation_rows.append(fields)
        elif tag == "SEASON_STAT" and len(values) >= 8:
            pid = values[0]
            stat = dict(zip(("competition_id", "apps", "goals", "assists", "yellow", "red", "average_rating"), values[1:8]))
            season_stats.setdefault(pid, []).append({k: _number(v) for k, v in stat.items()})
        elif tag in ("READ_ERROR", "SCHEMA_ERROR", "ROW_TRUNCATED"):
            meta["warnings"].append(" | ".join([tag, *values]))
        elif tag == "DONE":
            meta["complete"] = True

    players: list[dict[str, Any]] = []
    for pid, raw in raw_players.items():
        # The players table also contains the nine academy prospects; keep the senior
        # squad strictly anchored to teamplayerlinks for the managed club.
        if pid not in links:
            continue
        link = links.get(pid, {})
        first = names.get(str(raw.get("firstnameid")), "")
        last = names.get(str(raw.get("lastnameid")), "")
        full_name = " ".join(x for x in (first, last) if x).strip() or f"Player {pid}"
        position_code = link.get("position")
        p: dict[str, Any] = {
            "playerid": _number(pid),
            "name": full_name,
            "position": f"ID {position_code}" if position_code not in (None, "") else "Не определена",
            "position_id": _number(position_code),
            "shirt_number": _number(link.get("shirt")),
            "ovr": _number(raw.get("overallrating")),
            "potential": _number(raw.get("potential")),
            "age": None,
            "fitness": None,
            "stamina": _number(raw.get("stamina")),
            "stamina_attribute": _number(raw.get("stamina")),
            "pace": round(((_number(raw.get("acceleration")) or 0) + (_number(raw.get("sprintspeed")) or 0)) / 2, 1),
            "acceleration": _number(raw.get("acceleration")),
            "sprintspeed": _number(raw.get("sprintspeed")),
            "attacking_work_rate_code": _number(raw.get("attackingworkrate")),
            "defensive_work_rate_code": _number(raw.get("defensiveworkrate")),
            "preferred_positions": [
                _number(raw.get(f"preferredposition{i}"))
                for i in range(1, 5)
                if _number(raw.get(f"preferredposition{i}")) not in (None, -1)
            ],
            "injured": _truth(link.get("injury")),
            "suspended": False,
            "form_code": _number(link.get("form")),
            "league_appearances": _number(link.get("apps")),
            "league_goals": _number(link.get("goals")),
            "yellow_cards": _number(link.get("yellow")),
            "red_cards": _number(link.get("red")),
            "contract": contracts.get(pid),
            "season_stats": season_stats.get(pid, []),
            "raw_attributes": {},
        }
        for field in ATTRIBUTE_FIELDS:
            value = _number(raw.get(field))
            if value is not None:
                p["raw_attributes"][field] = value
                p[field] = value
        players.append(p)

    youth_players: list[dict[str, Any]] = []
    for pid, youth in youth_rows.items():
        raw = raw_players.get(pid, {})
        first = names.get(str(raw.get("firstnameid")), "")
        last = names.get(str(raw.get("lastnameid")), "")
        youth_players.append({
            "playerid": _number(pid),
            "name": " ".join(x for x in (first, last) if x).strip() or f"Academy player {pid}",
            "position": "Не определена",
            "ovr": _number(raw.get("overallrating")),
            "potential": _number(raw.get("potential")),
            "age": None,
            "months_in_academy": _number(youth.get("monthsinsquad")),
            "player_tier": _number(youth.get("playertier")),
            "player_type_code": _number(youth.get("playertype")),
            "potential_variance": _number(youth.get("potentialvariance")),
            "swing_low_potential": _number(youth.get("swinglowpotential")),
            "raw_attributes": {k: _number(v) for k, v in raw.items() if _number(v) is not None},
        })

    if len(players) != len(links):
        meta["warnings"].append(f"В связях состава {len(links)} игроков, полноценно прочитано {len(players)}.")
    meta["senior_count"] = len(players)
    meta["youth_count"] = len(youth_players)
    meta["formation_rows"] = formation_rows
    meta["formation"] = next((r.get("formationname") for r in formation_rows if r.get("teamid") == str(meta.get("team_id"))), None)
    if not players:
        raise ValueError("В логе не найдены FIFA22CA_MASTER_PLAYER_FIELD. Проверьте, что загружен полный MASTER-отчёт.")
    if not meta.get("complete"):
        meta["warnings"].append("В отчёте отсутствует маркер FIFA22CA_MASTER_DONE; импорт может быть неполным.")

    return {
        "club": {
            "name": meta.get("team_name") or "Unknown club",
            "team_id": meta.get("team_id"),
            "budget": meta.get("budget", 0),
        },
        "players": players,
        "youth_reports": youth_players,
        "formation": meta.get("formation"),
        "master_diagnostic": meta,
        "season_stats": season_stats,
    }


def is_master_log(text: str) -> bool:
    return "FIFA22CA_MASTER_PLAYER_FIELD|" in text and "FIFA22CA_MASTER_SQUAD_LINK|" in text
