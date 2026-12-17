---
name: artboards-mcp
description: >-
  Naming, placement and fidelity rules for design work on Boards (the ai-enablement
  apps/boards canvas) via its MCP (mcp__boards__*). Use whenever designing on Boards:
  "design this in Boards", "mock this up on the board", "make screens on Boards",
  "add an artboard", "organize my boards". Covers connecting the MCP, which board to
  use (one per project, named PROJECT_NAME (REPO_NAME)), how to name and place
  artboards (flow order, feature name plus date), and matching the design to the
  product's real UI code before drawing anything that lives inside an existing surface.
---

# Boards MCP workflow

One board per project. Each design is one or more artboards on it. Boards is the
local replacement for Paper; the tools are `mcp__boards__*`.

## 0. Connect and load the guide

1. If no `mcp__boards__*` tools are listed, the MCP is not connected. Tell the user
   to run (the app must be up with `pnpm demo` in `apps/boards`, port 3007):
   `claude mcp add --transport http boards http://localhost:3007/boards/mcp`
   then restart the session. Do not try another way.
2. Call `get_guide` once per session and follow it for tools, HTML/CSS rules (inline
   styles only, no remote assets), the screenshot review checklist, comments,
   versions and `export_jsx`. This skill adds only naming and fidelity rules.
3. Call `get_basic_info` to see the boards and artboards.

## 1. Find the project's board

1. Work out the project: the repo name, and in a monorepo the specific app or
   product name (not the monorepo name).
2. Look in `get_basic_info` for a board named `PROJECT_NAME (REPO_NAME)`.
3. No match, or unsure which fits (similar names, unclear project): **ask the user**.
   Do not guess and do not create a board silently. Ask even when the user named
   the project: naming it settles the board's name, not whether a new board should
   exist (it could be a typo, or a similar board may already exist).
4. If the user confirms a new board is needed, `create_board` named exactly
   `PROJECT_NAME (REPO_NAME)`, for example `Orchestrator (ai-enablement)`.
5. If another agent is already working on the board, `create_board` your own (per guide).

## 2. Name the artboards

- A flow: `1 · Welcome`, `2 · Create account` (guide format), left to right in flow order.
- A feature with several variants or states: prefix with the feature, Title Case and
  short: `Task Row Menu · Open`, `Task Row Menu · Empty`.
- When the design is a new round on a board that already has artboards, append
  ` - <D Month YYYY>` to the new names (`Task Row Menu - 17 December 2026`) and place them
  to the right of or below the existing ones (set `x`/`y`), never over them.
- If the user gave or agreed a name, use it verbatim. Short hyphens, never em dashes.
  Never leave `Untitled` or `Artboard N`.

## 3. Match the real UI before designing

A design that lives inside an existing product surface (toolbar, sidebar, modal, page
shell, table) must start from what the code renders, not from memory or a generic
SaaS layout.

1. **Read the code that renders the surface** before the first `create_artboard`: the
   component, injected script or CSS. Take dimensions, colors (including gradients),
   font family, copy and the exact set of elements from it (`Grep`/`Read`, no guesses).
2. **Read the existing artboards** on the board (`get_tree_summary`, `get_screenshot`)
   and reuse their palette, type and component look.
3. **Never invent chrome.** No toolbars, headers, nav, avatars, version chips, Share
   buttons or app names the code does not render. If the surface is not in code, say
   so and ask.
4. **Build the real piece once, then clone it.** Rebuild the surface on the first
   artboard, then `duplicate_nodes` it into every other artboard so screens stay identical.
5. **Flag additions.** Anything the design adds to a real surface is a proposal: style
   it with the surface's own look, and never present it as existing UI.
6. **Report in two lists, then finish.** End with:
   - **Matched from code:** the source file(s) and what was taken from each.
   - **Proposed (new):** every element that does not exist in the product today (new
     chips, overlays, panels, states, copy).
   Then call `finish_working` with the board id.
