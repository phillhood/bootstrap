#!/usr/bin/env bash
# Step: clone the dotfiles and stow them. Needs git + stow (installed in step 10).

step_dotfiles() {
  local repo="$DOTFILES_REPO"
  local branch="$DOTFILES_BRANCH"
  local dest="$DOTFILES_DIR"
  if [ ! -d "$dest/.git" ]; then
    info "cloning dotfiles ($repo @ $branch)"
    mkdir -p "$(dirname "$dest")"
    git clone --branch "$branch" "$repo" "$dest"
  else
    info "dotfiles already present at $dest (skipping clone)"
  fi
  info "stowing dotfiles (make install)"
  make -C "$dest" install
}
