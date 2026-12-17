# Recipe for running local coding agent with llama.cpp + pi.dev

## Running the local LLM

1) Clone this repo with `git clone --recurse-submodules <url>`
2) Copy `.envrc.example` to `.envrc` and optionally edit the build variables and router/network options
3) Choose a model preset from `./presets/` with `LLAMA_CPP_PRESET` in `.envrc`. The defaults are tuned for an RTX 4070 GPU and i5-13600K CPU
4) *Optional:* for `load-mode = mlock` and `prio = 2` in a preset to work, run `sudo ./configure-linux-limits.sh`
5) Build the image with `source .envrc && ./podman-build-image.sh`
6) Run the llama.cpp router with `source .envrc && ./podman-run-server.sh` (the example binds to all interfaces, so use a firewall). To try a different preset without changing `LLAMA_CPP_OTHER_ARGS`, run `LLAMA_CPP_PRESET=./presets/file.ini ./podman-run-server.sh` after loading `.envrc`.
7) Test the model at `http://localhost:8080/`

## Running pi coding agent

> [!CAUTION]
> Pi has [no sandbox](https://mariozechner.at/posts/2025-11-30-pi-coding-agent/#toc_13) and allows the LLM to run **any command, including destructive ones,** on your system. For minimum security, it is better to run it from a container, see https://github.com/cjermain/pi-less-yolo .

1) Install https://pi.dev coding agent (NOTE: as mentioned above, better to run from a container)
2) In Pi, run `/login llama.cpp` and enter a reachable router URL (`http://localhost:8080` if bound to all interfaces and Pi runs on the host) and an optional API key. Run `/model` to select the loaded model; `/llama` manages router models.
3) Done.

## Performance — Qwen4-35B-A3B

NVIDIA RTX 4070 (12 GB) · Intel Core i5-13600K · UD-Q4_K_M · 128K context

| Prefill | Decode |
|---:|---:|
| 1,294 tok/s | 72.08 tok/s |

Measured with AIPerf using 2,048 input tokens and 512 output tokens, with prompt caching disabled.

> **Parallel inference:** With four simultaneous requests, each client averages 325 tok/s prefill and 34.23 tok/s decode. Aggregate rates over the shared processing intervals are approximately **1,110 tok/s prefill** and **129 tok/s decode**.
