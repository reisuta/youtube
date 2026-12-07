#!/usr/bin/env bash
# コンテナの ENTRYPOINT。環境変数 SCENARIO に応じた初期状態を作ってから bash を開く。
#   base   : alice が /srv/project に report.txt (640) を置いた状態
#   acl    : base + bob に ACL で読み取りを付けた状態
#   dacl   : acl + ディレクトリに default ACL を付けた状態
#   cap    : base + /usr/local/bin/myping（cap_net_raw 付きの ping のコピー）
#   plain  : 何もしない（--cap-drop=ALL で su が使えないときに使う）
set -e
as_alice() { su alice -c "$1"; }
case "${SCENARIO:-base}" in
  plain) cd /; exec bash "$@" ;;
  base) ;;
  acl)  ;;
  dacl) ;;
  cap)  ;;
  *) echo "unknown scenario: $SCENARIO" >&2; exit 1 ;;
esac
as_alice 'echo "Q3 sales: 1,234" > /srv/project/report.txt && chmod 640 /srv/project/report.txt'
as_alice 'printf "#!/bin/sh\necho hello\n" > /srv/project/deploy.sh && chmod 750 /srv/project/deploy.sh'
if [ "$SCENARIO" = acl ] || [ "$SCENARIO" = dacl ]; then
  setfacl -m u:bob:r /srv/project/report.txt
fi
if [ "$SCENARIO" = dacl ]; then
  setfacl -m g:dev:rwx -d -m g:dev:rwx /srv/project
fi
if [ "$SCENARIO" = cap ]; then
  cp /usr/bin/ping /usr/local/bin/myping
  setcap cap_net_raw+ep /usr/local/bin/myping
fi
cd /srv/project
exec bash "$@"
