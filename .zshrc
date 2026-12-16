if [[ $zshrc_profile ]]; then zmodload zsh/zprof; fi
# extra completions - must be before `compinit`

fpath+=(/usr/share/zsh/site-functions ~/.config/dotfiles/zshcompl)
# ^ compinit to reload this (hence this first)
# ^ and optionally rm ~/.zcompdump

# for compdef in aliases
if autoload -Uz compinit
then
	# https://gist.github.com/ctechols/ca1035271ad134841284
	# On slow systems, checking the cached .zcompdump file to see if it must be
	# regenerated adds a noticable delay to zsh startup.  This little hack restricts
	# it to once a day.  It should be pasted into your own completion file.
	#
	# The globbing is a little complicated here:
	# - '#q' is an explicit glob qualifier that makes globbing work within zsh's [[ ]] construct.
	# - 'N' makes the glob pattern evaluate to nothing when it doesn't match (rather than throw a globbing error)
	# - '.' matches "regular files"
	# - 'mh+24' matches files (or directories or whatever) that are older than 24 hours.
	autoload -Uz compinit
	if [[ -n $ZDOTDIR/.zcompdump(#qN.mh+24) ]]
	then
		compinit
	else
		# -C: create dump file only if one doesn't exist
		compinit -C
	fi
fi

# usually not loaded until first completion - brings in menuselect (man zshmodules)
zmodload zsh/complist

# Run `zsh-newuser-install [-f]` to reset settings

# -------------------------------------------------------------------------------------
# The following lines were added by compinstall

# man zshmodules, /zstyle/
# man zshcompsys, /standard (styles|tags)/
zstyle ':completion:*' auto-description '%d'
zstyle ':completion::complete:*' cache-path ~/.zshcache
zstyle ':completion:*' completer _oldlist _complete _ignored _match _prefix
zstyle ':completion:*' expand prefix
zstyle ':completion:*' file-sort modification
zstyle ':completion:*' list-dirs-first true
zstyle ':completion:*' group-name ''
zstyle ':completion:*:scp:*' group-order files all-files hosts-domain hosts-host hosts-ipaddr
zstyle ':completion:*:ssh:*' group-order hosts-domain hosts-host hosts-ipaddr
zstyle ':completion:*:ssh:*' group-order hosts-domain hosts-host hosts-ipaddr
zstyle ':completion:*:scp:*' group-order files all-files hosts-domain hosts-host hosts-ipaddr
#zstyle ':completion:*' hosts off
zstyle ':completion:*' ignore-parents parent pwd .. directory
zstyle ':completion:*' insert-unambiguous true
# man zshmodules, /Colored completion listings/
#zstyle ':completion:*' list-colors ''
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' list-prompt '%SAt %p: Hit TAB for more, or the character to insert%s'
zstyle ':completion:*' list-suffixes true
# normal filter, then try partial word expansion, then case change - man zshcompwid, /COMPLETION MATCHING CONTROL/
zstyle ':completion:*' matcher-list '' 'r:|[._-]=* r:|=*' 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' match-original both
zstyle ':completion:*' max-errors 0 not-numeric
zstyle ':completion:*' menu select=1
zstyle ':completion:*' old-list always
zstyle ':completion:*' original true
zstyle ':completion:*' preserve-prefix '//[^/]##/'
zstyle ':completion:*' prompt '(%e errors found)'
zstyle ':completion:*' select-prompt '%SScrolling active: current selection at %p%s'
zstyle ':completion:*' squeeze-slashes true
zstyle ':completion:*:ssh:*' tag-order 'hosts:-host hosts:-domain:domain hosts:-ipaddr"IP\ Address *'
zstyle ':completion:*:ssh:*' tag-order 'hosts:-host hosts:-domain:domain hosts:-ipaddr"IP\ Address *'
zstyle ':completion:*:scp:*' tag-order files 'hosts:-host hosts:-domain:domain hosts:-ipaddr"IP\ Address *'
zstyle ':completion:*:scp:*' tag-order files 'hosts:-host hosts:-domain:domain hosts:-ipaddr"IP\ Address *'
zstyle ':completion::complete:*' use-cache 1
zstyle ':completion::complete:*' use-cache on
zstyle ':completion:*' verbose true
zstyle :compinstall filename '/home/rob/.zshrc'

# End of lines added by compinstall

# man pages
zstyle ':completion:*:manuals' separate-sections true
zstyle ':completion:*:manuals.*' insert-sections true

# manual (https://thevaluable.dev/zsh-completion-guide-examples/ & https://github.com/grml/grml-etc-core/blob/master/etc/zsh/zshrc)
zstyle ':completion:*:messages' format '%F{blue}(%d)%f'
zstyle ':completion:*:warnings' format '%F{red}! no matches (for %d)%f'
zstyle ':completion:*:descriptions' format '%F{green}completing %d%f'
zstyle ':completion:*:corrections' format "%F{red}%d%f (%F{blue}errors %e%f)"

# automatically complete 'cd -<tab>' with menu
zstyle ':completion:*:*:cd:*:directory-stack' menu yes select

# insert all expansions for expand completer
zstyle ':completion:*:expand:*' tag-order all-expansions
zstyle ':completion:*:history-words' list false

# activate menu
zstyle ':completion:*:history-words' menu yes

# ignore duplicate entries
zstyle ':completion:*:history-words' remove-all-dups yes
zstyle ':completion:*:history-words' stop yes

# separate matches into groups
zstyle ':completion:*:matches' group 'yes'

# if there are more than 5 options allow selecting from a menu
zstyle ':completion:*' menu select=5
# see also setopt no_auto_menu

# describe options in full
zstyle ':completion:*:options' description 'yes'

# offer indexes before parameters in subscripts
zstyle ':completion:*:*:-subscript-:*' tag-order indexes parameters

# slow (for commands), so disable
zstyle ':completion:*:-command-:*:' verbose false

# Ignore completion functions for commands you don't have:
zstyle ':completion::(^approximate*):*:functions' ignored-patterns '_*'

# -------------------------------------------------------------------------------------
# Cursor shaping

zshrc_cursor_block(){
	# use $terminfo[smkx or whatever]
	printf '\x1b[2 q'
}
zshrc_cursor_bar(){
	printf '\x1b[6 q'
}
zshrc_disable_cursorshaping_etc(){
	zle -D zle-keymap-select
	unset -f zle-keymap-select
	zshrc_cursor_block(){
	}
	zshrc_cursor_bar(){
	}

	preexec(){}
	chpwd(){}
}

# on keymap select, change shape
zle-keymap-select(){
	if [[ $KEYMAP = vicmd ]]
	then zshrc_cursor_block
	elif [[ $KEYMAP = main ]] || [[ $KEYMAP = viins ]] || [[ $KEYMAP = '' ]]
	then zshrc_cursor_bar
	fi
}

# on init, start as bar
zle-line-init(){
	zshrc_cursor_bar
}

# register widgets:
zle -N zle-keymap-select
zle -N zle-line-init

preexec(){
	# :h terminal-osc7
	printf '\x1b]133;A\x1b\\'

	zshrc_cursor_block
}

chpwd(){
	[[ -t 2 ]] && {
		[[ -z "$HOST" ]] && HOST=$(hostname 2>/dev/null || echo "?")
		printf '\033]7;file://%s%s\033\\' "$HOST" "$PWD" >&2
	}
}
# or `add-zsh-hook chpwd cd_hook_fn`

# -------------------------------------------------------------------------------------
# vi text-objects (https://thevaluable.dev/zsh-install-configure-mouseless/)

autoload -Uz select-bracketed select-quoted
zle -N select-quoted
zle -N select-bracketed
for km in viopp visual; do
  bindkey -M $km -- '-' vi-up-line-or-history
  for c in {a,i}${(s..)^:-\'\"\`\|,./:;=+@}; do
    bindkey -M $km $c select-quoted
  done
  for c in {a,i}${(s..)^:-'()[]{}<>bB'}; do
    bindkey -M $km $c select-bracketed
  done
done

# -------------------------------------------------------------------------------------
# vi surround (https://thevaluable.dev/zsh-install-configure-mouseless/)

autoload -Uz surround
zle -N delete-surround surround
zle -N add-surround surround
zle -N change-surround surround
bindkey -M vicmd cs change-surround
bindkey -M vicmd ds delete-surround
bindkey -M vicmd ys add-surround
bindkey -M visual S add-surround

# -------------------------------------------------------------------------------------
# arg jumping

_arg_bounds() {
  local -a words=( ${(z)BUFFER} )
  local w rest before
  local -i pos=0
  starts=()
  for w in $words; do
    [[ -z $w ]] && continue
    rest=${BUFFER:$pos}
    before=${rest%%"$w"*}
    starts+=$(( pos + ${#before} ))
    pos=$(( pos + ${#before} + ${#w} ))
  done
}

next-arg() {
  local -a starts; _arg_bounds
  local -i s n=${NUMERIC:-1}
  while (( n-- > 0 )); do
    local -i found=0
    for s in $starts; do
      if (( s > CURSOR )); then CURSOR=$s; found=1; break; fi
    done
    (( found )) || { CURSOR=$#BUFFER; return; }
  done
}

prev-arg() {
  local -a starts; _arg_bounds
  local -i s target n=${NUMERIC:-1}
  while (( n-- > 0 )); do
    target=0
    for s in $starts; do
      (( s < CURSOR )) && target=$s
    done
    CURSOR=$target
    (( CURSOR == 0 )) && return
  done
}

zle -N next-arg
zle -N prev-arg
bindkey -M vicmd L next-arg
bindkey -M vicmd H prev-arg

# -------------------------------------------------------------------------------------
# Completion with status

zle -C complete_with_status complete-word complete-with-status

bindkey '\t' complete_with_status

cmd=$(zle -l | grep '^expand-or-complete ' | cut -d' ' -f4)

# -R: status removed when widget returns, -M: status kept
eval "
complete-with-status(){
	zle -R '...'
	$cmd
}
"

unset cmd

# -------------------------------------------------------------------------------------
# Completion (manual)

compdef mkcd=mkdir
compdef rg=grep

# -------------------------------------------------------------------------------------
# Enable colours

autoload colors && colors

# -------------------------------------------------------------------------------------
#  Useful mods

# auto-quote urls
#autoload -U url-quote-magic
#zle -N self-insert url-quote-magic

#autoload -U predict-on
#zle -N predict-on
#zle -N predict-off
#bindkey -M viins "^Xp" predict-on
#bindkey -M viins "^XP" predict-off

# -------------------------------------------------------------------------------------
# Options (man zshoptions)

# _:s are optional
setopt append_history
setopt auto_pushd
setopt bsd_echo # no auto echo -e
setopt list_rows_first # completion menu is row-then-col
setopt list_packed # columns don't have to be same-width

setopt interactive_comments # allow comments even in interactive shells

unsetopt extended_glob # don't want ^ expanding
unsetopt hist_beep
unsetopt beep
unsetopt correct_all
unsetopt nomatch # no-matches aren't errors

setopt hist_expire_dups_first
setopt hist_find_no_dups
setopt hist_ignore_all_dups
setopt hist_ignore_dups
setopt hist_ignore_space
setopt hist_no_functions
setopt hist_reduce_blanks
setopt hist_save_no_dups
#setopt hist_verify - show ! on <CR>

setopt extended_history # record finish timestamps too - needs inc_append_history_time
#setopt inc_append_history # add new lines to history as soon as they're executed
setopt inc_append_history_time # save history when a command finishes, so we can record the time
#setopt share_history # import new commands from the history file straight away

unsetopt share_history

# -------------------------------------------------------------------------------------
# History

#function _zshrc_history_hook() {
#  local exit_code=$?
#  if [[ $exit_code -ne 0 ]]; then
#    # -s: save to history
#    # -r: raw, i.e. no backslash-esc
#    print -sr "# [exit:$exit_code] $(fc -l -n -1)"
#  fi
#}
#
#autoload -Uz add-zsh-hook
#add-zsh-hook precmd _zshrc_history_hook

# -------------------------------------------------------------------------------------
# Environment

HISTIGNORE="ls:exit:clear:logout"
HISTTIMEFORMAT="[%Y-%m-%d - %H:%M:%S] "
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000

#WORDCHARS='*?_-.[]~\!#$%^(){}<>|`@#$%^*()+:?'
WORDCHARS='*?~\!#$%^()[]{}<>|`@:'

# -------------------------------------------------------------------------------------
# Bindings

bindkey -v
bindkey -M vicmd 'k' history-beginning-search-backward
bindkey -M vicmd 'j' history-beginning-search-forward

bindkey -M vicmd 'gj' down-line-or-history
bindkey -M vicmd 'gk' up-line-or-history

# bindkey -M vicmd -s Y 'y$'
bindkey -M vicmd Y vi-yank-eol

bindkey '^R' history-incremental-pattern-search-backward
# history-incremental-search-backward

autoload edit-command-line
zle -N edit-command-line
bindkey -M vicmd V edit-command-line
bindkey -M vicmd v visual-mode

# menu
# \e[Z == <S-Tab>
bindkey -M menuselect '\e[Z' vi-backward-char

bindkey -M menuselect 'h' vi-backward-char
bindkey -M menuselect 'k' vi-up-line-or-history
bindkey -M menuselect 'j' vi-down-line-or-history
bindkey -M menuselect 'l' vi-forward-char
bindkey -M menuselect '\e' accept-line
bindkey -M menuselect 'm' accept-and-hold

# menu group
bindkey -M menuselect '{' vi-backward-blank-word
bindkey -M menuselect '}' vi-forward-blank-word

# for more widgets, see https://github.com/zsh-users/zsh/tree/master/Functions/Zle or <Esc>:where-is/:describe-key-briefly
# for interactive state, <Esc>:_complete_help

# -------------------------------------------------------------------------------------
# Aliases

alias history-timestamp='history -i'

# -------------------------------------------------------------------------------------
# Watches

MAILCHECK=600
MAIL=/var/spool/mail/mail

# login/out
#LOGCHECK=600
#watch=(all)

# -------------------------------------------------------------------------------------
# Prompt

# man zshmisc(1)
# ? - last exit
# <n>j - at least N jobs
# ! - privileges
# # - uid 0
# %B/b - bold
# %F/f - colour
# %{...%} - exclude '...' from width calculation
# double quote - \<eol> is stripped
# prompt_subst - expand $SSH_CONNECTION

VIRTUAL_ENV_DISABLE_PROMPT=1

PS1="
%B%m%b \
\${VIRTUAL_ENV:+<\${VIRTUAL_ENV_PROMPT:-\${VIRTUAL_ENV##*/}}> }\
\${PYENV_ROOT:+<pyenv> }\
%(?..%F{red}%??%f )\
%(1j.%F{yellow}%j&%f .)\
%(!.%F{red}.%F{green})%B%#\${SSH_CONNECTION:+%#}%b%f "

setopt prompt_subst

zshrc_ps1_nohost(){
	PS1="$(echo "$PS1" | sed 's;%B%m%b ;;')"
}

source_if_exists(){
	if test -e "$1"
	then source "$1"
	fi
}

source_if_exists \
	~/.config/dotfiles/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
	# git://github.com/zsh-users/zsh-syntax-highlighting

source_if_exists \
	~/.config/dotfiles/zsh-autosuggestions/zsh-autosuggestions.zsh \
	# git://github.com/zsh-users/zsh-autosuggestions

unset -f source_if_exists
if [[ $zshrc_profile ]]; then zprof; fi

# -------------------------------------------------------------------------------------
# jj, uv, etc

type jj >/dev/null && . <(COMPLETE=zsh jj)

type uv >/dev/null && . <(uv generate-shell-completion zsh)

type rustup >/dev/null && . <(rustup completions zsh)

# -------------------------------------------------------------------------------------
# deno
if [[ ":$FPATH:" != *":/Users/rpilling/.zsh/completions:"* ]]; then export FPATH="/Users/rpilling/.zsh/completions:$FPATH"; fi
