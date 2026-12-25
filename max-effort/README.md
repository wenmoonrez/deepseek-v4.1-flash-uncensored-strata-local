# Max reasoning effort

Strata terminal 0.1.94 accepts `max` for DeepSeek V4.1 Flash in the chat template, then rejects that same word when it reads `reasoning_effort` from the launch file. The engine loads, and the server exits with:

`config reasoning_effort: none, off, low, medium or high`

This folder is the local fix for that check. DeepSeek keeps `max`. The other families keep the words they already accepted.

`Strata.ps1` applies the fix to `%LOCALAPPDATA%\Strata\terminal\current` before it starts the server. A terminal that already has the fix is left as it is. A later Strata terminal that no longer has these lines is left alone only when the patched text is already present. If the stock lines are gone and the patched lines are missing, the start stops and names the file.

The model that is already running keeps the server it started with. The next start uses the patched server.
