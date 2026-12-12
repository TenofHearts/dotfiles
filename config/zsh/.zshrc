# Load machine-specific settings before tmux, including in non-login shells.
if [[ -r "$HOME/.zprofile.local" ]]; then
    source "$HOME/.zprofile.local"
fi

# Find Homebrew before initializing prompts and development tools.
if ! command -v brew >/dev/null 2>&1; then
    for _brew in /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew"; do
        if [ -x "$_brew" ]; then
            eval "$("$_brew" shellenv)"
            break
        fi
    done
    unset _brew
fi
if command -v brew >/dev/null 2>&1; then
    eval "$(brew shellenv)"
    for _tool_bin in "$HOMEBREW_PREFIX/opt/python/libexec/bin" "$HOMEBREW_PREFIX/opt/rustup/bin"; do
        [ ! -d "$_tool_bin" ] || export PATH="$_tool_bin:$PATH"
    done
    unset _tool_bin
fi

# Start before expensive shell setup. Reuse the main session in interactive terminals. Set TMUX_AUTOSTART=0 to skip.
if [[ -o interactive && -t 0 && -t 1 && -z "$TMUX" &&
      "$TERM_PROGRAM" != vscode && "${TMUX_AUTOSTART:-1}" != 0 &&
      -n "$TERM" && "$TERM" != dumb ]] && command -v tmux >/dev/null 2>&1; then
    # Keep the outer shell: after detach/exit, finish loading this file.
    tmux new-session -A -s main
fi

# User configuration and path setup
# Get current user info for robust path handling
USER_NAME="${USER:-$(whoami)}"
USER_HOME="${HOME:-/home/$USER}"

# Validate user home directory exists
if [[ ! -d "$USER_HOME" ]]; then
    echo "Warning: User home directory $USER_HOME does not exist"
fi

# Set up the prompt

autoload -Uz promptinit
promptinit
prompt adam1

setopt histignorealldups sharehistory

# Use emacs keybindings even if our EDITOR is set to vi
bindkey -e

# Keep 1000 lines of history within the shell and save it to ~/.zsh_history:
HISTSIZE=1000
SAVEHIST=1000
HISTFILE=~/.zsh_history

# Use modern completion system
zstyle ':completion:*' auto-description 'specify: %d'
zstyle ':completion:*' completer _expand _complete _correct _approximate
zstyle ':completion:*' format 'Completing %d'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' menu select=2
if command -v dircolors >/dev/null 2>&1; then
    eval "$(dircolors -b)"
fi
zstyle ':completion:*:default' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' list-colors ''
zstyle ':completion:*' list-prompt %SAt %p: Hit TAB for more, or the character to insert%s
zstyle ':completion:*' matcher-list '' 'm:{a-z}={A-Z}' 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=* l:|=*'
zstyle ':completion:*' menu select=long
zstyle ':completion:*' select-prompt %SScrolling active: current selection at %p%s
zstyle ':completion:*' use-compctl false
zstyle ':completion:*' verbose true

zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#)*=0=01;31'
zstyle ':completion:*:kill:*' command 'ps -u $USER -o pid,%cpu,tty,cputime,cmd'

# some more ls aliases
alias ll='ls -lAh --color=auto'
alias la='ls -Al'
alias l='ls -CF'
alias cls='clear'

# Shared Codex preferences; ~/.codex/config.toml stays machine-local.
unalias cx 2>/dev/null || true
cx() {
    command python3 "$HOME/.codex/cx.py" "$@"
}

# Apply shared OpenCode settings to a private server for this invocation.
alias oc='OPENCODE_CONFIG_CONTENT="$(cat ~/.config/opencode/dotfiles.config.json)" opencode --standalone'

# some aliases added by me
alias ga='git add'
alias gc='git commit'
alias gca='git commit -a'
alias gpu='git push'
alias gpl='git pull'
alias glg='git log --graph --decorate'

# Add miniconda to PATH if it exists
MINICONDA_PATH="$USER_HOME/miniconda3/bin"
if [[ -d "$MINICONDA_PATH" ]]; then
    export PATH=$PATH:$MINICONDA_PATH
fi

alias cact='conda activate'
alias cdac='conda deactivate'

# Add local bin to PATH if it exists
LOCAL_BIN_PATH="$USER_HOME/.local/bin"
if [[ -d "$LOCAL_BIN_PATH" ]]; then
    export PATH=$PATH:$LOCAL_BIN_PATH
fi

_dotfiles_root="${${(%):-%N}:A:h:h:h}"
_dotfiles_theme="$HOME/.config/oh-my-posh/theme.omp.json"
[[ -r "$_dotfiles_theme" ]] || _dotfiles_theme="$_dotfiles_root/config/oh-my-posh/theme.omp.json"
if command -v oh-my-posh >/dev/null && [[ -r "$_dotfiles_theme" ]]; then
    eval "$(oh-my-posh init zsh --config "$_dotfiles_theme")"
fi
unset _dotfiles_theme

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
if [ -x "$HOME/miniconda3/bin/conda" ]; then
    __conda_setup="$( "$USER_HOME/miniconda3/bin/conda" shell.zsh hook 2> /dev/null )"
    if [ $? -eq 0 ]; then
        eval "$__conda_setup"
    else
        if [ -f "$USER_HOME/miniconda3/etc/profile.d/conda.sh" ]; then
            . "$USER_HOME/miniconda3/etc/profile.d/conda.sh"
        else
            export PATH="$USER_HOME/miniconda3/bin:$PATH"
        fi
    fi
    unset __conda_setup
fi
# <<< conda initialize <<<

# Load zoxide with j as the jump command.
if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init zsh --cmd j)"
fi

export PATH="$HOME/.rbenv/bin:$PATH"
if command -v rbenv >/dev/null 2>&1; then
    eval "$(rbenv init - zsh)"
    FPATH="$(rbenv root)/completions":"$FPATH"
fi

# Initialize completion once, after language managers have added their paths.
autoload -Uz compinit
compinit

# Load zsh plugins if available
ZSH_AUTOSUGGESTIONS="$USER_HOME/.zsh/zsh-autosuggestions/zsh-autosuggestions.zsh"
ZSH_HIGHLIGHTING="$USER_HOME/.zsh/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

if [[ -n "$HOMEBREW_PREFIX" ]]; then
    [[ -f "$ZSH_AUTOSUGGESTIONS" ]] || ZSH_AUTOSUGGESTIONS="$HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
    [[ -f "$ZSH_HIGHLIGHTING" ]] || ZSH_HIGHLIGHTING="$HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
fi

# Also recognize distro-packaged plugins without depending on a package manager.
for _plugin in /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh; do
    [[ -f "$ZSH_AUTOSUGGESTIONS" ]] || ZSH_AUTOSUGGESTIONS="$_plugin"
done
for _plugin in /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
    [[ -f "$ZSH_HIGHLIGHTING" ]] || ZSH_HIGHLIGHTING="$_plugin"
done
unset _plugin

[[ -f "$ZSH_AUTOSUGGESTIONS" ]] && source "$ZSH_AUTOSUGGESTIONS"
[[ -f "$ZSH_HIGHLIGHTING" ]] && source "$ZSH_HIGHLIGHTING"

if (( ${+ZSH_HIGHLIGHT_STYLES} )); then
    ZSH_HIGHLIGHT_STYLES[builtin]='fg=114'
    ZSH_HIGHLIGHT_STYLES[command]='fg=114'
    ZSH_HIGHLIGHT_STYLES[path]='fg=182'
    ZSH_HIGHLIGHT_STYLES[alias]='fg=114'
    ZSH_HIGHLIGHT_STYLES[function]='fg=067'
    ZSH_HIGHLIGHT_STYLES[precommand]='fg=035, bold'
fi

# setopt autocd
# setopt correct

# export PATH="$USER_HOME/.elan/bin:$PATH"

# Display welcome message if fortune and cowsay are available
if command -v fortune > /dev/null && command -v cowsay > /dev/null; then
		# export COWPATH="$USER_HOME/.config/cowsay:$COWPATH"
		COWSAY_FILE="$USER_HOME/.config/cowsay/stegosaurus_and_cat.cow"
        [[ -r "$COWSAY_FILE" ]] || COWSAY_FILE="$_dotfiles_root/config/cowsay/stegosaurus_and_cat.cow"
		if command -v lolcat > /dev/null; then
				[[ -f "$COWSAY_FILE" ]] && fortune | cowsay -f "$COWSAY_FILE" | lolcat
		else
    		[[ -f "$COWSAY_FILE" ]] && fortune | cowsay -f "$COWSAY_FILE"
		fi
fi

UV_HOME="$USER_HOME/.local/bin"
if command -v uv >/dev/null 2>&1 && command -v uvx >/dev/null 2>&1; then
    eval "$(uv generate-shell-completion zsh)"
    eval "$(uvx --generate-shell-completion zsh)"
    function uvac() {
        if [[ -d ".venv" ]]; then
            source .venv/bin/activate
        else
            echo "\033[0;31mNo .venv directory found in the current path.\033[0m"
        fi
    }
    function uvi() {
        local had_main_py=0
        [[ -f "main.py" ]] && had_main_py=1
        uv init --no-readme --vcs none "$@"
        [[ $had_main_py -eq 0 && -f "main.py" ]] && rm main.py
    }

    alias uva="uv add"
    alias uvr="uv run"
fi

export VIRTUAL_ENV_DISABLE_PROMPT=1

# GEM_HOME="$USER_HOME/.gem"
# if [[ -d "$GEM_HOME" ]]; then
#     export GEM_HOME="$USER_HOME/.gem"
#     export PATH="$USER_HOME/.gem/bin:$PATH"
# fi

# fnm
FNM_PATH="$USER_HOME/.local/share/fnm"
if ! command -v fnm >/dev/null 2>&1 && [ -d "$FNM_PATH" ]; then
  export PATH="$FNM_PATH:$PATH"
fi
if command -v fnm >/dev/null 2>&1; then
    eval "$(fnm env --use-on-cd --shell zsh)"
fi

# >>> vscode python
# version: 0.1.1
if [ -z "$VSCODE_PYTHON_AUTOACTIVATE_GUARD" ]; then
    export VSCODE_PYTHON_AUTOACTIVATE_GUARD=1
    if [ -n "$VSCODE_PYTHON_ZSH_ACTIVATE" ] && [ "$TERM_PROGRAM" = "vscode" ]; then
        eval "$VSCODE_PYTHON_ZSH_ACTIVATE" || true
    fi
fi
# <<< vscode python

CARGO_PATH="$USER_HOME/.cargo"
[ ! -r "$CARGO_PATH/env" ] || . "$CARGO_PATH/env"
if command -v cargo >/dev/null 2>&1; then
		alias cg=cargo
		alias cgi="cargo init --vcs none"
		alias cgn="cargo new --vcs none"
		alias cgb="cargo build"
		alias cgbr="cargo build --release"
		alias cgr="cargo run"
		alias cgrr="cargo run --release"
		alias cga="cargo add"
fi

unset _dotfiles_root

# CachyOS packages the SDL FreeRDP client under its versioned name.
if [[ -r "${XDG_CONFIG_HOME:-$HOME/.config}/freerdp/rdp.zsh" ]]; then
    export RDP_BIN="${RDP_BIN:-sdl-freerdp3}"
    source "${XDG_CONFIG_HOME:-$HOME/.config}/freerdp/rdp.zsh"
fi

# Machine-specific overrides run last. Keep these files outside the repository.
[ ! -r "$HOME/.zshrc.local" ] || . "$HOME/.zshrc.local"
