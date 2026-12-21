# Picture slot save

Official Strata 0.1.59 does not set aside a conversation that holds pictures. A prompt with pictures takes no saved chat back. This folder is the local fix.

`engine-5256.patch` is Strata pull request 5256, applied to the 0.1.59 DeepSeek engine sources, plus the local save schedule. The engine writes `DS4SLOT2` and `DS4META3`, and each saved picture keeps its start, length, and hash. A later prompt can continue that chat when the shared start is before the first picture, or when the pictures match.

A prompt that leaves the conversation sets that chat aside in RAM. The folder is written when the engine ends, which is what Q does, and every 10 requests. The same conversation keeps one `slot-*.bin` file, and a later save overwrites it.

The built engine on this PC is:

`%USERPROFILE%\strata-deepseek-uncensored\strata-dsv41-image-slots\engine-dsv41\0.1.59.1-windows-x86_64-cuda-cuda13-src\strata-dsv41.exe`

It reports `strata-dsv41 0.1.59.1`. This repo keeps the patches. The exe and the CUDA DLLs beside it stay on this PC.

On startup the patched engine removes older `DS4META2` slot files. The files from before that change were copied to `%LOCALAPPDATA%\Strata\launch\ds4-slots-meta2-backup-20261220`.

`server-pictures.patch` is the matching server change. A request with pictures can keep its shared start, and that start is mapped through the expanded picture tokens. The terminal server and the desktop server on this PC already have this change. The terminal server also keeps restore points on a picture chat, and skips the picture tokens themselves.

`Strata.ps1` points the launch file at the patched engine when that exe is present. The model that is already running keeps the engine it started with. The next start loads the patched engine.

The engine sources and the server files are MIT, from Strata. See `LICENSE`.
