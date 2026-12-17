#!/usr/bin/env bash
# Step: tools the distro's packages lack, from upstream releases into ~/.local/bin.
# Ubuntu only (Arch gets them all from pacman/AUR). Skips a tool already on PATH or
# in ~/.local/bin, so re-runs never upgrade: delete the binary to fetch the latest.

EXTRAS_BIN="$HOME/.local/bin"

_extras_arch() {
  case "$(uname -m)" in
    x86_64) echo amd64 ;;
    aarch64|arm64) echo arm64 ;;
    *) die "no prebuilt extras for architecture $(uname -m)" ;;
  esac
}

# Prints the tag GitHub's releases/latest redirect points at (e.g. v1.2.3).
_gh_latest_tag() {
  local tag
  tag="$(curl -fsSI "https://github.com/$1/releases/latest" \
    | awk 'tolower($1) == "location:" {print $2}' | tr -d '\r' | awk -F/ '{print $NF}')"
  [ -n "$tag" ] && [ "$tag" != latest ] || die "could not resolve the latest release of $1"
  printf '%s' "$tag"
}

_have() {
  [ -x "$EXTRAS_BIN/$1" ] || command -v "$1" >/dev/null 2>&1
}

# _install_bin <name> <path-to-binary>
_install_bin() {
  install -m 755 "$2" "$EXTRAS_BIN/$1"
  info "installed $1 to $EXTRAS_BIN"
}

_extra_fnm() {
  local zip=fnm-linux.zip tmp
  [ "$1" = arm64 ] && zip=fnm-arm64.zip
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/fnm.zip" "https://github.com/Schniz/fnm/releases/latest/download/$zip"
  unzip -q -o "$tmp/fnm.zip" -d "$tmp"
  _install_bin fnm "$tmp/fnm"
  rm -rf "$tmp"
}

_extra_uv() {
  curl -fsSL https://astral.sh/uv/install.sh \
    | env UV_INSTALL_DIR="$EXTRAS_BIN" UV_NO_MODIFY_PATH=1 sh
}

_extra_kubectl() {
  local version tmp
  version="$(curl -fsSL https://dl.k8s.io/release/stable.txt)"
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/kubectl" "https://dl.k8s.io/release/$version/bin/linux/$1/kubectl"
  _install_bin kubectl "$tmp/kubectl"
  rm -rf "$tmp"
}

_extra_k9s() {
  local tmp; tmp="$(mktemp -d)"
  curl -fsSL "https://github.com/derailed/k9s/releases/latest/download/k9s_Linux_$1.tar.gz" \
    | tar -xz -C "$tmp" k9s
  _install_bin k9s "$tmp/k9s"
  rm -rf "$tmp"
}

_extra_helm() {
  local tag tmp
  tag="$(_gh_latest_tag helm/helm)"
  tmp="$(mktemp -d)"
  curl -fsSL "https://get.helm.sh/helm-$tag-linux-$1.tar.gz" | tar -xz -C "$tmp"
  _install_bin helm "$tmp/linux-$1/helm"
  rm -rf "$tmp"
}

_extra_kubeseal() {
  local tag tmp
  tag="$(_gh_latest_tag bitnami/sealed-secrets)"
  tmp="$(mktemp -d)"
  curl -fsSL "https://github.com/bitnami/sealed-secrets/releases/download/$tag/kubeseal-${tag#v}-linux-$1.tar.gz" \
    | tar -xz -C "$tmp" kubeseal
  _install_bin kubeseal "$tmp/kubeseal"
  rm -rf "$tmp"
}

_extra_argocd() {
  local tmp; tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/argocd" "https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-$1"
  _install_bin argocd "$tmp/argocd"
  rm -rf "$tmp"
}

step_extras() {
  [ "$DISTRO" = ubuntu ] || { info "nothing extra to install on $DISTRO"; return 0; }
  mkdir -p "$EXTRAS_BIN"
  local arch tool
  arch="$(_extras_arch)"
  for tool in fnm uv kubectl k9s helm kubeseal argocd; do
    if _have "$tool"; then
      info "$tool already installed"
    else
      info "installing $tool"
      "_extra_$tool" "$arch"
    fi
  done
  if ! _have bat && command -v batcat >/dev/null 2>&1; then
    ln -s "$(command -v batcat)" "$EXTRAS_BIN/bat"
    info "linked bat to batcat"
  fi
}
