# comfyui-extended

ComfyUI の CUDA 対応 Docker イメージです。モデルの重みは含みません。GPU でワークフローを実行でき、ComfyUI-GGUF ノードも利用できます。

公開イメージ: [mizucopo/comfyui-extended](https://hub.docker.com/r/mizucopo/comfyui-extended)

## 必要条件

- Docker と NVIDIA Container Toolkit で GPU を利用できる Linux 環境。
- CUDA 13.2 に対応する NVIDIA GPU とドライバー。
- Apple Silicon でのネイティブ GPU 実行には対応しません。

## 公開イメージで起動する

[最新の安定版 Release](https://github.com/mizucopo/comfyui-extended/releases/latest) の
「Docker Images」で、`docker pull` に続く固定タグ付きのイメージ名を確認し、
次の例の `IMAGE` に指定します。ソースの取得やビルドは不要です。

公開済みの `0.50.0-r1` は `linux/amd64` と `linux/arm64` に対応しています。以前の固定タグには AMD64 専用のものがあるため、対象タグの対応プラットフォームを確認してください。

モデルと出力を保存したいディレクトリで実行します。

```sh
IMAGE=mizucopo/comfyui-extended:0.50.0-r1
docker pull "$IMAGE"
mkdir -p models output
docker run --rm --gpus all -p 127.0.0.1:8188:8188 \
  -v "$PWD/models:/opt/ComfyUI/models:ro" \
  -v "$PWD/output:/opt/ComfyUI/output" \
  "$IMAGE"
```

起動後、同じマシンのブラウザーで [http://127.0.0.1:8188](http://127.0.0.1:8188) を開きます。
「テンプレート」が表示されたら閉じてください。ComfyUI のワークフロー編集画面が表示されれば起動成功です。

`Ctrl+C` で停止するとコンテナは削除されますが、ホストの `models/`（コンテナからは読み取り専用）と
`output/` は残ります。

## 文書索引

- [起動設定とデータ保存](docs/usage.md)
- [イメージのビルド・保守](docs/image-maintenance.md)
- [エージェントの作業指針](AGENTS.md)
