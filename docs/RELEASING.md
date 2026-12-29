# rex-jump の公開前チェック

リポジトリの公開とリリースは別々に進めます。CI は検証だけを行い、タグや GitHub Release は作成しません。

## 初回公開の準備

- 公開先が `U5K492/rex-jump` であることを確認する。異なる場合は [SECURITY.md](../SECURITY.md) のリンクと [CODEOWNERS](../.github/CODEOWNERS) を見直す
- 著作権者と [MIT ライセンス](../LICENSE) を確認し、公開する履歴と画像に個人用のパス、実際の会話、認証情報が含まれていないかを確認する
- GitHub で非公開の脆弱性報告を有効にし、報告フォームのリンクを確認する

## 動作確認

1. リポジトリのルートで次のコマンドを実行する
2. [英語版](../README.md)と[日本語版](../README.ja.md)の設定例を確認する。macOS の Rex で実際に Ctrl+Q、g と押し、Esc で戻れることと Enter で指定行を開けることを確かめる
3. Neovim と Vim では右ペインの位置を、VS Code ではカーソル位置と Rex のペイン数が変わらないことを確認する。自動テストで VS Code を確認できるのは CLI に渡す引数まで

```sh
git status --short
luajit tests/paths.lua
rex config check tests/init.lua
sh tests/open.sh all
```

## タグを付ける場合

公開するコミットとバージョンを決めてから、次の例のタグ名を置き換えてください。タグの形式は `vMAJOR.MINOR.PATCH` です。

```sh
tag=v0.1.0
sh scripts/check-release.sh "$tag" &&
git tag -a "$tag" -m "rex-jump $tag" &&
git push origin "refs/tags/$tag"
```

タグの [CI](../.github/workflows/ci.yml) が通ったことを確認し、既存のタグを選んで GitHub Release を作成します。変更点、設定の移行手順、確認した環境を記載します。公開後の修正には新しいタグを使います。
