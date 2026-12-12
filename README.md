# ai-box

Run opencode, pi and the Antigravity CLI (`agy`) inside Docker containers.

## Install
    git clone git@github.com:juliusknorr/ai-box.git && cd ai-box
    ln -s "$PWD"/bin/{opencode,pi,agy,ai-box-update} ~/.local/bin/

Images are built on first use. `ai-box-update [tool...]` rebuilds them with the latest versions.

## What a container can see
- The current directory, mounted read-write at the same path.
- Its own home directory, `~/.local/share/ai-box/<tool>` (config, logins, sessions).
- API key env vars, if set on the host (`ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, ...).

It runs as your UID/GID with all capabilities dropped and `no-new-privileges`.
The rest of your `$HOME`, ssh keys, git config and the docker socket are not visible.
It does have network access.

## Knobs
- `AIBOX_NET=host <tool>`: use host networking, for OAuth logins that redirect to localhost.
- `AIBOX_DOCKER_ARGS="-v $HOME/.gitconfig:/home/agent/.gitconfig:ro" <tool>`: pass extra docker flags.
- `AIBOX_DATA=/path`: change where the per-tool homes are stored.
- Pin versions: `docker build --target pi --build-arg PI_VERSION=0.73.1 -t ai-box/pi .`
  (also `OPENCODE_VERSION=v2.5.1`, and `AGY_VERSION` + `AGY_SHA256` taken from the AUR `antigravity-cli` PKGBUILD).
