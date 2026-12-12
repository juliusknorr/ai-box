# ai-box

Run AI coding agents inside Docker containers:

| Command    | Tool                                   | Source                          |
|------------|----------------------------------------|---------------------------------|
| `opencode` | opencode                               | GitHub releases (anomalyco)     |
| `pi`       | pi coding agent                        | npm `@mariozechner/pi-coding-agent` |
| `agy`      | Google Antigravity CLI                 | Google storage, sha256-pinned   |
| `claude`   | Claude Code                            | npm `@anthropic-ai/claude-code` |
| `codex`    | OpenAI Codex CLI                       | npm `@openai/codex`             |

## Install
    git clone git@github.com:juliusknorr/ai-box.git && cd ai-box
    ln -s "$PWD"/bin/{opencode,pi,agy,claude,codex,ai-box-update} ~/.local/bin/

Images are built on first use. `ai-box-update [tool...]` rebuilds them with the latest versions.

## What a container can see
- The current directory, mounted read-write at the same path.
- Its own home directory, `~/.local/share/ai-box/<tool>` (config, logins, sessions).
- API key env vars, if set on the host (`ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, ...).

It runs as your UID/GID with all capabilities dropped and `no-new-privileges`.
The rest of your `$HOME`, ssh keys, git config and the docker socket are not visible.
It does have network access.

## Per-tool notes
- **claude**: the auto-updater is off, because the image is read-only. Run `ai-box-update claude` to update.
- **codex**: Codex's own bubblewrap sandbox can't run in an unprivileged container, so the wrapper
  passes `sandbox_mode="danger-full-access"`. The container is the sandbox.
  Log in with `codex login --device-auth`, or with `AIBOX_NET=host codex login`.

## Knobs
- `AIBOX_NET=host <tool>`: use host networking, for OAuth logins that redirect to localhost.
- `AIBOX_DOCKER_ARGS="-v $HOME/.gitconfig:/home/agent/.gitconfig:ro" <tool>`: pass extra docker flags.
- `AIBOX_DATA=/path`: change where the per-tool homes are stored.
- Pin versions: `docker build --target pi --build-arg PI_VERSION=0.73.1 -t ai-box/pi .`
  (also `CLAUDE_VERSION`, `CODEX_VERSION`, `OPENCODE_VERSION=v2.5.1`, and `AGY_VERSION` + `AGY_SHA256` taken from the AUR `antigravity-cli` PKGBUILD).

## Using with T3 Code
T3 Code starts agent CLIs over stdin/stdout, so these wrappers can stand in for the real binaries.
Enable the provider (Antigravity, Pi, OpenCode, ...) in T3's settings and point its binary at
`~/.local/bin/<tool>`, or at `bin/<tool>` in this repo.
Git worktrees work: the wrapper also mounts the repo's shared `.git` dir.
Things the container can't reach unless you add them with `AIBOX_DOCKER_ARGS` / `AIBOX_NET=host`:
T3's MCP tools and attachments, and anything else on the host.
