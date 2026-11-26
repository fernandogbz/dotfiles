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
[[ -s "$HOMEBREW_PREFIX/opt/nvm/nvm.sh" ]] && source "$HOMEBREW_PREFIX/opt/nvm/nvm.sh"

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
