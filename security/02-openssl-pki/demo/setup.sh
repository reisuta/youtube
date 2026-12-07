#!/usr/bin/env bash
# 動画の実演を再現するための使い捨てコンテナを起動する。
#   bash demo/setup.sh build            イメージ pki-demo を作る（初回のみ）
#   bash demo/setup.sh run <scenario>   コンテナを起動して bash に入る（scenario: base ca signed）
# ホストのファイルには触れない。鍵と証明書はコンテナ内で生成する使い捨てで、終了時に消える。
# 必要なもの: docker
set -euo pipefail
cd "$(dirname "$0")"
IMG=pki-demo
case "${1:-run}" in
  build) docker build -q -t "$IMG" . >/dev/null ;;
  run)
    docker image inspect "$IMG" >/dev/null 2>&1 || docker build -q -t "$IMG" . >/dev/null
    exec docker run -it --rm --hostname demo -e SCENARIO="${2:-base}" "$IMG"
    ;;
  *) echo "usage: $0 build | run <scenario>" >&2; exit 1 ;;
esac
