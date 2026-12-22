"""Report `agy --conversation <id>` to the terminal over OSC 7577.

agy's counterpart to `osc7577 claude-hook`: hc reads the report to bring the
conversation back after a reboot. SessionStart fires on a new conversation
but not on `agy --conversation`, so PreInvocation repeats the report, and a
marker per agy process keeps that to one `osc7577 report` per conversation.
agy has no session-end event to send a clear from.

agy reads stdout as the hook's result, so every path prints {}.
"""

import json
import os
import subprocess
import sys
import tempfile


def ps(pid, fields):
    try:
        return subprocess.run(
            ["ps", "-o", fields, "-p", str(pid)],
            capture_output=True, text=True, timeout=2, check=False,
        ).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def find_agy(pid):
    """Walk up from the hook to the agy process that runs it."""
    for _ in range(4):
        parts = ps(pid, "ppid=,comm=").split(None, 1)
        if len(parts) < 2:
            return None
        if os.path.basename(parts[1]) == "agy":
            return pid
        pid = int(parts[0])
        if pid <= 1:
            return None
    return None


def main():
    try:
        event = json.load(sys.stdin)
    except ValueError:
        return
    if not os.environ.get("OSC7577_TOKEN") or not isinstance(event, dict):
        return
    conversation = event.get("conversationId")
    cwd = event.get("cwd")
    if not isinstance(conversation, str) or not conversation:
        return
    agy = find_agy(os.getppid())
    if agy is None:
        return

    # The start time tells a reused pid apart from the agy that wrote the marker.
    state = f"{ps(agy, 'lstart=')}\n{conversation}\n"
    runtime = os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()
    marker = os.path.join(runtime, f"osc7577-agy-{os.getuid()}-{agy}")
    try:
        with open(marker, encoding="utf-8") as f:
            if f.read() == state:
                return
    except OSError:
        pass

    argv = ["osc7577", "report", "--pid", str(agy)]
    if isinstance(cwd, str) and cwd.startswith("/"):
        argv += ["--cwd", cwd]
    argv += ["--", "agy", "--conversation", conversation]
    try:
        sent = subprocess.run(argv, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, timeout=5, check=False).returncode == 0
    except (OSError, subprocess.SubprocessError):
        return
    if sent:
        try:
            with open(marker, "w", encoding="utf-8") as f:
                f.write(state)
        except OSError:
            pass


if __name__ == "__main__":
    try:
        main()
    finally:
        print("{}")
