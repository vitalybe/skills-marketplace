#!/usr/bin/env bash
# spawn-heal-pane.sh - called BY a failing automation script to start a `claude`
# healer in a herdr terminal next to the one the script just failed in. The
# healer reads the run log, fixes the script, and retries it by driving the
# failed terminal (the operator's own, still holding the failed run), so the
# retry is visible and runs in the same shell/session/profile as the original.
#
# Usage (from the failing script's error path):
#   spawn-heal-pane.sh --script PATH --cmd 'STR' --log PATH \
#                      [--debug-dir PATH] [--error 'STR'] [--terminal ID] [--name NAME]
#
#   --script PATH     The script to fix. Required.
#   --cmd STR         Exact command that failed, to re-run verbatim. Required.
#   --log PATH        Run log the script wrote. Required - it is the healer's
#                     primary evidence, so a script with no log has nothing to
#                     heal from.
#   --debug-dir PATH  Screenshots / DOM snapshots directory, if the script keeps one.
#   --error STR       The failure message, quoted into the prompt.
#   --terminal ID     hc terminal to drive. Default: $HC_TERMINAL_ID.
#   --name NAME       Healer terminal name. Default: heal-<script basename>.
#
# NEVER fails its caller: every guard and every hc error exits 0 after a
# warning on stderr. A broken healer must not mask the original failure, and the
# caller has already decided its own exit code.
#
# Requires: hc (herdr-core, $HC_TERMINAL_ID set), python3, claude on PATH.
set -uo pipefail

warn() { echo "spawn-heal-pane: $*" >&2; }
skip() { warn "$* - skipping self-heal"; exit 0; }

SCRIPT=""; CMD=""; LOG=""; DEBUG_DIR=""; ERROR=""; TERM_ID="${HC_TERMINAL_ID:-}"; NAME=""
while [ $# -gt 0 ]; do
  case "$1" in
    --script)    SCRIPT="$2"; shift 2 ;;
    --cmd)       CMD="$2"; shift 2 ;;
    --log)       LOG="$2"; shift 2 ;;
    --debug-dir) DEBUG_DIR="$2"; shift 2 ;;
    --error)     ERROR="$2"; shift 2 ;;
    --terminal)  TERM_ID="$2"; shift 2 ;;
    --name)      NAME="$2"; shift 2 ;;
    *) skip "unknown arg: $1" ;;
  esac
done

# Recursion guard, both halves. The healer re-runs the script with SELFHEAL=0
# (its prompt says so below), and this refuses to spawn when it sees that - so a
# retry that fails again reports to the existing healer instead of stacking a new
# terminal under every attempt.
[ "${SELFHEAL:-1}" = "0" ] && exit 0
[ -n "$SCRIPT" ] && [ -n "$CMD" ] && [ -n "$LOG" ] || skip "need --script, --cmd and --log"
[ -n "${HC_TERMINAL_ID:-}" ] || skip "not inside herdr (HC_TERMINAL_ID unset)"
command -v hc      >/dev/null 2>&1 || skip "hc not on PATH"
command -v python3 >/dev/null 2>&1 || skip "python3 not on PATH"
command -v claude  >/dev/null 2>&1 || skip "claude not on PATH"
[ -n "$TERM_ID" ] || skip "no terminal to drive (set \$HC_TERMINAL_ID or pass --terminal)"

# Agent names are identifiers: lowercase leading letter, then [a-z0-9_-], <=32
# chars. `hc run --name` rejects anything else.
[ -n "$NAME" ] || NAME="heal-$(basename "$SCRIPT" | sed -E 's/\.[^.]+$//')"
NAME="$(printf '%s' "$NAME" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//')"
case "$NAME" in [a-z]*) ;; *) NAME="heal${NAME:+-$NAME}" ;; esac
NAME="$(printf '%s' "$NAME" | cut -c1-32 | sed -E 's/-+$//')"

TMP="${TMPDIR:-/tmp}"; TMP="${TMP%/}"   # macOS $TMPDIR carries a trailing slash
RETRY_LOG="$TMP/${NAME}-retry.log"

# Is the terminal we would drive a shell, or a live agent session? When an AGENT
# ran this script through its own tool call, $HC_TERMINAL_ID is that agent's
# terminal, and typing a command into it interrupts the agent's turn instead of
# running anything. So the failed terminal is the retry target only when it holds
# a plain shell (no reported agent status); otherwise the healer retries in its own
# terminal and leaves that one alone.
GET="$(hc get "$TERM_ID" 2>/dev/null)"
TARGET_AGENT="$(printf '%s' "$GET" | python3 -c '
import sys, json
try: print((json.load(sys.stdin).get("status") or {}).get("app") or "")
except Exception: pass
')"
# Same window placement as the failed terminal, so the healer shows up beside it.
LABELS=()
while IFS= read -r l; do [ -n "$l" ] && LABELS+=(--label "$l"); done < <(printf '%s' "$GET" | python3 -c '
import sys, json
try:
    L = json.load(sys.stdin).get("labels") or {}
    for k in ("herdr.space", "herdr.tab"):
        if L.get(k): print(f"{k}={L[k]}")
except Exception: pass
')

# 3. Build the healer's brief. It carries the retry recipe verbatim because each
#    line of it works around a real herdr terminal behaviour the healer would
#    otherwise rediscover the hard way (see the comments in the prompt).
PROMPT_FILE="$(mktemp "$TMP/${NAME}-prompt.XXXXXX")"
{
  cat <<PROMPT
A browser-automation script just failed. Fix it, then prove the fix by re-running it.

  script:    $SCRIPT
  command:   $CMD
  run log:   $LOG
PROMPT
  [ -n "$DEBUG_DIR" ] && echo "  debug dir: $DEBUG_DIR (screenshots + DOM snapshots per step)"
  [ -n "$ERROR" ] && printf '  error:     %s\n' "$ERROR"
  cat <<PROMPT

Work from the log and debug artifacts FIRST - they hold the whole failed run, so
you should not need to re-drive the site to find out what happened.

Then fix the root cause in the script. Two things are never the fix:
  - Working around missing or expired auth in code. If the log says the session
    is signed out or lacks a role (a LOGIN:-class failure), STOP and tell the
    operator what to sign into - do not script around it.
  - Loosening a verification (row counts, scope assertions, reconciliations) to
    make a run pass. An empty-but-valid result is the failure those checks exist
    to catch.

PROMPT
  if [ -z "$TARGET_AGENT" ]; then
  cat <<PROMPT
## Retry by driving the terminal that failed

Terminal $TERM_ID is the operator's, and still shows the failed run. Re-run
there, not here: it has the shell, environment and browser session the script
actually runs in, and the operator can watch it.

    # 1. Clear any leftover text on its prompt line. Without this your command
    #    is APPENDED to whatever is sitting there and runs as garbage.
    hc keys $TERM_ID ctrl+c

    # 2. Re-run, wrapped in bash -c. That terminal's shell is the operator's login
    #    shell (fish, zsh, ...), so do NOT rely on bash syntax (\$?, \$((...)),
    #    arrays) at the prompt itself. tee keeps the output visible to the
    #    operator while giving you a file to read. SELFHEAL=0 stops the script
    #    from spawning another healer under you if it fails again.
    hc send $TERM_ID "bash -c 'SELFHEAL=0 $CMD 2>&1 | tee $RETRY_LOG; echo RETRY_RC=\\\${PIPESTATUS[0]} >> $RETRY_LOG'"

    # 3. Wait for the run to finish by polling that file for the RETRY_RC line.
    #    Do NOT use \`hc wait $TERM_ID --output RETRY_RC\` - the terminal echoes the
    #    command you just typed, which contains that text, so it matches
    #    instantly and you will read a result that has not happened yet.
    until rg -q '^RETRY_RC=' $RETRY_LOG 2>/dev/null; do sleep 5; done
    tail -40 $RETRY_LOG

    # If you do need to look at the terminal itself:
    hc read $TERM_ID --lines 60
  else
  cat <<PROMPT
## Retry in your own terminal

Terminal $TERM_ID is a live \`$TARGET_AGENT\` session, not a shell - an agent
ran this script through a tool call. Do NOT send keys or commands to it: that
interrupts its turn instead of running anything. Leave that terminal alone.

Retry in your own terminal instead, with SELFHEAL=0 so a second failure reports back to
you rather than stacking another healer underneath you:

    SELFHEAL=0 $CMD

Say in your summary that the retry ran in your terminal, so any state that existed only
in the caller's environment was not reproduced.
PROMPT
  fi
  cat <<PROMPT

A clean exit plus the script's own success signal - the JSON line with the row count
and output path - means fixed. Anything else: read the fresh log, fix, retry. After
three failed retries stop and report what you learned instead of continuing to guess.

When you are done, print a short summary: root cause, what you changed, and the
final row count / output path. Leave this terminal open.
PROMPT
} > "$PROMPT_FILE"

# 4. Start claude with the prompt as its first task (hc guarantees delivery once the
#    agent is ready, so no paste/Enter workaround). Not a child of the failing
#    terminal (--no-parent): the failed run's terminal may be closed by the
#    operator while the healer keeps going.
START="$(hc run --bg --no-parent --no-notify --name "$NAME" --cwd "$(dirname "$SCRIPT")" ${LABELS[@]+"${LABELS[@]}"} claude "$(cat "$PROMPT_FILE")" 2>&1)" || {
  warn "healer start failed: $START"
  warn "prompt kept at $PROMPT_FILE"
  exit 0
}
rm -f "$PROMPT_FILE"

warn "self-heal agent '$NAME' started (watch it with: hc attach $NAME)"
exit 0
