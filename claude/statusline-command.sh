#!/usr/bin/env bash

input=$(cat)

model=$(echo "$input" | jq -r '.model.display_name // ""')
# Percentage of the auto-compact window (of the full context window only when auto-compact is off)
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
tokens=$(echo "$input" | jq -r '
  if .context_window.total_input_tokens != null then
    .context_window.total_input_tokens | tostring
  elif .context_window.current_usage != null then
    (
      (.context_window.current_usage.input_tokens // 0) +
      (.context_window.current_usage.cache_read_input_tokens // 0) +
      (.context_window.current_usage.cache_creation_input_tokens // 0)
    ) | tostring
  else "" end
')
dir=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // ""')
project=$(basename "$dir")

# Git branch (skip optional locks)
branch=$(GIT_OPTIONAL_LOCKS=0 git -C "$dir" symbolic-ref --short HEAD 2>/dev/null)

# Build progress bar (10 chars wide)
bar=""
if [ -n "$used" ]; then
    filled=$(printf '%.0f' "$(echo "$used / 10" | bc -l)")
    [ "$filled" -gt 10 ] && filled=10
    i=0
    while [ "$i" -lt 10 ]; do
        if [ "$i" -lt "$filled" ]; then bar="${bar}▓"; else bar="${bar}░"; fi
        i=$((i + 1))
    done
fi

# Model
printf "\033[0;33m%s\033[0m" "$model"

# Progress bar + percentage
if [ -n "$used" ]; then
    pct=$(printf '%.0f' "$used")
    printf " \033[0;36m%s\033[0m \033[0;36m%s%%\033[0m" "$bar" "$pct"
fi

# Token count
if [ -n "$tokens" ] && [ "$tokens" != "0" ]; then
    used_k=$(printf '%.0f' "$(echo "$tokens / 1000" | bc -l)")
    printf " \033[2m%sk\033[0m" "$used_k"
fi

# Git branch
if [ -n "$branch" ]; then
    printf " \033[0;35m%s\033[0m" "$branch"
fi

# Project name
if [ -n "$project" ]; then
    printf " \033[0;34m%s\033[0m" "$project"
fi

printf "\n"
