# Herdr 入門で使ったコマンド

動画は Herdr 0.9.5 で収録。新しい版では画面やキーが変わることがある。

## インストール

| 環境 | コマンド |
|---|---|
| Homebrew | `brew install herdr` |
| mise | `mise use -g herdr` |
| Linux / macOS | `curl -fsSL https://herdr.dev/install.sh \| sh` |
| Windows（PowerShell） | `powershell -ExecutionPolicy Bypass -c "irm https://herdr.dev/install.ps1 \| iex"` |

下の 2 つは、ダウンロードしたスクリプトをそのまま実行する。気になる人は先に中身を読むか、[GitHub のリリース](https://github.com/herdrdev/herdr/releases)から本体を落とす。

## 基本のキー（最初に Ctrl+b）

| キー | 動作 |
|---|---|
| `v` / `-` | 右に分割 / 下に分割 |
| `h` `j` `k` `l` | 左・下・上・右へ移動 |
| `z` | 拡大・元に戻す |
| `c` / `n` / `p` | 新しいタブ / 次 / 前 |
| `1`〜`9` | 番号のタブへ |
| `x` | ペインを閉じる |
| `b` | 横の一覧を折りたたむ・広げる |
| `q` | 抜ける（中の処理は動き続ける） |
| `g` | 全部の画面を一覧で出す。`b` 返事待ち / `w` 作業中 / `d` 完了 で絞り、Enter で飛ぶ |
| `Shift+n` / `w` | 新しい space / space を選ぶ |
| `Shift+g` | Git のワークツリーを作る |
| `s` / `Shift+r` | 設定画面 / 設定ファイルを読み込み直す |
| `?` | キーの一覧 |

## 抜ける・戻る・止める

```sh
herdr               # 起動。動いていれば、その画面に戻る
herdr status        # 状態を見る
herdr server stop   # サーバーごと止める（中の処理も終わる）
```

## 設定（~/.config/herdr/config.toml）

```toml
# 動画と同じ一覧の見た目（印を記号にして、1 つの作業を 1 行で出す）
[ui]
status_indicators = "symbols"

[ui.sidebar.agents]
row_gap = 1
rows = [["state_icon", "agent", "tab"]]

# 配色（catppuccin / tokyo-night / dracula / nord / gruvbox など）
[theme]
name = "gruvbox"

# 一部の色だけ変える
[theme.custom]
accent = "#f5a742"

# 最初のキーを変える（使うときは # を外す。上の表の Ctrl+b は、すべて Ctrl+s に変わる）
# [keys]
# prefix = "ctrl+s"
```

初期設定の一覧は `herdr --default-config` で見られる。

## 前の仕事が終わったら、次の仕事を始める

終わると終了するコマンド（テストやビルド）なら、シェルの `A && B` で足りる（A が成功したときだけ B に進む）。これが要るのは、対話中の AI のように、仕事が終わっても終了せず、入力待ちで残るものを待つとき。

### 開いている AI に頼んで、終わりを待つ

Herdr の中で、同じフォルダで AI を 2 つ開き、どちらも入力待ちになっていることを確かめる。下を `handoff.sh` に保存し、別のペインで `bash handoff.sh` と実行する。終わるまで、AI に別の指示は送らない。

`impl` と `review` は、それぞれのペインの ID に変える（`Ctrl+b` `g` の一覧で選ぶと、下に `w1:p2` のように出る）。

```bash
#!/usr/bin/env bash
impl="w1:p2"
review="w1:p3"

if ! herdr agent prompt "$impl" "ログイン処理を実装して" --wait --until idle --until done --timeout 600000; then
  echo "指示を送れなかったか、10 分以内に終わりませんでした"
  exit 1
fi
herdr agent prompt "$review" "今の差分をレビューして"
```

分かるのは、AI が入力待ちに戻ったことまで。実装に成功したかどうかは、テストやレビューで確かめる。

### 動画で動かしたスクリプト

仕組みを見るための参考。`agent impl` と `agent review` は動画用の代役で、Herdr の命令ではないので、このままでは動かない。`jq` を使っている。

```bash
set -euo pipefail

split() { herdr pane split "$@" --no-focus | jq -er .result.pane.pane_id; }

# agent wait は、今の状態が条件に合えばすぐ返る。先に「作業中」を見届けてから、終わりを待つ
wait_done() {
  local started=""
  for _ in $(seq 50); do
    if herdr agent wait "$1" --until working --timeout 200 > /dev/null 2>&1; then started=1; break; fi
    sleep 0.1
  done
  if [ -z "$started" ]; then echo "作業の開始を確認できませんでした"; exit 1; fi
  herdr agent wait "$1" --until idle --until done --timeout 60000 > /dev/null \
    || { echo "作業の終わりを確認できませんでした"; exit 1; }
}

impl=$(split --current --direction right)
herdr pane run "$impl" "clear; agent impl finish 5" > /dev/null
echo "実装を頼みました。終わるまで待ちます"
wait_done "$impl"

review=$(split "$impl" --direction down)
herdr pane run "$review" "clear; agent review finish 5" > /dev/null
echo "実装が終わったので、レビューを頼みました"
wait_done "$review"
echo "レビューも終わりました"
```

状態は画面の文字などからの推定なので、外れることもある。

AI ではない普通のコマンドやサーバーを待つときは、画面に出る文字を待つ `herdr pane wait-output <ペイン> --match "文字" --timeout 60000` を使う。すでに画面に出ている文字にも一致するので、今回の実行だけに出る文字を選ぶ。

## サーバーを再起動しても Claude Code の会話に戻れるようにする

状態の表示だけなら、入れなくても画面の文字から見分けてくれる。

```sh
herdr integration install claude
```

## 公式

- https://herdr.dev/tui/
- https://github.com/herdrdev/herdr
