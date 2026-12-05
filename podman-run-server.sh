#!/bin/bash

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [ ! -d "$SCRIPT_DIR/presets" ]; then
  echo "Error: $SCRIPT_DIR/presets/ is missing." >&2
  exit 1
fi

if [ -z "$LLAMA_CPP_IMAGE" ]; then
  echo "Error: LLAMA_CPP_IMAGE is not defined." >&2
  exit 1
fi

EXTRA_PODMAN_ARGS=()
SERVER_ARGS=()

if [ -n "$HF_TOKEN" ]; then
    echo "Passing HF_TOKEN environment variable to container."
    EXTRA_PODMAN_ARGS+=(--env HF_TOKEN="${HF_TOKEN}")
fi

if [ "$LLAMA_CPP_RUN_SHELL" == "1" ] || [ "$LLAMA_CPP_RUN_SHELL" == "true" ]; then
    echo "Starting bash shell instead of running llama-server."
    EXTRA_PODMAN_ARGS+=(--interactive --tty --entrypoint /bin/bash)
else
    if [ -n "$LLAMA_CPP_PRESET" ]; then
        PRESET_FILE="$SCRIPT_DIR/$LLAMA_CPP_PRESET"
        if ! PRESET_PATH="$(realpath -e --relative-to="$SCRIPT_DIR/presets" -- "$PRESET_FILE" 2>/dev/null)" ||
           [[ $PRESET_PATH == .. || $PRESET_PATH == ../* || ! -f "$PRESET_FILE" ]]; then
            echo "Error: LLAMA_CPP_PRESET must name an existing file under ./presets/: $LLAMA_CPP_PRESET" >&2
            exit 1
        fi
        SERVER_ARGS+=(--models-preset "/app/presets/$PRESET_PATH")
    fi

    # .envrc exports the remaining arguments as a whitespace-separated string.
    read -r -a OTHER_ARGS <<< "${LLAMA_CPP_OTHER_ARGS:-}"
    SERVER_ARGS+=("${OTHER_ARGS[@]}")
fi

if ! podman volume inspect llama-cpp-cache &>/dev/null; then
    echo "Creating podman volume storing llama.cpp model weights: llama-cpp-cache"
    podman volume create llama-cpp-cache > /dev/null
fi

echo "Using image: $LLAMA_CPP_IMAGE"
echo "Arguments:" "${SERVER_ARGS[@]}" "$@"

podman run --rm --device nvidia.com/gpu=all \
       -v llama-cpp-cache:/root/.cache \
       -v "$SCRIPT_DIR/presets:/app/presets:ro,Z" \
       --network=host \
       "${EXTRA_PODMAN_ARGS[@]}" \
       "${LLAMA_CPP_IMAGE}" \
       "${SERVER_ARGS[@]}" \
       "${@}"
