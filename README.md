# Using the SIGCLEAR workspace

Keep your project files and editor on your computer, and run **Workflow Automation**,
**Document Automation** and **Development Toolchain** in the workspace container.
Results written into your project stay on your computer.

You need Docker, the workspace image and the appropriate container/network licenses
in `$HOME/.sigclear`. The commands below use Bash on Linux. Replace
`ghcr.io/sigclear/workspace:deb13-20261225` with the image reference supplied to you if different.

## Start working

The image runs as UID/GID `1000:1000`. On Linux, check your account with `id -u`
and `id -g`. If either differs, use [Run as host UID:GID](#run-as-host-uidgid).

Open a host terminal in the folder containing your project's `Job.py`, then run:

```sh
docker run -it --name sigclear-workspace \
  -v "$PWD:/workspace" \
  -v "$HOME/.sigclear:/home/workspace/.sigclear" \
  ghcr.io/sigclear/workspace:deb13-20261225 bash
```

Your project appears at `/workspace` in the container. Edit files with your host
editor and run these commands in the container shell:

| Command | Use |
| --- | --- |
| `sgrun` | Run the project |
| `sgrun -p 2` | Run up to two tasks in parallel |
| `sgrun package` | Build the Linux package declared by a Development Toolchain project |
| `sgrun --dry-run` | Preview the project's tasks |
| `sgrun --clean --dry-run` | Preview which generated files cleanup would remove |
| `sgrun --clean` | Remove the project's recorded generated outputs |
| `sgrun --help` | Show available options |

Change your inputs and rerun `sgrun`; up-to-date outputs are reused. Check the
cleanup preview before removing outputs. Cleanup keeps source inputs and unrelated
files.

## Run as host UID:GID

Use this alternative on Linux when your account differs from `1000:1000`.
It runs as your host account, so generated files belong to you.
The command below also supplies a writable container home for that account.

Prepare a dedicated home directory once:

```sh
mkdir -p "$HOME/.local/share/sigclear-workspace/.sigclear"
chmod 700 "$HOME/.local/share/sigclear-workspace" \
  "$HOME/.local/share/sigclear-workspace/.sigclear"
```

Then use this instead of the start command above:

```sh
docker run -it --name sigclear-workspace \
  --user "$(id -u):$(id -g)" \
  -v "$PWD:/workspace" \
  -v "$HOME/.local/share/sigclear-workspace:/home/workspace" \
  -v "$HOME/.sigclear:/home/workspace/.sigclear" \
  ghcr.io/sigclear/workspace:deb13-20261225 bash
```

Keep your license directory owned by your host account with mode `0700`, and its
license files at `0400` or `0600`. Mount both the dedicated home and license
directory as shown so the selected account can access them.

## Leave and return

For repeated builds, leave the container running between jobs. Press **Ctrl-p,
then Ctrl-q** to detach from the shell without stopping it. Reconnect from the host:

```sh
docker attach sigclear-workspace
```

You can also run a job from another host terminal while the container is running:

```sh
docker exec sigclear-workspace sgrun
```

Typing `exit` in the main shell stops the container. Reopen the stopped container:

```sh
docker start -ai sigclear-workspace
```

Restarting keeps its files, but may require a new licensing session. A recently
stopped container can still reserve a seat until its license lease expires.
Keeping the container running between builds avoids unnecessary new instances.

When finished, stop it from the host with `docker stop sigclear-workspace`.
Use `docker rm sigclear-workspace` to delete the stopped container when you no
longer need its unmounted files. Your mounted host project and license directory
remain.

## Run one job and exit

For an occasional single run:

```sh
docker run --rm \
  -v "$PWD:/workspace" \
  -v "$HOME/.sigclear:/home/workspace/.sigclear" \
  ghcr.io/sigclear/workspace:deb13-20261225
```

This runs `sgrun`. Append a different command after the image when needed, such as
`sgrun package` or `sgrun -p 2`.

`--rm` removes the container after the command finishes and keeps your mounted
host files. For repeated builds, [keep a container running](#leave-and-return)
to reuse its licensing session.

## Use your licenses

The directory mount above discovers applicable `.license` files automatically
and saves license updates in your host directory. Keep that directory writable
and private. Use a container/network license for each product you run; protected
jobs need network access to their licensing service.

If you have one file at `$HOME/network.license`, replace the license-directory
mount with:

```sh
-v "$HOME/network.license:/home/workspace/.sigclear/network.license:ro"
```

Use an existing file. This keeps the original read-only; use the directory mount
for normal work if you want license updates retained after a container is removed.

Multiple `.license` files may share the directory. If the client asks you to select
one, specify it for a command in the running container:

```sh
docker exec \
  -e SIGCLEAR_NETWORK_LICENSE=/home/workspace/.sigclear/workflow.license \
  sigclear-workspace sgrun
```

Replace `workflow.license` with a file authorizing the products needed by that
command. The command uses that file's authorizations only.

## If something goes wrong

| Symptom | What to do |
| --- | --- |
| `PermissionError` while loading the project | On Linux, try [Run as host UID:GID](#run-as-host-uidgid). Check that your account can read and write the project and owns the private license directory. |
| License unavailable or rejected | Run `sglicense status` inside the container. Check the required product, container authorization, validity and connection to the licensing service. |
| `concurrency_limit` | All allowed seats are reserved. Recently stopped containers may still count. Wait for their reservations to expire, or contact your license administrator if the problem persists. |
| Container name already in use | Check `docker ps -a`. Attach if running, start if stopped, or remove the old container when its unmounted files are no longer needed. |
| Mounted license is a directory | Check that the host file exists and use its absolute path. |
| Expected output is missing | Read the failed task's log and check the project's inputs and output paths. A preview does not build outputs. |

Keep licenses and private logs out of version control and shared support messages.
