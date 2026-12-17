# bootstrap

Fresh-machine provisioner for Arch Linux and Ubuntu (and Ubuntu derivatives). Installs packages, then clones and stows
[phillhood/dotfiles](https://github.com/phillhood/dotfiles). Idempotent — safe to re-run.

One-way dependency: this repo provisions the machine and deploys the dotfiles; the dotfiles
repo does only symlink management and knows nothing about this one.

## Usage

Clone-first (primary):

```sh
git clone https://github.com/phillhood/bootstrap.git
cd bootstrap
./install.sh
```

One-liner (convenience — `install.sh` clones itself and re-execs):

```sh
curl -fsSL https://raw.githubusercontent.com/phillhood/bootstrap/main/install.sh | bash
```

Run as your normal user (not root); it uses `sudo` where needed.

## What it does

1. Install packages (`packages/*.txt`): zsh, stow, and the CLI/docker/Kubernetes toolchain.
   Arch uses `yay`; Ubuntu uses `apt`, with the Arch names mapped where Ubuntu's differ.
2. Ubuntu only: install the tools apt lacks (fnm, uv, kubectl, k9s, helm, kubeseal, argocd)
   from upstream releases into `~/.local/bin`, and link `bat` to Ubuntu's `batcat`.
   A tool already present is skipped, so re-runs don't upgrade it; delete the binary to
   fetch the latest.
3. Clone `phillhood/dotfiles` → `~/Dev/phillhood/dotfiles` and `make install` (stow symlinks).
4. Apply non-stowed `tools/canonical/` configs — merges `tools/canonical/.claude/settings.json` into
   the live `~/.claude/settings.json` (deep-merge via `jq`, so plugin-generated keys are preserved).
5. Set the login shell to zsh.
6. Install the tmux plugin manager (tpm).
7. Default Rust toolchain (stable) + Node LTS (via fnm).
8. Enable docker + add you to the `docker` group.

On a work machine, run it as `DOTFILES_PROFILE=work ./install.sh`. Switching profile later
needs `make unstow` first, since stow never removes the old profile's links.

## Configuration

| Env | Default | Purpose |
| --- | --- | --- |
| `DOTFILES_REPO` | `https://github.com/phillhood/dotfiles.git` | dotfiles repo to clone |
| `DOTFILES_BRANCH` | `main` | branch to clone |
| `DOTFILES_DIR` | `~/Dev/phillhood/dotfiles` | clone destination |
| `DOTFILES_PROFILE` | the dotfiles' saved profile, else `personal` | `personal` or `work`, passed to `make install` |

The canonical dotfiles remote is the self-hosted forge (`forge.home`); GitHub is the public
copy bootstrap clones from, since a fresh machine has no SSH key and no LAN route. Push
`main` to both, or a new machine provisions from a stale tree.

## Extending to other distros

`lib/distro.sh` is the single dispatch point: `detect_distro`, `pkg_prepare` and `pkg_install`
each have a `case` with `arch` and `ubuntu` arms and a `die` default. `packages/*.txt` use Arch
names; `ubuntu_package_name` maps them for apt and drops the ones `steps/15-extras.sh` installs.
A new distro adds an arm to each, plus a name map if its packages differ.

## TODO

- Container smoke-test: run the full install in a clean Arch container and assert idempotency +
  key binaries on PATH. The chezmoi-era version caught real bugs; port it here.
