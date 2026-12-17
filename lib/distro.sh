#!/usr/bin/env bash
# Distro detection + package-manager dispatch. Sourced after common.sh.
# Each supported distro is one case arm in detect_distro, pkg_prepare and pkg_install.

# Sets global DISTRO (arch | ubuntu) from /etc/os-release. Ubuntu derivatives
# (ID_LIKE contains ubuntu) count as ubuntu. Dies on anything else.
detect_distro() {
  [ -r /etc/os-release ] || die "/etc/os-release not found; cannot detect distro"
  local id like
  # shellcheck disable=SC1091  # /etc/os-release is data, not a tracked source file
  id="$(. /etc/os-release && printf '%s' "${ID:-}")"
  # shellcheck disable=SC1091
  like="$(. /etc/os-release && printf '%s' "${ID_LIKE:-}")"
  case "$id" in
    arch) DISTRO=arch ;;
    ubuntu) DISTRO=ubuntu ;;
    *)
      case " $like " in
        *" ubuntu "*) DISTRO=ubuntu ;;
        *) die "unsupported distro: '$id' (arch and ubuntu are implemented)" ;;
      esac
      ;;
  esac
}

# Ensure an AUR helper (yay) exists. Arch-only. Idempotent.
ensure_aur_helper() {
  command -v yay >/dev/null 2>&1 && return 0
  info "installing build prerequisites (base-devel, git)"
  sudo pacman -S --needed --noconfirm base-devel git
  info "installing yay (AUR helper)"
  local tmp; tmp="$(mktemp -d)"
  git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
  ( cd "$tmp/yay-bin" && makepkg -si --noconfirm )
  rm -rf "$tmp"
}

_apt_install() {
  sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@"
}

# Make the package manager ready: yay on Arch; on Ubuntu a fresh apt index plus
# what step_extras downloads with (curl, certificates, unzip, tar).
pkg_prepare() {
  case "$DISTRO" in
    arch) ensure_aur_helper ;;
    ubuntu)
      sudo apt-get update
      _apt_install ca-certificates curl unzip tar
      ;;
    *) die "pkg_prepare: unsupported distro: ${DISTRO:-unset}" ;;
  esac
}

# Prints the Ubuntu package for an Arch package name, or nothing when apt does
# not carry it (step_extras installs those).
ubuntu_package_name() {
  case "$1" in
    go) echo golang-go ;;
    docker) echo docker.io ;;
    docker-compose) echo docker-compose-v2 ;;
    fnm|uv|kubectl|k9s|helm|kubeseal|argocd) ;;
    *) echo "$1" ;;
  esac
}

# Install packages, given by their Arch names, via the distro's manager. Idempotent.
pkg_install() {
  [ "$#" -gt 0 ] || return 0
  case "$DISTRO" in
    arch) yay -S --needed --noconfirm "$@" ;;
    ubuntu)
      local p name names=()
      for p in "$@"; do
        name="$(ubuntu_package_name "$p")"
        [ -n "$name" ] && names+=("$name")
      done
      [ "${#names[@]}" -gt 0 ] || return 0
      _apt_install "${names[@]}"
      ;;
    *) die "pkg_install: unsupported distro: ${DISTRO:-unset}" ;;
  esac
}
