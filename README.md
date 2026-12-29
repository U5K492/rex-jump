# rex-jump

macOS の Rex で、会話やログに出てきたファイルを fzf で選んで開けます。たとえば `src/main.go:42` を選ぶと、エディタで 42 行目に移動します。

## 設定

Rex から `fzf` と使いたいエディタのコマンドを実行できるように、両方を PATH に通してください。シェルの alias は使えません。ファイルの存在確認には macOS 標準の `/bin/bash` を使い、候補のパスをまとめて標準入力で渡します。

このリポジトリを手元に置き、Rex の `init.lua`（既定では `~/.config/rex/init.lua`） に次の設定を追加します。1 行目の `/absolute/path/to/rex-jump` は、リポジトリの絶対パスに置き換えてください。

```lua
package.path = [[/absolute/path/to/rex-jump/?.lua;]] .. package.path
require("rex-jump").setup({
  key = "ctrl+q>g",
  editor = "nvim",
})
```

Rex サーバーから Homebrew のコマンドが見つからない場合は、`setup` に `search_path = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin",` を追加します。fzf とエディタを探すときだけ、この値を PATH として使います。

`rex config check` で設定を確認し、エラーがなければ `rex config reload` で反映します。

| editor | ファイルを開く場所 |
|---|---|
| `nvim`（既定） | 元のペインの右に新しいペインを作り、Neovim で開く |
| `vim` | 元のペインの右に新しいペインを作り、Vim で開く |
| `code` | Rex のペインを増やさずに VS Code で開く |

## 使い方

会話のペインで Ctrl+Q に続けて小文字の g を押し、ファイル名の一部を入力します。候補が 1 件でも Enter で確定します。Esc で会話に戻れます。自動確定を防ぐため、この選択画面では `FZF_DEFAULT_OPTS` と `FZF_DEFAULT_OPTS_FILE` を読みません。

- 絶対パスと、元のペインの作業ディレクトリからの相対パスを探します。空白が入る場合は `"docs/my guide.md":8` のように引用符で囲みます
- `src/main.go`、`src/main.go:42`、`src/main.go:42:3` の形式に対応します。行と列は 1 から数えます
- 同じ位置が複数回出てきたときは、最後に出てきたものだけを残し、新しい順に表示します

## テスト

リポジトリのルートで `sh tests/open.sh all` を実行すると、専用の Rex セッションで選択、中止、編集位置、起動引数を確認できます。普段の Rex 設定は変更しません。テストには Rex、fzf、jq、Neovim、Vim が必要です。VS Code はテスト用コマンドで引数を確認します。

実際のキー操作は、設定を反映してからリポジトリのルートで `echo README.md:3:2` を実行して試せます。Ctrl+Q、g の順に押し、`README.md:3:2` を選んで Enter を押します。3 行目の 2 列目が開くことと、エディタを閉じた後に元のペイン数に戻ることを確認してください。
