pantheon_setup_brew() {
  pantheon_prepare_setup_step 'Install Homebrew and bottom.'

  pantheon_log_info "Installing Homebrew (as ${PANTHEON_ALLOWED_USER})..."
  mkdir -p /home/linuxbrew/.linuxbrew
  chown -R "${PANTHEON_ALLOWED_USER}:${PANTHEON_ALLOWED_USER}" /home/linuxbrew

  sudo -u "${PANTHEON_ALLOWED_USER}" bash -c 'NONINTERACTIVE=1 bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'

  local brew_prefix
  brew_prefix=$(sudo -u "${PANTHEON_ALLOWED_USER}" bash -c '
		if [ -d ~/.linuxbrew ]; then
			echo "$HOME/.linuxbrew"
		elif [ -d /home/linuxbrew/.linuxbrew ]; then
			echo "/home/linuxbrew/.linuxbrew"
		fi
	')

  if [[ -n "$brew_prefix" ]]; then
    # Two entries. The preamble puts brew's bin last on the PATH of every
    # shell, non-interactive ones included (`ssh host '<cmd>'`, `bash -lc`),
    # which Ubuntu's ~/.bashrc returns from before reaching the entry below -
    # without it, a Docker credential helper installed with brew is missing
    # from every pull run over SSH. Last, so brew's copies of system tools
    # never shadow /usr/bin in scripts. The entry then puts brew first, and
    # sets the rest of its environment, for interactive shells.
    pantheon_register_bashrc_preamble 'Homebrew on the PATH of non-interactive shells too (ssh <cmd>, bash -lc)' \
      "case \":\$PATH:\" in *:${brew_prefix}/bin:*) ;; *) PATH=\"\$PATH:${brew_prefix}/bin\" ;; esac"
    pantheon_register_bashrc_entry 'Homebrew' "eval \"\$(${brew_prefix}/bin/brew shellenv)\""
    # 'brew shellenv' sets up completion for zsh only. In bash, brew's own
    # completion and every formula's (bottom's 'btm' included) sit in
    # etc/bash_completion.d, where Ubuntu's bash-completion never looks, so
    # source them as Homebrew's docs say. Appended, so it runs after Ubuntu's
    # ~/.bashrc has loaded bash-completion, whose helpers they use.
    pantheon_register_bashrc_entry 'Homebrew completions' \
      "for c in \"${brew_prefix}/etc/bash_completion.d/\"*; do [ -r \"\$c\" ] && . \"\$c\"; done; unset c"
    pantheon_log_success "Homebrew installed and configured for ${PANTHEON_ALLOWED_USER}."

    # No 'eval "$(brew shellenv)"' here: brew derives HOMEBREW_PREFIX from its
    # own path, every call below is absolute and runs through 'sudo -u', and
    # exported vars would die with this process anyway. The .bashrc entry above
    # is what puts brew on the user's PATH.
    # '--no-ask' because upstream made ask-mode the default for 'brew install':
    # it prompts for confirmation before downloading, and only skips the prompt
    # when there is no TTY. Setup runs on a console, so without this every
    # formula below stops and waits for a keypress.
    pantheon_log_info "Installing bottom via Homebrew..."
    sudo -u "${PANTHEON_ALLOWED_USER}" bash -c "${brew_prefix}/bin/brew install --no-ask bottom"
    pantheon_log_success "bottom installed via Homebrew for user ${PANTHEON_ALLOWED_USER}."
  else
    pantheon_log_error 'Homebrew installation failed.'
  fi
}

pantheon_setup_brew
