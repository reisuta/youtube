# 自己署名 CA で HTTPS を一周する - コマンドと設定のまとめ

動画「【openssl コマンドを説明できますか】自己署名 CA を手で作って HTTPS の仕組みを理解する」で紹介したコマンドです。
実演はすべて使い捨ての Docker コンテナ（Ubuntu 24.04、OpenSSL 3）で行っています。`demo/` の Dockerfile と `ca.cnf` で同じ環境を作れます。

**注意**: ここで作る鍵と証明書は練習用です。本番のサーバーには公的な CA（Let's Encrypt など）の証明書を使ってください。作った秘密鍵は git や公開の場所に置かないでください。

## 実演環境を作る（Docker）

```sh
cd demo
docker build -t pki-demo .
docker run -it --rm --hostname demo -e SCENARIO=base pki-demo     # base / ca / signed
```

- `base`: 何も無い状態。`ca`: CA（`ca.key` `ca.crt` `index.txt` `serial`）がある。`signed`: サーバー証明書を発行済みで nginx が https を待ち受けている
- CA の設定は `/ca/ca.cnf`、nginx の設定は `/etc/nginx/sites-available/default`

## 第 1 章 鍵ペアと CSR

```sh
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out server.key   # 楕円曲線 P-256 の鍵ペア
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out server.key      # RSA 2048 にするなら
openssl pkey -in server.key -noout -text | head                                    # 鍵の中身
openssl pkey -in server.key -pubout                                                # 公開鍵だけ取り出す
openssl req -new -key server.key -out server.csr \
  -subj "/CN=www.example.com" -addext "subjectAltName=DNS:www.example.com,DNS:example.com"   # CSR
openssl req -in server.csr -noout -text      # CSR の中身（公開鍵・Subject・SAN・自分の署名。秘密鍵は無い）
openssl req -in server.csr -noout -verify    # CSR の署名を検証
ls -l server.key                             # OpenSSL 3 は秘密鍵を 600 で作る。中身を cat や画面共有で表示しない
chmod 600 server.key                         # 別の手段で作った鍵やコピーした鍵は明示的に
```

## 第 2 章 自分の CA を作って署名する

```sh
mkdir -p /ca/newcerts && cd /ca && touch index.txt && echo 01 > serial && echo 01 > crlnumber   # 台帳の初期化
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes \
  -keyout ca.key -out ca.crt -days 3650 -subj "/CN=Demo Root CA"       # 自己署名のルート証明書（CA:TRUE が付く）
openssl x509 -in ca.crt -noout -subject -issuer -ext basicConstraints  # Subject = Issuer、CA:TRUE
openssl ca -config ca.cnf -in server.csr -out server.crt               # 発行（対話で y を 2 回）。-batch で無人
cat index.txt serial                                                    # 台帳: V=有効 R=失効 E=期限切れ
openssl x509 -in server.crt -noout -text                                # 証明書の全フィールド
openssl x509 -in server.crt -noout -subject -issuer -dates -ext subjectAltName
```

`ca.cnf` の要点（全文は `demo/ca.cnf`）:

```ini
[ demo_ca ]
dir             = /ca
database        = $dir/index.txt
new_certs_dir   = $dir/newcerts
serial          = $dir/serial
crlnumber       = $dir/crlnumber
certificate     = $dir/ca.crt
private_key     = $dir/ca.key
default_days    = 365
default_crl_days = 30
copy_extensions = copy          # CSR の SAN をそのまま証明書へ。basicConstraints は下で CA:FALSE に固定する（copyall だと CSR 側が上書きできてしまう）
x509_extensions = server_ext

[ server_ext ]
basicConstraints        = CA:FALSE
keyUsage                = critical, digitalSignature   # EC 鍵は署名だけ
extendedKeyUsage        = serverAuth
subjectKeyIdentifier    = hash
authorityKeyIdentifier  = keyid,issuer
authorityInfoAccess     = OCSP;URI:http://127.0.0.1:8080
```

## 第 3 章 HTTPS で使う・検証する

nginx（`/etc/nginx/sites-available/default`）:

```nginx
server {
    listen 443 ssl;
    server_name www.example.com;
    ssl_certificate     /ca/server.crt;      # 本番は「サーバー証明書 + 中間 CA」を連結したファイル
    ssl_certificate_key /ca/server.key;      # 600 か 640
    root /srv/www;
}
```

Apache との対応:

| nginx | Apache (mod_ssl) |
|---|---|
| `ssl_certificate` | `SSLCertificateFile`（2.4.8 以降は中間も連結可） |
| `ssl_certificate_key` | `SSLCertificateKeyFile` |
| `ssl_trusted_certificate` | `SSLCACertificateFile`（クライアント認証の CA） |
| `ssl_protocols TLSv1.2 TLSv1.3;` | `SSLProtocol -all +TLSv1.2 +TLSv1.3` |

検証:

```sh
curl --resolve www.example.com:443:127.0.0.1 https://www.example.com/          # 終了コード 60（issuer が見つからない）
curl --cacert ca.crt --resolve www.example.com:443:127.0.0.1 https://www.example.com/   # 自分の CA を渡すと通る
curl --cacert ca.crt https://127.0.0.1/                                          # SAN に無い名前は拒否される
curl -vI --cacert ca.crt --resolve www.example.com:443:127.0.0.1 https://www.example.com/ 2>&1 | grep -E 'subject|issuer|expire'
openssl verify -CAfile ca.crt server.crt                                          # チェーンと期限だけ（ネットワーク無し）
openssl verify -CAfile ca.crt -untrusted intermediate.crt server.crt              # 中間 CA があるとき
echo | openssl s_client -connect 127.0.0.1:443 -servername www.example.com -CAfile ca.crt   # TLS の握手を全部見る（-servername は SNI を送るだけ）
echo | openssl s_client -connect 127.0.0.1:443 -servername www.example.com -CAfile ca.crt -verify_hostname www.example.com   # 名前の検査もする
echo | openssl s_client -connect example.com:443 -servername example.com 2>/dev/null | openssl x509 -noout -dates   # 公開サイトの期限
nginx -t && nginx -s reload                                                       # 証明書を差し替えたら reload
```

CA 証明書を OS の信頼ストアに入れる（自分の CA を社内で使うとき）:

```sh
sudo cp ca.crt /usr/local/share/ca-certificates/demo-root-ca.crt && sudo update-ca-certificates   # Debian / Ubuntu
sudo cp ca.crt /etc/pki/ca-trust/source/anchors/ && sudo update-ca-trust                          # RHEL / Fedora
```

## 第 4 章 失効と形式

```sh
openssl ca -config ca.cnf -revoke server.crt                       # 失効（index.txt が V → R）
openssl ca -config ca.cnf -gencrl -out ca.crl                      # CRL を作る（CA が署名）
openssl crl -in ca.crl -noout -text                                # CRL の中身
openssl verify -CAfile ca.crt -crl_check -CRLfile ca.crl server.crt   # certificate revoked
openssl ocsp -index index.txt -CA ca.crt -rsigner ca.crt -rkey ca.key -port 8080 &   # OCSP 応答サーバー（練習用）
openssl ocsp -issuer ca.crt -cert server.crt -url http://127.0.0.1:8080 -CAfile ca.crt   # 問い合わせ → revoked
```

形式の変換:

```sh
openssl x509 -in server.crt -out server.pem                         # openssl ca の出力（テキスト付き）→ 純粋な PEM
openssl x509 -in server.pem -outform DER -out server.der            # PEM → DER
openssl x509 -in server.der -inform DER -out server2.pem            # DER → PEM
openssl pkcs12 -export -inkey server.key -in server.pem -certfile ca.crt -out bundle.p12   # 鍵 + 証明書 + CA を 1 ファイルに（パスワードは対話で入力。動画の -passout pass:demo は練習用で、履歴に残るので本番では使わない）
openssl pkcs12 -in bundle.p12 -nokeys -clcerts | openssl x509 -noout -subject               # 取り出す
openssl x509 -in server.pem -noout -fingerprint -sha256              # 指紋
openssl asn1parse -in server.pem | head                              # ASN.1 の構造
```

| 形式 | 中身 | 拡張子の慣習 |
|---|---|---|
| PEM | DER を Base64 にして `-----BEGIN` と `-----END` で挟んだテキスト | `.pem` `.crt` `.cer` `.key` |
| DER | ASN.1 のバイナリ | `.der` `.cer` |
| PKCS#12 | 秘密鍵と証明書チェーンをパスワードで保護して 1 ファイルに | `.p12` `.pfx` |

## 4 つの動作とコマンド

| 動作 | コマンド |
|---|---|
| 作る | `openssl genpkey`、`openssl req` |
| 署名する | `openssl ca`、`openssl x509` |
| 検証する | `curl --cacert`、`openssl s_client`、`openssl verify`、nginx / Apache の設定 |
| 失効させる | `openssl ca -revoke`、`-gencrl`、`openssl ocsp` |
