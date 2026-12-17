---
name: herdr
description: "Drive the visible Herdr app window (Herdr 2 desktop app): inspect spaces, tabs and panes, open or split a pane, run a command or agent in a pane below or beside this one, change layout, take a screenshot of the window. Use when the user mentions Herdr, a pane, tab or space, or asks to open or automate a pane. Gate: running inside Herdr means $HC_TERMINAL_ID is set (HERDR_ENV belongs to the legacy TUI and is empty in the app). For running, reading, messaging or waiting on terminals and agents use hc (see herdr-pane, herdr-watch-pane); for changing herdr itself or its config use herdr-dev."
allowed-tools: Bash(herdr-app --skill:*), Bash(herdr-app ls:*), Bash(herdr-app status:*), Bash(herdr-app commands:*), Bash(hc --skill:*)
---

# herdr (Herdr 2 app)

Inside the app, `$HC_TERMINAL_ID` is set (not `HERDR_ENV`). If it is empty, you are not in Herdr: say so and stop; do not control the focused window from outside.

Two programs: `herdr-app` changes what the person sees (panes, tabs, layouts); `hc` runs, reads, messages and waits on terminals and agents. To put a command or agent in a new pane, use the window commands below to open the pane, then `hc` to drive what runs in it. `$HC_TERMINAL_ID` is a terminal address, not a pane ID.

The legacy `herdr` TUI binary is a different tool; only touch it when the user says legacy or TUI (`herdr --skill`).

Current window manual (injected at invocation):

!`herdr-app --skill 2>&1`
