#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
docker build -f "${repo_root}/build/java-sshd/Dockerfile" -t java21-sshd "$@" "${repo_root}"
