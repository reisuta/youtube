# Linux のアクセス制御 4 段階 - コマンドと設定のまとめ

動画「【chmod 755 の先へ】Linux のアクセス制御 4 段階」で紹介したコマンドです。
実演はすべて使い捨ての Docker コンテナ（Ubuntu 24.04）で行っています。`demo/` の Dockerfile で同じ環境を作れます。

**注意**: `setcap` や `setfacl`、`chmod` を実機の `/usr/bin` 以下や他人のファイルに打つと、システムやサービスが動かなくなることがあります。まずはコンテナか VM で試してください。

## 実演環境を作る（Docker）

```sh
cd demo
docker build -t acl-demo .                                         # イメージを作る
docker run -it --rm --hostname demo --sysctl net.ipv4.ping_group_range="1 0" -e SCENARIO=base acl-demo   # base / acl / dacl / cap / plain
```

- ユーザー `alice` `bob` `carol`（全員 `dev` グループ）、`/srv/project` は `alice:dev` の 750
- `SCENARIO=acl` は bob に ACL を付けた状態、`dacl` はさらに default ACL を付けた状態、`cap` は cap_net_raw 付きの `myping` を置いた状態
- `plain` は何もしない（`--cap-drop=ALL` で `su` が使えないとき用）
- `--sysctl net.ipv4.ping_group_range="1 0"` は、capabilities 無しの ping を失敗させるための設定。最近のディストリや Docker の既定では、ping_group_range のおかげで capabilities 無しでも ping が通る

## 第 1 章 パーミッション

```sh
ls -la /srv/project                 # 所有者・グループ・その他。ディレクトリの x が無いと中に入れない
id bob                              # 所属グループを確認
su - bob                            # ユーザーを切り替えて確認（コンテナ内）
chmod 640 report.txt                # rw-r-----
chmod 750 /srv/project              # rwxr-x---
chown alice:dev /srv/project        # 所有者とグループ
ls -l /usr/bin/passwd /usr/bin/su   # 所有者の x が s なら setuid
find / -xdev -perm -4000 -type f 2>/dev/null   # setuid されたファイルの棚卸し
find / -xdev -perm -2000 -type f 2>/dev/null   # setgid
ls -ld /tmp                         # 末尾の t が sticky bit
chmod g+s /srv/project              # ディレクトリに setgid（中のファイルがグループを引き継ぐ）
chmod +t /srv/shared                # sticky bit（自分のファイルしか消せない）
umask                               # 新しいファイルから外す権限のビット。022 → 644 / 755
umask 027                           # ログインシェルの umask を固める例（/etc/login.defs や ~/.profile で設定）
chattr +i important.conf            # 変更禁止。root でも書き換え・削除できない（外すには CAP_LINUX_IMMUTABLE が要る）
lsattr important.conf               # 属性を見る（ls -l には出ない）。----i--------- の i が変更禁止
chattr -i important.conf            # 外す
chattr +a app.log                   # 追記だけ許す
```

`chattr` / `lsattr` は ext4・xfs・btrfs で使えます。Docker の既定ではコンテナに CAP_LINUX_IMMUTABLE が無いので、コンテナの中の root は `chattr +i` を付けられません（`--cap-add=LINUX_IMMUTABLE` で試せます）。

| 8 進数 | 記号 | 意味 |
|---|---|---|
| 4000 | `s`（所有者の x の位置） | setuid |
| 2000 | `s`（グループの x の位置） | setgid |
| 1000 | `t`（その他の x の位置） | sticky bit |

## 第 2 章 ACL

```sh
setfacl -m u:bob:r report.txt       # bob に読み取りを足す
setfacl -m g:dev:rw report.txt      # グループにも足せる
ls -l report.txt                    # 末尾の + が ACL 付きの印
getfacl -c report.txt               # エントリ一覧（-c でヘッダ省略）。effective が実際に効く権限
chmod g-r report.txt                # ACL があるファイルでは mask を書き換える → bob の r も効かなくなる
setfacl -m m::r report.txt          # mask を直接指定する
setfacl -x u:bob report.txt         # bob のエントリを消す
setfacl -b report.txt               # ACL を全部消す
setfacl -d -m g:dev:rwx /srv/project   # default ACL（中に作るファイルが引き継ぐ）
setfacl -m g:dev:rwx -d -m g:dev:rwx /srv/project   # 現在の ACL と default ACL を同時に（-d はその後ろの -m にだけ効く）
getfacl -R /srv/project > acl.bak   # バックアップ
setfacl --restore=acl.bak           # 復元
getfattr -m - -d report.txt         # 拡張属性として見る（system.posix_acl_access）
```

| 操作 | ACL を残すには |
|---|---|
| `cp` | `cp -p` または `cp -a` |
| `rsync` | `rsync -A`（`-X` で他の拡張属性も） |
| `tar` | 固めるときも展開するときも `tar --acls`（`--xattrs` で他の拡張属性も） |
| `mv` | そのままで残る（別のファイルシステムへの移動でも、移動先が ACL に対応していれば GNU mv は残す） |
| `git` | 残せない（実行ビットだけ記録） |

## 第 3 章 capabilities

```sh
getcap /usr/bin/ping                # cap_net_raw=ep
setcap cap_net_raw+ep /usr/local/bin/myping   # 付ける（root で実行）
setcap -r /usr/local/bin/myping     # 消す
getcap -r / 2>/dev/null             # システム全体の棚卸し
capsh --print                       # 今のプロセスが持つ capabilities
grep Cap /proc/self/status          # 16 進で見る
capsh --decode=00000000a80425fb     # 16 進を名前に変換
docker run --rm --cap-drop=ALL --cap-add=NET_RAW -e SCENARIO=plain acl-demo -c 'ping -c 1 127.0.0.1'   # 必要な権限だけ足す（素の ubuntu イメージには ping が無いので acl-demo で）
```

| capability | 許すこと | 使う場面 |
|---|---|---|
| `CAP_NET_RAW` | 生のソケット | ping、tcpdump |
| `CAP_NET_BIND_SERVICE` | 1024 未満のポート | Web サーバーを一般ユーザーで動かす |
| `CAP_DAC_READ_SEARCH` | 読み取りのパーミッションを無視 | バックアップツール |
| `CAP_DAC_OVERRIDE` | 全パーミッションを無視 | ほぼ root。避ける |
| `CAP_SYS_TIME` | 時刻の変更 | NTP クライアント |
| `CAP_CHOWN` | 所有者の変更 | インストーラ |
| `CAP_SYS_ADMIN` | mount など多数 | ほぼ root。設計を見直す |

systemd のユニットで絞る例（`/etc/systemd/system/<name>.service`）:

```ini
[Service]
# root 以外で動かす（AmbientCapabilities は一般ユーザーで動かすときに意味を持つ）
User=web
CapabilityBoundingSet=CAP_NET_BIND_SERVICE
AmbientCapabilities=CAP_NET_BIND_SERVICE
NoNewPrivileges=yes
```

## 第 4 章 MAC（AppArmor / SELinux）

動画では表での整理のみ。実機（VM）で試すときのコマンド:

```sh
# AppArmor（Ubuntu / Debian）
sudo aa-status                      # 有効なプロファイルと enforce / complain の一覧
sudo aa-complain /etc/apparmor.d/usr.sbin.nginx   # そのプロファイルだけ記録のみに
sudo aa-enforce  /etc/apparmor.d/usr.sbin.nginx   # 強制に戻す
sudo aa-logprof                     # ログからプロファイルに反映
sudo journalctl -k | grep apparmor  # 拒否ログ

# SELinux（RHEL / Fedora / Rocky。SLES 16 と openSUSE も新規インストールでは SELinux）
getenforce                          # Enforcing / Permissive / Disabled
sestatus
ls -Z /var/www/html                 # ファイルのラベル
ps -Z                               # プロセスのラベル
sudo restorecon -Rv /var/www/html   # ラベルを正しい値に戻す（一番よく効く）
sudo semanage fcontext -a -t httpd_sys_content_t "/srv/www(/.*)?"   # パスにラベルの規則を追加
sudo ausearch -m avc -ts recent     # 拒否ログ
sudo ausearch -m avc -ts recent | audit2why      # 理由
sudo ausearch -m avc -ts recent | audit2allow -M mypol && sudo semodule -i mypol.pp   # ポリシーモジュール
sudo setenforce 0                   # 一時的に Permissive（本番では使わない。再起動で戻る）
```

## 4 段階の対応表

| 段階 | 解決する問題 | 主なコマンド |
|---|---|---|
| パーミッション | 所有者・グループ・その他の基本 | chmod、chown、umask |
| ACL | 特定のユーザーやグループにだけ足す | setfacl、getfacl |
| capabilities | root 全体ではなく必要な権限だけ渡す | getcap、setcap、capsh |
| MAC | root で動くプロセスも縛る | aa-status、getenforce、restorecon |
