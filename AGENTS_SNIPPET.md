# ChatTag — AGENTS.md Snippet

Copy this section into your AGENTS.md to enable the vitals HUD.

---

## ⚡ RULE ZERO (every single reply, no exceptions)

**Prefix every reply with the vitals tag.**

1. Call `session_status` to get context % (📚 Context line)
2. Evaluate concentration: how focused is the current conversation? (0-10)
3. Run `bash ~/clawd/scripts/check-oxygen.sh` to get ⛽ oxygen %

**Format:** `[🎯8 · 📚48% · ⛽77%]`

No tag = broken reply. This is non-negotiable.

**Three vitals, every reply:**

1. **🎯 Concentration (0-10):** How focused is the context on one topic?
   - 10 = entire session is one thread (e.g., building one feature)
   - 7-9 = mostly one topic with minor tangents
   - 4-6 = 2-3 distinct topics sharing context
   - 1-3 = scattered, many unrelated threads competing for attention

2. **📚 Context %:** From `session_status` → Context line. Raw number.

3. **⛽ Oxygen %:** From `check-oxygen.sh` → 5h window remaining. Raw number.

**How to read it:**
- 🎯 high + 📚 low + ⛽ high → Push hard, focused and have room
- 🎯 low + 📚 high → Don't add more topics, scattered and full
- ⛽ low → Keep it light, running out of budget
- 📚 >85% → Session is dying, need /new soon

**Context pressure actions:**
- 📚 >50% → Flag it. Wrap up loose threads.
- 📚 >70% → Warn user. Actively compress. Avoid new heavy tasks.
- 📚 >85% → STOP. Distill to file and request /new before continuing.
