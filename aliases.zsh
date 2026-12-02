# Shortcuts
alias copyssh="pbcopy < $HOME/.ssh/id_ed25519.pub"
alias reloadshell="source $HOME/.zshrc"
alias flushdns="dscacheutil -flushcache && sudo killall -HUP mDNSResponder"
alias ll="eza -Ahlo --color --group-directories-first"
alias llo="/opt/homebrew/opt/coreutils/libexec/gnubin/ls -AhlFo --color --group-directories-first"
alias phpstorm='open -a /Applications/PhpStorm.app "`pwd`"'
alias shrug="echo '¯\_(ツ)_/¯' | pbcopy"
alias c="clear"

# Python
alias python="python3"
alias pip="pip3"

# Directories
alias dotfiles="cd $DOTFILES"
alias library="cd $HOME/Library"
alias as="cd $HOME/archisquad"

# Laravel
alias a="php artisan"
alias fresh="php artisan migrate:fresh --seed"
alias seed="php artisan db:seed"
alias pu='vendor/bin/phpunit'
alias xpu='XDEBUG_MODE=coverage vendor/bin/phpunit'

# PHP
alias cfresh="rm -rf vendor/ composer.lock && composer i"
alias composer="php -d memory_limit=-1 /opt/homebrew/bin/composer"

# JS
alias nfresh="rm -rf node_modules/ package-lock.json && npm install"
alias watch="npm run watch"

# Docker
alias docker-composer="docker compose"

# Git
alias gst="git status"
alias gb="git branch"
alias gl="git log --oneline --decorate --color"
alias amend="git add . && git commit --amend --no-edit"
alias gcn="git commit --no-verify -m"
alias diff="git diff"
alias force="git push --force"
alias nuke="git clean -df && git reset --hard"
alias clean="git clean -fd"
alias pop="git stash pop"
alias pull="git pull"
alias push="git push"
alias resolve="git add . && git commit --no-edit"
alias stash="git stash -u"
alias unstage="git restore --staged ."
alias wip="commit wip"
alias b="git branch --show-current | pbcopy"

# Redis
alias flush-redis="redis-cli FLUSHALL"

# VSCode
alias code='open -a "/Applications/Visual Studio Code.app" "`pwd`"'
alias code-insiders='open -a "/Applications/Visual Studio Code - Insiders.app" "`pwd`"'

# 1Password service accounts
alias opa="_op_sa ALOKAI Agentic"
alias opp="_op_sa PRIV Agentic"

# Agent session analysis
alias rungraph='RUNGRAPH_CLAUDE_PROJECTS=$HOME/.ccs/shared/context-groups/mg/projects pnpm dlx rungraph'
# single quotes: the token is read from 1Password on each call, not at shell startup
alias backpass='CLAUDE_CODE_EXECUTABLE=$HOME/.local/bin/claude CLAUDE_CONFIG_DIR=$HOME/.ccs/shared/context-groups/mg CLAUDE_CODE_OAUTH_TOKEN="$(op read --account my.1password.com "op://BNM/m77u5sdycpnrfppawnrg7c6hju/notesPlain")" command backpass --analysis-agent claude --analysis-model claude-sonnet-5-5 --analysis-effort medium --synthesis-agent claude --synthesis-model claude-opus-5-5 --synthesis-effort high'

# Better versions of some unix utilities
alias cat='bat'
alias ls='eza'
