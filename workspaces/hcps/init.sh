#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Match Compose's default .env location when invoked for this workspace.
if [[ -f "$script_dir/.env" ]]; then
  set -a
  source "$script_dir/.env"
  set +a
fi

dev_uid="${DEV_UID:-1001}"
dev_gid="${DEV_GID:-1001}"
if [[ ! "$dev_uid" =~ ^[0-9]+$ || ! "$dev_gid" =~ ^[0-9]+$ ]]; then
  printf 'DEV_UID and DEV_GID must be numeric.\n' >&2
  exit 1
fi

# Relative bind sources in compose.yml are relative to this directory.
cd -- "$script_dir"
resource_dir="${WORKSPACE_RESOURCE:-.}"
source_dir="${WORKSPACE_SOURCE:-.}"
mkdir -p -- "$resource_dir" "$source_dir"
resource_dir="$(cd -- "$resource_dir" && pwd -P)"
source_dir="$(cd -- "$source_dir" && pwd -P)"
if [[ "$resource_dir" == / || "$source_dir" == / ]]; then
  printf 'Refusing to initialize the filesystem root.\n' >&2
  exit 1
fi

privileged=()
if [[ "$(id -u)" != 0 ]]; then
  privileged=(sudo)
fi

# Pre-create RemoteDev before Docker mounts its nested dist volume. Otherwise
# Docker can create RemoteDev as root, preventing dev from deploying the worker.
resource_folders=(shell ssh ssh/keys aws codex jetbrains-config jetbrains-cache jetbrains-cache/RemoteDev jetbrains-share kiro kiro/state kiro/aws)
for folder in "${resource_folders[@]}"; do
  path="$resource_dir/$folder"
  # Avoid recursively changing a symlinked resource directory.
  if [[ -L "$path" ]]; then
    printf 'Refusing symlinked resource directory: %s\n' "$path" >&2
    exit 1
  fi
  "${privileged[@]}" mkdir -p -- "$path"
  "${privileged[@]}" chown -R "$dev_uid:$dev_gid" -- "$path"
  "${privileged[@]}" chmod -R u+rwX -- "$path"
done

history_file="$resource_dir/shell/zsh_history"
if [[ -L "$history_file" || -d "$history_file" ]]; then
  printf 'History must be a regular file: %s\n' "$history_file" >&2
  exit 1
fi
"${privileged[@]}" touch -- "$history_file"
"${privileged[@]}" chown "$dev_uid:$dev_gid" -- "$history_file"
"${privileged[@]}" chmod 600 -- "$history_file"

# Credentials should only be accessible to their owner.
for folder in ssh aws codex kiro/state kiro/aws; do
  "${privileged[@]}" chmod -R go-rwx -- "$resource_dir/$folder"
done

# Make the checkout root writable without changing every existing source file.
"${privileged[@]}" chown "$dev_uid:$dev_gid" -- "$source_dir"
"${privileged[@]}" chmod u+rwx -- "$source_dir"

printf 'Initialized HCPS bind mounts for UID:GID %s:%s\n' "$dev_uid" "$dev_gid"
printf 'Resources: %s\nSource: %s\n' "$resource_dir" "$source_dir"
