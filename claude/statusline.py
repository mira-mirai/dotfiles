#!/usr/bin/env python3
# Status line: directory, git branch, user@host, model, context usage, rate limits.
# Pure Python 3 stdlib (no jq needed). Missing fields are simply skipped.
import getpass
import json
import os
import socket
import subprocess
import sys


def get(d, *keys):
    for k in keys:
        if not isinstance(d, dict):
            return None
        d = d.get(k)
    return d


def pct(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def level_color(p):
    if p >= 90:
        return "\033[31m"  # red
    if p >= 70:
        return "\033[33m"  # yellow
    return "\033[32m"  # green


def main():
    try:
        data = json.load(sys.stdin)
        if not isinstance(data, dict):
            data = {}
    except Exception:
        data = {}

    cwd = get(data, "workspace", "current_dir") or data.get("cwd") or os.getcwd()
    reset = "\033[0m"
    parts = []

    # directory + git branch
    branch = ""
    try:
        out = subprocess.run(
            ["git", "-C", cwd, "--no-optional-locks", "symbolic-ref", "--short", "HEAD"],
            capture_output=True, text=True, timeout=2,
        )
        if out.returncode == 0:
            branch = out.stdout.strip()
    except Exception:
        pass
    first = "\033[1;34m" + cwd + reset
    if branch:
        first += "\033[0;33m (" + branch + ")" + reset
    parts.append(first)

    # user@host
    try:
        user = getpass.getuser()
    except Exception:
        user = "?"
    host = socket.gethostname().split(".")[0]
    host_color = "\033[1;95m" if os.environ.get("SSH_CONNECTION") else "\033[2m"
    parts.append(host_color + user + "@" + host + reset)

    # model
    model = get(data, "model", "display_name")
    if model:
        parts.append("\033[36m" + str(model) + reset)

    # context window usage
    used = pct(get(data, "context_window", "used_percentage"))
    if used is not None:
        parts.append("ctx " + level_color(used) + "%.0f%%" % used + reset)

    # rate limits (only present for some accounts / after first response)
    rl = []
    for key, label in (("five_hour", "5h"), ("seven_day", "7d")):
        p = pct(get(data, "rate_limits", key, "used_percentage"))
        if p is not None:
            rl.append(label + " " + level_color(p) + "%.0f%%" % p + reset)
    if rl:
        parts.append(" ".join(rl))

    sys.stdout.write("  ".join(parts))


main()
