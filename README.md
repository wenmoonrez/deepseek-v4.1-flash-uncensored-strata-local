# Run DeepSeek V4.1 Flash 1214 uncensored locally on Windows

DeepSeek V4.1 Flash 1214 uncensored runs locally on one NVIDIA GPU through [Strata](https://strata.atomgit.com/DEEPSEEK41.html). This repo is a Windows launcher for that server: `Strata.bat` opens a menu, writes the launch file, starts the model on port 8081, and saves chats when you quit. The weights are not included. Download the Q2_K-Fast GGUF from Hugging Face and point the menu at it.

The build used here is the Q2_K-Fast quant, GSQ-RCO. The Engram table is IQ4_NL and is the third shard of that set. The local API is OpenAI-compatible at `http://127.0.0.1:8081/v1/chat/completions` and the model id is `deepseek-v4.1-flash`.

## What you need

| | |
| --- | --- |
| GPU | One NVIDIA card. Strata's published floor for this model is 12 GB. The launcher was written on a 16 GB RTX 5070 Ti |
| RAM | Enough to hold the experts if you want them in memory. Q2_K-Fast copies about 180 GB of experts. This PC has 256 GB, so the menu's `auto` setting copies them. With less RAM, `auto` leaves them on the SSD |
| Disk | About 304 GB on an NVMe for the seven Q2_K-Fast shards. The Engram table is inside that set, about 111 GB. The picture file is another 0.9 GB. The DSpark drafter is another 8.5 GB and is not in this launch. A hard drive or a USB disk makes every token wait on the Engram lookup |
| OS | Windows. Strata's DeepSeek engine is installed first. The launcher starts `python -m serve.server` from `%LOCALAPPDATA%\Strata\terminal\current` |
| Runtime | Strata's `strata-dsv41` engine. This menu does not start llama.cpp |

Stock GGUFs also load in llama.cpp b11870 or newer. That is a different runtime. The files and the start command below are for Strata.

## Which files to download

Download these two pieces. Do not look for them in this repo.

| File | Size | What it is |
| --- | --- | --- |
| `DeepSeek-V4.1-Flash-1214-GSQ-RCO-Q2_K-Fast-00001-of-00007.gguf` through `00007` | 304 GB | Uncensored Q2_K-Fast set, seven shards. Shard 3 is the IQ4_NL Engram table |
| `mmproj-DeepSeek-V4.1-Flash-1214-BF16.gguf` | 0.9 GB | Picture file. Put it in the parent of the shard folder |
| `DeepSeek-V4.1-Flash-1214-DSpark.gguf` | 8.5 GB | DSpark drafter. Not in this launch. The engine leaves it unloaded |

- Weights and the picture file: [AtomicChat/DeepSeek-V4.1-Flash-1214-Uncensored-GSQ-RCO-GGUF](https://huggingface.co/AtomicChat/DeepSeek-V4.1-Flash-1214-Uncensored-GSQ-RCO-GGUF)
- How Strata places the model: [DeepSeek-V4.1-Flash](https://strata.atomgit.com/DEEPSEEK41.html)

```bash
hf download AtomicChat/DeepSeek-V4.1-Flash-1214-Uncensored-GSQ-RCO-GGUF --include "DeepSeek-V4.1-Flash-1214-GSQ-RCO-Q2_K-Fast-*-of-00007.gguf" --local-dir ds-1214-q2k-fast
hf download AtomicChat/DeepSeek-V4.1-Flash-1214-Uncensored-GSQ-RCO-GGUF --include "mmproj-DeepSeek-V4.1-Flash-1214-BF16.gguf" --local-dir .
```

This launcher's menu row is the uncensored Q2_K-Fast pack. The launch is the Strata terminal.

## Terminal

`Strata.bat` is the way to run this pack. It writes `%LOCALAPPDATA%\Strata\launch\ist-das-2-25bpw-256k.json` and starts `python -m serve.server` from `%LOCALAPPDATA%\Strata\terminal\current`. This copy uses Strata terminal 0.2.42, build 0.1.94, and `strata-dsv41` 0.1.94. The server listens on `0.0.0.0:8081`. The model id is `deepseek-v4.1-flash`. The launcher turns conversation saving on and points the engine at `launch\ds4-slots`. Saved chats are `slot-*.bin` in that folder. The launcher also points the launch file at the 0.1.94 DeepSeek engine. Before the start it applies `max-effort`, so the terminal accepts `reasoning_effort` `max`.

```text
%LOCALAPPDATA%\Strata\terminal\current\          junction to terminal\0.1.94
  strata.py
  serve\
  python\
%LOCALAPPDATA%\Strata\components\shapes\dsv41\engine\
  0.1.94-windows-x86_64-cuda-cuda13\
    strata-dsv41.exe
%LOCALAPPDATA%\Strata\launch\
  ist-das-2-25bpw-256k.json
  ds4-slots\
  ds-pictures\
<data>\
  mmproj-DeepSeek-V4.1-Flash-1214-BF16.gguf
  ds-1214-q2k-fast\
    DeepSeek-V4.1-Flash-1214-GSQ-RCO-Q2_K-Fast-00001-of-00007.gguf
    DeepSeek-V4.1-Flash-1214-GSQ-RCO-Q2_K-Fast-00002-of-00007.gguf
    DeepSeek-V4.1-Flash-1214-GSQ-RCO-Q2_K-Fast-00003-of-00007.gguf
    DeepSeek-V4.1-Flash-1214-GSQ-RCO-Q2_K-Fast-00004-of-00007.gguf
    DeepSeek-V4.1-Flash-1214-GSQ-RCO-Q2_K-Fast-00005-of-00007.gguf
    DeepSeek-V4.1-Flash-1214-GSQ-RCO-Q2_K-Fast-00006-of-00007.gguf
    DeepSeek-V4.1-Flash-1214-GSQ-RCO-Q2_K-Fast-00007-of-00007.gguf
    maya-ds4\
```

`maya-ds4` is the pack folder the launch file's `--pack` path names. Strata writes that folder name. The server is still `strata-dsv41`.

The launch file's `--pack` path is the prepared pack. A folder of the same weight files from an earlier download still works when that path names it. Engine 0.1.94 does not take `--eos` or `--vision-lazy`. The stop token stays 1 inside the engine. The picture tower loads with the model when vision is on.

The uncensored edit and its measurements are on the [1214 card](https://huggingface.co/AtomicChat/DeepSeek-V4.1-Flash-1214-Uncensored-GSQ-RCO-GGUF).

## How to start it

1. Install the Strata terminal and the DeepSeek engine for your GPU. This launch uses terminal 0.2.42 and `strata-dsv41` 0.1.94.
2. Put the seven Q2_K-Fast shards and the picture file where the terminal launch can see them. See "Terminal".
3. Double-click `Strata.bat`.
4. Choose `1` for Q2_K-Fast, then `S` to start.

The server listens on `0.0.0.0:8081`. From this PC the base URL is `http://127.0.0.1:8081/v1`. Chat completions are `http://127.0.0.1:8081/v1/chat/completions`. The key is the `api_key` already in your launch JSON. It is not published here.

A client that sends its own temperature or reasoning effort overrides the menu. This pack's template accepts `low` (50), `high` (75), and `max` (100), or a whole number from 1 to 100. This copy's saved default is `max`.

## VS Code

On this PC, VS Code calls the server itself, so `127.0.0.1` works. Put this in `%APPDATA%\Code\User\chatLanguageModels.json`. Replace the secret with the input VS Code already stored for your API key. Do not paste the key in as plain text. A literal key in this file is sent as an empty Bearer token.

The Copilot block sets the thinking level. Its path has to match the provider `name` above it. This example uses `Local`.

```json
[
	{
		"name": "Local",
		"vendor": "customendpoint",
		"apiKey": "${input:chat.lm.secret.YOUR_SECRET}",
		"apiType": "chat-completions",
		"models": [
			{
				"id": "deepseek-v4.1-flash",
				"name": "DeepSeek V4.1 Flash",
				"url": "http://127.0.0.1:8081/v1/chat/completions",
				"toolCalling": true,
				"vision": true,
				"maxInputTokens": 917504,
				"maxOutputTokens": 131072,
				"thinking": true,
				"supportsReasoningEffort": [
					"low",
					"high",
					"max"
				],
				"reasoningEffortFormat": "chat-completions"
			}
		]
	},
	{
		"name": "Copilot",
		"vendor": "agent-host-copilotcli",
		"settings": {
			"customendpoint/Local/deepseek-v4.1-flash": {
				"thinkingLevel": "max"
			}
		}
	}
]
```

`thinkingLevel` is `max`. This pack reads `low`, `high`, and `max`.

The URL includes `/chat/completions`. That is what VS Code wants. Cursor does not.

Copilot copies every visible BYOK model into the `task` tool and sends that list to this server. An OpenRouter provider adds its whole catalog to that list. A saved chat is reused only when the prompt before the first user message still matches. When the OpenRouter catalog changes, that prefix changes, and the chat is read again from the start.

To keep the OpenRouter catalog out of the prompt, run **Chat: Manage Language Models** and hide the OpenRouter group. This VS Code build leaves hidden models out of the list it gives the agent host. Leave the local DeepSeek model visible, and leave `chat.agentHost.byokModels.enabled` on, so the chat can still use this server. A model you show again is sent again.

A newly published OpenRouter model starts visible. Removing the OpenRouter provider from `chatLanguageModels.json` stops that catalog from being registered. The next request after the list changes reads the prompt again. Later turns reuse the new prefix. The Strata server keeps running.

## Claude Code

Claude Code calls the Anthropic endpoint on this same server. The base URL stops at the port. Claude Code adds `/v1/messages` itself. This launcher listens on 8081. Point both harnesses at that port.

`set NAME=value` in a command window lasts only for that window. The next terminal, and VS Code, start without those values. `Set-ClaudeStrata.bat` first prints the current Windows environment, the Claude CLI settings in `%USERPROFILE%\.claude`, and the Claude VS Code settings, including the token value. It then prints a plan for each entry: `KEEP` leaves the value already set, `ADD` writes a missing entry, `UPDATE` replaces the current value, and `DELETE` removes an entry. Before it asks for `YES`, it lists the three locations it can write: the Windows user environment, `%USERPROFILE%\.claude\settings.json`, and `%APPDATA%\Code\User\settings.json`. A location marked `WRITE` will be changed. A location marked `KEEP` is left alone. The API key comes from `%LOCALAPPDATA%\Strata\launch\ist-das-2-25bpw-256k.json`. If that file has no key, the script keeps the token already set in the user environment or in those settings files. It does not start or stop the model.

Double-click `Set-ClaudeStrata.bat`, or run:

```text
powershell -NoProfile -ExecutionPolicy Bypass -File .\Set-ClaudeStrata.ps1
```

`Set-ClaudeStrata.ps1 -Show` prints the current values and the plan, and leaves the files alone. `Set-ClaudeStrata.ps1 -Yes` writes without asking. After a write, open a new terminal and reload the VS Code window. A process that was already open keeps the environment it started with.

The script sets these Windows user values. Replace `YOUR_API_KEY` with the `api_key` from the launch JSON if you set them by hand. The key is not published here.

```text
ANTHROPIC_BASE_URL=http://127.0.0.1:8081
ANTHROPIC_AUTH_TOKEN=YOUR_API_KEY
ANTHROPIC_MODEL=strata
ANTHROPIC_SMALL_FAST_MODEL=strata
ANTHROPIC_DEFAULT_SONNET_MODEL=strata
ANTHROPIC_DEFAULT_OPUS_MODEL=strata
ANTHROPIC_DEFAULT_HAIKU_MODEL=strata
ANTHROPIC_DEFAULT_FABLE_MODEL=strata
ANTHROPIC_DEFAULT_SONNET_MODEL_SUPPORTED_CAPABILITIES=effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking
ANTHROPIC_DEFAULT_OPUS_MODEL_SUPPORTED_CAPABILITIES=effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking
ANTHROPIC_DEFAULT_HAIKU_MODEL_SUPPORTED_CAPABILITIES=effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking
ANTHROPIC_DEFAULT_FABLE_MODEL_SUPPORTED_CAPABILITIES=effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking
ANTHROPIC_CUSTOM_MODEL_OPTION=strata
ANTHROPIC_CUSTOM_MODEL_OPTION_SUPPORTED_CAPABILITIES=effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking
CLAUDE_CODE_SUBAGENT_MODEL=strata
CLAUDE_CODE_ALWAYS_ENABLE_EFFORT=1
CLAUDE_CODE_MAX_CONTEXT_TOKENS=1048576
CLAUDE_CODE_MAX_OUTPUT_TOKENS=131072
MAX_THINKING_TOKENS=65536
CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
CLAUDE_CODE_EFFORT_LEVEL=max
DISABLE_AUTOUPDATER=1
DISABLE_TELEMETRY=1
```

### Claude CLI harness

The CLI reads `%USERPROFILE%\.claude\settings.json`. The `env` block is what that process uses. Put this file there, or let `Set-ClaudeStrata.bat` merge it. Use the same key.

```json
{
  "env": {
    "ANTHROPIC_BASE_URL": "http://127.0.0.1:8081",
    "ANTHROPIC_AUTH_TOKEN": "YOUR_API_KEY",
    "ANTHROPIC_MODEL": "strata",
    "ANTHROPIC_SMALL_FAST_MODEL": "strata",
    "ANTHROPIC_DEFAULT_SONNET_MODEL": "strata",
    "ANTHROPIC_DEFAULT_OPUS_MODEL": "strata",
    "ANTHROPIC_DEFAULT_HAIKU_MODEL": "strata",
    "ANTHROPIC_DEFAULT_FABLE_MODEL": "strata",
    "ANTHROPIC_DEFAULT_SONNET_MODEL_SUPPORTED_CAPABILITIES": "effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking",
    "ANTHROPIC_DEFAULT_OPUS_MODEL_SUPPORTED_CAPABILITIES": "effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking",
    "ANTHROPIC_DEFAULT_HAIKU_MODEL_SUPPORTED_CAPABILITIES": "effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking",
    "ANTHROPIC_DEFAULT_FABLE_MODEL_SUPPORTED_CAPABILITIES": "effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking",
    "ANTHROPIC_CUSTOM_MODEL_OPTION": "strata",
    "ANTHROPIC_CUSTOM_MODEL_OPTION_SUPPORTED_CAPABILITIES": "effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking",
    "CLAUDE_CODE_SUBAGENT_MODEL": "strata",
    "CLAUDE_CODE_ALWAYS_ENABLE_EFFORT": "1",
    "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1",
    "DISABLE_AUTOUPDATER": "1",
    "DISABLE_TELEMETRY": "1",
    "CLAUDE_CODE_MAX_CONTEXT_TOKENS": "1048576",
    "CLAUDE_CODE_MAX_OUTPUT_TOKENS": "131072",
    "MAX_THINKING_TOKENS": "65536",
    "CLAUDE_CODE_EFFORT_LEVEL": "max"
  },
  "modelSettings": {
    "strata": {
      "effortLevel": "max"
    }
  },
  "model": "fable",
  "enableWorkflows": true,
  "ultracode": true,
  "permissions": {
    "defaultMode": "bypassPermissions"
  }
}
```

Start a new `claude` session after this file changes. A session that is already open keeps the settings it loaded.

### Claude VS Code harness

The VS Code extension reads `%APPDATA%\Code\User\settings.json`. `claudeCode.environmentVariables` is the list that harness passes to Claude Code. Other VS Code keys in that file can stay. Put these keys there, or let `Set-ClaudeStrata.bat` merge them.

```json
{
    "claudeCode.newLook": true,
    "claudeCode.hideOnboarding": true,
    "claudeCode.disableLoginPrompt": true,
    "claudeCode.allowDangerouslySkipPermissions": true,
    "claudeCode.initialPermissionMode": "bypassPermissions",
    "claudeCode.environmentVariables": [
        {
            "name": "ANTHROPIC_BASE_URL",
            "value": "http://127.0.0.1:8081"
        },
        {
            "name": "ANTHROPIC_AUTH_TOKEN",
            "value": "YOUR_API_KEY"
        },
        {
            "name": "ANTHROPIC_MODEL",
            "value": "strata"
        },
        {
            "name": "ANTHROPIC_SMALL_FAST_MODEL",
            "value": "strata"
        },
        {
            "name": "ANTHROPIC_DEFAULT_SONNET_MODEL",
            "value": "strata"
        },
        {
            "name": "ANTHROPIC_DEFAULT_OPUS_MODEL",
            "value": "strata"
        },
        {
            "name": "ANTHROPIC_DEFAULT_HAIKU_MODEL",
            "value": "strata"
        },
        {
            "name": "ANTHROPIC_DEFAULT_FABLE_MODEL",
            "value": "strata"
        },
        {
            "name": "ANTHROPIC_DEFAULT_SONNET_MODEL_SUPPORTED_CAPABILITIES",
            "value": "effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking"
        },
        {
            "name": "ANTHROPIC_DEFAULT_OPUS_MODEL_SUPPORTED_CAPABILITIES",
            "value": "effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking"
        },
        {
            "name": "ANTHROPIC_DEFAULT_HAIKU_MODEL_SUPPORTED_CAPABILITIES",
            "value": "effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking"
        },
        {
            "name": "ANTHROPIC_DEFAULT_FABLE_MODEL_SUPPORTED_CAPABILITIES",
            "value": "effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking"
        },
        {
            "name": "ANTHROPIC_CUSTOM_MODEL_OPTION",
            "value": "strata"
        },
        {
            "name": "ANTHROPIC_CUSTOM_MODEL_OPTION_SUPPORTED_CAPABILITIES",
            "value": "effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking"
        },
        {
            "name": "CLAUDE_CODE_SUBAGENT_MODEL",
            "value": "strata"
        },
        {
            "name": "CLAUDE_CODE_ALWAYS_ENABLE_EFFORT",
            "value": "1"
        },
        {
            "name": "CLAUDE_CODE_MAX_CONTEXT_TOKENS",
            "value": "1048576"
        },
        {
            "name": "CLAUDE_CODE_MAX_OUTPUT_TOKENS",
            "value": "131072"
        },
        {
            "name": "MAX_THINKING_TOKENS",
            "value": "65536"
        },
        {
            "name": "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC",
            "value": "1"
        },
        {
            "name": "CLAUDE_CODE_EFFORT_LEVEL",
            "value": "max"
        },
        {
            "name": "DISABLE_AUTOUPDATER",
            "value": "1"
        },
        {
            "name": "DISABLE_TELEMETRY",
            "value": "1"
        }
    ]
}
```

Reload the VS Code window after the URL, the token, or this list changes.

`CLAUDE_CODE_EFFORT_LEVEL` set to `max` is what keeps max effort as the default. Claude Code does not keep `max` from `effortLevel` or from `modelSettings`. Those keys accept `low`, `medium`, `high`, and `xhigh`.

`ANTHROPIC_DEFAULT_FABLE_MODEL` is the model Claude Code uses for the `fable` alias. `CLAUDE_CODE_SUBAGENT_MODEL` is the default model for subagents that were not given a model another way. Both are `strata`, the same as Sonnet, Opus, and Haiku.

`ultracode` is on. Claude Code then plans a workflow for each substantive task, at the session's effort level. That level stays `max`. Ultracode starts only when workflows are on and the model supports `xhigh`. The id `strata` is not a Claude model id, so the capability lines tell Claude Code that this model supports effort, `xhigh`, and `max`. `enableWorkflows` keeps dynamic workflows on. Reload the Claude Code session after these settings change.

### OpenRouter

`Set-ClaudeOpenRouter.bat` points the same three locations at OpenRouter instead of the local server. It reads `openrouter-claude.json` beside the script. Copy `openrouter-claude.example.json` to `openrouter-claude.json` and put your OpenRouter key in `api_key`. That file holds the base URL, the key, the model slug, and the token limits. The real key file is gitignored and is not published.

The base URL is `https://openrouter.ai/api`. Claude Code adds `/v1/messages` itself, so the URL does not end in `/v1`. The OpenRouter key goes in `ANTHROPIC_AUTH_TOKEN`. `ANTHROPIC_API_KEY` is written as a blank value so Claude Code does not fall back to an Anthropic login. Every model tier is set to the slug in the JSON. The default slug is `deepseek/deepseek-v4.1-flash-1214:floor[1m]`. `:floor` tells OpenRouter to route to the cheapest endpoint for that model. The `[1m]` marker stays at the end so Claude Code keeps the 1M-token window. Claude Code strips `[1m]` before it sends the request, and OpenRouter then receives `deepseek/deepseek-v4.1-flash-1214:floor`.

The script writes the same extra Claude values as `Set-ClaudeStrata.bat`: the capability lines, context and output limits, thinking budget, max effort, telemetry off, autoupdater off, and nonessential traffic off. It also writes the same VS Code Claude flags, `ultracode`, `enableWorkflows`, and `bypassPermissions`.

Double-click `Set-ClaudeOpenRouter.bat`, or run:

```text
powershell -NoProfile -ExecutionPolicy Bypass -File .\Set-ClaudeOpenRouter.ps1
```

The script prints the current values, the change plan, and which of the three locations it will write. Type `YES` to apply that plan. `Set-ClaudeOpenRouter.ps1 -Show` prints the current values and the plan, and leaves the files alone. `Set-ClaudeOpenRouter.ps1 -Yes` writes without asking. `Set-ClaudeStrata.bat` switches the same three locations back to the local server.

The script sets these Windows user values. Replace `YOUR_OPENROUTER_KEY` with the key from `openrouter-claude.json` if you set them by hand. The key is not published here.

```text
ANTHROPIC_BASE_URL=https://openrouter.ai/api
ANTHROPIC_AUTH_TOKEN=YOUR_OPENROUTER_KEY
ANTHROPIC_API_KEY=
ANTHROPIC_MODEL=deepseek/deepseek-v4.1-flash-1214:floor[1m]
ANTHROPIC_SMALL_FAST_MODEL=deepseek/deepseek-v4.1-flash-1214:floor[1m]
ANTHROPIC_DEFAULT_SONNET_MODEL=deepseek/deepseek-v4.1-flash-1214:floor[1m]
ANTHROPIC_DEFAULT_OPUS_MODEL=deepseek/deepseek-v4.1-flash-1214:floor[1m]
ANTHROPIC_DEFAULT_HAIKU_MODEL=deepseek/deepseek-v4.1-flash-1214:floor[1m]
ANTHROPIC_DEFAULT_FABLE_MODEL=deepseek/deepseek-v4.1-flash-1214:floor[1m]
ANTHROPIC_DEFAULT_SONNET_MODEL_SUPPORTED_CAPABILITIES=effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking
ANTHROPIC_DEFAULT_OPUS_MODEL_SUPPORTED_CAPABILITIES=effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking
ANTHROPIC_DEFAULT_HAIKU_MODEL_SUPPORTED_CAPABILITIES=effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking
ANTHROPIC_DEFAULT_FABLE_MODEL_SUPPORTED_CAPABILITIES=effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking
ANTHROPIC_CUSTOM_MODEL_OPTION=deepseek/deepseek-v4.1-flash-1214:floor[1m]
ANTHROPIC_CUSTOM_MODEL_OPTION_SUPPORTED_CAPABILITIES=effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking
CLAUDE_CODE_SUBAGENT_MODEL=deepseek/deepseek-v4.1-flash-1214:floor[1m]
CLAUDE_CODE_ALWAYS_ENABLE_EFFORT=1
CLAUDE_CODE_MAX_CONTEXT_TOKENS=1048576
CLAUDE_CODE_MAX_OUTPUT_TOKENS=131072
MAX_THINKING_TOKENS=65536
CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
CLAUDE_CODE_EFFORT_LEVEL=max
DISABLE_AUTOUPDATER=1
DISABLE_TELEMETRY=1
```

The CLI `env` block uses the same names. `Set-ClaudeOpenRouter.bat` merges them into `%USERPROFILE%\.claude\settings.json` and sets `model` to the slug in the JSON. The VS Code harness uses the same names in `claudeCode.environmentVariables`. After a write, open a new terminal and reload the VS Code window.

## Cursor

Cursor does not call `127.0.0.1` on your PC. Its own servers build the prompt and then call the base URL, so localhost is their machine, not yours. Put a public HTTPS address in front of port 8081. Open **Cursor Settings → Models**. The screen should look like this:

| Setting | Value |
| --- | --- |
| Custom model | `deepseek-v4.1-flash`, toggle on |
| API Key | The same key as `api_key` in the launch JSON |
| Use OpenAI API Key | On. Cursor shows **Secret saved** |
| Override OpenAI Base URL | On |
| Base URL | `https://myllm.com/v1/` |

`https://myllm.com/v1/` is the shape, not a real host. Use the public name that forwards to this PC, and stop at `/v1/`. If the box contains `/chat/completions`, Cursor asks for a path the server answers 404 to.

Add the model with **+ Add Custom Model**, then turn its switch on. Start a new chat and pick `deepseek-v4.1-flash`, not Cursor's own DeepSeek entry, and not Grok, Composer, or Auto. Those names are looked up on Cursor's servers. With the override on, that lookup returns "We're having trouble finding the resource you requested."

The override applies to every OpenAI-style model in that Cursor profile. Turn **Use OpenAI API Key** off when you want Cursor's own models. The saved key and base URL stay put. `Ctrl+Shift+0` toggles them. Tab, Auto, and Cloud Agents do not use this override.

## The menu

The first screen lists the model and the split it will use. RAM is the experts copied into memory, counted the same way as the engine log. On this PC that is about 182 GB. SSD is the rest of the files. VRAM is the card left after the reserve.

| Key | What it does |
| --- | --- |
| Model number | Open settings for that pack |
| S | Save the settings and start the server |
| B | Back to the model list |
| Stop | End the server immediately. Chats in memory are not written |
| Stored conversations | Show saved chats: time, size, token count, slot, quant |
| Delete stored conversations | Delete those files after you type `YES` |
| Q on the model list | Close the menu |
| Q on the stats screen | Save chats, then unload |

While the model is up, the window tails the engine log and prints a line every 5 seconds: state, tokens per second, GPU use, GPU memory, and free RAM.

Q on the stats screen asks the server to unload. The server writes the conversation slots, stays loaded for 5 seconds after that save starts, then exits. The launcher waits until the log shows the write. It then closes the server and runs `clear-standby.ps1`, which needs an administrator prompt. If there is nothing to save, because the model is not loaded or no chat was written, Q still closes the server. If a save was started and the slot files were not written while the engine is still running, the model is left loaded. Stop on the main menu does not save and does not clear standby.

## Clear standby

`clear-standby.bat` and `clear-standby.ps1` are a separate tool. They sit next to `Strata.bat`. Double-click the bat. It runs the script beside it, asks Windows for administrator approval, and clears the standby list: RAM Windows is holding as cache. It does not start Strata, unload the model, or delete chats. Cancelling the prompt leaves the standby list as it is. Press Enter to close the window.

Saved chats are `slot-*.bin` files in `%LOCALAPPDATA%\Strata\launch\ds4-slots`. The launcher sets `STRATA_DS4_SLOT_KEEP` to `1` and `STRATA_DS4_SLOT_DIR` to that folder, so the engine creates it on start. A chat is written there when another request takes the model, and when the engine stops cleanly. Q writes that folder, and the same conversation overwrites its own file.

## Defaults

These are the settings the terminal launch starts with. In the menu each one is the first choice and is marked **The default**. A request that sends its own sampling or effort still overrides that request.

| Setting | Default |
| --- | --- |
| VRAM reserve | 1800 MiB |
| CPU threads | 20 |
| Experts per word | 5 |
| Context | 1,048,576 tokens |
| Experts in RAM | auto |
| Vision | on, tower in RAM |
| DSpark | auto, which leaves it unloaded on this PC. Confidence 0.65 |
| Parallel requests | 1. The `--parallel` flag is left out |
| Long prompts | off |
| Prompt chunk | 4096 |
| Expert cache | off |
| Conversation folder | 16 GB |
| Chats in RAM | 2 |
| Temperature, top p, min p | 1.0, 1.0, 0 |
| Top k, frequency penalty, presence penalty | off, 0, 0 |
| Repetition penalty, seed | 1, auto |
| Reasoning effort | max (100) |
| Thinking budget | 65,536 tokens |
| Output tokens | 131,072 |
| Arena pin | on |
| Unload when idle | off |

## Settings worth setting

The menu writes the launch JSON, including every copy of the argument list. `auto` removes that flag and leaves the engine default. A running server keeps the flags it was started with. The next start picks up a change.

For a local DeepSeek V4.1 Flash box, these are the ones that change fit and speed:

- **Experts in RAM.** `auto` copies them into RAM when they fit beside about 9 GB free, and leaves them on the SSD when they do not. `yes` forces the copy and, on this engine, skips saving conversations. Leave it on `auto`.
- **VRAM reserve.** Free graphics memory for the prompt buffer. A larger reserve keeps more hot experts on the GPU. A small one builds a longer prompt chunk and a slower reply.
- **CPU threads and experts per word.** This model picks 6 experts per token. The menu can ask for fewer. Threads are the CPU cores that compute the experts the GPU does not hold.
- **Vision.** On or off, and whether the picture tower stays in RAM or on the GPU.
- **DSpark.** The 8.5 GB drafter, `DeepSeek-V4.1-Flash-1214-DSpark.gguf`. This launch does not include that file. The saved launch has no `--dspark` flag, so the engine leaves the drafter unloaded. Confidence stays at 0.65 for when it is turned on.
- **Conversation folder and chats in RAM.** How much disk the saved chats may use. Saving stays on. The folder is `%LOCALAPPDATA%\Strata\launch\ds4-slots`.
- **Reasoning effort, thinking budget, output cap.** Used when the request does not set them. Names this pack reads are `low` (50), `high` (75), and `max` (100).
- **Idle unload.** Minutes with no request before the model unloads, or off.
- **Sampling.** Temperature, top p, min p, top k, penalties, seed, stop text.

The rest of the menu is GPU count, tensor parallel, SSD cache, expert cache, arena pin, and the prompt chunk. Same screen, same save.

## Common questions

**Can I run DeepSeek V4.1 Flash 1214 uncensored on one GPU?**  
Yes. The backbone does not have to fit in VRAM. Strata keeps a few hot experts on the GPU, computes the rest on the CPU, and reads the Engram table from the NVMe a few rows per token. One 12 GB NVIDIA card is the published floor.

**How much disk and RAM does the uncensored Q2_K-Fast pack use?**  
About 304 GB for the seven shards. The Engram table is inside that download. Copying the experts into RAM takes about 180 GB of system memory. The picture file is 0.9 GB.

**What is the local API URL?**  
`http://127.0.0.1:8081/v1/chat/completions`. Model id `deepseek-v4.1-flash`. Send the API key from your launch JSON as a Bearer token.

**Does quitting the window lose the chat?**  
Q on the stats screen saves, then unloads. The same conversation overwrites its own slot file. Closing with Stop, or starting a second model, leaves the chat that is only in memory unsaved.

**Where is the picture-slot engine?**  
`image-slots` keeps the old 0.1.59 patches. This launch uses `strata-dsv41` 0.1.94.

**Why does the launcher patch the terminal?**  
Strata terminal 0.1.94 rejects `reasoning_effort` `max` after the DeepSeek engine has loaded. `max-effort` is that server fix. `Strata.bat` applies it before the start.

**Where are the weights?**  
[AtomicChat's uncensored Q2_K-Fast GGUF](https://huggingface.co/AtomicChat/DeepSeek-V4.1-Flash-1214-Uncensored-GSQ-RCO-GGUF). This repo is the launcher.

## Reference numbers

Measured on an i9-14900KF, 256 GB DDR5, RTX 5070 Ti. Later launches changed the reserve, thread count, vision, and reasoning effort. Read the date before quoting a speed.

- 8 Nov 2026, engine 0.1.58, thinking off: IQ2_XS read long prompts at about 900–1,200 tok/s and replied at about 12–17 tok/s.
- 24 Nov 2026, engine 0.1.59, 1,625 MiB reserve, effort `high`: cold prompt 837 tok/s, reply 21.9 tok/s over 269 requests.

Quality numbers for the quant and the uncensored edit are on the [AtomicChat card](https://huggingface.co/AtomicChat/DeepSeek-V4.1-Flash-1214-Uncensored-GSQ-RCO-GGUF) and the [Strata DeepSeek page](https://strata.atomgit.com/DEEPSEEK41.html). The speed lines above are the earlier 1017 IQ2_XS runs.
