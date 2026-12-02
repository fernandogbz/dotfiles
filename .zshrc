# ~/.zshrc -> ~/dotfiles/.zshrc
export DOTFILES="$HOME/dotfiles"
export PROJECTS="$HOME/Documents/Programming/Projects"
export ZSH="$HOME/.oh-my-zsh"

# Historial
HISTFILE="$HOME/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_DUPS

# PATH
typeset -U path
path=("$HOME/.local/bin" "$HOME/.bun/bin" $path)

# Node (nvm instalado con Homebrew)
export NVM_DIR="$HOME/.nvm"
_dotfiles_brew_prefix="${HOMEBREW_PREFIX:-}"
if [[ -z "$_dotfiles_brew_prefix" ]] && command -v brew >/dev/null 2>&1; then
  _dotfiles_brew_prefix="$(command brew --prefix 2>/dev/null)" || _dotfiles_brew_prefix=
fi
if [[ -n "$_dotfiles_brew_prefix" && -s "$_dotfiles_brew_prefix/opt/nvm/nvm.sh" ]]; then
  source "$_dotfiles_brew_prefix/opt/nvm/nvm.sh"
fi
unset _dotfiles_brew_prefix

# oh-my-zsh
plugins=(git)
[[ -f "$ZSH/oh-my-zsh.sh" ]] && source "$ZSH/oh-my-zsh.sh"

# Aliases
alias zshconfig='code "$DOTFILES"'
alias reload='source ~/.zshrc'
alias pj='cd "$PROJECTS" && ls'
alias up='brew update && brew upgrade && brew cleanup'

mg() { mkdir -p "$1" && cd "$1"; }
cdl() { cd "$1" && ls; }
