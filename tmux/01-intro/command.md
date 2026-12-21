# tmux 入門（改訂版） - コマンドと設定の一覧

動画で使ったコマンド、キー、設定ファイル、スクリプトをまとめました。動画は tmux 3.8a で撮っています。

このフォルダには、動画で使ったファイルも置いてあります。

| ファイル | 中身 |
|---|---|
| [`tmux.conf`](tmux.conf) | 設定ファイル（`~/.tmux.conf` に置く） |
| [`theme.conf`](theme.conf) | ステータスバーの見た目（`~/.config/tmux/theme.conf` に置く） |
| [`tmux-popup.conf`](tmux-popup.conf) | ポップアップの 2 行（`~/.tmux.conf` の最後に足す） |
| [`dev.sh`](dev.sh) | 配置を 1 コマンドで組むスクリプト |

## 入れ方

```sh
# macOS
brew install tmux

# Ubuntu / Debian（WSL の中でも同じ）
sudo apt install tmux

# Arch Linux
sudo pacman -S tmux

# 版を確かめる
tmux -V
```

入る版は環境によって違います。古い版でも基本の操作は同じですが、下の表の機能は、書いてある版より前では使えません。

| 機能 | 使える版 |
|---|---|
| ポップアップ（`display-popup`） | 3.2 から |
| 浮動ペイン（`new-pane`） | 3.7 から |
| コピーモードの行番号 | 3.7 から |
| マウスが最初からオン | 3.8 から |
| Tab の切り替え画面（`switch-mode`） | 3.8 から |

## 基本のキー（初期設定）

どれも、`Ctrl+b` を押して離してから、次のキーを押します。

| キー | 動き |
|---|---|
| `%` | 左右に分割 |
| `"` | 上下に分割 |
| 矢印キー | ペインを移動 |
| `z` | 今のペインだけ拡大。もう一度で戻る |
| `x` | 今のペインを閉じる（確認が出たら `y`） |
| `c` | 新しいウィンドウ |
| `n` / `p` | 次 / 前のウィンドウ |
| `,` | ウィンドウに名前を付ける |
| `d` | 切り離す（中の処理は動き続ける） |
| `s` / `w` | セッション / ウィンドウの一覧 |
| `[` | コピーモードに入る |
| `]` | 貼り付け |
| `:` | コマンドを打つ欄を出す |
| `?` | キーの一覧 |

## セッションの操作

```sh
tmux                    # 起動（名前は自動で付く）
tmux new -s work        # work という名前で作る
tmux ls                 # セッションの一覧
tmux attach -t work     # work に戻る
tmux kill-session -t '=work'   # work を終わらせる（中の処理も止まる）
```

切り離しても残るのは、tmux のサーバーが動いている間だけです。tmux を動かしているマシンを再起動すると、中の処理は消えます。

## 設定ファイル（~/.tmux.conf）

```tmux
# 分割を覚えやすいキーに。新しいペインは、今いるフォルダで開く
bind | split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"

# ペインの移動を Vim と同じ h j k l に
bind h select-pane -L
bind j select-pane -D
bind k select-pane -U
bind l select-pane -R

# 番号は 1 から。コピーモードは Vim のキーで
set -g base-index 1
setw -g pane-base-index 1
setw -g mode-keys vi
bind -T copy-mode-vi v send-keys -X begin-selection
bind -T copy-mode-vi y send-keys -X copy-selection-and-cancel

# 設定を読み込み直す
bind r source-file ~/.tmux.conf \; display "Reloaded!"

# 見た目は長いので、別のファイルに分けて読み込む
source-file ~/.config/tmux/theme.conf
```

### 見た目（~/.config/tmux/theme.conf）

動画のステータスバーの設定は、このフォルダの [`theme.conf`](theme.conf) にあります。普段使っている設定から、色と表示の行だけを抜き出したものです。`~/.config/tmux/theme.conf` に置いてください。`theme.conf` を置いたフォルダで、次を実行します。同じ名前のファイルがすでにあるなら、先に控えを取ってください。

```sh
mkdir -p ~/.config/tmux
cp theme.conf ~/.config/tmux/theme.conf
```

- 区切りの矢じり形の記号は、Nerd Font の文字です。端末のフォントを [Nerd Fonts](https://www.nerdfonts.com/) のどれかにしてください（動画は Monaspace の Nerd Font 版）。対応するフォントが入っていないと、記号が四角や空白になることがあります。
- 記号が画面で見えないエディタがあります。書き写さずに、ファイルごとコピーしてください。
- 左端は `セッション名:ウィンドウ番号.ペイン番号`、右端は日付と 12 時間表示の時刻です。
- `#{prefix_highlight}` は、tmux-prefix-highlight というプラグイン用の欄です。入れていなければ何も出ません。
- この見た目を使わないなら、最初に読み込む前に、`.tmux.conf` の `source-file ~/.config/tmux/theme.conf` の行を消してください。ファイルが無いまま読み込むと、エラーが出ます。一度反映した見た目は、この行を消して読み込み直すだけでは元に戻りません（`tmux kill-server` で tmux を終わらせて、起動し直すと戻ります。中の処理も全部終わるので注意してください）。

読み込むには、tmux の中で次を実行します。2 回目からは `Ctrl+b` → `r` で足ります。

```sh
tmux source-file ~/.tmux.conf
```

`base-index` は、新しく作るウィンドウの番号を 1 から始める設定です。すでにあるウィンドウの番号は変わりません。`pane-base-index` は、今あるペインも含めて、番号を 1 から数えるようにします。

この設定で上書きされる初期設定のキーがあります。使っている人は、別のキーに変えてください。

| キー | 初期設定 | この設定 |
|---|---|---|
| `Ctrl+b` → `-` | バッファの削除 | 上下に分割 |
| `Ctrl+b` → `l` | 直前のウィンドウへ戻る | 右のペインへ移動 |
| `Ctrl+b` → `r` | 画面の描き直し | 設定の読み込み直し |
| コピーモード（vi）の `v` | 矩形選択の切り替え | 選び始める |

プレフィックスを変えるときは、次の 3 行を足します（例は `Ctrl+s`）。3 行目は、プレフィックスを 2 回押すと、そのキーを中のプログラムへ送る設定です。`Ctrl+s` は、端末の設定によっては画面の出力を止めるキーとして働くので、合わなければ別のキーを選んでください。

```tmux
set -g prefix C-s
unbind C-b
bind C-s send-prefix
```

3.8 より前の版でマウスを使うときは、次の 1 行を足します。

```tmux
set -g mouse on
```

## コピーモード（上の設定で Vim のキーにした場合）

| キー | 動き |
|---|---|
| `Ctrl+b` → `[` | コピーモードに入る |
| `h` `j` `k` `l` | 移動 |
| `?` / `/` | 上 / 下に向かって検索 |
| `n` / `N` | 次 / 前の検索結果 |
| `v` | 選び始める |
| `e` | 単語の終わりへ移動 |
| `y` | コピーして抜ける |
| `q` | コピーせずに抜ける |
| `Ctrl+b` → `]` | 貼り付け |

行番号を出す（3.7 から）:

```sh
tmux set -w copy-mode-line-numbers absolute
```

## ポップアップ（3.2 から）

`~/.tmux.conf` に足す 2 行です。2 行目は [fzf](https://github.com/junegunn/fzf) が必要です。

```tmux
# ポップアップ: t でシェル、f でセッションを選んで切り替え
bind t display-popup -E -w 80% -h 75% -d "#{pane_current_path}"
bind f display-popup -E 's=$(tmux list-sessions -F "#S" | fzf --reverse) && tmux switch-client -t "=$s"'
```

`-E` は、中のコマンドが終わったらポップアップを閉じるオプションです。2 行目は、選ばずに Esc で閉じたときは何もしません。

この 2 行も、初期設定のキーを上書きします。`t`（時計）と `f`（ウィンドウの検索）です。

## 浮動ペイン

| キー | 動き | 使える版 |
|---|---|---|
| `Ctrl+b` → `*` | 浮動ペインを出す | 3.7 から |
| `Ctrl+b` → `g` → `1` `2` `3` `4` | 左上 / 右上 / 左下 / 右下へ寄せる | 3.8 から |
| `Ctrl+b` → `g` → 矢印キー | 上下左右の中央へ寄せる | 3.8 から |
| `Ctrl+b` → `@` | 浮動ペインを、普通の並びに組み込む | 3.8 から |

3.7 では、浮動ペインを動かせるのはマウスだけです。

## 全部のペインに同じ入力を送る

`Ctrl+b` → `:` で出る欄に打ちます。

```tmux
setw synchronize-panes on
setw synchronize-panes off
```

オンの間は、打ったキーが、同じウィンドウの中で、入力を受け付けているペイン全部に入ります（コピーモード中のペインなどには入りません）。ほかのウィンドウやセッションには入りません。消す操作などは、オフに戻したのを確かめてから打ってください。

## 配置を 1 コマンドで組むスクリプト

`dev.sh` という名前で保存して、`chmod +x dev.sh` で実行できるようにします。プロジェクトのフォルダで `./dev.sh` と打つと、左にエディタ、右上に Git の状態、右下にシェルの配置ができます。

この例は、Neovim、Git、watch を使います。macOS では、watch を `brew install watch` で入れてください。Git のリポジトリの中で、tmux の外のターミナルから実行します。

```sh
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
```

開くファイルや動かすコマンドは、自分のプロジェクトに合わせて書き換えてください。同じ名前のセッションがすでにあると、そこで止まります。そのときは `tmux attach -t dev` で、すでにあるセッションに戻ってください。

## リンク

- tmux: https://github.com/tmux/tmux
- 公式の入門ガイド: https://github.com/tmux/tmux/wiki/Getting-Started
- リリースの一覧: https://github.com/tmux/tmux/releases
