#!/usr/bin/env bash
# 動画の実演を再現するための使い捨てコンテナを起動する。
#   bash demo/setup.sh build            イメージ acl-demo を作る（初回のみ数十秒）
#   bash demo/setup.sh run <scenario>   コンテナを起動して bash に入る（scenario: base acl dacl cap）
# ホストのファイルには一切触れない。コンテナは --rm で終了時に消える。
# ホスト名は demo、ユーザーは alice / bob / carol（すべてダミー）。実ホスト名・実ユーザー・実パスは出ない。
# 必要なもの: docker
set -euo pipefail
cd "$(dirname "$0")"
IMG=acl-demo
case "${1:-run}" in
  build)
    docker build -q -t "$IMG" . >/dev/null
    ;;
  run)
    docker image inspect "$IMG" >/dev/null 2>&1 || docker build -q -t "$IMG" . >/dev/null
    # ping_group_range を無効化して、CAP_NET_RAW が無い ping が実機どおり失敗するようにする（Docker 既定は全許可）
    exec docker run -it --rm --hostname demo --sysctl net.ipv4.ping_group_range="1 0" -e SCENARIO="${2:-base}" "$IMG"
    ;;
  *) echo "usage: $0 build | run <scenario>" >&2; exit 1 ;;
esac
