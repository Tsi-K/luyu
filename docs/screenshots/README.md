# 旅语 Lvyu v0.9.11 · 当前真实界面截图

本目录的 **18 张 `v0911-*.png`** 全部来自 **v0.9.11+47 最终 Web 构建**（Chromium，2026-12-23）。桌面为 1280×800，小屏导览用 390×844 与 360×640 的实际响应式布局；不是设计稿、模拟图或旧版本留存。重复的 `design/preview/shots/` 副本、v0.9.9 历史图与 v0.9.10 演示稿已按「只留当前事实源」清理。

| 看什么 | 当前截图 |
| --- | --- |
| 四款南洋汽水真实首页（亮色） | [`v0911-home-fizz-mango.png`](v0911-home-fizz-mango.png)（芒果汽水：三色渐变＋紫/黄/珊瑚/青四色）、[`v0911-home-fizz-telang.png`](v0911-home-fizz-telang.png)（蝶豆紫蓝）、[`v0911-home-fizz-pandan.png`](v0911-home-fizz-pandan.png)（斑兰薄荷）、[`v0911-home-fizz-naga.png`](v0911-home-fizz-naga.png)（火龙粉紫） |
| 暗色霓虹色板 | [`v0911-home-fizz-telang-dark.png`](v0911-home-fizz-telang-dark.png)（蝶豆紫蓝 · 深色：橙/青/粉三张主线卡） |
| 同屏多色不只首页：芒果汽水五个一级页面 | [`v0911-mango-courses.png`](v0911-mango-courses.png)、[`v0911-mango-academy.png`](v0911-mango-academy.png)、[`v0911-mango-progress.png`](v0911-mango-progress.png)、[`v0911-mango-profile.png`](v0911-mango-profile.png) |
| 设置页 8 套主题分组选择 | [`v0911-settings-mango.png`](v0911-settings-mango.png)（芒果汽水浅色，四色缩略点与背景薄雾展示）、[`v0911-settings-themes-dark.png`](v0911-settings-themes-dark.png)（深色传统主题选中） |
| 新手指引自适应小屏 | [`v0911-guide-mobile-390.png`](v0911-guide-mobile-390.png)（390×844 第 1/11 站：高亮目标完整可见，说明卡在其下方不遮挡）、[`v0911-guide-mobile-360.png`](v0911-guide-mobile-360.png)（360×640 第 1/11 站同一原则）、[`v0911-guide-desktop.png`](v0911-guide-desktop.png)（桌面完整说明卡，位置与箭头随目标实际矩形重新布局） |
| 关于与内置更新说明 | [`v0911-about.png`](v0911-about.png)（关于卡显示 v0.9.11 摘要）、[`v0911-whats-new.png`](v0911-whats-new.png)（v0.9.11 内置中文说明） |
| 旧版用户首开升级公告 | [`v0911-upgrade-dialog.png`](v0911-upgrade-dialog.png)（头图、标题、导语与前三张亮点）、[`v0911-upgrade-dialog-bottom.png`](v0911-upgrade-dialog-bottom.png)（四张亮点卡完整、查看完整说明与「开始体验」） |

补充：后台下载浮窗的收起／展开、拖动、关闭继续下载与恢复按钮属于任务状态交互，Web 静态预览没有待下载更新可供触发，因此没有伪造截图；它由 `test/features/update_status_overlay_test.dart` 覆盖，并在 Android 真机/CI 的更新流程中生效。小屏导览的全部 11 站与 4 种视口由 `test/features/guided_tour_test.dart` 逐一断言，本目录保留第 1 站的 390 与 360 实拍作为真实渲染证据。

截图为中文界面、初始学习状态，不含真实用户学习记录；昵称「阿明」为全新预览档案。升级公告通过把浏览器本地已读版本临时设为 `0.9.10` 后刷新触发，点击「开始体验」后确认写回 `0.9.11`。当前规范见 [`design/v0910/themes/NANYANG_FIZZ.md`](../../design/v0910/themes/NANYANG_FIZZ.md) 与 [`docs/DESIGN.md`](../DESIGN.md) §20。
