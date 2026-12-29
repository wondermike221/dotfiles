# Claude Code configuration

Source: `dot_claude/`. Deployed to `~/.claude/`.

## CLAUDE.md (`CLAUDE.md.tmpl`)

Global instructions. It has these parts:
1. On the work machine only (user `CORP\mhixon`): short entries that point to the `graphify` and `read-later` skills.
2. A rule to ask questions with the clickable question tool when in doubt.
3. **Writing style**: ASD-STE100 at about 80% (short sentences, active voice, simple words; strict dictionary relaxed).
4. **claude-docs**: every project gets a committed `claude-docs/` folder, updated before each commit, plus one session log for each conversation.

CLAUDE.md loads at session start. Changes apply to new sessions only.

## settings.json (`settings.json.tmpl`)

Two branches: work (`.isWork` or user `CORP\mhixon`) and personal.

| Part | Work | Personal |
|---|---|---|
| Auth | `apiKeyHelper` with the company token tool, company base URL | none |
| Models | from `.chezmoidata/claude.yaml` | `"model": "sonnet"` |
| Plugins | a smaller set, some off | obsidian, caveman, superpowers, frontend-design, code-review, watch, understand-anything, mattpocock-skills (claude-mem off) |
| Status line | `statusline.ps1` (Windows only, TODO for Mac and Linux) | none |

### Change the work models

Edit `.chezmoidata/claude.yaml`:

```yaml
claudeWork:
  sonnet: claude-sonnet-5
  extraModels:
    - claude-opus-4-8[1m]
    - claude-opus-4-8
    - claude-opus-5
```

Then run `chezmoi apply`. The template fills `model`, `ANTHROPIC_MODEL`, `CLAUDE_CODE_SUBAGENT_MODEL`, `ANTHROPIC_SMALL_FAST_MODEL`, `ANTHROPIC_DEFAULT_SONNET_MODEL`, and `availableModels` (the `[1m]` Sonnet entry is added automatically).

Notes:
- The company can enforce settings. Enforced (managed) settings override your user file for the same key. Check `/status` at work to see which value wins. If the company enforces the model, you may not need to pin it here. **(unverified)**
- An alias such as `"sonnet"` means the latest Sonnet. It can point at a model the company has not approved yet.

## Skills (`skills/`)

| Skill | Trigger | Job |
|---|---|---|
| `graphify` | `/graphify` | Turn any input (code, docs, images) into a knowledge graph. |
| `read-later` | `/read-later` | Turn browser tab URLs into Obsidian notes in `Read Later/`. |
| `visual-plan` | (by description) | Turn a text plan into an interactive visual plan. |

## Project-level Claude settings

`dot_Autohotkey/dot_claude/executable_settings.local.json` holds permissions for Claude sessions in `~/.Autohotkey` (it allows `chezmoi status` and similar).
