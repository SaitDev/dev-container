# HCPS workspace

Set `WORKSPACE_RESOURCE` and `WORKSPACE_SOURCE` in `.env` here (or export them).
Use dedicated directories; the initializer changes resource ownership recursively.
Relative paths are resolved from this workspace directory, matching Compose.

```dotenv
WORKSPACE_RESOURCE=/path/to/hcps-resources
WORKSPACE_SOURCE=/path/to/hcps-source
DEV_UID=1001
DEV_GID=1001
```

From the repository root:

```sh
bash workspaces/hcps/init.sh
docker compose -f workspaces/shared/compose.yml run --rm init
docker compose -f workspaces/hcps/compose.yml up -d --build
```

`init.sh` creates all bind-mounted directories and the shell history file. It uses
sudo when run as a non-root user. UID/GID defaults to `1001:1001`; match `id dev`
in the image and use the same IDs for shared resources.

Existing resource files become writable by dev; SSH, AWS, and Codex directories
are restricted to their owner. SSH remains mounted read-only inside the container.
The source directory's ownership and permissions are changed only at its root;
existing checkout contents retain their ownership and permissions.

## SSH files

The initializer creates `ssh/keys/`. Populate the SSH directory before starting
the container:

```text
ssh/
├── authorized_keys       # Public keys allowed to SSH into this container
├── config                # Optional outbound SSH client configuration
└── keys/
    └── id_ed25519        # Optional private key for outbound SSH (for example Git)
```

`scripts/setup-ssh.sh` copies these files from the read-only shared mount into
`/home/dev/.ssh` at container startup, sets dev ownership, and applies mode 600.
Files ending in `.pub` inside `keys/` are skipped. Configure `IdentityFile` paths
under `/home/dev/.ssh/`, where private keys are copied. Private keys are optional
for inbound login; supply your client's public key in `authorized_keys` for that.
Restart the container after changing the shared SSH files to copy them again.

The script does not populate SSH credentials or initialize Docker-managed Maven,
Gradle, or Docker-in-Docker volumes. Docker-in-Docker still needs to be started
using its existing Compose project.
