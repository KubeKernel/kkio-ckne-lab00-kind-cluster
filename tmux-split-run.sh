#!/usr/bin/env bash
# Run one command while tailing a second command in a nested tmux pane.
# Usage: tools/tmux-split-run.sh SESSION LEFT_COMMAND RIGHT_COMMAND
set -Eeuo pipefail

session="${1:?session name required}"
left_command="${2:?left command required}"
right_command="${3:?right command required}"

cleanup() {
  tmux has-session -t "$session" 2>/dev/null && tmux kill-session -t "$session" || true
}
trap cleanup EXIT

# Match the current terminal size instead of hard-coding one.
if [[ -z "${TMUX_SPLIT_COLS:-}" || -z "${TMUX_SPLIT_ROWS:-}" ]]; then
  read -r detected_rows detected_cols < <(stty size 2>/dev/null || echo "31 142")
fi
cols="${TMUX_SPLIT_COLS:-${detected_cols:-142}}"
rows="${TMUX_SPLIT_ROWS:-${detected_rows:-31}}"
tmux new-session -d -s "$session" -c "$PWD" -x "$cols" -y "$rows" 'bash --noprofile --norc'
tmux set-option -t "$session" pane-border-status top
tmux split-window -h -t "$session:0.0" 'bash --noprofile --norc'
# Let both clean shells print their prompts before typing so the PTY does not
# echo the command once raw and once under the shell prompt.
sleep 0.5
tmux select-pane -t "$session:0.0" -T "deployment"
tmux select-pane -t "$session:0.1" -T "live logs"

left_wrapper="$left_command; rc=\$?; sleep \"\${TMUX_SPLIT_POST_DELAY:-20}\"; tmux kill-session -t $(printf '%q' "$session") 2>/dev/null || true; exit \$rc"
tmux send-keys -t "$session:0.0" -l -- "$left_wrapper"
tmux send-keys -t "$session:0.0" C-m
tmux send-keys -t "$session:0.1" -l -- "$right_command"
tmux send-keys -t "$session:0.1" C-m

tmux attach-session -t "$session"
# Clear tmux's "[exited]" closing line.
printf '\033[2J\033[H'
