# 双语对照播放器 · 开发指南

[使用说明](README.md) · [English](README.en.md)

## 运行路径

```mermaid
flowchart TD
    A["字幕 JSON"] --> B["build.py 时间检查"] --> C["字幕和章节索引"]
    D["template.html"] --> E["生成 player.html"]
    C --> E
    E --> F["浏览器逐句跳转"]
    G["本地选择视频"] --> F
```

`build.py` 逐行检查四个字段，要求前一条结束时间不晚于下一条开始时间，并每隔 30 条生成一个章节入口。`template.html` 提供交互界面。可选的 `makeapp.py` 使用 `launcher/Player.m` 构建本机启动器。

## 怎样验证改动

1. 执行 `python3 build.py`，在生成的 `player.html` 中选择自己有权使用的短片。检查字幕点击定位、空格暂停与 F 全屏。
2. 在样例副本中让第二条字幕提前到第一条结束之前，执行 `python3 build.py captions.json`，应收到包含行号的错误。
3. 修复时间后重新构建，核对中英文切换和隐藏对照稿。分发 HTML 前检查其中嵌入的字幕。

## 后续计划

- 为常见字幕格式增加转换到 JSON 的入口。
- 支持按段落手动指定章节标题。
