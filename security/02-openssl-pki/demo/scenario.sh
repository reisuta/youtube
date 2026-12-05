#!/usr/bin/env bash
# コンテナの ENTRYPOINT。環境変数 SCENARIO に応じた初期状態を作ってから bash を開く。
#   base   : 何も無い（鍵ペアと CSR を作るところから）
#   ca     : 自分の CA（ca.key / ca.crt）と CA のデータベースがある
#   signed : ca + サーバー証明書 server.crt を署名済み。nginx が https を待ち受けている
set -e
cd /ca
mk_ca() {
  touch index.txt; echo 01 > serial; echo 01 > crlnumber
  openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes \
    -keyout ca.key -out ca.crt -days 3650 -subj "/CN=Demo Root CA" 2>/dev/null
}
mk_server() {
  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out server.key 2>/dev/null
  openssl req -new -key server.key -out server.csr -subj "/CN=www.example.com" \
    -addext "subjectAltName=DNS:www.example.com" 2>/dev/null
  openssl ca -batch -config ca.cnf -in server.csr -out server.crt >/dev/null 2>&1
  nginx
}
case "${SCENARIO:-base}" in
  base) ;;
  ca) mk_ca ;;
  signed) mk_ca; mk_server ;;
  *) echo "unknown scenario: $SCENARIO" >&2; exit 1 ;;
esac
exec bash "$@"
