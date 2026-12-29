# ComfyUI の起動設定とデータ保存

README の公開イメージで起動した後に、必要な起動引数や保存先を変更するための手順です。

## 既定の起動設定

コンテナ内では `python main.py` が `--listen 0.0.0.0 --port 8188` で待ち受けます。
README の起動例ではホストのループバックアドレスにだけポートを公開します。
custom nodes は同梱の ComfyUI-GGUF だけを許可し、partner nodes は無効です。

GGUF 形式のモデルには `Unet Loader (GGUF)` などのノードを使えます。
対応するモデルはイメージのタグによって異なります。現行の [Dockerfile](../Dockerfile) では
[city96/ComfyUI-GGUF](https://github.com/city96/ComfyUI-GGUF) を
`COMFYUI_GGUF_COMMIT` で指定したコミットに固定しています。

## 起動引数の追加と上書き

イメージ名の後に指定した引数は、既定の引数に続けて ComfyUI に渡されます。
`--lowvram` を追加する場合も、待受設定と同梱ノードの許可設定が適用されます。
以下の例は README の起動例と同じシェルの `IMAGE` を使い、起動確認用にマウントを省略しています。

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
