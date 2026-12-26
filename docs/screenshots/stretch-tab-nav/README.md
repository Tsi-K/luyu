# v0.11.0「伸缩标签」真实构建实拍与动效

这里的图片与视频均为 **v0.11.0+57 release Flutter Web 构建**在干净 headless Chrome 中的真实运行结果。测试使用隔离的临时浏览器档案（本机 localStorage 的测试学习进度与静音阿游），未读取或改动任何真实用户数据；素材不参与 App 构建。

## 静态实拍

| 文件 | 视口 | 实际画面 |
| --- | --- | --- |
| `stretch-mobile-santai.png` | 390×844 CSS，@2x → 780×1688 | 手机、默认手帖亮色，首页选中：暖纸悬浮托盘内，深绿松石胶囊包住白色首页图标与「首页」，其余四入口只有圆头图标。 |
| `stretch-mobile-santai-profile.png` | 同上 | 真实点击「我的」后，选中胶囊滑到右端并加宽包入「我的」；旧首页缩回图标。画面上是真实的个人页。 |
| `stretch-mobile-mango.png` | 同上 | 手机、Mango 南洋汽水亮色，首页胶囊为芒果主题的紫色 `pop`，其余图标保留珊瑚、青绿、莓红汽水色。 |
| `stretch-mobile-mango-progress.png` | 同上 | 真实点击「进度」后，胶囊为当前主题的莓红色 `pop` 配 `onPop`，展示主题取色随栏目切换。 |
| `stretch-desktop-santai.png` | 1440×900 | 桌面横屏、默认手帖亮色：232px 侧栏内立起圆角暖纸托盘，首页是一枚横向抽开的深绿松石胶囊，其余入口居中图标。 |
| `stretch-desktop-santai-profile.png` | 同上 | 真实点击「我的」后的个人页；左上托盘与其余桌面布局保持原位。 |
| `stretch-desktop-night.png` | 同上 | 夜间经典主题：深色纸托盘内胶囊改用亮薄荷实色配深墨字，其他图标保持低噪点中性色。 |

## 真实动效录制

- `stretch-mobile-santai.mp4`：390×844 实际 screencast 像素，30fps，5.51 秒。由真实指针事件依次点击课程→闯关→进度→我的→首页；每一段均显示旧胶囊缩回、图标文字交接、高光滑移与宽度伸缩。编码按真实时间戳重采样，不改动作时长。
- `stretch-desktop-santai.mp4`：1440×900，30fps，5.52 秒；同样按真实指针点击展示左侧纵向抽签，正文页面随栏目真实切换。
- `stretch-mobile-santai-dock.gif`：从真实手机录制裁出底部托盘并放大至 780×252，15fps 循环，约5.32秒，供快速查看动作。

录制经由 Chrome DevTools Protocol `Page.startScreencast`，不是把参考视频裁剪重编码，也不是早前概念 HTML 的录屏。录制结束后核对：**0 运行时异常、0 失败本地资源请求、0 HTTP ≥400 响应**。

## 构建与测试对应

- 新增四组行为测试 `test/design/stretch_tab_nav_test.dart`；全量 **739 通过、1 跳过、0 失败**；`flutter analyze --no-pub --no-fatal-infos` 无问题。更多实现与取舍见 `docs/release-notes-v0.11.0.md`。
- 隔离档案用于呈现一个有内容的首页；普通用户自己的进度、主题、语言与存档会原样驱动相同的胶囊宽度、颜色和选中状态。此目录只是发布证据，不是 App 运行时依赖。
