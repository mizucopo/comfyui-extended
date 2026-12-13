# Docker のビルド入力

ルートの `.dockerignore` はすべての Docker プロジェクトで同じです。Copier で更新し、共通ポリシーで差分を検査します。ローカルの許可ルールや優先される `Dockerfile.dockerignore` は追加しないでください。

## 共通の配置

最初に全ファイルを除外し、次の入力だけを許可します。

- ルートの `Dockerfile`、`README.md`、Rust と Python のマニフェスト、ロックファイル、ツールチェーン設定。
- `src/` 以下の `.rs`、`.py`、`.sh`。起動用のシェルスクリプトもここに配置します。
- `tests/` 直下の Rust テストと `tests/fixtures/public/` 以下の公開用テストデータ。実際の認証情報や業務データを入れないでください。

末尾で `.git`、`.env`、`.env.*`、Python のキャッシュ、仮想環境を除外します。Dockerfile ではステージごとに必要なファイルを明示してコピーし、テストデータを実行用イメージに入れないでください。

## 移行と検査

旧版で追加した入力は共通の配置に移し、Dockerfile、テスト、パスを参照する手順を合わせて更新します。ルートのコンテキストは `.` を使用します。共通設定にない入力が必要なら repo-template 側のルールとテストを更新してください。

`docker buildx build --check .` と実ビルドを行い、テストステージがある場合は `docker buildx build --target test .` も確認してください。
