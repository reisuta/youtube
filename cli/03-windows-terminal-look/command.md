# Windows Terminal × WSL の見た目を仕上げる - コマンドと設定の一覧

動画で使ったコマンドと設定をまとめました。ターミナルの見た目は、3 つの層が別々に決めています。

| 層 | 決めているもの | 設定する場所 |
|---|---|---|
| 端末アプリ（Windows Terminal） | フォント・色の中身・透過・余白 | `settings.json` |
| シェル（bash や zsh） | プロンプト | `~/.bashrc` と `~/.config/starship.toml` |
| プログラム（ls や Git） | どの色の番号を使うか | そのツールの設定 |

このフォルダには、動画で使った設定も置いてあります。

| ファイル | 中身 |
|---|---|
| [`settings-snippet.jsonc`](settings-snippet.jsonc) | Windows Terminal の `settings.json` に足す部分（`defaults` と配色） |
| [`starship.toml`](starship.toml) | Starship の設定（`~/.config/starship.toml` に置く） |

動画は次の版で撮っています。

| もの | 版 |
|---|---|
| Windows Terminal | 1.25 |
| WSL | 3.0.5 |
| Ubuntu | 26.04 LTS |
| Starship | 1.28.1 |
| eza | 0.23.4 |
| JetBrainsMono Nerd Font | 3.3.0 |

WSL そのものの入れ方は、前の動画（WSL で最強のターミナル環境を構築する）で扱っています。

## 準備（WSL の Ubuntu の中で）

```sh
sudo apt update
sudo apt install -y eza git curl
```

`eza` は、アイコン付きでファイルを並べられる `ls` の代わりです。

## 第 2 章 フォント

### アイコンが化けるのを確かめる

```sh
eza --icons
echo -e '\uf07c'
```

`\uf07c` は、フォルダのアイコンに使われている文字の番号です。普通のフォントにはこの番号の形が入っていないので、代わりの記号が出ます。

### Nerd Fonts を入れる（PowerShell で）

```powershell
winget install DEVCOM.JetBrainsMonoNerdFont
```

管理者の確認画面が出ます。入れたあと、Windows Terminal を開き直す必要はありませんでした。

### 設定ファイルにフォントの名前を書く

Windows Terminal で `Ctrl + Shift + ,` を押すと、`settings.json` が開きます（設定の画面の左下「JSON ファイルを開く」でも同じです）。`profiles` の中の `defaults` に書くと、全部のプロファイルに効きます。

```json
"defaults": {
    "font": {
        "face": "JetBrainsMono Nerd Font"
    }
}
```

保存した瞬間に、画面に残っていた記号もアイコンに変わります。

### Ubuntu のタブだけ変わらないとき

新しい Ubuntu を入れると、Windows Terminal に Ubuntu 専用のプロファイルが自動で作られ、そこにフォントや配色があらかじめ決められていることがあります。その場合は `defaults` を変えても、Ubuntu のタブには効きません。プロファイルごとの指定は `defaults` より優先されるので、`profiles` の `list` の中にある Ubuntu の欄に、同じ `font` と `colorScheme` を書いてください（すでに行があれば、書き換えます）。

## 第 3 章 色

### 色を番号で出す

```sh
printf '\e[31mred\e[0m\n'
```

`\e[31m` が「31 番（赤）で出して」という指示で、`\e[0m` が「元に戻して」です。

### 8 色を並べる

```sh
for i in 30 31 32 33 34 35 36 37; do printf "\e[${i}m color $i \e[0m\n"; done
```

並べたまま `defaults` の `colorScheme` を書き換えると、出力は変わらずに色だけが変わります。

```json
"colorScheme": "One Half Dark"
```

動画では `One Half Dark`・`Tango Dark`・`Solarized Dark` の順に替えました。どれも最初から入っている配色です。

### Catppuccin Mocha を足す

`settings.json` のいちばん外側にある `schemes` の配列に、次を足します。値は、Catppuccin 公式の Windows Terminal 用の配色（<https://github.com/catppuccin/windows-terminal>、MIT ライセンス）と同じです。

```json
{
    "name": "Catppuccin Mocha",
    "background": "#1E1E2E",
    "foreground": "#CDD6F4",
    "black": "#45475A",
    "red": "#F38BA8",
    "green": "#A6E3A1",
    "yellow": "#F9E2AF",
    "blue": "#89B4FA",
    "purple": "#F5C2E7",
    "cyan": "#94E2D5",
    "white": "#BAC2DE",
    "brightBlack": "#585B70",
    "brightRed": "#F38BA8",
    "brightGreen": "#A6E3A1",
    "brightYellow": "#F9E2AF",
    "brightBlue": "#89B4FA",
    "brightPurple": "#F5C2E7",
    "brightCyan": "#94E2D5",
    "brightWhite": "#A6ADC8",
    "cursorColor": "#F5E0DC",
    "selectionBackground": "#585B70"
}
```

そのあと、`defaults` で選びます。

```json
"colorScheme": "Catppuccin Mocha"
```

### 配色に従わないツール

| 色の出し方 | 配色を替えると |
|---|---|
| 番号で出す（ls、Git、多くのツール） | 一緒に変わる |
| 色を直接指定する（bat、delta、エディタ） | 変わらない。ツール側のテーマを替える |

## 第 4 章 プロンプト

### 手で作る

```sh
PS1='\w > '
PS1='\[\e[34m\]\w\[\e[0m\] > '
```

`PS1` は、プロンプトの文字列を入れておく変数です。`\w` が今いる場所で、`\[\e[34m\]` が「青で出して」です。ターミナルを開き直すと元に戻ります。

### Starship を入れる（WSL の中で）

```sh
curl -sS https://starship.rs/install.sh | sh
echo 'eval "$(starship init bash)"' >> ~/.bashrc
source ~/.bashrc
```

1 行目は、Starship の公式サイトに載っている入れ方です。取ってきたスクリプトをそのまま実行するので、中身を先に読みたいときは `curl -sS https://starship.rs/install.sh | less` で確かめられます。

zsh を使っている場合は、2 行目を `echo 'eval "$(starship init zsh)"' >> ~/.zshrc` にします。

### Starship が返している文字列を見る

```sh
starship prompt
starship prompt | cat -v
```

`cat -v` を通すと、色の指示（`^[[1;36m` など）が文字として見えます。

### 設定ファイルで 2 か所だけ変える

`~/.config/starship.toml` を作って、次を書きます。時刻が出るようになり、入力の記号が矢印に変わります。

```toml
[time]
disabled = false

[character]
success_symbol = "[➜](bold green)"
```

項目の一覧は、公式の設定のページにあります: <https://starship.rs/config/>

## 第 5 章 透過と余白

`defaults` に足します。

```json
"opacity": 85,
"useAcrylic": true,
"padding": "12"
```

| 設定 | 値 | ねらい |
|---|---|---|
| `opacity` | 85 | 後ろがうっすら見える。80〜90 が読みやすい |
| `useAcrylic` | true | 後ろをぼかす。無いと壁紙がそのまま透ける |
| `padding` | "12" | 文字が端に付かない（初期値は 8） |

カーソルの形（`"cursorShape": "bar"`）は、初期値がすでに縦線なので、足しても見た目は変わりません。

## 第 6 章 崩れたときの切り分け

| 症状 | 層 | 直す場所 |
|---|---|---|
| アイコンが化ける | 端末アプリ | フォントの設定 |
| 色が全体に違う | 端末アプリ | 配色の設定 |
| 一部のツールだけ色が違う | プログラム | そのツールのテーマ |
| プロンプトが違う | シェル | シェルの設定ファイル |

### VS Code のターミナル

端末アプリが VS Code に替わるので、フォントは VS Code の側で決め直します。設定で `terminal.integrated.fontFamily` を探すか、VS Code の `settings.json` に次を書きます。

```json
"terminal.integrated.fontFamily": "JetBrainsMono Nerd Font"
```

色は、VS Code のカラーテーマに従います。

### PowerShell

端末アプリは同じなので、フォントと配色はそのまま効きます。違うのはシェルなので、PowerShell の側でも Starship を呼びます。

```powershell
winget install Starship.Starship
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
Add-Content $PROFILE 'Invoke-Expression (&starship init powershell)'
```

- 2 行目は、自分のプロファイルを読み込めるようにする設定です
- 3 行目が「パスが見つからない」で止まるときは、置き場所のフォルダーがまだありません。先に `New-Item -ItemType Directory -Force (Split-Path $PROFILE)` で作ります（フォルダーを作るだけで、すでにあるファイルは変えません）
- 新しいタブを開くと反映されます

見た目は WSL の側と同じにはなりません。`starship.toml` は WSL の中に置いたので、Windows 側の Starship からは見えないからです。そろえたいときは、同じ内容のファイルを、Windows のホームの `.config` フォルダーに `starship.toml` という名前で置きます。

## 第 7 章 設定のまとめ

### settings.json（`profiles` の `defaults`）

```json
"defaults": {
    "font": {
        "face": "JetBrainsMono Nerd Font"
    },
    "colorScheme": "Catppuccin Mocha",
    "opacity": 85,
    "useAcrylic": true,
    "padding": "12"
}
```

動画では、録画で文字が読めるように `"size": 18` も入れています。普段使いなら、入れないか、11〜13 くらいが目安です。
`schemes` には、第 3 章の Catppuccin Mocha を足しておきます。

### starship.toml（`~/.config/starship.toml`）

```toml
[time]
disabled = false

[character]
success_symbol = "[➜](bold green)"
```

この 2 枚を取っておけば、パソコンを替えても同じ見た目に戻せます。

## 公式のページ

- Windows Terminal の設定: <https://learn.microsoft.com/ja-jp/windows/terminal/>
- Nerd Fonts: <https://www.nerdfonts.com/>
- Catppuccin: <https://catppuccin.com/>
- Starship: <https://starship.rs/ja-JP/>
- eza: <https://github.com/eza-community/eza>
