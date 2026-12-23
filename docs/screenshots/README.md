# 旅语 Lvyu v0.9.12 · 当前真实界面截图

本目录的 **18 张 `v0912-*.png`** 全部来自 **v0.9.12+48 最终 Web 构建**（Chromium，2026-12-23）。桌面为 1280×800；手机为 390×844、360×640 与 320×640 的实际响应式布局。不是设计稿、模拟图或旧版本留存；v0.9.11 及更早截图已移除，仓库只保留当前版本事实源。

| 看什么 | 当前截图 |
| --- | --- |
| 「我的」个人快捷工具条 · 桌面 | [`v0912-profile-classic.png`](v0912-profile-classic.png)（手帖经典深色：外观暖金、语言主色、目标赤陶、更新成功绿四枚小邮票 + 分隔线 + 实心齿轮）、[`v0912-profile-mango.png`](v0912-profile-mango.png)（芒果汽水浅色：四枚 `wash/onWash` 汽水邮票 + 主色齿轮） |
| 快捷工具条 · Android 适配 | [`v0912-profile-mobile-390.png`](v0912-profile-mobile-390.png)（390×844：外观、语言、更新 + 齿轮，学习目标留桌面）、[`v0912-profile-mobile-360.png`](v0912-profile-mobile-360.png)（360×640 同 compact，无溢出）、[`v0912-profile-mobile-320.png`](v0912-profile-mobile-320.png)（320×640 极窄降级：外观 + 更多 + 齿轮） |
| 外观快捷面板 | [`v0912-appearance-mango.png`](v0912-appearance-mango.png)（从经典深色打开，面板内切到芒果汽水浅色后背景、文字、色点随当前主题即时重绘；明暗三选一 + 8 套主题预览 + 字体字号入口） |
| 新手指引 · 桌面与 Android | [`v0912-guide-desktop.png`](v0912-guide-desktop.png)（第 1/11 站：金色高亮完整套住今日一句卡，箭头指向下方说明卡）、[`v0912-guide-mobile-390.png`](v0912-guide-mobile-390.png)（390×844）、[`v0912-guide-mobile-360.png`](v0912-guide-mobile-360.png)（360×640） |
| 四款南洋汽水真实首页 | [`v0912-home-fizz-mango.png`](v0912-home-fizz-mango.png)、[`v0912-home-fizz-telang.png`](v0912-home-fizz-telang.png)、[`v0912-home-fizz-pandan.png`](v0912-home-fizz-pandan.png)、[`v0912-home-fizz-naga.png`](v0912-home-fizz-naga.png)、[`v0912-home-fizz-telang-dark.png`](v0912-home-fizz-telang-dark.png)（暗色霓虹） |
| 关于与内置更新说明 | [`v0912-about.png`](v0912-about.png)（关于卡显示 v0.9.12 摘要与顶栏工具条）、[`v0912-whats-new.png`](v0912-whats-new.png)（v0.9.12 内置中文更新说明） |
| 旧版用户首开升级公告 | [`v0912-upgrade-dialog.png`](v0912-upgrade-dialog.png)（头图、标题、导语与前三张亮点）、[`v0912-upgrade-dialog-bottom.png`](v0912-upgrade-dialog-bottom.png)（四张亮点卡完整、查看完整说明与「开始体验」） |

补充证据范围：

- 新手指引第 8 站「我的：头像与学习档案」无高光问题由 `test/features/guided_tour_test.dart` 的 **14 个用例**覆盖：桌面 1280×800、Android 360×640 / 390×844 从「我的 → 关于」底部重开，以及三视口五个一级页全部保留深滚动偏移后从首页重开；逐站断言 11 站的「真实目标矩形 → 遮罩 hole → 箭头 target」一致且说明卡不遮目标。上面的真实截图展示同一修复后的第 1 站实际渲染。
- 顶栏更新图标的小圆点／后台下载进度环／恢复浮窗、学习目标滚动高亮与「更多」面板交互需要真实更新任务或手势触发，静态 Web 预览不伪造截图；由 `test/features/profile/profile_quick_tools_test.dart` 的 14 个组件用例覆盖，包含 900 桌面、360/390/320 窄屏、大字号、三语、键盘与语义。
- 截图为中文界面、初始学习状态，不含真实用户学习记录；昵称「阿明」为全新预览档案。升级公告通过把浏览器本地已读版本临时设为 `0.9.11` 后刷新触发，点击「开始体验」后确认写回 `0.9.12`。
- 当前设计规范见 [`design/v0910/themes/NANYANG_FIZZ.md`](../../design/v0910/themes/NANYANG_FIZZ.md) 与 [`docs/DESIGN.md`](../DESIGN.md) §20–§21。
