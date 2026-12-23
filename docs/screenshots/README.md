# 旅语 Lvyu v0.9.14 · 当前真实界面截图

本目录的 **18 张 `v0914-*.png`** 对应 **v0.9.14+50**。其中 11 张是最终 Web 构建在 Chromium 的实拍（桌面 1280×800、手机 390×844 与 360×640）；头像裁切 3 张来自 Flutter 组件测试渲染器（390 宽真实组件，取消／缩放／确认保存全流程），阿游 4 张是由运行时同一个 `CustomPainter`／浮标组件直接渲染的画册与预览。不是设计稿或旧版本截图；v0.9.13 及更早截图已移除。

| 看什么 | 当前截图 |
| --- | --- |
| 自适应顶栏 · 桌面与 Android | [`v0914-profile-mango-desktop.png`](v0914-profile-mango-desktop.png)（芒果汽水浅色，四枚小邮票＋分隔线＋齿轮全部显示，左下角为新人形阿游）、[`v0914-profile-classic-desktop.png`](v0914-profile-classic-desktop.png)（手帖经典深色）、[`v0914-profile-mango-mobile390.png`](v0914-profile-mango-mobile390.png)（390×844：外观／语言／学习目标／更新＋齿轮全部放下，没有提前收进更多）、[`v0914-profile-mobile360.png`](v0914-profile-mobile360.png)（360×640 同样全显示） |
| 首页 · 阿游提醒与「开始学词」入口 | [`v0914-home-mango-ayou.png`](v0914-home-mango-ayou.png)（芒果汽水：左下全身人形阿游＋今日任务气泡，右下新增「生词学习 · 开始学词」主色入口）、[`v0914-home-classic-dark-ayou.png`](v0914-home-classic-dark-ayou.png)（手帖经典深色，同布局） |
| 下拉式选择器 · 实际 Web | [`v0914-appearance-sheet.png`](v0914-appearance-sheet.png)（外观面板收起：明暗模式与主题配色各只显示当前值，不再铺三枚 chip 与八张色卡）、[`v0914-appearance-theme-dropdown.png`](v0914-appearance-theme-dropdown.png)（展开八套主题菜单）、[`v0914-settings-dropdowns.png`](v0914-settings-dropdowns.png)（设置页语言／明暗／主题／字号均为下拉字段） |
| 阿游的衣橱 · 实际 Web | [`v0914-wardrobe.png`](v0914-wardrobe.png)（设置页「阿游的衣橱」：海岛向导、蜡染诗人、茶室伙伴、雨林探索者四张立绘卡，当前海岛向导）、[`v0914-wardrobe-switched.png`](v0914-wardrobe-switched.png)（点选蜡染诗人后：卡片选中、当前造型文案更新，左下全局浮标同步变成靛蓝衬衫与圆眼镜） |
| 头像裁切 · 真实组件渲染 | [`v0914-avatar-crop-dialog.png`](v0914-avatar-crop-dialog.png)（选图后先进入裁切：拖拽工作区、圆形取景与压暗遮罩、右上缩略预览、1×–4× 滑杆、重置／取消／确认）、[`v0914-avatar-crop-zoomed.png`](v0914-avatar-crop-zoomed.png)（放大并拖动后预览随之更新）、[`v0914-profile-custom-avatar.png`](v0914-profile-custom-avatar.png)（确认后才裁成 256px JPEG 并显示新头像） |
| 阿游人形角色 · 四套造型 | [`v0914-ayou-looks.png`](v0914-ayou-looks.png)（海岛向导、蜡染诗人、茶室伙伴、雨林探索者全身立绘；无圆形底框） |
| 阿游 · 八种动作表情 | [`v0914-ayou-poses.png`](v0914-ayou-poses.png)（待机、问候、讲解、开心、倾听、思考、提醒、困倦；手势、头身与表情不同） |
| 阿游 · 时段与久学提醒 | [`v0914-ayou-time-reminders.png`](v0914-ayou-time-reminders.png)（早晨、午间、午后、傍晚、夜间、连续学习 45 分钟；人物挂饰与三语文案同步）、[`v0914-ayou-badge-preview.png`](v0914-ayou-badge-preview.png)（真实浮标 2× 预览：透明底全身角色＋脚边名称牌） |

补充证据范围：

- **头像裁切**：`test/features/profile/avatar_crop_test.dart` 6 条覆盖归一化数学、红左蓝右像素裁切、拖拽／缩放／重置／取消／确认持久化、320 马来文特大字号。Web 浏览器自动选择本机文件不是静默可做的操作，因此这三张采用真实组件测试渲染；文件选择、EXIF 与编码逻辑均有单元／组件测试。
- **生词本**：静态截图不含用户学习记录，故未伪造学习页、复习轮次或完成页画面；`test/features/vocab/vocab_flow_test.dart` 11 条＋`vocab_state_machine_test.dart` 6 条覆盖未收藏「认识了」不收录、显式收藏、待学／到期／已掌握队列、旧存档迁移、首页／我的／生词页入口、空库先收词、自评、翻面与再学一轮。首页右下真实可见新入口。
- **更新下载回退**：没有界面改版截图；`android_update_config`、`app_update_controller`、`background_update_manager`、`update_checker` 等恢复 v0.9.11 基线，回归见发布说明。
- **顶栏与下拉**：`profile_top_bar_adaptive_test.dart` 4 条覆盖 900/320/360/390、姓名 2/6/8/12 字、标准／特大字号、不遮姓名；`app_select_test.dart` 2 条覆盖键盘、读屏、减弱动效；字体／字号／主题／语言／每日目标／岗位回归已适配展开再选。
- **阿游**：`ayou_character_v0914_test.dart` 18 条覆盖时段边界、久学 45 分钟、外部提醒注入、状态优先级、四造型持久化与旧存档回退、有限动作与减弱动效、浮标无圆框、衣橱选择实时生效、面板头像／欢迎区便笺与三语窄屏。四张画册由 `AyouCharacter`／`AyouFloatBadge` 同一 painter 渲染。
- 当前真实 Web 实拍均为中文界面、全新预览档案「阿明」；四造型切换在真实 Mango 构建中确认左下浮标即时变为蜡染诗人。
