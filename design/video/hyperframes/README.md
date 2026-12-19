# X 用の紹介動画（HyperFrames）

HTML と GSAP で書いた動画を、[HyperFrames](https://github.com/heygen-com/hyperframes) で MP4 にする。

- 本体：`index.html`（1080×1080・30fps）
- 素材：`assets/shots/`（CI で撮った架空のデータの画面）、`assets/icon.png`（アプリのアイコン）
- 文字：`assets/fonts/`（Noto Sans CJK JP を、使う文字だけに減らしたもの。`subset_fonts.py` で作る）
- 書き出し：`../out/x-promo-hf.mp4`

```sh
export HYPERFRAMES_NO_TELEMETRY=1   # 利用状況を送らない
npx hyperframes check
npx hyperframes render -o ../out/x-promo-hf.mp4
```

1.0 で使える機能だけを載せる（Google 連携と英語はまだ載せない）。
