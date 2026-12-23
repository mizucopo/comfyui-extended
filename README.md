# comfyui-extended

ComfyUI の CUDA 対応 Docker イメージです。モデルの重みは含みません。

## 必要条件

- Docker と NVIDIA Container Toolkit で GPU を利用できる Linux 環境。
- CUDA 13.0 に対応する NVIDIA GPU とドライバー。
- Apple Silicon でのネイティブ GPU 実行には対応しません。

## 公開イメージで起動する

[最新の安定版 Release](https://github.com/mizucopo/comfyui-extended/releases/latest) の
「Docker Images」で、`docker pull` に続く固定タグ付きのイメージ名を確認し、
次の例の `IMAGE` に指定します。ソースの取得やビルドは不要です。

ここで使う [`0.41.3-r18`](https://github.com/mizucopo/comfyui-extended/releases/tag/0.41.3-r18) は
`linux/amd64` 専用です。`linux/arm64` では[ソースからビルド](#ソースからビルドする)できます。

モデルと出力を保存したいディレクトリで実行します。

```sh
IMAGE=mizucopo/comfyui-extended:0.41.3-r18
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

### 既定の起動設定

コンテナ内では `python main.py` が `--listen 0.0.0.0 --port 8188` で待ち受けます。
上の例ではホストのループバックアドレスにだけポートを公開します。custom nodes は同梱の
[ComfyUI-GGUF（leejet fork）](https://github.com/leejet/ComfyUI-GGUF) だけを許可し、
partner nodes は無効です。

### 起動引数の追加と上書き

イメージ名の後に指定した引数は、既定の引数に続けて ComfyUI に渡されます。
`--lowvram` を追加する場合も、待受設定と同梱ノードの許可設定が適用されます。
以下の例は同じシェルの `IMAGE` を使い、起動確認用にマウントを省略しています。

```sh
docker run --rm --gpus all -p 127.0.0.1:8188:8188 "$IMAGE" --lowvram
```

`--listen`、`--port`、`--whitelist-custom-nodes` は後に指定した値が優先されます。
許可リストを指定し直す場合は、有効にしたいノードをすべて列挙してください。
起動引数を一式指定するには、イメージ名の前に `--entrypoint python`、
イメージ名の後に `main.py` と必要な引数を指定します。
ComfyUI には `main.py` の後の引数だけが渡されます。

```sh
docker run --rm --gpus all -p 127.0.0.1:8190:8190 --entrypoint python \
  "$IMAGE" main.py --listen 0.0.0.0 --port 8190 --disable-all-custom-nodes --disable-partner-nodes
```

GPU やモデルを使わず CLI を確認する場合は、次を実行します。

```sh
docker run --rm "$IMAGE" --cpu --help
```

## データの保存先

| 用途 | コンテナ内のパス |
| --- | --- |
| モデル | `/opt/ComfyUI/models`（読み取り専用を推奨） |
| Hugging Face cache | `/models/huggingface` |
| 入力・出力・ユーザー設定 | `/opt/ComfyUI/input`、`/opt/ComfyUI/output`、`/opt/ComfyUI/user` |
| custom nodes | `/opt/ComfyUI/custom_nodes`（同梱の ComfyUI-GGUF のみ有効） |

任意の UID/GID で実行する場合は、データ保存先と一時領域に書き込み権限を設定してください。
`HOME` は `/tmp`、アプリの一時領域は `/opt/ComfyUI/temp` と `/opt/ComfyUI/previews` です。
GPU での生成やモデルの互換性は実機で別途確認してください。

## Qwen-Image 2.1 GGUF

[配布元のモデル](https://huggingface.co/abenzerps/Qwen-Image-2.1-Uncensored-Quantized#usage)
と別途必要なテキストエンコーダー・VAE を、マウントするモデルディレクトリへ配置します。

| ファイル | `models/` 以下の配置先 | 使用ノード |
| --- | --- | --- |
| `qwen-image-2.1-UC-BF16.gguf` | `diffusion_models/` | `Unet Loader (GGUF)` |
| `qwen3vl_8b_bf16.safetensors` | `text_encoders/` | 標準 `CLIPLoader`（type: `qwen_image`） |
| `qwen_image_2.1_vae_bf16.safetensors` | `vae/` | 標準 `VAELoader` |

ワークフローの `UNETLoader` を `Unet Loader (GGUF)` に置き換えます。
`custom_nodes` 全体をマウントすると同梱ノードが隠れるため、通常はマウント不要です。
モデル本体の読み込み・GPU 推論は未検証です。

従来の SD 1.5 は `v1-5-pruned-emaonly.safetensors` を `models/checkpoints/` に配置し、
別の SD 1.5 ワークフローで標準 `CheckpointLoaderSimple` を使用できます。

## ソースからビルドする

開発・検証用にビルドする場合は、リポジトリのルートで Docker Buildx を使い、
ローカル用のタグ `comfyui-extended:local` を付けます。
現行の [Dockerfile](Dockerfile) は `linux/amd64` と `linux/arm64` に対応しています。
どちらも CUDA 版の PyTorch と cuDNN をダウンロードするため、十分な空き容量が必要です。

```sh
docker buildx build --load -t comfyui-extended:local .
docker run --rm --gpus all -p 127.0.0.1:8188:8188 comfyui-extended:local
```

ComfyUI の[公式タグ](https://github.com/Comfy-Org/ComfyUI/tags)は `vx.y.z` 形式です。
使用する版は [version](version)、PyTorch のバージョンと NVIDIA CUDA ベースの固定 digest は
[Dockerfile](Dockerfile) を確認してください。

### イメージの検査

PR と公開時は共通の [Dockerfile](Dockerfile) で `linux/amd64` と `linux/arm64` をビルドします。
ローカルでは Python 3.14 を `python3` で使えるようにして、
ビルド済みのイメージを指定します。GPU やモデルを使わずに、採番と版の整合性、
CUDA 対応の PyTorch と cuDNN、起動引数の追加・上書き、GGUF と標準ノードの登録を検査できます。

```sh
bash tests/docker_release_checks.sh
bash tests/docker_smoke.sh comfyui-extended:local
```

## イメージの公開

Docker Hub の公開先は
[`mizucopo/comfyui-extended`](https://hub.docker.com/r/mizucopo/comfyui-extended) です。
公開する PR には [CONTRIBUTING.md](CONTRIBUTING.md#リリース分類) に従って分類ラベルと理由を設定します。
main への squash merge 後にテスト・ビルドが成功すると公開されます。
分類ラベルがない場合は公開を見送ります。詳しくは [docs/release.md](docs/release.md) を参照してください。

`version` は上流タグの `v` を除いた値です。イメージ・Git タグ・Release 名は
初回が `x.y.z`、同じ上流版の改訂が `x.y.z-r1` 以降になります。
上流版の更新時は `revision` を空にし、同じ版の改訂番号は公開時に自動採番します。

上流版を更新する場合、Dockerfile 冒頭の `COMFYUI_VERSION` を `version` と揃え、
`COMFYUI_COMMIT` はその公式タグが指す commit に更新します。ビルドは公式タグの
SHA を照合します。CUDA ベースを更新する場合は `PYTORCH_IMAGE` のタグと
両アーキテクチャを含むマニフェストの digest を同時に更新してください。
PyTorch の更新時は Dockerfile 内の `torch`、`torchvision`、`torchaudio` の組み合わせを
両アーキテクチャで確認します。これらの更新だけなら `version` と `revision` は変更しません。
