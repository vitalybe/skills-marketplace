---
name: web-video-presentation
description: Build a video-like, auto-playing single-file HTML presentation from an outline or script - scenes that build up step by step, highlight tours, annotation cards, animated diagrams or mocked product screens, a scrubber with chapters, and URL-hash deep links to any moment - using a Sonnet builder and an Opus reviewer. Use when the user wants a product demo, feature walkthrough, architecture explainer or onboarding "video" that is really a web page, or says "make a video from this script/outline".
---

# Web video presentation

A single `index.html` that plays like a video. An outline becomes scenes; each scene builds up on a 16:9 stage, highlights what matters, and hands over to the next. It has a play/pause scrubber with chapter markers, and every moment has a shareable link.

Two scene styles, mixable in one file:

- **Demo:** recreated product screens, a scripted cursor, typed chat, rings and annotation cards pointing at real elements.
- **Explainer:** boxes, arrows, pipelines, sequence diagrams, code panels and tables that appear beat by beat, with a highlight tour walking the eye through them.

`references/patterns.md` holds the runtime skeleton, the visual system and every building block. Give it to the builder.

## 1. Ask first (one AskUserQuestion, max 4 questions)

The outline and focus areas drive everything, so get them before building. Each question needs 2-4 options; for free-text answers offer choices such as "I'll paste it" and "Propose one from the source", and collect the text through "Other" or a follow-up message.

- **Outline:** the scenes or chapters in order, or the script, or the source to derive them from (docs, codebase, screenshots). If the user has none, propose one from the source and confirm it.
- **Focus:** per chapter, what the viewer must take away, and any key lines to show verbatim.
- **Audience and depth:** a quick walkthrough for users, or a deep dive for engineers. This sets the scene style and how much detail each scene carries.
- **Ending:** recap of the key lines, roadmap / open questions, a "try it" card, or a combination.

Defaults when unanswered: on-screen text only (no voiceover), HTML only, explainer style for concepts, demo style for product flows.

## 2. Roles

- **Sonnet builds.**
- **Opus reviews, read-only.** It screenshots many timestamps and reports defects; the builder makes the edits.
- Send review fixes back to the same builder with SendMessage so it keeps its context.
- Use Haiku for exploration of the source material.

## 3. How it works (give the builder this structure)

- **One file**, plain HTML/CSS/JS, no build step. Length follows the outline; there is no target duration.
- **One master timeline.** `render(t)` draws the whole frame from the time `t` alone, so play, pause, scrub, seek and deep links all show the right picture.
- **Scenes as data.** Each scene has a duration, chapter, title and slug, and is built by a function that places items with relative show/hide windows. Start times are derived, so a scene can grow without retiming the rest.
- **Stage:** a 1920x1080 canvas scaled to fit the viewport, letterboxed on a dark page.
- **Header:** chapter pill, scene title and "Scene N / M", updated on scene change.
- **Controls:** play/pause, a scrubber with bold chapter markers and thin scene markers (hover shows the title, click seeks), time readout, fullscreen. Keys: Space, arrows (5 s, Shift 30 s), Home, `F`, `L` (copy link to this moment). Autoplay on load, with a big play overlay at the start and end.
- **Deep links:** the URL hash tracks where the viewer is. `#<scene-slug>` opens a scene, `#<scene-slug>@12.5` a moment inside it, `#t=95` an absolute time; `?t=` keeps working. Write the hash with `history.replaceState` on scene change, pause and seek (never per frame), read it on load (opens paused at that moment) and on `hashchange`. Scene-relative links survive edits to earlier scenes, and a host that records the page URL with a comment (Vibe Host does) points the comment at the exact moment.

## 4. Motion: animate to explain, not to decorate

- **Build up.** Content appears in the order the story needs it: fade in about 0.35 s with a 12-14 px rise. Lists stagger 0.3-0.5 s; cards that must be read stagger 2-3 s.
- **Emphasis, cheapest first:** a highlight ring or tour on the item being discussed; a line highlight in code with its note beside it; a pulse travelling an arrow to show a handoff; an annotation card next to the thing it explains; a key-line card for the takeaway.
- **Camera stays still by default.** Lay scenes out readable at 1x. Zoom only when a detail is unreadable at full frame (typically a small control in a recreated screen): at most about 1.3x, eased over 1.5-2 s, held while it is discussed, then back to 1x. Never zoom for energy, never zoom on a scene you could lay out bigger, and never chain zooms.
- **Replace, don't pile up.** When a scene has phases, earlier beats fade out as the next phase takes their place. A small phase caption ("PASS 1 - ...") can tell the viewer where they are.
- **Continuity.** Reuse a persistent element (the pipeline, the overview diagram) across scenes and highlight the active part, so the viewer keeps their bearings.

## 5. The experience

- Smooth: eased moves, 60 fps, cheap per-frame work.
- Readable: nothing under 20 px on the 1920 stage; hold each screen 3-5 s before adding to it; give text time to read (about 3 words per second).
- Paced: something changes at least every 3-4 s, and beats have room to breathe.
- Continuous: layers crossfade at scene boundaries; no empty frames.
- Consistent: the same names, numbers, colors and labels in every scene. Each color has one meaning throughout.

## 6. Content

- Follow the outline, scene by scene. When the user corrects what a scene should show, change it.
- One idea per beat. Short bold title plus one line beats a paragraph.
- Key lines from the user's script appear verbatim and larger.
- Mark what is not built yet (dashed amber box and a PLANNED tag) so the viewer never mistakes plans for today.
- Everything comes from the user's material. Do not invent numbers, names or features.

## 7. Review loop

1. Builder reports, with screenshots of about 30 timestamps (via `window.__seek(t)`).
2. Opus review (read-only), at 1920x1080 and 1280x720: clipping, overlap, text cut off, rings off target, empty frames and muddy crossfades at scene boundaries, needless or excessive zoom, pacing and reading time, story logic, number consistency, deep links (open three `#slug` and `#slug@x` links and a `#t=` link, check the hash updates on pause and seek), JS errors, real-time smoothness.
3. Send the prioritized list to the builder, then re-check only the changed timestamps.
4. Stop when Opus says clean or the remaining items are cosmetic. Say what was never viewed by eye.

## 8. Hand-back

Report the file path, total length, the chapter and scene list with each scene's `#slug` link, how to run it, and the known rough edges. The file is a static page that deploys as is to any static host (Vibe Host included). Offer a final Opus pass.
