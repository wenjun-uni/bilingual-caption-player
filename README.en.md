# Bilingual caption player

![Bilingual Caption Player](showcase/cover.svg)

[简体中文](README.md) · [Architecture & roadmap · 中文](DEVELOPMENT.md) · [Checks](https://github.com/wenjun-uni/bilingual-caption-player/actions/workflows/checks.yml) · **[Open player](https://wenjun-uni-projects.wenjunzeng.chatgpt.site/demo/bilingual-caption-player/)** · [Releases](https://github.com/wenjun-uni/bilingual-caption-player/releases)

Compile a Chinese and English subtitle track into a self-contained HTML player, then select a local video and jump between lines. The video stays on your computer.

![Bilingual Caption Player · Sample session](showcase/preview.png)

## Build and watch

Use Python 3.9 or later and a modern browser. Run `python3 build.py` in the repository root. Open `player.html` and choose **打开本地视频**. The default caption example spans eight seconds. Press Space to play or pause and F for fullscreen.

## Supply captions

Copy `example.json` to `captions.json`. Each row contains start and end times in integer milliseconds, then Chinese and English text. Keep the rows ordered and avoid overlaps.

```json
[[0, 1800, "欢迎回来。", "Welcome back."]]
```

Run `python3 build.py captions.json` and reopen the page. The generated HTML embeds the transcript. Treat it as private if the captions are sensitive. The selected video is never bundled.

## Optional Mac launcher

With Xcode Command Line Tools installed, run `python3 makeapp.py player.html CaptionPlayer.app`. Choose an unused output path. This locally signed launcher serves the page over loopback to a browser.

## Related projects

[Speaking Lab](https://github.com/wenjun-uni/speaking-lab) · [LivePair](https://github.com/wenjun-uni/livepair) · [All projects](https://github.com/wenjun-uni/wenjun-uni)

## License

[MIT](LICENSE) applies to the original code contributed here. Upstream code, third-party data, assets and trademarks retain their own terms.
