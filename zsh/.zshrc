fastfetch
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="powerlevel10k/powerlevel10k"

plugins=(git zsh-autosuggestions zsh-syntax-highlighting zsh-interactive-cd)

source $ZSH/oh-my-zsh.sh

[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

zmodload zsh/terminfo 2>/dev/null
smart-home() {
  if [[ -z $BUFFER ]]; then
    LBUFFER+='~/'
  else
    zle beginning-of-line
  fi
}
zle -N smart-home
if [[ -n ${terminfo[khome]} ]]; then
  bindkey "${terminfo[khome]}" smart-home
else
  bindkey '^[[H' smart-home
fi
export PATH="$HOME/.cargo/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
