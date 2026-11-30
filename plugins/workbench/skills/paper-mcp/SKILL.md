---
name: paper-mcp
description: >-
  Naming and placement rules for design work in Paper via the Paper MCP
  (mcp__paper__*). Use whenever creating or organizing a Paper file or page for
  a design task: "design this in Paper", "mock this up in Paper", "add a page
  to the Paper file", "organize my Paper files". Covers which Paper file to
  use (one per project, named PROJECT_NAME (REPO_NAME)) and how to name and
  place the page (feature name plus date, appended to the bottom). Also covers
  matching the design to the product's real UI code before drawing anything
  that lives inside an existing surface.
---

# Paper MCP naming scheme

One Paper file per project. Each design is one page in that file.

## 1. Find the project's file

1. Work out the project: the repo name, and in a monorepo the specific app or
   product name (not the monorepo name).
2. `list_resources` (raise `limit` until `truncated` is absent) and look for a
   file named `PROJECT_NAME (REPO_NAME)`.
3. No match, or not sure which one fits (similar names, two candidates, unclear
   project): **ask the user**. Do not guess and do not create a file silently.
4. If the user confirms a new file is needed, `create_file` named exactly
   `PROJECT_NAME (REPO_NAME)`, for example `Orchestrator (ai-enablement)`.
   Put it in the same folder as the user's other project files.

## 2. Name the page

Format: `<Feature name> - <D Month YYYY>`

- Feature name: the designed feature, Title Case, short (for example
  `Task Row Menu`, `Bulk Archive and Cancel`).
- Date: today, day without a leading zero, full month name (`30 November 2026`).
- Use a short hyphen, never an em dash.
- If the user gave or agreed a name in the conversation, use that name
  verbatim instead of inventing one.

Never leave a page as `Page 1` or `Page N`.

## 3. Place the page at the bottom

Pages are sorted oldest to newest, so a new page goes last.

1. `create_page` with the name above (it lands after the page the user is
   viewing, not necessarily last).
2. `get_basic_info` for the file, then `arrange_pages` with the full list in the
   same order but the new page moved to the end. Keep any dividers where they
   are.

If the file's only page is the untouched default `Page 1`, rename it with
`update_pages` instead of adding a second page.

## Renaming existing pages

To fix an existing page, use `update_pages`. Paper does not expose page
creation dates, so take the date from the user or the original file's creation
date, and say which one you used.

## 4. Match the real UI before designing

A design that lives inside an existing product surface (a toolbar, sidebar,
modal, page shell, table) must start from what the code renders, not from
memory or a generic SaaS layout.

1. **Read the code that renders the surface** before the first `create_artboard`:
   the component, injected script or CSS for the surface being extended. Take
   dimensions, colors (including gradients), font family, copy and the exact set
   of elements from it. Use `Grep`/`Read` on the app, not guesses.
2. **Read the existing Paper pages** in the project file (`get_basic_info`,
   `get_screenshot`, `get_computed_styles`) and reuse their palette, type and
   component look.
3. **Never invent chrome.** Do not add toolbars, headers, nav, avatars, version
   chips, Share buttons or app names that the code does not render. If the
   surface is not in code (new surface, or code not found), say so and ask,
   instead of drawing one from memory.
4. **Build the real piece once, then clone it.** Rebuild the surface from the
   code on the first artboard, then reuse it on every other artboard with
   `<x-paper-clone node-id="..." />` so all screens stay identical.
5. **Flag additions.** Anything the design adds to a real surface (for example a
   Comments button in the toolbar) is a proposal, not existing UI: name it as an
   addition in the report, and place it using the surface's own styling. If the
   design needs information the real surface has no room for (for example a
   version), put it in the new element, not into an invented part of the old one.
6. **Report what was matched.** End with one line naming the source file(s) the
   design was matched to.

Example: the VibeHost hosted-page toolbar is `apps/vibe-host/src/backend/injectedToolbar.ts`,
a 50px navy-to-blue gradient bar with a bolt logo, "Vibe Host", a tagline, a blue
"Create your own" button and a dismiss x, in the system font. A mock with an app
name, version chip, Share button and avatar is wrong however tidy it looks.
