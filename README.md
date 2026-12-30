# 双语对照播放器

![Bilingual Caption Player](showcase/cover.svg)

[English](README.en.md) · [架构、开发与路线图](DEVELOPMENT.md) · [自动测试](https://github.com/wenjun-uni/bilingual-caption-player/actions/workflows/checks.yml) · **[字幕播放器](https://wenjun-uni-projects.wenjunzeng.chatgpt.site/demo/bilingual-caption-player/)** · [发布版本](https://github.com/wenjun-uni/bilingual-caption-player/releases)

把一份中英字幕编译为本地 HTML。选取你自己的视频，就能对照逐句字幕、点击跳转、隐藏对照稿、切换语言或全屏播放。无需登录或上传媒体。

![Bilingual Caption Player · 示例画面](showcase/preview.png)

## 生成网页

需要 Python 3.9 以上和现代浏览器，使用标准库。

```sh
python3 build.py
```

打开生成的 `player.html`，选择「打开本地视频」。默认的 8 秒示例用于检验界面。按空格切换播放状态，按 F 进入或退出全屏。

## 导入自己的字幕

复制 `example.json` 为 `captions.json`。每行依次是开始毫秒、结束毫秒、中文、英文。时间按顺序排列且不要重叠。

```json
[[0, 1800, "欢迎回来。", "Welcome back."]]
```

运行 `python3 build.py captions.json` 重新生成网页。生成物包含字幕，视频始终由你在本机选取。

## 可选的 macOS 打包

安装 Xcode 命令行工具后运行以下命令。生成的是本机临时签名的启动器，通过回环地址在浏览器中打开页面，不包含视频。输出目录必须尚不存在。

```sh
python3 makeapp.py player.html CaptionPlayer.app
```

## 相关项目

[Speaking Lab](https://github.com/wenjun-uni/speaking-lab) · [LivePair](https://github.com/wenjun-uni/livepair) · [作品目录](https://github.com/wenjun-uni/wenjun-uni)

## 许可范围

本项目的原创代码采用 [MIT 许可](LICENSE)。上游代码、第三方数据、素材和商标分别遵循原有条款。
