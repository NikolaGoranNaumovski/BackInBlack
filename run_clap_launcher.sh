#!/usr/bin/env zsh
set -euo pipefail

cd "$(dirname "$0")"
mkdir -p .swift-module-cache
CLANG_MODULE_CACHE_PATH=.swift-module-cache swift -module-cache-path .swift-module-cache clap_launch.swift "$@"
