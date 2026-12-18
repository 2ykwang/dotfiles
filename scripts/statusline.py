#!/usr/bin/env python3
"""Claude Code statusline. Reads session JSON from stdin, prints two lines.

Line 1: path · repo/branch · worktree · model · modes
Line 2: ctx bar · plan usage · session time · diff · PR
Optional segments (worktree, plan usage, PR, ...) are omitted when absent.

Plan usage comes from the claude.ai usage API, cached for all sessions in USAGE_CACHE.
`--expire` marks the cache stale so the next run fetches again (used by the Stop hook).
"""
import json
import os
import subprocess
import sys
import time
import urllib.request
from datetime import datetime
from pathlib import Path

USAGE_URL = "https://api.anthropic.com/api/oauth/usage"
USAGE_CACHE = Path.home() / ".cache/claude-statusline/usage.json"
USAGE_TTL = 60
USAGE_STALE = 600

RESET, DIM = "\033[0m", "\033[2m"
GREEN, YELLOW, RED, CYAN, MAGENTA, BLUE, ORANGE = (
    "\033[32m", "\033[33m", "\033[31m", "\033[36m", "\033[35m", "\033[34m", "\033[38;5;208m",
)


def paint(color, text):
    return f"{color}{text}{RESET}"


def label(name, value, color=CYAN):
    return f"{DIM}{name}:{RESET}{paint(color, value)}"


def level_color(pct, warn, crit):
    return RED if pct >= crit else YELLOW if pct >= warn else GREEN


def meter(name, pct, color):
    filled = round(min(pct, 100) / 10)
    bar = paint(color, "━" * filled) + paint(DIM, "─" * (10 - filled))
    return f"{DIM}{name}{RESET} {bar} {paint(color, f'{pct:.0f}%')}"


def git_branch(cwd):
    """Return (branch, dirty) from one git call, or (None, False)."""
    try:
        out = subprocess.run(
            ["git", "--no-optional-locks", "status", "--porcelain=v2", "--branch"],
            cwd=cwd, capture_output=True, text=True, timeout=1,
        ).stdout
    except Exception:
        return None, False
    branch, dirty = None, False
    for line in out.splitlines():
        if line.startswith("# branch.head "):
            branch = line.split(" ", 2)[2]
        elif not line.startswith("#"):
            dirty = True
    return (None if branch == "(detached)" else branch), dirty


def fmt_duration(ms):
    m = ms // 60_000
    return f"{m // 60}h{m % 60:02d}m" if m >= 60 else f"{m}m"


def fmt_reset(iso):
    m = max(0, int((datetime.fromisoformat(iso).timestamp() - time.time()) // 60))
    if m >= 1440:
        return f"{m // 1440}d{m % 1440 // 60}h"
    return fmt_duration(m * 60_000)


def fetch_usage():
    # Claude Code keeps this keychain token refreshed while it runs.
    raw = subprocess.run(
        ["security", "find-generic-password", "-s", "Claude Code-credentials", "-w"],
        capture_output=True, text=True, timeout=2,
    ).stdout
    oauth = json.loads(raw)["claudeAiOauth"]

    req = urllib.request.Request(USAGE_URL, headers={
        "Authorization": f"Bearer {oauth['accessToken']}",
        "anthropic-beta": "oauth-2025-04-20",
    })
    with urllib.request.urlopen(req, timeout=3) as res:
        usage = json.load(res)

    tier = oauth.get("rateLimitTier") or oauth.get("subscriptionType") or ""
    usage["plan"] = tier.removeprefix("default_claude_").replace("_", " ")
    usage["fetched_at"] = time.time()
    return usage


def cached_usage():
    """Return plan usage, fetching at most once per USAGE_TTL across all sessions."""
    try:
        age = time.time() - USAGE_CACHE.stat().st_mtime
    except FileNotFoundError:
        age = None

    if age is None or age >= USAGE_TTL:
        # Touch first so sessions rendering at the same moment reuse the cache.
        USAGE_CACHE.parent.mkdir(parents=True, exist_ok=True)
        USAGE_CACHE.touch()
        try:
            usage = fetch_usage()
            tmp = USAGE_CACHE.with_suffix(".tmp")
            tmp.write_text(json.dumps(usage))
            tmp.replace(USAGE_CACHE)
            return usage
        except Exception:
            pass

    try:
        return json.loads(USAGE_CACHE.read_text())
    except Exception:
        return None


def usage_parts(usage):
    """Render every limit the API reports, so plan changes need no code change."""
    limits = usage.get("limits") or []
    if not limits:
        for key, kind in (("five_hour", "session"), ("seven_day", "weekly_all")):
            if usage.get(key):
                limits.append({"kind": kind, "percent": usage[key]["utilization"], "resets_at": usage[key]["resets_at"]})

    parts, shown_resets = [], set()
    for lim in limits:
        name = {"session": "5h", "weekly_all": "7d"}.get(lim["kind"])
        if not name:
            model = ((lim.get("scope") or {}).get("model") or {}).get("display_name")
            name = f"7d {model}" if model else lim["kind"]
        pct = lim.get("percent") or 0
        seg = meter(name, pct, level_color(pct, 75, 90))

        reset = lim.get("resets_at")
        if reset and reset not in shown_resets:
            shown_resets.add(reset)
            seg += paint(DIM, f" ↻{fmt_reset(reset)}")
        parts.append(seg)

    if not parts:
        return []
    if usage.get("plan"):
        parts.insert(0, paint(DIM, usage["plan"]))
    if time.time() - usage.get("fetched_at", 0) > USAGE_STALE:
        parts.append(paint(DIM, "(stale)"))
    return parts


def line1(d):
    cwd = d.get("cwd") or os.getcwd()
    home = os.path.expanduser("~")
    parts = [paint(DIM, "~" + cwd[len(home):] if cwd.startswith(home) else cwd)]

    repo = (d.get("workspace") or {}).get("repo") or {}
    if repo.get("name"):
        parts.append(label("repo", repo["name"]))
    branch, dirty = git_branch(cwd)
    if branch:
        parts.append(label("branch", branch) + (paint(YELLOW, "*") if dirty else ""))

    wt = (d.get("workspace") or {}).get("git_worktree") or (d.get("worktree") or {}).get("name")
    if wt:
        parts.append(label("wt", wt, ORANGE))

    model = d.get("model") or {}
    parts.append(label("model", model.get("display_name") or model.get("id") or "?"))
    if (d.get("effort") or {}).get("level"):
        parts.append(label("effort", d["effort"]["level"], MAGENTA))
    if d.get("fast_mode"):
        parts.append(paint(MAGENTA, "fast"))
    if (d.get("thinking") or {}).get("enabled") is False:
        parts.append(paint(DIM, "no-think"))
    if (d.get("vim") or {}).get("mode"):
        parts.append(label("vim", d["vim"]["mode"], MAGENTA))
    return parts


def line2(d):
    ctx = d.get("context_window") or {}
    pct = int(ctx.get("used_percentage") or 0)
    parts = [meter("ctx", pct, BLUE if pct < 70 else level_color(pct, 70, 85))]

    usage = cached_usage()
    rl_parts = usage_parts(usage) if usage else []
    if not rl_parts:
        rl = d.get("rate_limits") or {}
        for key, name in (("five_hour", "5h"), ("seven_day", "7d")):
            used = (rl.get(key) or {}).get("used_percentage")
            if used is not None:
                rl_parts.append(meter(name, used, level_color(used, 75, 90)))
    parts.extend(rl_parts)

    cost = d.get("cost") or {}
    session = fmt_duration(cost.get("total_duration_ms") or 0)
    if d.get("session_name"):
        session = f"{d['session_name']} {session}"
    parts.append(paint(DIM, session))

    added, removed = cost.get("total_lines_added") or 0, cost.get("total_lines_removed") or 0
    if added or removed:
        parts.append(paint(GREEN, f"+{added}") + paint(RED, f"-{removed}"))

    pr = d.get("pr") or {}
    if pr.get("number"):
        seg = paint(BLUE, f"#{pr['number']}")
        if pr.get("review_state"):
            seg += " " + paint(DIM, pr["review_state"])
        parts.append(seg)
    return parts


def main():
    if "--expire" in sys.argv[1:]:
        if USAGE_CACHE.exists():
            os.utime(USAGE_CACHE, (0, 0))
        return

    try:
        d = json.load(sys.stdin)
    except Exception:
        return
    out = "\n".join("  ".join(parts) for parts in (line1(d), line2(d)))
    print(out.replace(" ", "\u00a0"))


if __name__ == "__main__":
    main()
