# HCPS workspace

Create `.env` in this directory:

```dotenv
WORKSPACE_RESOURCE=/path/to/hcps-resources
WORKSPACE_SOURCE=/path/to/hcps-source
DEV_UID=1001
DEV_GID=1001
```

From the repository root, with Docker-in-Docker already running:

```sh
./workspaces/hcps/init.sh
docker compose -f workspaces/shared/compose.yml run --rm init
docker compose -f workspaces/hcps/compose.yml build hcps-java17
docker compose -f workspaces/hcps/compose.yml up -d
```

`init.sh` uses sudo and changes resource ownership recursively. Match
`DEV_UID`/`DEV_GID` to the container's dev user.

Add your public key to `$WORKSPACE_RESOURCE/ssh/authorized_keys` before starting.
Optional outbound SSH files go in `ssh/config` and `ssh/keys/`.

| Container | SSH |
|---|---|
| hcps-java17 | `ssh -p 3322 dev@localhost` |
| hcps-kiro | `ssh -p 3222 dev@localhost` |

Both share `/workspace/hcps`, Maven/Gradle caches, SSH credentials, and Docker.
Kiro state and AWS files use `$WORKSPACE_RESOURCE/kiro/{state,aws}`.

Install Kiro inside `hcps-kiro` as dev:

```sh
curl -fsSL https://cli.kiro.dev/install | bash
```

Reinstall Kiro after container recreation; its mounted state persists.
