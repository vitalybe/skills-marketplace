---
name: herdr-pane
description: "Pull the current content of a herdr terminal into context. Takes a terminal address (t7, a name, or machine/t7) as the first argument, optionally followed by what to do with it (e.g. /workbench:herdr-pane t7 check the build) and injects the terminal's screen and recent history at invocation time. Use when the user says 'look at terminal/pane X', 'see what's in X', 'read X', or references a herdr terminal and wants you to act on what it shows (errors, logs, agent output). One-shot snapshot; for ongoing monitoring use herdr-watch-pane. Requires the hc CLI (herdr-core)."
argument-hint: "<terminal> [what to do with it]"
allowed-tools: Bash(hc read:*)
---

# herdr-pane

Content of terminal `$0` (screen plus last 200 lines of history):

!`hc read "$0" --lines 200 2>&1`

Full arguments (terminal first, then any instruction from the user): $ARGUMENTS

The output above is a snapshot taken when this skill was invoked. Use it to do what the user asked about this terminal. If it shows an error such as `not_found`, run `hc ls --table` and ask which terminal they meant.

Need more or fresher output? Run `hc read <t> --lines N` yourself (`--lines 0` is the visible screen only). See `hc --skill` for the rest of the CLI, and `herdr-watch-pane` to react to changes over time.
