# rex-jump

[English](README.md) · [脆弱性の報告](SECURITY.md) · [MIT ライセンス](LICENSE)

<img src="assets/rex-jump.svg" width="72" height="72" alt="コードの行を移動する矢印">

[Rex](https://www.superlogical.com/rex) の会話やログからファイルを選び、エディタで指定行を開けます。**Ctrl+Q** に続けて **g** を押すと、今のペインの出力を [fzf](https://github.com/junegunn/fzf) で検索できます。**Enter** で開き、**Esc** で中止します。候補が 1 件でも自動では開きません。

![fzf で src/main.go:42 を選び、Neovim で 42 行目を開く例](media/preview.svg)

## macOS での設定

ローカルの Rex セッションで使います。fzf と下表のエディタのいずれかを用意してください。Lua は Rex が実行し、ファイルの存在確認には macOS 標準の Bash を使います。

1. リポジトリを ZIP でダウンロードし、使い続ける場所に展開します。4 つの Lua ファイルは同じディレクトリに置き、読み込む前に内容を確認してください
2. `~/.config/rex/init.lua` に次の設定を追加します。`/absolute/path/to/rex-jump` は `rex-jump.lua` があるディレクトリの絶対パスに置き換えてください。既存のキー割り当てと重なる場合は `key` を変更します

```lua
package.path = [[/absolute/path/to/rex-jump/?.lua;]] .. package.path
require("rex-jump").setup({
  key = "ctrl+q>g",
  editor = "nvim",
})
```

3. `rex config check && rex config reload` を実行します
4. Rex のペインで展開先に移動し、`echo README.md:3:2` を実行します。**Ctrl+Q** を押して離し、小文字の **g** を押します。`README.md:3:2` を選んで **Enter** を押すと、3 行 2 列目に移動します

## エディタの選び方

| `editor` | ファイルを開く場所 |
| --- | --- |
| `nvim`（既定） | 右の新しいペインで Neovim を起動 |
| `vim` | 右の新しいペインで Vim を起動 |
| `code` | VS Code の CLI に渡す。Rex のペイン数は変わらない |

Rex サーバーは対話シェルの alias を使いません。`vim` を Neovim の別名にしている場合も、Neovim を使うには `nvim` を指定してください。

Rex が fzf やエディタを見つけられない場合は `setup` に `search_path = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin",` を追加し、手順 3 を繰り返します。この 2 つのコマンドを探すときだけ PATH を上書きします。キーの登録は `rex keymap | grep rex_jump` で確認できます。

## 候補に出るファイル

- `README.md`、`src/main.go:42`、`src/main.go:42:3`、`"docs/my guide.md":8` のように書かれた実在するファイルが対象
  空白を含むパスは引用符で囲む
  行と列は 1 から数え、Vim と Neovim の列はバイト単位で指定する
- 絶対パスと、キーを押したときの作業ディレクトリを基準にした相対パスを扱う
  以前の出力が別のディレクトリを指す場合があるため、開く前にパスを確認する
- 同じ位置は最後の 1 件だけを残し、検索前は新しい順に並べる
  同じファイルでも行が違えば別の候補になる

自動確定を防ぐため、選択画面では `FZF_DEFAULT_OPTS` と `FZF_DEFAULT_OPTS_FILE` を読みません。起動時にペインの出力を読み、プロジェクト外を含めてローカルでパスを確認します。詳しくは[脅威モデル](docs/THREAT_MODEL.md)を参照してください。

## 更新と削除

更新するには変更内容を確認し、4 つの Lua ファイルをまとめて差し替えて手順 3 を繰り返します。削除する場合は設定の追加分を取り除き、設定の検査と再読み込みを済ませてから展開先を削除します。

## テスト

リポジトリのルートで `luajit tests/paths.lua` を実行するとパスの判定を検証できます。macOS では Rex、fzf、jq、Neovim、Vim を用意し、`sh tests/open.sh all` を実行してください。専用の一時セッションを作成し、VS Code はテスト用の CLI で引数を確認します。手動での確認項目は[リリース手順](docs/RELEASING.md)にまとめています。
