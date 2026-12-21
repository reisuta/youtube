#!/bin/sh
# 開発用の配置を 1 コマンドで組む
set -e    # tmux のコマンドが失敗したら、そこで止める（同じ名前のセッションがあるときなど）
tmux new-session -d -s dev -n code
tmux send-keys -t dev 'nvim src/server.js' Enter
tmux split-window -h -t dev
tmux send-keys -t dev 'watch -n 1 git status -s' Enter
tmux split-window -v -t dev
tmux select-pane -t dev -L
tmux attach -t dev
