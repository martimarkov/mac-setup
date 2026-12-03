#!/bin/sh
# Claude Code status line

input=$(cat)

# Hand the same data to abtop (abtop --setup) so it can show rate limits. It prints
# nothing and its python3 start-up is slow, so run it in the background.
if [ -x "$HOME/.claude/abtop-statusline.sh" ]; then
    (printf '%s\n' "$input" | "$HOME/.claude/abtop-statusline.sh") >/dev/null 2>&1 &
fi

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
model_id=$(echo "$input" | jq -r '.model.id // empty')
model=$(echo "$input" | jq -r '.model.display_name // empty')
remaining=$(echo "$input" | jq -r '.context_window.remaining_percentage // empty')
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // empty')
effort=$(echo "$input" | jq -r '.effort.level // empty')
thinking=$(echo "$input" | jq -r '.thinking.enabled // empty')
lines_added=$(echo "$input" | jq -r '.total_lines_added // empty')
lines_removed=$(echo "$input" | jq -r '.total_lines_removed // empty')
rl_5h=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
rl_7d=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')

# Directory: show ~ for HOME prefix
if [ -n "$cwd" ]; then
    home="$HOME"
    case "$cwd" in
        "$home") display_dir="~" ;;
        "$home"/*) display_dir="~${cwd#$home}" ;;
        *) display_dir="$cwd" ;;
    esac
else
    display_dir="$(pwd)"
fi

# Git branch
git_branch=""
if git -C "${cwd:-$(pwd)}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git_branch=$(git -C "${cwd:-$(pwd)}" symbolic-ref --short HEAD 2>/dev/null \
        || git -C "${cwd:-$(pwd)}" rev-parse --short HEAD 2>/dev/null)
fi

# Model icon
case "$model_id" in
    *opus*)  icon="◆" ;;
    *haiku*) icon="·" ;;
    *)       icon="◇" ;;
esac

# Context bar (10 segments, green/yellow/red)
ctx_bar=""
if [ -n "$remaining" ]; then
    used=$((100 - remaining))
    filled=$((used / 10))
    empty=$((10 - filled))
    bar=""
    i=0
    while [ $i -lt $filled ]; do bar="${bar}▓"; i=$((i+1)); done
    i=0
    while [ $i -lt $empty ]; do bar="${bar}░"; i=$((i+1)); done
    if [ "$used" -ge 80 ]; then
        color="\033[31m"   # red
    elif [ "$used" -ge 60 ]; then
        color="\033[33m"   # yellow
    else
        color="\033[32m"   # green
    fi
    ctx_bar=$(printf "${color}%s\033[0m" "$bar")
fi

# Build line
printf "\033[33m%s\033[0m" "$display_dir"

if [ -n "$git_branch" ]; then
    printf " \033[35m(%s)\033[0m" "$git_branch"
fi

if [ -n "$model" ]; then
    printf " \033[34m%s %s\033[0m" "$icon" "$model"
fi

if [ -n "$ctx_bar" ]; then
    printf " %b %s%%" "$ctx_bar" "$used"
fi

[ -n "$effort" ]         && printf " \033[2m%s\033[0m" "$effort"
[ "$thinking" = "true" ] && printf " \033[36m◈\033[0m"

if [ -n "$cost" ]; then
    printf " \033[2m[\$%s]\033[0m" "$(printf '%.2f' "$cost")"
fi

# Rate limits — only present for Claude.ai Pro/Max subscribers
if [ -n "$rl_5h" ] || [ -n "$rl_7d" ]; then
    rl_out=""
    if [ -n "$rl_5h" ]; then
        rl_pct=$(printf '%.0f' "$rl_5h")
        if [ "$rl_pct" -ge 80 ]; then rl_color="\033[31m"
        elif [ "$rl_pct" -ge 60 ]; then rl_color="\033[33m"
        else rl_color="\033[32m"
        fi
        rl_out="${rl_out}$(printf "${rl_color}5h:${rl_pct}%%\033[0m")"
    fi
    if [ -n "$rl_7d" ]; then
        rl_pct=$(printf '%.0f' "$rl_7d")
        if [ "$rl_pct" -ge 80 ]; then rl_color="\033[31m"
        elif [ "$rl_pct" -ge 60 ]; then rl_color="\033[33m"
        else rl_color="\033[32m"
        fi
        [ -n "$rl_out" ] && rl_out="${rl_out} "
        rl_out="${rl_out}$(printf "${rl_color}7d:${rl_pct}%%\033[0m")"
    fi
    printf " \033[2m●\033[0m %b" "$rl_out"
fi

if [ -n "$lines_added" ] || [ -n "$lines_removed" ]; then
    [ -n "$lines_added" ]   && printf " \033[32m+%s\033[0m" "$lines_added"
    [ -n "$lines_removed" ] && printf " \033[31m-%s\033[0m" "$lines_removed"
fi

printf "\n"

