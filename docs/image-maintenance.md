# イメージのビルド・保守

## ソースからビルドする

開発・検証用にビルドする場合は、リポジトリのルートで Docker Buildx を使い、
ローカル用のタグ `comfyui-extended:local` を付けます。
現行の [Dockerfile](../Dockerfile) は `linux/amd64` と `linux/arm64` に対応しています。
どちらも CUDA 版の PyTorch と cuDNN をダウンロードするため、十分な空き容量が必要です。

```sh
docker buildx build --load -t comfyui-extended:local .
docker run --rm --gpus all -p 127.0.0.1:8188:8188 comfyui-extended:local
```

ComfyUI の[公式タグ](https://github.com/Comfy-Org/ComfyUI/tags)は `vx.y.z` 形式です。
使用する版は [version](../version)、PyTorch のバージョンと NVIDIA CUDA ベースの固定 digest は
[Dockerfile](../Dockerfile) を確認してください。

### イメージの検査

PR と公開時は共通の [Dockerfile](../Dockerfile) で `linux/amd64` と `linux/arm64` をビルドします。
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
公開する PR には [PR と公開の分類](../CONTRIBUTING.md#リリース分類) に従って分類ラベルと理由を設定します。
main への squash merge 後にテスト・ビルドが成功すると公開されます。
分類ラベルがない場合は公開を見送ります。詳しくは [共通公開と復旧](release.md) を参照してください。

`version` は上流タグの `v` を除いた値です。イメージ・Git タグ・Release 名は
初回が `x.y.z`、同じ上流版の改訂が `x.y.z-r1` 以降になります。
上流版の更新時は `revision` を空にし、同じ版の改訂番号は公開時に自動採番します。

上流版を更新する場合、Dockerfile 冒頭の `COMFYUI_VERSION` を `version` と揃え、
`COMFYUI_COMMIT` はその公式タグが指す commit に更新します。ビルドは公式タグの
SHA を照合します。CUDA ベースを更新する場合は `PYTORCH_IMAGE` のタグと
両アーキテクチャを含むマニフェストの digest を同時に更新してください。
PyTorch の更新時は Dockerfile 内の `torch`、`torchvision`、`torchaudio` の組み合わせを
両アーキテクチャで確認します。これらの更新だけなら `version` と `revision` は変更しません。
