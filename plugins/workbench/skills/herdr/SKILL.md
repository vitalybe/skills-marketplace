---
name: herdr
description: "Drive the visible Herdr app window (Herdr 2 desktop app): inspect spaces, tabs and panes, open or split a pane, run a command or agent in a pane below or beside this one, change layout, take a screenshot of the window. Use when the user mentions Herdr, a pane, tab or space, or asks to open or automate a pane. Gate: running inside Herdr means $HC_TERMINAL_ID is set (HERDR_ENV belongs to the legacy TUI and is empty in the app). For running, reading, messaging or waiting on terminals and agents use hc (see herdr-pane, herdr-watch-pane); for changing herdr itself or its config use herdr-dev."
allowed-tools: Bash(hc --skill:*), Bash(herdr-app --skill:*), Bash(herdr-app ls:*), Bash(herdr-app status:*), Bash(herdr-app commands:*), Bash(hc --skill:*)
---

# herdr (Herdr 2 app)

Inside the app, `$HC_TERMINAL_ID` is set (not `HERDR_ENV`). If it is empty, you are not in Herdr: say so and stop; do not control the focused window from outside.

Two programs: `herdr-app` changes what the person sees (panes, tabs, layouts); `hc` runs, reads, messages and waits on terminals and agents. To put a command or agent in a new pane, use the window commands below to open the pane, then `hc` to drive what runs in it. `$HC_TERMINAL_ID` is a terminal address, not a pane ID.

## Recipe: open an agent in a pane below (or beside) this one

```sh
herdr-app ls        # find YOUR pane id: the entry whose terminal == $HC_TERMINAL_ID
herdr-app do pane.split '{"direction":"down","pane":"<your pane id>","argv":["claude"]}'
```

Directions: `down`, `right`, and so on. It prints `{pane, terminal}`; the terminal is an hc address, so drive it with `hc` (`hc read <t> --lines 0` to confirm it started, `hc wait <t>`, `hc send <t> "<task>"`). A plain pane is `pane.split` without `argv`. Pass the program and flags in `argv` (e.g. `["claude","--mcp-config","/tmp/x.json"]`); there is no `--cwd` on `pane.split`, so it opens in the focused terminal's folder, and to start elsewhere use `terminal.open` with `folder` and `place` (`herdr-app commands` lists exact arguments). Send the first task only after the agent is idle, and never send to a `blocked` terminal (a person must answer its permission prompt).

The legacy `herdr` TUI binary is a different tool; only touch it when the user says legacy or TUI (`herdr --skill`).

Window manual (`herdr-app --skill`, injected at invocation):

!`herdr-app --skill 2>&1`

## hc manual (`hc --skill`)

!`hc --skill 2>&1`
