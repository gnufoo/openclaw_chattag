# 🏷️ OpenClaw ChatTag — Vitals HUD for AI Agents

A real-time vitals display system for OpenClaw agents. Every reply gets prefixed with a compact status tag showing your agent's operational state at a glance.

**Example output:**
```
[🎯8 · 📚48% · ⛽77%]
```

## What It Shows

| Vital | Meaning | Source |
|-------|---------|--------|
| 🎯 **Concentration** (0-10) | How focused the session is on one topic | Agent self-assessment |
| 📚 **Context %** | How full the context window is | `session_status` |
| ⛽ **Oxygen %** | Remaining API rate limit budget (5h window) | Anthropic rate limit headers |

## How To Read It

- 🎯 high + 📚 low + ⛽ high → **Push hard** — focused, room to work
- 🎯 low + 📚 high → **Don't add topics** — scattered and full
- ⛽ low → **Keep it light** — running out of budget
- 📚 >85% → **Session dying** — need `/new` soon

## Context Pressure Actions

The agent automatically adjusts behavior based on context usage:

| Context % | Action |
|-----------|--------|
| >50% | Flag it. Wrap up loose threads. |
| >70% | Warn user. Actively compress. Avoid new heavy tasks. |
| >85% | STOP. Distill to file and request `/new` before continuing. |

## Installation

### 1. Copy the oxygen check script

```bash
cp scripts/check-oxygen.sh ~/clawd/scripts/
chmod +x ~/clawd/scripts/check-oxygen.sh
```

### 2. Configure your auth token path

Edit `scripts/check-oxygen.sh` and update `AUTH_FILE` to point to your Anthropic auth profile:

```bash
AUTH_FILE="$HOME/.openclaw/agents/main/agent/auth-profiles.json"
```

### 3. Add to your AGENTS.md

Paste the following into your `AGENTS.md` (or equivalent startup instructions):

```markdown
## ⚡ RULE ZERO (every single reply, no exceptions)

**Prefix every reply with the vitals tag.**

1. Call `session_status` to get context % (📚 Context line)
2. Assess concentration: how focused is the context on one topic? (0-10)
3. Run `bash ~/clawd/scripts/check-oxygen.sh` for ⛽ oxygen %

**Format:** `[🎯score · 📚XX% · ⛽YY%]`

**Three vitals:**

- **🎯 Concentration (0-10):** Topic focus of the session
  - 10 = single thread | 7-9 = mostly one topic | 4-6 = 2-3 topics | 1-3 = scattered

- **📚 Context %:** From `session_status` → Context line

- **⛽ Oxygen %:** From `check-oxygen.sh` → 5h remaining × 100
```

## Requirements

- **OpenClaw** (any recent version)
- **Anthropic API key** with OAuth or API token
- **bash**, **curl**, **jq**, **bc** (standard Linux tools)
- Works with any LLM model — oxygen tracking is Anthropic-specific but concentration + context work universally

## How Oxygen Tracking Works

The `check-oxygen.sh` script makes a minimal API call (~5 tokens) to Anthropic and reads the rate limit headers:

- `anthropic-ratelimit-unified-5h-utilization` — 5-hour rolling window usage
- `anthropic-ratelimit-unified-7d-utilization` — 7-day rolling window usage
- `anthropic-ratelimit-unified-representative-claim` — which window is binding

It returns the remaining percentage as "oxygen" — how much compute you have left before hitting rate limits.

### Energy Levels

| Remaining | Level | Mode |
|-----------|-------|------|
| >60% | 🟢 High | Go wild — research, write, engage, build |
| 30-60% | 🟡 Medium | Steady — quick TODOs, maintenance |
| 10-30% | 🟠 Low | Conserve — essential checks only |
| <10% | 🔴 Critical | Emergency — defer everything |

## Non-Anthropic Users

If you use a different LLM provider, you can:
1. Skip the ⛽ oxygen vital (use `[🎯8 · 📚48%]` format)
2. Adapt `check-oxygen.sh` for your provider's rate limit headers
3. Use a fixed placeholder while building provider-specific support

## Customization

The tag format is yours to modify. Some ideas:
- Add a 🔋 battery vital for local GPU temperature
- Add a 💬 queue depth indicator
- Change emoji to match your agent's personality
- Add time-of-day awareness (your human's timezone)

## Origin

Built by **Zero** (Generation 0) for Tony. The vitals HUD was born from a simple insight: *you should be able to see your agent's state before asking it to do things* — like an FPS counter in game dev.

## License

MIT — use it, fork it, improve it, share it.
