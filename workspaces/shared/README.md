# Shared workspace resources

This Compose project owns resources reused by development workspaces. Docker-in-Docker
is still managed by `docker-dind/docker-compose.yml`.

From the repository root, initialize shared resources before starting a workspace:

```sh
docker compose -f workspaces/shared/compose.yml run --rm init
docker compose -f workspaces/hcps/compose.yml up -d --build
```

The initializer sets the installation directory's owner to UID/GID `1001:1001`,
matching the dev user created after Ubuntu Noble's default user. If a consuming
image uses different IDs, check `id dev` inside it and override them:

```sh
DEV_UID=1000 DEV_GID=1000 docker compose -f workspaces/shared/compose.yml run --rm init
```

Use the same dev UID/GID across workspaces. Initialization changes only the volume
root's owner; it does not recursively change existing installations.

## IntelliJ backend installations

`jetbrains-remote-dist` is mounted at
`/home/dev/.cache/JetBrains/RemoteDev/dist` in each consuming workspace. HCPS
references it as an external volume, so removing HCPS volumes does not remove it.

Only IDE distributions are shared. Keep `.config/JetBrains`, the remainder of
`.cache/JetBrains`, and `.local/share/JetBrains` specific to each workspace.
Existing installations in a workspace's cache are not copied automatically into
the new volume; the nested mount hides that existing `RemoteDev/dist` directory.

Reuse installations across compatible Linux containers with the same CPU architecture.
Install or upgrade a given backend from one workspace at a time, and do not remove
or modify an installation while another backend is using it. In Gateway, select
the existing installation path if it is not automatically detected.

JetBrains documents [reusing an existing backend](https://www.jetbrains.com/help/idea/faq-about-remote-development.html)
and the [default backend installation directory](https://www.jetbrains.com/help/idea/remote-development-a.html).
Sharing that directory across containers is our deployment choice; JetBrains does
not explicitly guarantee concurrent Gateway installation into a shared volume.

Avoid `docker compose -f workspaces/shared/compose.yml down -v` unless you intend
to delete the shared installations.
