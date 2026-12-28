# Interactive shell. Secrets and machine-specific exports go in ~/.zshrc.local.

### History
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt extended_history share_history hist_ignore_dups hist_ignore_space hist_reduce_blanks

### Behaviour
setopt auto_cd interactive_comments no_beep
# cd remembers folders: 'cd -' and Tab lists the recent ones.
setopt auto_pushd pushd_ignore_dups pushd_silent pushd_minus
WORDCHARS=${WORDCHARS//\/}      # Ctrl+W stops at /
export EDITOR=nvim
export MANPAGER='nvim +Man!'
export CMAKE_EXPORT_COMPILE_COMMANDS=ON   # compile flags for clangd in neovim

### Completion
mkdir -p ~/.cache/zsh
autoload -Uz compinit && compinit -d ~/.cache/zsh/zcompdump
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' list-colors ''

### Keys. Set explicitly: with EDITOR=nvim zsh would pick vi mode.
bindkey -e
bindkey '^[[H' beginning-of-line '^[[F' end-of-line '^[[3~' delete-char
bindkey '^[[1~' beginning-of-line '^[[4~' end-of-line       # inside tmux
bindkey '^[[1;5D' backward-word '^[[1;5C' forward-word
bindkey '^[[Z' reverse-menu-complete
# Ctrl+X Ctrl+E opens the current command in neovim.
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^X^E' edit-command-line
# Up and Down search history for what is already typed.
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search '^[[B' down-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search '^[OB' down-line-or-beginning-search

### Prompt: tiles with the folder (red after an error), git branch (* unstaged,
### + staged) and the time of the last command if it took 5 seconds or more.
autoload -Uz vcs_info add-zsh-hook
zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:git:*' check-for-changes true
zstyle ':vcs_info:git:*' unstagedstr '*'
zstyle ':vcs_info:git:*' stagedstr '+'
zstyle ':vcs_info:git:*' formats $' \ue0a0 %b%F{#99ffe4}%u%c '
zstyle ':vcs_info:git:*' actionformats $' \ue0a0 %b %F{#ff8080}%a%F{#99ffe4}%u%c '
setopt prompt_subst

timer_start() { cmd_start=$SECONDS }
prompt_info() {
	local t=$(( SECONDS - ${cmd_start:-$SECONDS} )) took=
	unset cmd_start
	(( t >= 3600 )) && took+="$(( t / 3600 ))h "
	(( t >= 60 )) && took+="$(( t / 60 % 60 ))m "
	(( t >= 5 )) && took+="$(( t % 60 ))s "
	vcs_info
	info=
	[[ -n $vcs_info_msg_0_$took ]] || return 0
	info="%K{#282828}%F{#a0a0a0}${vcs_info_msg_0_:- }%F{#e6b99d}$took"
}
add-zsh-hook preexec timer_start
add-zsh-hook precmd prompt_info
PROMPT=${SSH_CONNECTION:+'%K{#aca1cf}%F{#101010} %m '}'%(?.%K{#ffc799}.%K{#ff8080})%F{#101010} %1~ ${info}%k%f '

### Aliases
alias ls='eza --group-directories-first'
alias ll='eza -l --git --group-directories-first'
alias la='eza -la --git --group-directories-first'
alias vi=nvim vim=nvim neovim=nvim
alias t='tmux new-session -A -s main'   # open or return to the main session

# Run a program on one GPU: vk-amd ./app
vk-nvidia() { VK_DRIVER_FILES=/usr/share/vulkan/icd.d/nvidia_icd.json "$@" }
vk-amd()    { VK_DRIVER_FILES=/usr/share/vulkan/icd.d/radeon_icd.json "$@" }
vk-intel()  { VK_DRIVER_FILES=/usr/share/vulkan/icd.d/intel_icd.json "$@" }

### Tools
export BAT_THEME=ansi
export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
export FZF_DEFAULT_OPTS='--height 40% --layout reverse --info inline-right --no-separator --preview-window border-left
--color fg:#a0a0a0,fg+:#ffffff,bg:-1,bg+:#282828,gutter:-1,hl:#ffc799,hl+:#ffc799
--color prompt:#ffc799,pointer:#ffc799,marker:#99ffe4,info:#7e7e7e,border:#282828'
source /usr/share/fzf/key-bindings.zsh   # Ctrl+R history, Ctrl+T file, Alt+C folder
source /usr/share/fzf/completion.zsh
eval "$(zoxide init zsh)"

[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#5c5c5c'
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
# Must be loaded last.
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
ZSH_HIGHLIGHT_STYLES[command]='fg=#ffc799'
ZSH_HIGHLIGHT_STYLES[builtin]='fg=#ffc799'
ZSH_HIGHLIGHT_STYLES[alias]='fg=#ffc799'
ZSH_HIGHLIGHT_STYLES[function]='fg=#ffc799'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=#ffc799'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#ff8080'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#99ffe4'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#99ffe4'
ZSH_HIGHLIGHT_STYLES[path]='none'
