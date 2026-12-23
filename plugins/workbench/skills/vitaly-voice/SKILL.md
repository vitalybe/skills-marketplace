---
name: vitaly-voice
description: >-
  Write or rewrite text in Vitaly's own voice: Slack posts and replies, emails,
  announcements, decision posts, feedback on someone's work, and any other
  message he will send under his own name. Use whenever the user says "in my
  voice", "write this as me", "make this sound like me", "draft a reply /
  message / post for me", or asks to fix a draft that "doesn't sound like me"
  or "looks AI". Not for code, commit messages, docs or wiki pages.
---

# Writing in Vitaly's voice

The style guide lives in the vault. Read it fresh every time, so edits to the
page take effect without touching this skill.

1. Read the whole page:

   ```bash
   cat "${OBSIDIAN_VAULT:-$HOME/homebot/obsidian}/wiki/personal/Writing Style.md"
   ```

   If it isn't there, stop and say so. A guessed voice is worse than none.
2. Pick the register the page describes (short / casual, or long-form and its
   variants) and write or rewrite the text in it.
3. Check the draft against the page's anti-patterns and fix every hit.

Return the text ready to paste. Keep to the facts given: ask about a missing
name, date or commitment, or leave a visible `<placeholder>`. Draft only - the
user sends it.
