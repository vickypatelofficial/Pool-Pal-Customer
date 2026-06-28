#!/bin/bash
# Aider agent with local Ollama model
# Usage: ./aider.sh [optional files to add]

cd "$(dirname "$0")"

aider \
  --model ollama/qwen2.5-coder:7b \
  --no-auto-commits \
  --map-tokens 2048 \
  --stream \
  "$@"
