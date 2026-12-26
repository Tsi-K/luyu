# 更新日志

## v0.11.1 — 横屏侧栏「伸缩胶囊」重做（2026-12-26）

- **上一版为什么看不出伸缩**：桌面选中高亮是固定宽度背景块，中文五栏都是两字，亮色下始终约140px；换栏只是纵向换行，宽度不变，未选中又是透明底孤图标，旧行缩回没有可见形体。手机底栏保留，不改课程、存档或解锁。
- **同一枚胶囊三段真实形变**：展开态改由 `_RailItems` 的状态机与单一 `AnimationController` 驱动。静息时一枚约172px宽的 `primary`／`fizz.pop` 实色宽胶囊包住图标与名称；其余四项为看得见的64×44px暖纸小票。点选新栏目后125ms内宽胶囊横向收拢为约64×54px图标核，旧行小票当场露出；随后225ms沿纵轴滑到新行并交接新栏目图标；最后285ms向两边舒展，名称从右侧随边缘露出，宽度按当前语言文字实测，中文约172px，Me／Home等较短或较长英文与马来文自然变化，最长封顶204px。全段约0.635秒。
- **底层不再自己补间**：选中状态切换时重建底层槽位，旧行小票直接以最终小票形体出现，目标行小票直接隐身，只有上层胶囊改变宽窄。移除了会让中间帧出现半透明大残影的隐式 `AnimatedContainer` 宽高淡入淡出；新增中段几何断言（旧实现实测196.06px，新实现64px）并在真实 release 录屏逐帧确认。
- **首帧中文字宽修正**：真实 Web 首次启动曾测到过小字宽导致最小156px把「首页」裁剪。`_RailItemsState` 监听系统字体就绪并在首帧后重测停稳几何，最终 release 实拍完整显示首页且胶囊约172px；新增字体刷新逻辑不打断进行中的动画。
- **主题取色与交互**：经典用 `primary`／`onPrimary`（亮色深绿松石、夜色亮薄荷配深墨），汽水每栏目用 `pop`／`onPop`，未选中暖纸小票保留各栏目图标色。静息小票悬停染主题浅底并横伸到78px，按下轻回弹；选中胶囊无灰色悬停底。收起76px时没有文字空间，选中保持一枚主题色图标核，其余为44px暖纸小票，展开232px再抽成带名称宽胶囊。轨道内宽扩到204px，品牌／提醒／标语补回缩进；行距54px，导航区约270px，最后一行中心仍在默认阿游主动气泡上沿之上。语义、Tooltip、焦点环、透明焦点底、顺序、导览、二级页返回与滚动兜底保留。
- **测试与实录**：`test/design/stretch_tab_nav_test.dart`扩为六组（手机三组、桌面完整几何、减弱动态效果立即落位、快速连点从当前真实中间宽度和纵向位置续接）；`nav_motion_test`改为先收拢再纵向滑落并验证新小票静息／悬停／复位颜色。全量741通过、1跳过、0失败，`flutter analyze --no-pub --no-fatal-infos`无问题。正式v0.11.1+58 release Web在隔离档案实拍1440×900经典亮／夜色、Mango汽水及进度页，真实指针录屏五连切换，最终0运行时异常、0失败资源、0 HTTP≥400。证据在`docs/screenshots/rail-stretch-v0111/`，含正式App分镜、MP4与侧栏GIF；获批设计原型仍留`design/sidebar-stretch-redesign/`仅供追溯。
- **版本与公告**：`0.11.1+58`、`AppMeta.version=0.11.1`；三语关于摘要、首开标题／导语与四张升级卡改写为收拢、滑落、展开、取色边界，中文发布说明`docs/release-notes-v0.11.1.md`与内置`assets/release_notes/notes.md`字节同步。正式Tag发布成功后，`web/download.js`内置无JS／API受阻快照、HTML初始值与多语词典更新为实际v0.11.1：Windows安装器63,943,998字节、Windows ZIP81,513,881、Android APK260,892,619、Web ZIP78,613,986，日期2026.12.26。`product-home.png`替换为正式v0.11.1 release Web在隔离档案1280×800夜色经典下的真实首页：亮薄荷宽胶囊包住首页与深墨图标，四枚深色暖纸小票；三处页面引用与JS默认弹窗缓存查询升至`?v=4`。三张官方页实拍重拍并更新`docs/screenshots/README.md`，在线部署与资产另行核验。

## v0.11.0 — 「伸缩标签」主题色胶囊导航（2026-12-26）

- **手机底栏重做**：`AppBottomNav` 从全宽贴边灰条改为悬浮圆角暖纸托盘，五个入口顺序固定，未选中只露图标；选中项抽成实色胶囊，图标与名称一起居中。切换时同一枚胶囊滑向新目标，宽度由当前字体、字号、语言下的真实标签宽度计算并随过渡伸缩，约0.31秒；连点时从当前实际几何继续，减弱动态效果时立即落位。
- **桌面侧栏同语言转译**：`AppSideRail` 外层仍占232px（折叠76px），内部立起同款4px内缩暖纸托盘。展开态每行48px、行距3px，未选中是居中图标，选中页签向两侧抽成可容标签的实色胶囊；收起态保留主题色小票。文字沿用桌面主字号，底部提醒行压成单行，阿游默认浮标与提醒仍留8px间距。
- **主题取色而非黑白**：经典主题选中胶囊为`primary`、前景`onPrimary`；汽水主题为当前栏目`fizz.pop`配`onPop`，未选中图标保留各栏目汽水色；亮暗各自配对，全部复用已测色板角色。桌面与手机共享同一套取色约定。
- **阿游避让同步**：`AppLayout.bottomNavHeight=79`成为手机底栏唯一高度常量，助手层用它计算底部安全区，更新后的托盘不再被浮标压住。
- **测试**：新增`test/design/stretch_tab_nav_test.dart`四组行为：移动/宽度伸缩/标签交接、经典与汽水亮暗取色、减弱动态效果、桌面英文长标签宽度增长；同步迁移依赖旧常显标签的测试到稳定的`bottomNav.item.N`/`sideRail.item.N`槽位键，并更新汽水高亮颜色断言。全量739通过、1跳过、0失败；`flutter analyze --no-pub --no-fatal-infos`无问题。
- **真实构建与动效证据**：release Web构建在隔离浏览器档案中实拍1440×900桌面与390×844手机，覆盖默认手帖亮色、夜色、Mango汽水主题及个人页；实际点选五入口并录屏，0运行时异常、0失败资源请求。证据在`docs/screenshots/stretch-tab-nav/`（静态实拍、手机与桌面MP4、手机托盘GIF），仅作验证归档，不参与应用构建。
- **官方下载页联动**：`web/download-assets/images/product-home.png`替换为最终v0.11.0 release Web在隔离档案、1280×800夜色经典主题下的真实首页原图：暖纸托盘+亮薄荷首页胶囊；三处首页图与`download.js`默认弹窗同步升到`?v=3`。`download.js`内置无JS/API受阻快照与HTML初始值、发布日期、四个版本化文件名与字节大小全部更新到实际发布的v0.11.0（2026.12.26）。`docs/screenshots/`三张正式页实拍重拍，`release_site_content_test`更新快照与首页图断言。
- **版本与公告**：`0.11.0+57`、`AppMeta.version=0.11.0`；关于摘要、首开升级标题/导语/三语四卡改为伸缩标签的形态、桌面转译、主题取色和可控动效；`docs/release-notes-v0.11.0.md`与内置`assets/release_notes/notes.md`字节同步。课程、存档、解锁与用户数据不改。

## v0.10.2 — 干净重进与「欢迎光临」真实示范（2026-12-25）

- **重进不再闪首次引导**：`lib/app.dart` 的引导门以前把异步读取的 waiting 也画成 `OnboardingPage`，已看过引导的返用用户每次都要先闪一下首次引导再切回首页。现在仅 `true` 进主框架、仅明确 `false` 进首次引导；未确定时只显示静态旅语品牌底色，不放转圈动画。
- **建档判断不再用 400ms 猜**：`AppShell._maybeAskProfile` 旧实现固定等 400ms 便判断有无学习档案，慢盘会把老用户误当成新用户而弹出首次建档面板。`AccountController.load` 现在共用同一次读取 future；`AppShell` 等真实读取结束，`lib/main.dart` 在 `runApp` 前预热随包内容（六份 JSON 约 726KB，是真实加载的课程与示范音索引，不是注册服务）、引导状态与学习档案，返回用户首帧直接是带称呼与进度的主框架。Windows 旧数据迁移仍先于所有 SharedPreferences 读取；损坏/缺失/测试慢读取仍走安全回退，确认无档案的新用户建档照旧。
- **下载页示范与截图统一**：正式下载页改用真实随包的 `exp_service_02.mp3`（工作服务 A1「欢迎光临。」，1.800 秒；旧 `exp_role_guide_01.mp3` 移除）。纸签、示范卡、明信片、三语导语与音频无障碍标签全部同步；`web/download-assets/images/product-home.png` 换成 v0.10.2 真实 Web 构建在隔离测试档案下拍到的「欢迎光临」首页，三处引用与弹窗加 `?v=2`，三语 alt 与三张正式页截图刷新，旧句不再留在文案、替代文本或实拍。
- **版本与回归**：`0.10.2+56`、`AppMeta.version=0.10.2`；新增 `test/core/startup_surface_test.dart` 覆盖慢引导、慢档案、新用户和预热带档案首帧；更新 AppMeta/关于/升级/已读版本与更新测试夹具到新当前版。`flutter analyze --no-pub --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **735 passed / 1 skipped / 0 failed**。正式说明见 [v0.10.2 发布说明](docs/release-notes-v0.10.2.md)，单语中文原字节同步 `assets/release_notes/notes.md`；本轮不改存档格式、课程、解锁规则或现有进度。

## 官网 — 南洋手帖下载页正式上线（2026-12-25）

- **设计迁移**：将获认可的二维“南洋手帖 / Jalan-Jalan”下载页提案完整迁入正式 `web/download.html` / `web/download.css` / `web/download.i18n.js` / `web/download.js`。保留首屏大宋体、四扇真实界面窗、全屏换色章节、真实示范音、四步路线、闯关地图、三态阿游纸签、三张下载登机牌与明信片收尾；只撤掉“独立预览／未替换”标签和 `noindex`，换成官方的发布渠道、动态版本与文件说明。
- **官网资产**：新增 `web/download-assets/` 隔离命名空间（字体、品牌 SVG、真实截图与工作服务示范音 `exp_service_02.mp3`），避免与 Flutter 构建生成的 `assets/` 冲突；旧的平铺产品截图保留兼容，不再由下载页直接引用。
- **示范短句**：主视觉纸签、第一站示范卡、收尾明信片、三语导语与音频无障碍标签统一改用工作服务 A1 短句「欢迎光临。」（配音取自已随包的 `exp.service.02` 示范音，与 `assets/audio/exp_service_02.mp3` 原字节一致）；相比带团口令，更贴近酒店、餐饮、零售与景区接待的共同开口。首页实拍同步换成同一条短句的 v0.10.2 真实 Web 画面（隔离测试档案，不接触本机用户数据），三语替代文本与实际画面一致。
- **真实版本联动**：`download.js` 默认由已核验的 v0.10.2 快照提供无 JS／断网也可点的文件、大小与日期，再请求 GitHub 最新正式 Release。成功时同步主体按钮、收尾 CTA 的当前设备 WASM/安装包链接，四附件文件名与大小、三语标题/日期/模板令牌、窗口与明信片版本章；API 不可用时保留已知快照并标“已知正式版”。Web 设备打开线上应用，Windows/Android 设备直达对应最新附件。
- **回归**：更新 `test/core/release_site_content_test.dart`，断言获认可设计的结构、项目来源、三语官方文案、已撤掉的预览标签、资源新路径及动态数据钩子。应用二进制与本版发布说明不变。

## v0.10.1 — 文旅图鉴、自由手势与不占地图的阿游（2026-12-24）

- **离线文旅图鉴**：新增 `lib/features/handover/culture_atlas.dart`、`culture_atlas_widgets.dart` 与随包的 `assets/maps/malaysia-culture-atlas.json`（与 `design/maps/` 原字节一致）。31 处马来西亚旅行、海岛、海岸、遗产、山林与城镇参考覆盖 13 州和 3 联邦直辖区；核对 Tourism Malaysia、Tourism Perak、UNESCO 与公开地理数据来源，保留中文、英文、马来文名称/短名/摘要与参考坐标。资料核对到 2026-12-24，说明点位不是导航入口，不含实时票价、开放时间或交通班次。
- **分层地图呈现**：`journey_map_view.dart` 新增独立文旅图层，西马概览显示七个重点短名与避让后的邦咯岛、金马仑圆徽；东马显示姆鲁、尼亚洞、西必洛、西巴丹重点短名与诗巫圆徽。短名与圆徽避让锚点及高优先级标记，受遮挡条目放大后逐步出现、目录仍列全。工具条新增 `desk.atlas.toggle` 与 `desk.atlas.directory`，可开关图层、离线浏览全部条目、点标记或目录行读三语摘要和出处。图鉴不参与岗位/地点筛选，不计入十三站，不改解锁、星级、复习或旧存档。
- **地图原生指针手势**：移除背景层 `GestureDetector(onScaleUpdate)`，改由地图最外层 `Listener` 记录指针编号与位置：单指触摸、鼠标拖动按位移除比例平移，双指按间距与焦点中点捏合，滚轮与加减键只变比例；从空白或控件附近起拖都能带动地图，点按仍由子控件处理。Android 单指不再依赖手势竞技场或被边界误判为拖不动。
- **自由缩放与同城细节**：删除 `_focusAnchor/_focusKlang` 与 `JourneyMapPreset.focus`，`_zoomBy` 越阈值不再传送；`＋` 每次×1.42、`－` ÷1.42，比例3.8以上只为视野内部且留足空间的最近真实锚点展开同城站徽章。继续单指拖动即按视野最近锚点轮换（KL→KLIA），缩回位置不变；点锚点/定位只作明确用户居中。西马/东马/全马区域切换与等价站表保留。
- **阿游不再预占地图**：移除 `AyouAssistantController` 的 `dockBottomReserve` 及页面避让上报、`AyouGlobalAssistant` 对闯关页的底部动作限制、本地 `AyouDockLayer.bottomInset`。窄屏地图手机默认落到底部站点详情卡左下，平板落到右侧站卡底部，宽屏桌面仍在侧栏；可拖动范围为整页安全区且包含详情卡，可从卡片拖回地图或再拖入卡片，旧归一化位置按新范围落位。紧凑问阿游面板、静音、透明度、尺度与44px热区不变。
- **版本与发布**：`0.10.1+55`、`AppMeta.version=0.10.1`；`about.whatsNew.subtitle`、`upgrade.title/lead/viewNotes` 与四张首开卡更新为文旅图鉴、自由地图手势、阿游落点与独立背景层；`docs/release-notes-v0.10.1.md` 与内置 `assets/release_notes/notes.md` 原字节同步（10499 bytes），三语下载简介与 `web/download.i18n.js`、README、DESIGN/INFORMATION_ARCHITECTURE/PROJECT_STRUCTURE、截图目录更新到当前版。静态分析无问题；全量测试 **729 passed / 1 skipped / 0 failed**，新增文旅资产/投影/三语/来源与地图开关目录点看回归、Android触摸单指平移、连续放大不传送/缩回复位/高倍拖动KL→KLIA切换、阿游临界与拖回详情卡回归；旧存档、课程关卡、三语、更新与夜间主题等原用例继续通过。

## v0.10.0 — 地理闯关地图与紧凑问阿游（2026-12-24）

- **离线地理底图**：新增 `lib/features/handover/journey_geo_catalog.dart`，递归解析随包的 `assets/maps/lvyu-journey-map.geo.json` 与 `malaysia-adm1-basemap.json`（与 `design/maps/` 原字节一致）；Natural Earth 1:10m 公有领域马来西亚一级行政区简化底图有16个州与联邦直辖区、约1003顶点，等距圆柱投影标准纬线4°、世界画布1200×416.3989。六处真实锚点为 KLIA、吉隆坡、乔治市、马六甲市、亚庇、古晋，十三站通过 `anchorId` 对各条线路一一归属；完全离线纯 Flutter，不增加地图插件、不在线请求瓦片、不以公里/车程/航班暗示课程顺序。
- **地理闯关互动**：`lib/features/handover/journey_map_view.dart` 以 `CustomPainter` 绘真实州界、海岸、行政区名与水体名，可拖动、滚轮/双指缩放、加减键×/÷1.42、定位当前站；西马、东马区域与宽屏全马视图，地图宽≥640才出现全马。区域只显示有可见站点的真实锚点，点按进同城展开（比例4.0/4.3，站徽章按屏幕像素围绕真实锚点，只是归属不是门牌）。雪隆在区域/全国尺度先显示“雪隆一带”导航入口并保留两个真实投影点，点开后分成吉隆坡与KLIA两个独立锚点，不合并坐标。手机默认区域视图+迷你地图；`_StationTable` 为等价站表，`全部/岗位线/地点线` 过滤后自动改选合适当前站。
- **标签校正**：`academy_places.dart` 的 `place.kl.place` 由“雪兰莪 · 联邦直辖区”校正为“吉隆坡联邦直辖区”；站卡与站表新增地理行，`job.pickup` 显示“吉隆坡国际机场（雪兰莪州雪邦）”。节点标题、副标题、hook、阶段、文化桥、课程地点故事名不改；地图样式用岗位圆角票券/地点圆章、状态色彩+图标+描边+读屏标签。
- **进度规则只读**：`ShiftDeskPage` 仍消费现有 `AcademyController` 与 `lvyu.academy.v1/isNodeUnlocked/starsInNode/isNodeCleared/dueReviews`，没有新存档、迁移或新的星级算法。待解锁/可开始/进行中/已通关由原进度派生；到期复习是独立角标与站卡统一回炉入口；加练不挡解锁、满星与清关分开；锁定先修预览、`Routes.openJourneyNode`、旧交班条历史与阿游现场提示保留。窄竖屏为地图+底部可展开/上下拖的站点卡（peek≈min(238,高度×0.32)、展开≈min(高度×0.52,470)），宽屏为地图+右侧站卡；`AyouDockLayer.bottomInset` 让闯关地图中的浮标停在底部站卡上方不遮字。
- **紧凑问阿游**：`ayou_assistant_panel_view.dart` 标题栏合并标题与模型状态，头像56→38，欢迎角色156→92（无角色68），时间提醒用紧凑样式，欢迎区、标题、正文与输入提示的字阶/间距收紧，消息与输入区留白变窄；快捷练法、建议问句、输入框与发送键仍保留并维持≥44px热区。`ayou_global_assistant.dart` 手机面板高度上限560→440、桌面600→520，宽上限520→440且手机多留页边。三语、语音/文本消息、发送中/错误重试/清空/静音、规则回退、模型状态与下载、键盘避让、四条快捷练法不变；阿游尺度、姿势、设置与所有其他旧功能保持v0.9.16行为。
- **版本与发布**：`0.10.0+54`、`AppMeta.version=0.10.0`；`about.whatsNew.subtitle`、`upgrade.title/lead/viewNotes` 与四张首开卡改键为 `geo/anchor/panel/status`，问候与首页摘要改用“地理闯关地图”；`docs/release-notes-v0.10.0.md` 与内置 `assets/release_notes/notes.md` 原字节同步，下载页介绍三语同步，README/DESIGN/INFORMATION_ARCHITECTURE/PROJECT_STRUCTURE/截图目录更新到当前版。地图资料 `design/maps/` 及设计规范 `docs/plans/2026-12-24-lvyu-geographic-journey-map-design.md` 随项目保留。新增地图资产/投影/标签校验与紧凑面板尺寸回归，旧存档、课程关卡、三语、夜间主题等既有用例继续覆盖；三语 README 测试快照更新为 **725 passed / 1 skipped / 0 failed**，内容校验0错误、2条货币口径提醒，静态分析与设计/地图校验通过。

## v0.9.16 — 统一阿游尺度口径：100% 标准体量整体放大 20%（2026-12-23）

- **尺度口径**：v0.9.15 使用 `floatScale` 默认1.2、范围1.02–1.50 的刻度；v0.9.16 采用 `defaultScale=1.0`、`minScale=0.85`、`maxScale=1.25`，显示默认 **100%**、范围 **85%–125%**；新增 `standardVisualScale=1.2`，把100%的实际基准浮标从旧版64×74整体放大为 **76.8×88.8**（等于v0.9.15显示的120%物理尺寸）。`AyouFloatBadge` 对人物、柔光、名称牌、内边距、字号与阴影统一乘基准；`AyouGlobalAssistant` `_dockWidth/Height` 基于 `AyouFloatStyleLimits.baseWidth/baseHeight`，静音角标与未读圆点按 `visualScale` 放大。85%→65.28×75.48（旧显示102%）、125%→96×111（旧显示150%）；`assistantDockClearance=139` 与预览盒104×116仍满足最大档；实测默认真实尺寸与v0.9.15相同，但滑杆显示100%。
- **存档 v4**：v1/v2（v0.9.14及更早）`floatScale` 本来就是相对旧标准档的数值，原样保留并钳到0.85–1.25；v3（v0.9.15）曾把默认写成1.2、范围1.02–1.50，迁移时**除以1.2**再归一：1.2→1.0、1.02→0.85、1.5→1.25，其他档位等比；v4直接读取不重复缩放。高亮继续独立 `highlightStoreVersion=2`，不覆盖显式开启；损坏/未知值回退默认。默认视觉与v0.9.15一致，只是读数从120%回到正确的100%。
- **文案/测试**：`ayou_appearance_panel.dart` 三语导语改为“默认100%透明底全身角色；100%标准体量已整体比旧版放大20%，可调范围85%–125%”；`ayou_float_appearance_test.dart` 更新默认/范围/迁移矩阵与面板读数（默认100%、改动115%、恢复100%）；`ayou_dock_layout_test.dart` 校验默认76.8×88.8、125%为96×111且不压底栏；`ayou_global_assistant_test.dart` 校验 `badge.scale=1.0` 而真实 dock 尺寸76.8×88.8、125%等同旧150%的物理尺寸；`ayou_character_v0914_test.dart`、`settings_ia_test.dart` 摘要“浮窗100%”同步。v0.9.15的控件分工、手机紧凑密度、四分组设置IA、顶栏分工、头像裁切、生词学习与下载回退全部保留。
- **版本与发布**：`0.9.16+52`、`AppMeta.version=0.9.16`；旧版首开公告更新为 v0.9.16 说明（阿游100%标准体量整体放大20%），已读版本写回0.9.16，全新安装不弹；关于摘要与 `docs/release-notes-v0.9.16.md`（同步内置 `assets/release_notes/notes.md`）更新；三语 README 测试数保持721。`flutter analyze --no-pub --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **721 passed / 1 skipped / 0 failed**；Web release 构建、设计校验与456项 fizz 对比度检查通过。完整说明见 [v0.9.16 发布说明](docs/release-notes-v0.9.16.md)。


## v0.9.15 — 阿游 120%、按需控件、手机紧凑密度与设置分组重构（2026-12-23）

- **阿游默认 120%**：`defaultScale` 1.0→1.2，范围 0.85–1.25→**1.02–1.50**（八档 102/108/…/150%）；阿游外观存档升 v3，v1/v2 的 `floatScale` 等比×1.2、四舍五入/钳制迁移一次，v3 幂等；高亮迁移独立 `highlightStoreVersion=2` 保留 v2 显式开启值；最大浮标 96×111，底部安全净空 `assistantDockClearance` 121→139；预览盒 104×98→104×116 支持 150% 不裁切；导语/滑杆读数为 120%、102%–150% 三语同步。
- **控件按性质分工**：新增 `lib/design/widgets/app_segmented_select.dart`，用 `TextPainter` 按当前语言/字体/字号实测宽度，一行放得下时平铺融合分段，放不下自动换成可换行胶囊、不截断不隐藏；带 button/selected/group 语义、Tab/空格/回车与≥44px 热区。明暗 3 项、语言 3 项、字号 4 项、每语言字体 3 项、示范音语速 3 档采用自适应分段；8 套主题、每日目标、岗位/水平与模型列表保留下拉或带状态的卡片；阿游造型仍为可视化衣橱卡、5 强调色一行 44px 色板。`app_select_test`、`text_scale_picker_test`、`font_picker_test`、`profile_typography_test`、`theme_preset_picker_test` 等已适配。
- **手机紧凑密度**：新增 `lib/design/app_density.dart` / `AppCompactScope`，仅宽度<600 生效，桌面不变。手机字阶收紧（body 15.5→14.5、headlineMedium 20→18、displayMedium 28→25、行高 1.62 等）；页面边距 20→16、区块/中等间距 28/20→18/14、AppCard 内边距20→14圆角20→16、主按钮高52→46/左右24→18/字15、小按钮高40→44、AppListTile 垂直12→9水平16→14、SectionHeader 下距12→8色条26→22标题20→18、MetricBlock 数值26→22、空态插画132→84/留白32→20、对话框内边距24→18且按钮最小高44、顶栏返回热区44。页面级：首页今日卡内边距/行距/主线图标44→38/封面216→176；课程路线行垂直14→9/序号44→38/推荐卡224→204；闯关英雄卡内边距20→16/阿游68→54/任务行垂直6→3；进度指标垂直16→10/板块行距12→8/七日图132→106；我的身份卡内边距16→12/头像64→56/关于封面720/420→720/300；生词入口图标44→38/空态圆标82→58/翻转卡留白56→28汉字46→36/背面内边距20→16。所有可点热区保留≥44px；底部面板/弹窗也套紧凑字阶。真实 Chrome headless DPR2 390/360/320 before/after 截图存 `build/shots`（不进归档），发布摘要见 `docs/screenshots/v0915-*`。
- **设置信息架构**：`settings_page.dart` 重写为设置首页——顶栏 + 一张卡四行紧凑入口（`settings.entry.learning/ayou/voice/data`，含实时摘要）＋一行顶栏分工说明，390 首屏可见；重型面板全部迁入 `SettingsLearningPage`（语言/明暗/8主题/字号/分语言字体/拼音）、`SettingsAyouPage`（主动提醒/实时预览/120%大小/透明度/5色/高亮/四造型衣橱）、`SettingsVoicePage`（语速/语音识别与端侧ASR/麦克风/阿游AI模型）、`SettingsDataPage`（清录音/重置/关于版本许可/持久化与键盘提示）；`SettingsSubpageScaffold` 唯一返回箭头并逐级返回（子页→设置首页→我的），稳定键 `settings.page.*`，旧键保留于对应子页。新增 `test/features/settings_ia_test.dart` 3 条（四分组、稳定键、逐级返回、三语入口、320×640＋马来文＋1.25倍字号无溢出）；既有导航/快捷/个性化/主题入口测试适配。
- **顶栏与设置页分工**：我的顶栏保持高频直达——外观底部面板（明暗三分段+8主题下拉+字号字体入口，背景/文字改为按当前设置实时解析，修掉换肤时仍用打开瞬间旧主题）、语言底部三语分段、学习目标下拉、更新沿用后台恢复浮窗/检查更新弹窗；齿轮是唯一设置总入口；我的页「字号与字体」行继续直接打开底部面板。设置子页不再重复每日目标控件。
- **版本与发布**：`0.9.15+51`、`AppMeta.version=0.9.15`；旧版首开公告四项（阿游默认120%、按需控件、手机紧凑、设置分组与顶栏分工），已读写回0.9.15，全新安装不弹；关于摘要与内置 `assets/release_notes/notes.md` 同步 `docs/release-notes-v0.9.15.md`；三语 README 测试数 721。全量 `flutter analyze --no-pub --no-fatal-infos` 无问题、`flutter test --no-pub` **721 passed / 1 skipped / 0 failed**、Web release 构建/设计校验/456 fizz 对比度通过。完整说明见 [v0.9.15 发布说明](docs/release-notes-v0.9.15.md)。


## v0.9.14 — 头像可截取、生词从头学、阿游新形象、更新下载回退与下拉式选择（2026-12-23）

- **头像裁切**：本机照片先校验／EXIF 摆正／长边限 1600，再进入 `showAvatarCropDialog`：`InteractiveViewer` 拖拽平移、双指／触控板缩放、放大缩小按钮与 1×–4× 滑杆、重置／取消；方形工作区叠圆形取景框、压暗遮罩与实时 56px 小圆预览。仅确认时从变换反算归一化方框，用既有 `image` 包裁出 256×256 质量 82 JPEG 写入 `customAvatar`；取消保持原头像字节。八个预设、换一张、移除自定义保留；个人页与学习档案共用。新增 `profile_avatar_cropper.dart`、`avatar_crop_test.dart` 与 8 个三语 key。
- **生词本状态机与从零学词**：`LearningController` 新增 `VocabStatus`、`learningVocabIds`／`dueVocabIds`／`studyVocabIds`；`reviewVocab` 不再自动收录未收藏词，未收藏的「认识了」只翻到下一张，只有显式 `saveVocab`／`toggleSaved`／收藏面板才进入生词本；学习中认识按 1／2／4 天复习，连续认识达第 4 级转已掌握并退出待学（仍可回看），不认识退回第 0 级当天重学；取消收藏清空进度；旧存档去掉孤立进度、已掌握清排期；今日无到期不拿全量词库兜底。首页新增 `VocabStudyEntryCard`（`home.vocabStudy`），我的生词本新增 `profile.vocabStudy`，生词页重写 library／review／study 三模式与 `studyBanner`／`studyStart`；空库先引导收词，收完自动组队；一轮有进度、翻面释义例句、收藏标记、`FollowReadBar` 发音跟读、还不熟／认识了自评、结束统计、再学一轮。27 个生词三语键并入 `strings.dart`；新增 `vocab_state_machine_test.dart` 6 条与 `vocab_flow_test.dart` 11 条。
- **阿游人形角色与衣橱**：移除运行态圆框，新增 `AyouCharacter`（`CustomPainter` 120×150 矢量全身人形）、`AyouCharacterPainter`、`ayou_character_models.dart`、`ayou_character_state.dart`、`ayou_character_wardrobe.dart`（`AyouWardrobePanel`）；八种动作表情 idle／greeting／explaining／happy／listening／thinking／reminding／sleepy；按导览／聊天／答题／气泡／题目／连续学习 45 分钟／夜间等切换；五个时段（早／午／午后／傍／夜）加久学提醒，配挂饰、气泡、欢迎区时间便笺、读屏提示与 `characterReminderProvider` 外部文案注入；四套持久化造型 `island`／`batik`／`kopi`／`forest` 写入既有 `lvyu.assistant.v1.floatLook`。全局浮标、气泡、对话头图／欢迎区／消息头像／输入等待与闯关伴学卡头图均用人形；设置页新增「阿游的衣橱」并更新外观说明为透明底全身与身后柔光。旧 `AyouMascot` 仅作 `state.character==null` 兼容回退。新增 `ayou_character_v0914_test.dart` 18 条与 `assets/images/ayou_v0914/` 四张 painter 预览。
- **更新下载回退**：v0.9.14 将 `MainActivity.kt`、`app_update_controller.dart`、`background_update_manager.dart`、`update_checker.dart` 恢复 v0.9.11：移除 `getHttpProxy`／`httpProxy()`、系统代理读取与 `findProxy`；移除显式逐跳重定向／强制头重写／HTTPS 与版本精确 APK 匹配；默认回到原始 `http.Client()`、默认重定向、首个 `.apk` 选择。删除 `update_download_request.dart`、`update_http_client.dart`、`update_download_request_test.dart`；`update_availability.dart`、顶栏进度环／暂停／恢复浮窗／弹窗等 UI 改进全部保留。4 个更新测试恢复 v0.9.11 基线，相关 95 条通过。
- **手机顶栏动态让位与下拉选择器**：`AppTopBar.actionsBuilder(context,maxActionsWidth)` 用 `TextPainter` 按当前字体／字号／系统文字放大实际测量姓名并给出剩余宽度；`ProfileQuickBar` 取消 full／compact／overflow 宽度预设，只按可用宽度决定显示 4 枚／2 枚＋更多／1 枚＋更多／更多＋齿轮；390、360 标准字号短名全显示，320 显示外观＋语言＋更多＋齿轮，长名或大字才继续收起，姓名不省略不重叠。新增统一 `AppSelect<T>`（`app_select.dart`），明暗模式、主题配色、语言、每日目标、字号、字体、示范音语速、学习档案岗位与水平全部改为收起只显示当前值的下拉菜单，保留键盘／读屏／减弱动效与即时生效；保留头像预设网格与阿游调色板。新增 `theme_mode_picker.dart`、`language_select.dart`、`daily_goal_select.dart`、`speech_rate_select.dart` 与 `app_select_test.dart`、`profile_top_bar_adaptive_test.dart`；设置页英文长文案按钮溢出顺手修正。旧测试适配下拉交互。
- **版本、公告与文档**：`0.9.14+50`、`AppMeta.version=0.9.14`；三语公告改为五项（头像裁切、生词从头学、阿游新形象、更新下载回退、自适应顶栏与下拉选择），关于摘要更新；`docs/release-notes-v0.9.14.md` 同步 `assets/release_notes/notes.md`；三语 README 测试数更新为最终全量结果；当前真实截图更新为 `docs/screenshots/v0914-*`，旧 v0.9.13 截图移除。完整说明见 [v0.9.14 发布说明](docs/release-notes-v0.9.14.md)。


## v0.9.13 — 更精简的「我的」页与不再先停一下的导览切步（2026-12-23）

- **「我的」页去重**：顶栏工具条已成为外观、语言、学习目标与更新状态的统一入口，移除页内重复的每日学习目标行、检查更新行、界面语言与外观列表行；取消独立「偏好设置」分区，字号与字体并入「学习偏好」卡。顶栏「学习目标」不再滚动页内卡片，而是直接打开原有每日目标选择面板并即时保存；窄屏／学习档案编辑面板仍可修改，功能不丢。`ProfilePage` 保留身份卡、岗位短句、学习档案、学习概览、学习偏好（拼音／语速／阿游提醒／字号字体）、生词本、关于、初用指引与界面导览。
- **少字更清爽**：删除学习偏好下方整段 PurposeNote 长说明、关于卡第二段重复产品说明 `profile.aboutBody`（设置页仍保留完整说明）与拼音整句副标题；阿游提醒说明收紧为单行 `已开启 / 已静音`（三语同步）；空生词本由大幅插画＋长说明＋按钮压成一行 `AppListTile`（`profile.emptyVocabTile`），初用指引／界面导览提示收紧为单行；320×640 特大字号下首页今日卡分组胶囊限制宽度并单行省略，修掉 16px 横向溢出。精简后最大滚动范围：320×640 约 1456px、390×844 约 1158px、1280×800 约 1317px（320 特大字号约 2004px）；320 首屏可见学习概览，390 首屏可见学习偏好标题与首项。
- **导览切步过渡**：根因是旧逻辑切步立即清空 `_targetRect` 并切换 `_index`，新 `_TourCard` 先按无目标兜底固定坐标渲染，之后量到目标才移动。新增 `_displayedIndex` / `_frameVisible` 展示状态：点击下一步后旧帧保留上一步真实位置并在 150ms 内淡出（减弱动态效果时立即），停止点击、遮罩保持整屏暗、不提前开新孔；后台完成切页／深滚动找回／逐帧追踪至连续 8 帧稳定后，在同一 `setState` 一次性提交新步骤、目标矩形与可见状态，新卡片、高亮孔、箭头首帧即在最终位置。全部 11 站、第 8 站深滚动与 Android 自适应保持；`guided_tour_test.dart` 增至 15 个用例（新增逐帧过渡回归：首帧不出现新标题、旧帧淡出、孔为空；新帧首次出现即不在无目标固定坐标且孔／箭头／卡片已对齐，首次位置等于稳定位置）。
- **测试与版本**：`profile_quick_tools_test.dart` 增至 18 个用例（新增 320/390/桌面精简布局与 320 特大字号全流程；学习目标改为直接打开选择面板）；`profile_personalization_test.dart`、`theme_preset_settings_entry_test.dart`、`scenario_page_test.dart`、`v020_features_test.dart` 同步新入口与文案。`0.9.13+49` / `AppMeta.version=0.9.13`；关于摘要、升级公告四张亮点卡（我的页去重、学习目标即点即改、导览切步、少字清爽）、内置 `assets/release_notes/notes.md` 同步 `docs/release-notes-v0.9.13.md`；三语 README 测试数更新 677。`flutter analyze --no-pub --no-fatal-infos` 无问题；`flutter test --no-pub` **677 passed / 1 skipped / 0 failed**；`flutter build web --release --no-pub`、设计校验与 456 项 fizz 对比度检查通过。真实截图更新为 `docs/screenshots/v0913-*.png`。完整说明见 [v0.9.13 发布说明](docs/release-notes-v0.9.13.md)。

## v0.9.12 — 个人快捷工具条、第 8 站高光修复与 Android 更新下载（2026-12-23）

- **「我的」顶栏个人快捷工具条**：新增 `ProfileQuickBar`（`lib/features/profile/profile_quick_tools.dart`），桌面 ≥900 显示外观与主题、语言、学习目标、更新状态四枚 46×46 热区小邮票 + 分隔线 + 设置齿轮；360/390 常规手机保留外观、语言、更新 + 齿轮；<360 或大字号降级为外观 + 更多 + 齿轮，更多面板收纳语言/学习目标/更新。fizz 主题用 `wash/onWash/pop` 四色小邮票、手帖经典用克制语义色，齿轮实心 `primary` 锚点。外观面板含亮/暗/跟随系统 + 8 套色点即时预览 + 字体字号入口；语言用现有三语面板；学习目标滚到学习偏好卡并短高亮 1800ms；更新图标接 `UpdateAvailabilityController` 预检结果（有小版本圆点、读屏告知版本），后台任务中显示进度环并只调用 `UpdateOverlayController.restore()` 恢复浮窗；全套 Tooltip/Semantics/键盘焦点/按压态。新增三语 `profile.quick.*` 19 键与 `lib/core/update_availability.dart`；顺带修大字号英文底部导航 3px 溢出（`AppBottomNav` 单行缩放）。
- **新手指引第 8 站无高光修复**：根因是 `IndexedStack` 保留「我的」页深滚动位置，顶部 `TourTargets.profileIdentity` 被懒加载回收，而第 8 站 `scrollFallback` 与 `tabAnchor` 都指向已卸载的该锚点，`_ensureTargetMounted` 取不到 `Scrollable`；目标未挂载时没有新方案取滚动位置、也没有回顶；切页 380ms 动效只测一帧也造成偏移。新增 `lib/core/tab_scroll_registry.dart`，五个一级页登记各自纵向 `ScrollController`；`AppScrollView` 支持外部 controller 与 `tourTab`，课程/闯关同样接入。目标未挂载时从登记表取位置、先回顶再逐屏扫到重新构建；新增 `_startTargetTracking` 逐帧追踪至矩形连续 8 帧稳定（最多 60 帧），避免 Web `BouncingScrollPhysics` 回弹／懒加载 `maxScrollExtent` 更新晚于两帧稳定导致高亮孔停留在旧位置；保证遮罩 `hole`、箭头目标与真实目标一致。`guided_tour_test.dart` 新增 6 个回归（桌面/360/390 关于底部重开 + 三视口全部一级标签保留深滚动偏移后重开），共 14 个用例，逐站断言 11 站均高光对齐且不遮目标。
- **Android 更新下载链路排查与加固**：实测官方 `v0.9.11` APK 资产存在（259,866,465 bytes、正确 MIME 与 digest），GET/HEAD 返回 302 跳到 `release-assets.githubusercontent.com` 后 Range 可 206，实发 APK 内无旧下载源硬编码；主要代码薄弱点是 Dart `HttpClient` 默认直连不读 Android 系统 HTTP 代理（浏览器/系统下载器会读），以及跨主机 302 时未显式逐跳保留续传头。新增 `update_download_request.dart`：显式跟随 301/302/303/307/308 最多 5 跳，每跳带 `Accept: application/octet-stream`、固定 `User-Agent: Lvyu-Updater/<version>`、`Accept-Encoding: identity` 与 `Range`，仅允许 HTTPS，拒绝缺失 Location/明文降级/过多跳，错误仅含 scheme/host/path 不泄签名串。新增 `update_http_client.dart`：Android 经 `my.lvyu/updater.getHttpProxy` 读取 `ConnectivityManager.defaultProxy` 的 host:port 并设置 `findProxy`，非 Android/无代理/PAC/VPN 回退 DIRECT；`MainActivity.kt` 新增 `getHttpProxy`（API 23+，无新权限）。`UpdateChecker`、`AppUpdateController`、`BackgroundUpdateManager` 统一接入；`ReleaseInfo.androidApkAssetNameFor` 优先精确匹配 `lvyu-android-<version>.apk`，拒绝版本不匹配与非 HTTPS 地址，保留旧无版本兼容夹具；SHA-256/长度/包名/版本/签名校验与安装桥不变。新增 `update_download_request_test.dart` 并扩展更新器测试；`test/core` 116 passed，真实网络探针验证 302 后 Range 续传 206。边界：无实体设备日志，系统代理 host:port 已覆盖，PAC/需认证代理及分应用 VPN 排除仍需真机确认；本机无 Android SDK，Kotlin 由 CI APK 构建验证。
- **版本与验证**：`0.9.12+48` / `AppMeta.version=0.9.12`；关于摘要、升级公告标题/导语/四张亮点卡（快捷工具条、第 8 站高光、Android 下载、精准选包与状态）、内置 `assets/release_notes/notes.md` 同步 `docs/release-notes-v0.9.12.md`；README 三语测试数更新 672。`flutter analyze --no-pub --no-fatal-infos` 无问题；`flutter test --no-pub` **672 passed / 1 skipped / 0 failed**；`flutter build web --release --no-pub`、设计校验与 456 项 fizz 对照通过。当前真实截图更新为 `docs/screenshots/v0912-*.png`。完整说明见 [v0.9.12 发布说明](docs/release-notes-v0.9.12.md)。

## v0.9.11 — 让路的窗口、不挡视线的导览与真多彩汽水（2026-12-23）

- **后台更新浮窗会自己让路**：`UpdateStatusOverlay` 闲置 4.5 秒自动收成带进度环／百分比的迷你胶囊，点击、悬停或任务阶段变化按需展开；整卡可拖动并按安全区、底栏与阿游避让区域夹取，归一化位置存 `lvyu.update.overlay.v1` 后重新挂载还原。新增关闭按钮只隐藏 UI、不取消下载，右下角保留持续更新的进度恢复入口，恢复后暂停／继续、重试、待授权／安装照常；新增 `update_status_overlay_test.dart` 覆盖收起、拖拽持久化与关闭后继续／恢复。
- **新手指引自适应 Android 小屏**：保留 11 站高亮、金色描边与曲线箭头，桌面仍用完整 320 高卡；短屏按剩余空间选用完整卡 320／紧凑卡 176（可滚动正文＋操作）／迷你说明条 68（单行标题＋操作＋自身 Stack 内的完整说明弹层）。先让懒加载目标挂载，再按说明卡占用的上／下侧把目标滚到视口边缘，必要时换另一侧；按实测全局矩形重画遮罩与箭头，不遮目标不错位。新增 360×640、390×844、412×915、414×896 全 11 站组件测试与迷你条详情层测试。
- **南洋汽水四款主题真多彩重设计**：`AppPalette` 新增可空 `AppFizzTheme fizz`（`gradient/onGradient`、四枚 `pops/onPops`、四枚 `washes/onWashes`）；`mango` 芒果汽水、`telang` 蝶豆紫蓝、`pandan` 斑兰薄荷、`naga` 火龙粉紫重建为同屏多组协调色，保留原 id、三语名称、分组、默认值、持久化与亮暗基础色板，手帖经典四套及默认 `santai`（`fizz == null`）视觉不变。新增 `fizz_decor.dart`：首页今日卡三色渐变与多色气泡、三张主线卡不同浅彩底＋实心图标徽章、底部与侧栏导航每项独立 `pop/wash/onWash`、进度条／图表／学习路线／闯关特色卡多色、全局多色薄雾与彩纸屑背景、顶栏渐变条、四色 `SectionHeader`／`AppTileGlyph`／`NyonyaTileBand`／我的 `FizzRibbon`。8 套色板亮暗共 **456 项对比检查通过（304 基线 + 152 多色）**，最低 4.53:1；新增色相多样性与 8 组组合唯一测试，`fizz_theme_screen_test.dart` 覆盖四主题 × 亮暗 × 四种视口 × 五个一级页与设置页真实渲染无溢出。
- **设计目录清理（共移除 99 个旧文件）**：删除 `design/v0910/{preview,archive,assets,tools}` 过程板／旧归档／重复 PNG／一次性脚本、`design/preview/` 重复画廊与旧蓝图、`design/snippets`、`design/{brand,copy,integration}`、`design/FINAL_DESIGN_NOTES_V098.md` 与 `docs/screenshots/v099-*.png`（设计目录部分 85 个）；再用 18 张 v0.9.11 真实截图替换 13 张 `v0910-*.png`，移除过期 `web/product-guide04.png` 并更新官网三张产品图。保留运行时／设计源 `design/assets/**`、基础 tokens、更新后的 v0.9.10/v0.9.11 规范、最终 fizz tokens／报告、`design/tools/{validate_design.py,validate_fizz_tokens.py}` 与当前真实截图。重写 `validate_design.py` 去除对已删 HTML／JSON 的依赖，文档链接同步。
- **版本与文档**：`0.9.11+47` / `AppMeta.version=0.9.11`；关于摘要、升级公告标题／导语／四张亮点卡（更新浮窗、小屏导览、多彩汽水、设计清理）、内置 `assets/release_notes/notes.md` 同步 `docs/release-notes-v0.9.11.md`；README 三语测试数同步为 640。`flutter analyze --no-pub --no-fatal-infos` 无问题；`flutter test --no-pub` **640 passed / 1 skipped / 0 failed**；`flutter build web --release --no-pub`、`validate_design.py`、`validate_fizz_tokens.py`（456 项）与真实 Web 界面验收全部通过。完整说明见 [v0.9.11 发布说明](docs/release-notes-v0.9.11.md)。

## v0.9.10 — 南洋汽水主题与阿游新图标（2026-12-23）

- **第四站插画焕新**：`assets/images/travel/guide-04-ayou.png` 由低细节写实人像改为「会回话的草帽气泡」——阿游的金色草帽戴在深玉色对话气泡上，三个奶白回话点，帽带添娘惹玫红与第一站的大红花；底色回到前三站共用的暖砂 `#F1E3C9`，与深玉、姜黄、珊瑚、玫红同属一套手帖家族色。480×360 RGBA，透明圆角，首页／「我的 → 关于 → 初用指引」仍按 58×46 圆角显示；矢量源 `design/assets/illustrations/guide-04-ayou.svg` 与设计副本同步，旧版归档于 `design/v0910/archive/`。
- **新增「南洋汽水 / Nanyang fizz / Soda Nanyang」四款主题**：`mango` 芒果汽水、`telang` 蝶豆紫蓝、`pandan` 斑兰薄荷、`naga` 火龙粉紫；每款都提供完整亮／暗 `AppPalette` 与 `ColorScheme`：亮色为高饱和彩色纸面配深饱和主行动，暗色为深彩色表面配霓虹主色。原有 4 套经典主题的 id 与色值保持不变，`santai` 仍为默认；主题与 `lvyu.settings.v1.themePreset` 原字段持久化，无需迁移，未知 id 回退 `santai`。
- **8 套主题分组选择**：`AppThemeCollection.heritage/fizz`、`AppThemePresets.inCollection/byId`、`theme.group.*` 与 `theme.preset.{mango,telang,pandan,naga}` 三语名称；`ThemePresetPicker` 按「手帖经典」「南洋汽水」分组，宽屏四列、窄屏两列，每卡 ≥44 触控区、键盘可聚焦、选中语义完整。设置页和「我的 → 外观」共用；矮屏面板改为 `isScrollControlled` + `SingleChildScrollView`，保证第二组八卡可滚动不被挤出屏幕。
- **对比度修复与证据**：`AppTag` 的 clay/success/danger 薄底改为与 `p.surface` 混合的不透明色，暗色背景不漂移；交接台文化桥徽标与任务页 icon 由 `onAccent` 改 `ink`，修正暗色下强调字太糊。新增完整设计包 `design/v0910/`（设计板、58px 证据、NANYANG_FIZZ 规范、176 个最终 tokens、对比报告与校验脚本）；四款新主题亮暗共 304 项对比检查全部通过，最低 4.53:1。
- **版本与文案**：`0.9.10+46` / `AppMeta.version=0.9.10`；关于摘要、升级公告标题/导语/四张亮点卡（新图标、四款主题、亮暗色板、小字可读性）、内置 `assets/release_notes/notes.md` 全部更新并同步 `docs/release-notes-v0.9.10.md`。新增 `fizz_theme_test.dart`、`theme_preset_settings_entry_test.dart` 并扩展 `theme_presets_test.dart`、`theme_preset_picker_test.dart`、版本/发布说明/公告测试。`flutter analyze --no-pub --no-fatal-infos` 无问题；`flutter test --no-pub` **622 passed / 1 skipped / 0 failed**；`flutter build web --release --no-pub`、主题 token 校验、304 项对比度检查与真实 Web 界面验收通过。完整说明见 [v0.9.10 发布说明](docs/release-notes-v0.9.10.md)。

## v0.9.9 — 高亮带路、自定义头像、身份对齐与旧数据迁移（2026-12-22）

- **11 站「高亮 + 箭头 + 说明卡」新手导览**：移除首页首次自动展开的内联四步卡，改为最外层全屏 Overlay：even-odd 磨砂遮罩圈出真实控件矩形、金色高亮边和曲线箭头，说明卡自动避开目标与屏幕边界。自动切换首页、课程、闯关、进度、我的、设置、关于，并处理滚动定位（课程推荐卡整卡入画、懒加载关于区迭代滚到底）。覆盖今日一句、三条主线、四条课程路线、岗位推荐情景课、闯关主卡、双线通关图、进度指标、身份头像、设置齿轮、更新说明与阿游；导览时暂时隐藏阿游、最后揭晓，结束恢复。新增 `GuidedTourStore`（`lvyu.guide.coachmark.v1.seen`，与旧 `lvyu.guide.home.v1.seen` 分开）、自动首开调度（等档案面板/升级公告关闭后）、关于新增「界面导览」重开，并保留原四步图文回顾。三语文案、进度条、上一步/下一步/跳过/关闭、键盘焦点和语义标签；`TourTargets` 锚点仅在真实嵌入页挂载，避免 push 页重复 GlobalKey。
- **自定义照片头像 + 修复半圆徽标**：新增 `file_picker 13.6.3` 与 `image 4.13.1`（本机处理，无上传）。`avatar_media.dart` 接受本机图片（上限 12 MB）、EXIF 方向矫正、居中方形裁切、256×256 JPEG（quality 82，存储上限 512 KB）；Base64 存入 `lvyu.account.v1` 的 `customAvatar`，8 个内置预设保留，支持换图/切回预设/移除，错误提示本地化，损坏数据回退默认。根因：`ProfileAvatar` 的编辑徽标 `right:-2,bottom:-2` 超出头像圆，被外层交互 `Material(CircleBorder, clipBehavior: Clip.antiAlias)` 裁掉，只剩青色半圆；现徽标收进 `right:0,bottom:0` 且交互层不再裁剪，整个 22px 编辑徽标完整显示。自定义照片同时显示在首页、身份卡、头像选择器与编辑档案预览。
- **阿游默认左下、不挡小字**：从未定位时的默认位置改为左侧安全边、侧栏底部提醒条/标语上方预留约 110px；桌面**二级页仍显示侧栏时也遵守**，不再只在 shell 首页抬高。窄屏停在底部导航上方 12px 的左侧；用户拖动/方向键保存的位置仍优先，不强制覆盖。`sideRail.note` / `sideRail.tagline` 新增测试 Key，布局回归验证壳内与 push 设置页均不遮挡、缩放后安全。阿游在导览期间暂停主动提醒，结束后恢复既有设置。
- **兼容清理与身份对齐**：Windows Release 只上传 4 个带版本号主附件（`lvyu-android-0.9.9.apk`、`lvyu-web-0.9.9.zip`、`lvyu-windows-0.9.9.zip`、`lvyu-windows-setup-0.9.9.exe`），移除 `luyu-windows-setup.exe` / `lvyu-windows-setup.exe` 两个无版本别名及其 CI 复制；Inno `OutputBaseFilename` 直接版本化。`UpdateChecker` 只查 `Tsi-K/lvyu`，无旧仓库回退；`ReleaseInfo` / Windows 更新桥只接受与当前版本逐字匹配的版本化安装器 URL、资产名与 SHA-256，`downloadFor(Windows)` 无安装器时回落版本化 ZIP。Web 下载页正则修正并只解析版本化附件；无版本旧 exe 不再随官方包分发。Android `applicationId` 对齐为 `my.lvyu.lvyu`（与 namespace、品牌、Kotlin 包及同一发布证书一致），旧 `my.luyu.luyu` 的私有沙箱不能自动迁入，已在 Release/README/下载页明确。
- **Windows 旧目录自动迁移**：`WindowsLegacyDataMigrator` 在 `main()` 的 `runApp`/SharedPreferences 首次读取前运行。读取 `%APPDATA%\Luyu\Luyu\shared_preferences.json`，把旧 `flutter.luyu.*` 转成 canonical `flutter.lvyu.*`（同文件有 canonical 时优先），再与 `%APPDATA%\Lvyu\Lvyu` 合并：旧目录真实账号/进度优先，新目录独特键保留，不把旧键名复制进新文件；写前原样备份现有文件为 `shared_preferences.before-v099-migration.json`。目标为空才移动 `ai_models` / `asr_models`；成功后归档旧根为 `Luyu.before-lvyu-v099`（重名加时间戳）并写 `.luyu-to-lvyu-migration-v099.done`。已迁移不再覆盖；旧 JSON 损坏时不写目标、不归档、不标记并允许重试。解决 `path_provider_windows` 依据 exe CompanyName/ProductName 把 v0.9.7 `Luyu` 与 v0.9.8 `Lvyu` 分到不同目录、旧/新单实例互斥量并存导致两个账户的问题。
- **版本、发布说明与依赖**：`0.9.9+45` / `AppMeta.version=0.9.9`；`docs/release-notes-v0.9.9.md` 与内置 `assets/release_notes/notes.md` 字节同步，升级公告/关于摘要更新为本版四项变化与 v0.9.9 完整说明。新增 `windows_legacy_data_migration_test.dart`、`custom_avatar_test.dart`、`guided_tour_test.dart` 并扩展阿游、版本、更新 URL、Android 配置、发布资产与发布说明契约；测试夹具不再把 0.9.9 当作未来版本。
- **全部截图替换**：`web/` 新增 / 替换 5 张最终构建真实截图（首页、课程、实战对话、新手导览、头像面板）；`docs/screenshots/` 移除所有旧 v0.4–v0.8 图与 v0.8.1 概念图，改为 24 张 v0.9.9 Web 实拍；`design/preview/shots/` 旧 v0.9.8 设计稿与集成图全部移除并换成同一批 v0.9.9 实拍，新增离线画廊 `design/preview/v099.html`，旧 `index.html` 顶部标注为历史蓝图。README 三语、下载页三语（含英/马新截图说明与迁移边界）、设计资料和旧计划引用同步；历史旧图引用不再悬空。
- **验证**：`flutter analyze --no-pub --no-fatal-infos` 无问题；`flutter test --no-pub` 全量 **610 passed / 1 skipped / 0 failed**；`flutter build web --release --no-pub` 成功；`python design/tools/validate_design.py` 通过；真实 Web 构建逐站点击验收 11 站导览，确认整卡高亮、箭头与卡片不挡目标、宽/窄规则、二级页阿游不压提示条，并用本地测试账号注入 256px 照片验证头像在首页/我的/选择器显示且徽标完整。Windows / Android 原生构建与安装包由 tag CI 校验；未在本机真机安装，Android 新应用身份的旧沙箱不自动迁移。详见 [v0.9.9 发布说明](docs/release-notes-v0.9.9.md)。

## v0.9.8 — 南洋手帖品牌改名、四步会客与后台更新（2026-12-22）

- **全局改名 Lvyu**：Dart 包名、类名、资源名、Web 音频桥、Android 编译期 namespace/Kotlin 包目录与全限定 Activity 名、Windows exe/安装器/版本资源、iOS 显示名、Web manifest、下载页、CI 产物与现行存储键统一由旧拼写改为 Lvyu / lvyu；release keystore 同步改名/别名/口令并保留同一证书指纹。**兼容性必要例外**：Android `applicationId` 是不可变安装身份，保留 `my.luyu.luyu`，让 v0.9.7 及更早用户能直接覆盖升级并沿用本机数据/迁移/升级公告；Windows Release 同时上传带版本号新文件、新别名 `lvyu-windows-setup.exe` 与历史兼容别名 `luyu-windows-setup.exe`（v0.9.7 及更早客户端只认旧拼写固定名）。`PrefsJsonStore`、账号档案与引导状态透明迁移旧键；外部 GitHub 仓库由 `UpdateChecker` 做新旧仓库回退（远端改名会让旧 Windows 客户端因可信路径限制回退浏览器，详见 Windows 更新文档）。
- **南洋手帖视觉**：默认 `santai` 配色的显示名改为「南洋手帖 / Jalan-Jalan」，色板更新为暖砂纸面 + 深玉 + 宋吉金，新增娘惹玫红/姜黄/咖啡棕装饰色、宋吉菱纹与娘惹花砖色带；宽屏首页今日一句卡右侧以明信片相框嵌入双子塔实拍，窄屏保留「吉隆坡 · 双子塔」地点行，副标题明确「马来西亚文旅中文」；Windows `.ico`、Web favicon、Android 五档密度启动图标、关于页娘惹街屋封面与升级公告明信片头图同步更新。
- **首页四步会客**：首次进入首页显示可关闭的「初到旅语 · 四步会客」整宽指引卡，四张原创插画与三语文案说明今日一句、四条课程线、闯关与进度、阿游和「我的」；支持步骤点、上一步/下一步/跳过，关闭写入 `lvyu.guide.home.v1.seen`；「我的 → 关于 → 初用指引」可重新打开导览弹层。
- **本版更新说明进「关于」并在升级后首开公告**：内置 `assets/release_notes/notes.md` 与 `docs/release-notes-v0.9.8.md` 按原字节同步（`sync_release_notes.py` 默认读取 pubspec 当前版本）；「我的 → 关于」新增文旅封面、品牌主张、本版更新说明入口与重开指引，原「账号与更新」中的永久更新内容条目已移除。已有旧版存档或记录的版本号较旧时首帧后弹 `UpgradeAnnouncementDialog`，展示本版四项重点并可打开完整说明；弹窗结束后才写 `lvyu.upgrade.lastAnnouncedVersion.v1`，同版不重复；全新安装静默记录当前版本，不弹公告但下次升级仍可提醒。
- **应用级后台更新**：新增 `BackgroundUpdateManager` / `UpdateScope` / `UpdateStatusOverlay` / `BackgroundUpdateDialog`。全局胶囊位于 `MaterialApp.builder`（Navigator 之外），点击时经应用根 `navigatorKey` 的 Overlay 上下文打开明细弹窗；进度与任务元数据持久化到 `lvyu.update.task.v1`，关闭弹窗继续下载；暂停/网络失败/重启后 `.part` + HTTP Range 断点续传，服务器忽略 Range 自动从头，摘要校验通过进入待安装并由用户手动安装。重启时若目标版本已完成升级则清掉旧任务与缓存；Windows 持久化任务在恢复/续传/重试前重新检查官方来源与摘要，缺摘要无法绕过。更新弹窗接入 manager，旧 `AppUpdateController` 保留兼容。
- **测试与验证**：新增 `rename_migration_test.dart`、`background_update_manager_test.dart`、`v098_home_and_upgrade_test.dart`、`travel_theme_test.dart` 并更新版本/发布说明/既有测试预置；`android_update_config_test.dart` 锁定稳定 `applicationId=my.luyu.luyu` + 新 `namespace=my.lvyu.lvyu` + 全限定 Activity 与品牌启动图标，`release_site_content_test.dart` 锁定 Windows 三份安装器资产/双别名及内置本版说明字节一致。集成环境实跑 `flutter test --no-pub`：**596 passed / 1 skipped / 0 failed**；`flutter analyze --no-pub --no-fatal-infos`：**No issues found**；`flutter build web --release --no-pub` 成功；`python design/tools/validate_design.py` 与证书指纹核对通过。Windows / Android 原生包构建、真机覆盖安装与安装桥冒烟仍需 CI/真机完成。详见 [v0.9.8 发布说明](docs/release-notes-v0.9.8.md)。

## v0.9.7 — 全界面三语提示适配与「更新内容」内置完整弹窗（2026-12-22）

- **界面提示与中文学习内容分层**：新增 `context.localized(zh, en, ms)` 与 `content/place_names.dart`；仅翻译页面标题 / 操作 / 状态 / 反馈 / 建议 / 空状态与读屏说明，中文目标句、拼音、音节、选项、对话与讲解正文始终保留中文。口语任务页与自评面板中的日期 / 人数等短单位跟随语言。
- **启蒙营完整三语引导**：新增 `foundation_l10n.dart`，6 节课的课程名称、副标题、目标、每步提示、教学说明、12 个示例提示与选项反馈均有英 / 马译文；拼音 b / p / m / f 与四声等中文示例保留原样；听讲、选择、拼句、录音操作与保存逻辑不变。`foundation_i18n_test.dart` 锁定全部 6 节和主要课程页渲染。
- **其他练法补漏**：`journeyStageKindLabel` 覆盖 24 个加练步骤（进阶听辨 / 巩固开口）；经典交班台页面外壳、档位与历史提示补齐三语；阿游学习报告建议与 9 个徽章描述补英 / 马；阿游主动提醒和发现内容中的路线 / 阶段标题按语言选名；设置页外观、语音、AI 模型、浮窗外观标题与色板 / 模型 / 麦克风状态补齐三语。中文学习内容、默认中文界面与既有配色不变。
- **新增「更新内容」弹窗**：`WhatsNewDialog` 展示随应用打包的 `assets/release_notes/notes.md`（由 `tools/sync_release_notes.py` 从单语 `docs/release-notes-v0.9.7.md` 同步），无需联网；严格 UTF-8 解码，非法字节显示失败与重试而不出现乱码；通过 `ReleaseNotesView` 可滚动阅读完整长文。「我的 → 账号与更新」新增内建入口，更新检查弹窗可打开同一说明；`update_checker.dart` 按 UTF-8 解析 API，`whats_new_dialog_test.dart` 覆盖解码、长文滚动、重试与兼容旧三语。
- **版本 / 验证**：`0.9.7+43` / `AppMeta.version=0.9.7`；`flutter analyze --no-pub --no-fatal-infos` 无问题；全量 **571 passed / 1 skipped / 0 failed**；内容 / 音频 / 图片 schema 与学习记录兼容；`flutter build web --release` 构建通过；新增 [v0.9.7 发布说明](docs/release-notes-v0.9.7.md)。

## 发布说明语言口径回退（2026-12-20，文档 / 发布流程修订，不改应用版本）

- **结论**：README 与下载页适合保留中 / 英 / 马三语；GitHub Release 说明改回只维护一份中文。删除 v0.9.3–v0.9.6 的 `.en.md` / `.ms.md` 发布说明与 `tools/build_release_notes.py`。
- **发布流程**：标签作业直接读取 `docs/release-notes-${GITHUB_REF_NAME}.md` 作为 `body_path`，不再合并三语；文件缺失或为空会直接失败，不回退旧版本说明。`docs/PUBLISH.md`、README 三语与架构 / 设计文档同步口径。
- **线上 Release**：v0.9.3–v0.9.6 Release 正文同步回退为对应中文单语版；应用版本仍为 `0.9.6+42`，已发布附件与标签不动。v0.9.6 更新弹窗的 Markdown 排版、内部滚动与对旧三语正文的兼容解析保留，新正文为单语时不显示语言标签。
- **测试**：移除 2 条三语发布说明契约，改锁「单语中文 + 工作流直读 + 译文文件 / 合并脚本不存在」；全量 **556 passed / 1 skipped / 0 failed**。

## v0.9.6 — 语音能量口径修复、三语更新说明与「我的」个人化重设计（2026-12-20）

- **识别到文字却「没有检测到说话声」**：根因是评分侧 `SpeechEnergy.logFrames` 先做 `current - 0.97 × previous` 预加重再取固定 log-RMS 门限（-5.0），大幅压低低频导致偏小/低沉的真实语音通不过；而 ASR 的 `trimSilence` 用原始 PCM 峰值 ≥0.016 且无预加重，所以会出现「已识别出文字」与「几乎无声」并存。现改为对原始 PCM 加 Hann 窗直接算 RMS（与 ASR 同口径），并新增 `ScoreStatus.unverifiedSpeech`：有文字但能量仍不足时只说明音量过低 / 有效语音太短，不再说没有检测到说话声；`silent` 只留给无文字且无声的情况；口语、跟读与语音挑战结果卡及三语文案同步更新。
- **更新检查三语发布说明**：新增 `ReleaseNotesView`，按当前界面语言从 Release 正文中提取 English / 简体中文 / Bahasa Melayu 段，提供「中文 / EN / BM」预览切换、原生轻量 Markdown 排版（标题、列表、加粗、行内代码、链接等，隐藏 `<a id>` 锚点与原始标记）、可点击外链和独立滚动条。长说明不再截断；旧版单语/普通正文自动回退纯文本展示。Android / Windows 应用内下载安装流程不变。
- **「我的」个人化**：身份卡支持更换 8 款内置图标头像（`ProfileAvatar`，无图片上传依赖）并同步到首页右上头像；新增个性签名（最多 40 字）、加入天数、每日目标标签与编辑入口。`LocalAccount` 新增可选 `avatarId` / `bio`（旧存档自动补 `compass` / 空串），`AccountSheet` 编辑态加入头像网格、签名与 5–30 分钟每日目标，首启面板保持精简。
- **学习偏好直达**：「我的」新增学习偏好卡：每日目标（5–45 分钟，`setDailyGoalMinutes`）、拼音显示、示范音语速（0.8 / 0.9 / 1.0×）与阿游主动提醒（复用 `muted` 状态）均即时生效并持久化；页面底部使用 `assistantDockClearance`。
- **版本 / 验证**：`0.9.6+42` / `AppMeta.version=0.9.6`；`flutter analyze --no-pub --no-fatal-infos` 无问题；全量测试 **558 passed / 1 skipped / 0 failed**；新增 `release_notes_view_test.dart`、`profile_personalization_test.dart` 及评分 / 结果卡回归；新增 [v0.9.6 发布说明](docs/release-notes-v0.9.6.md)。

## v0.9.5 — 阿游安静默认与右下停靠、课程四模块统一独立页（2026-12-20）

- **阿游默认高亮关闭**：`AyouFloatStyleLimits.defaultHighlight=false`；关闭态保留暖阳金强调色描边、1px 中性外轮廓与不透明名称牌，无光环、无彩色外发光。助手存档升到 v2：旧 v1 中随意外观/聊天自动写入的 `floatHighlight:true` 一次性迁移为关闭；迁移后主动开启写入 v2 并在重启后保留；恢复默认回到关闭。设置页三语说明、预览摘要与开关副文案同步更新。
- **默认停靠右下角**：未拖动过时 `fx=1.0, fy=1.0`（`1280×800` 为 `1208,714`），与左侧栏底部提示及标语完全分离；手机位于底栏（含安全区）上方 12px，底栏真实高度修正为 63px。保留安全区、键盘、顶栏避让与缩放夹取；关卡结算底栏登记 76px 避让；滚动页底部新增 `AppLayout.assistantDockClearance=121`，页尾可滚出浮标。学院存档只接受成对坐标，半条/损坏回退默认，用户已保存位置不强制改写。
- **课程总览回归导航目录**：`CoursesPage` 仅保留学习路线四步与推荐情景课单项直达卡；删除内联搜索/筛选/列表、锚点滚动及旧「全部情景课 / 岗位场景」入口。四步统一 `Routes.openBoard`，都 push 独立模块页并可返回原滚动位置；路线行改为 44px 序号、3px 进度条与统一 chevron/semantics。
- **特征化独立情景浏览器**：新增 `ScenarioBrowserPage`，与另外三个 `BoardPage` 共用 `CourseModuleHero` / `CourseNextStepCard` / 数据驱动数量（28 组 264 句、48 篇 258 句、24 场景 120 回合、126 题）；筛选面板明确「主题 / 适用人群 / 等级」并新增全部等级、可反选与清空筛选；结果计数为 live region；搜索清除升级为 44px IconButton；情景卡自适应高度并保留主题、等级、已学、适用人群、回合与示范音信息；「全部情景 / 按岗位」共用查询条件与同一详情入口；退出再进重置为默认浏览。
- **旧情景实现收口**：`BoardPage` 删除旧按等级情景分支，防御性重定向至 `ScenarioBrowserPage`；删除 `scenario_page.dart`；`Routes.openScenarios` 落到同一浏览器的按岗位模式。`AppChoiceChip` 提升至 ≥44px 热区并补 `button + selected + label` 语义。
- **版本 / 验证**：`0.9.5+41` / `AppMeta.version=0.9.5`；`flutter analyze --no-pub --no-fatal-infos` 无问题；全量测试 **543 passed / 1 skipped / 0 failed**；新增 `ayou_dock_layout_test.dart`、`scenario_browser_test.dart`，重写课程体验测试并更新助手、情景、分级说明与响应式测试；新增 [v0.9.5 发布说明](docs/release-notes-v0.9.5.md)。

## v0.9.4 — 更多练法外文适配、卡片悬停裁切、课程职业排序与情景入口合并（2026-12-20）

- **更多练法三语界面**：角色扮演、文化桥、错题回炉、零基础启蒙营的标题、说明、筛选、题卡状态、按钮、反馈标题、空状态与提示补齐英文 / 马来文；角色扮演任务标题、摘要、访客称呼与类型 / 场景 / 突发标签，以及文化桥主题 / 题型、回炉分类、五维评分标签均通过 `academy_l10n.dart` 统一映射。中文目标句、拼音、对话、题解与启蒙课正文继续保留中文学习内容。修复 `AppTag` 在长英文 / 马来文与窄屏下横向溢出的问题，限宽容器允许两行省略。
- **悬停放大不再切边框**：课程页纵向列表把页边距移入 `ListView` 视口，横向推荐列表保留 `Clip.hardEdge` 并在视口内加 4px 缓冲、高度调至 256px 容纳英马大字标题；岗位分组行不再嵌套被圆角卡片裁切的缩放。新增鼠标悬停几何回归测试验证纵向 / 横向卡片放大后均位于视口内。
- **课程职业排序**：`contentAudienceRank` 与课程页推荐 / 全部情景列表改为 **通用 → 我的职业 → 其他职业 → 其他**；筛选标签改为「全部内容 / 通用 / 我的职业 / 其他 / 拓展」并同步档案提示。
- **情景对话入口合并**：移除重复的「全部情景课」标题与独立「岗位场景」入口卡；点击学习路线第三步「情景对话」不再打开另一张同内容板块页，而是滚到本页同一个情景浏览器。浏览器保留搜索 / 主题 / 人群 / 等级筛选，新增「全部情景 / 按岗位」切换，岗位视图与旧岗位页共用 `ScenarioGroupedList`。
- **版本 / 验证**：`pubspec.yaml` 为 `0.9.4+40`，`AppMeta.version=0.9.4`；`flutter analyze --no-fatal-infos` 无问题；全量测试 **532 passed / 1 skipped / 0 failed**（新增 3 条三语练习 UI 测试 + 3 条课程排序 / 合并 / 悬停裁切测试 + 1 条 v0.9.4 发布说明测试，更新岗位场景测试）；新增 [v0.9.4 发布说明](docs/release-notes-v0.9.4.md)。

## v0.9.3 — 模型提醒、侧栏过渡、沉浸视觉、内容翻倍与适用标签（2026-12-20）

- **模型语义与提醒**：未下载的识别模型不再显示「当前使用」，改为「已选 · 待下载」；模型面板常驻说明权重不随包、来源与选择语义。未下载时在跟读 / 口语 / 讲解练习 / 学院语音挑战显示 `AsrModelReminder`，说明可继续回放 / 自评但不出参考分，并一步打开新增的「语音模型」下载页。ASR 仍是 Paraformer ~82 MB / SenseVoice ~240 MB 按需下载，模型源 hf-mirror → Hugging Face（可自建镜像）；包内没有 ASR / LLM / TTS 权重。
- **阿游静音可恢复**：气泡新增 `muted` 状态，静音后手动再点开显示「恢复气泡提醒」；设置 → 阿游的浮窗外观新增「主动气泡提醒」开关并持久化。关闭只影响主动气泡，手动对话仍可用。
- **侧栏动画**：`AppSideRail` 收起 / 展开改为宽度 `TweenAnimationBuilder` + 内容淡入淡出，固定各自排版宽度避免换行抖动，遵循减弱动态效果。
- **沉浸视觉**：情景对话新增真实话题照片头图 `DialogueHero`、手绘感 `CharacterAvatar`（草帽讲解员 / 遮阳帽游客），气泡标题显示双方头像；保留原左右锚点、答句切换与音频逻辑。补齐 50 张 Wikimedia Commons 授权照片（讲解 14 张缺图 + 24 篇新讲解 + 12 个新情景），共 72 张，详见 `docs/IMAGE_CREDITS_V093.md`。
- **课程与闯关翻倍**：表达 132→264、讲解 24 篇 129 句→48 篇 258 句、对话 12 场景 60 回合→24 场景 120 回合、口语题 63→126；新增内容源在 `content/source/v093_*.json`，由 `content_build.py` 合并并自动注音。学院 13 关每关追加「进阶听辨 + 巩固开口」2 步，总步数 73→99；加练不参与通关 / 解锁闸门，旧存档不反锁。新增 448 条 Edge TTS 示范音，音频 791→1239 条（26.8 MB）。
- **适用标签与用途小字**：表达组 / 讲解 / 对话 / 口语题新增 `audience`（通用 / 职业 / 其他）与 `roleId`；`ContentAudienceTag` 按档案岗位显示「通用 / 我的职业 / 其他职业 / 其他」，课程页可筛选，推荐与列表按我的职业→通用→其他职业→其他排序；各主要页面、板块与课程详情加入 `PurposeNote` 说明用途。
- **包体与语音问答文档**：新增 `docs/PACKAGE_AND_VOICE.md`，按 v0.9.2 官方附件逐 ZIP 项统计 Android 235.08 MB / Windows ZIP 60.14 MB 的构成；说明 Android 大在 3 ABI 的 Flutter/Dart/onnx 运行时 + arm64 llama 运行时而非模型，并指出 `keepDebugSymbols += "**/*.so"` 过宽是后续精简重点。说明示范音是预生成 MP3、ASR 只做语音转文字、当前不做实时 TTS / 流式识别的取舍。
- **版本 / 验证**：`0.9.3+39` / `AppMeta.version=0.9.3`；分析无问题；全量测试 **520 passed / 1 skipped / 0 failed**；新增 / 更新模型状态、提醒跳转、气泡恢复、设置开关、侧栏中间宽度、内容 / 图片 / 音频 / 标签 / 对话头图等回归。

## v0.9.2 — 悬停微放大、Windows 暂停修复与五入口信息架构（2026-12-20）

- **Windows 暂停按钮修复**：根因是 `_NativeSpeech.pause()` / `resume()` 只要检测到 Windows TTS 后端存在就提前 return，随包 mp3（`AudioPlayer`）永不进入 `_assetActive` 分支，导致播放中点击暂停无反应。现只有 Windows TTS 真的在播 / 暂停时才走 Windows 分支，mp3 与 TTS 的暂停 / 继续均可分流；同时固定示范音图标占位与主要按钮宽度，避免「听示范 → 暂停 → 继续播放」文案切换时按钮缩窄、鼠标停在原处点不到。静态契约与舞台 / 跟读测试覆盖。
- **悬停微放大**：新增 `AppHoverScale`；所有可点击 `AppCard`（含 `AcademyPanel`）、`AppListTile`、答案 / 配对选项卡、学习路线行、表达行、场景行等鼠标悬停时轻微放大（卡片约 1.012×、列表行约 1.008×），按下缩回，移开恢复。`AppListTile` 去掉默认直角悬停底色，改为圆角涟漪 + 轻微放大；今日卡沿用放大 / 缩回。`AppButton` 文案支持两行居中省略，修复长英文 / 马来文按钮溢出。
- **五入口信息架构**：主导航调整为 **首页 / 课程 / 闯关 / 进度 / 我的**。
  - 首页精简为「今日开口一句 + 继续上次的讲解 + 三条主线（课程 / 闯关 / 进度）入口卡」，不再重复课程目录、口语训练列表、推荐、统计与岗位短句。
  - **课程**承接四大板块学习路线（常用表达 / 导览讲解 / 情景对话 / 口语训练，原诗意名保留为短标签）、推荐情景课、全部情景课筛选与岗位场景入口；口语训练不再在首页单列。
  - **闯关**保留继续闯关、每日任务、双线通关图摘要入口、更多练法（角色扮演、文化桥、错题回炉、启蒙营）与底部旧版经典交班台；13 张节点卡清单收进「双线通关图」，地图页标题由「交班台 / 值班图」正名为「双线通关图」。
  - **进度**接收徽章册与阿游学习报告，与学习总览、四大板块、口语统计、七日时长和场景完成情况集中展示。
  - **我的**继续负责身份档案、岗位短句、生词本、账号更新与字号 / 字体 / 语言 / 主题设置。
  - 新增 [功能地图与信息架构](docs/INFORMATION_ARCHITECTURE.md) 与架构回归测试。
- **版本 / 测试**：`0.9.2+38` / `AppMeta.version=0.9.2`；`flutter analyze --no-fatal-infos` 无问题；全量测试 **510 passed / 1 skipped / 0 failed**；更新 README，新增 [v0.9.2 发布说明](docs/release-notes-v0.9.2.md)。


## v0.9.1 — 导航与悬停动效、语音挑战评分与示范音暂停（2026-12-20）

- **导航与交互动效**：底部导航的选中高亮改为独立药丸沿横向滑到新标签；桌面侧栏选中高亮沿纵向滑动；鼠标悬停导航项出现柔和品牌色底、轻微放大与手型光标，按下缩回。一级标签切换增加短促的淡入 + 轻移并保留 `IndexedStack` 常驻状态；所有动效遵循系统「减弱动态效果」。维度进度条增加自左向右填充动画。
- **语音挑战加入本机参考分**：`PracticeRecorder` 支持无 `OralTask` 时按参考文本 / 要点 / 参考时长调用统一的 `OralScorer`。语音挑战录完后用端侧识别终稿对照目标句、关键词与停顿 / 语速，展示标题为「语音挑战 · 本机参考分」的三维结果卡（内容对齐 45% / 要点覆盖 25% / 流利节奏 30%），并将最高分记录到学习档案。模型未下载、无终稿或识别失败时只显示「语音挑战 · 本次未出分」与录音事实，不产生伪低分；原有识别文字、回放、自评星级与错题回炉流程保留。
- **示范音可暂停 / 继续，录音自动停播**：`SpeechPlayer` 端口新增 `paused`、`pause()`、`resume()`，Fake、Android / iOS / 桌面原生实现、Web 桥与 Windows PowerShell 子进程后端全部接入；TTS 与随包 mp3 素材暂停时不重新开始，继续时从原位置接着播。新增 `SpeechPlaybackToggle` 统一按钮状态机（空闲 / 启动 / 播放 / 暂停），同一时刻只播一段，显示「暂停 / 继续播放」与悬停提示，组件销毁时自动停播。跟读、表达 / 讲解 / 对话、随机问答、讲解练习、关卡听示范、启蒙营与错题回炉全部接入；跟读条、口语练习与通用录音条开始录音前自动停掉正在播放或已暂停的示范音。浏览器桥 `stopTts / stopAsset` 会结束在途 Promise，Windows 后端用 `SpeakAsync` 与标准输入 `PAUSE / RESUME` 控制同一朗读进程。
- **版本 / 测试**：`0.9.1+37` / `AppMeta.version=0.9.1`；`flutter analyze --no-fatal-infos` 无问题；全量测试 **509 passed / 1 skipped / 0 failed**；新增 / 更新导航动效、语音挑战评分与未出分、示范音暂停 / 自动停播、Windows 后端与浏览器桥契约测试。新增 [v0.9.1 发布说明](docs/release-notes-v0.9.1.md)。

## v0.9.0 — Windows 最小窗口、卡片裁切、Tab 纯键盘焦点模式与视觉交互统一（2026-12-19）

- **Windows 窗口限制**：新增 `windows/runner/window_limits.h`（逻辑 1000×640）；`win32_window.cpp` 处理 `WM_GETMINMAXINFO`，按 `FlutterDesktopGetDpiForMonitor` 的 DPI 缩放并用 `GetMonitorInfoW` 工作区钳制；`main.cpp` 初始尺寸也遵守下限（不超过工作区）。静态契约测试锁定常量与消息分支。
- **卡片越界修复**：主页推荐横向 `ListView` 与讲解练习选项列表由 `Clip.none` 改为 `Clip.hardEdge`，推荐列表加尾部间距；新增 1280 两栏 / 1000 单栏视口的 `Viewport.clipBehavior` 与边界测试，以及两处源码禁止 `Clip.none` 的契约测试。
- **纯键盘无障碍模式**：新增 `AppKeyboardFocusRegion` + `KeyboardFocusRingPainter`，包在 `MaterialApp.builder` 输出外。默认 / Ctrl / Alt 不显示任何框；按 Tab / Shift+Tab 才启用，沿用系统焦点遍历，绘制品牌主色圆角描边 + 柔和光晕并跟随焦点 / 滚动 / 缩放；鼠标移动、滚轮或指针按下立即退出移除；设置页底部新增 11px 低对比度图标 + 三语提示。移除阿游独立焦点环、指针来源状态与高亮模式监听，键盘移动 / 展开 / 聊天 / 语义保留，鼠标点按后永无白环。新增 `test/design/keyboard_focus_mode_test.dart` 并调整阿游测试。
- **美学与交互**：`AppCard` 可点击态统一为 5% 悬停 / 11% 涟漪 / 6% 高亮并关闭默认焦点色；首页头像改为圆形 `Material + InkWell + _TapPulse`（品牌色悬停 / 涟漪、0.97× 回弹、Tooltip）；统一品牌焦点框与阿游高亮，裁切修复让两栏布局更整洁。
- **验证 / 文档**：`0.9.0+36`、`AppMeta.version=0.9.0`；`flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **487 passed / 1 skipped / 0 failed**；Web release 构建成功。更新 README，新增 [v0.9.0 发布说明](docs/release-notes-v0.9.0.md)。

## v0.8.9 — 主页卡片点击反馈与 Windows Ctrl / Alt 阿游白环修复（2026-12-19）

- **主页卡片点击反馈**：今日卡（`_TodayHeroCard`）与通关卡（`_AcademyHomeCard`）改为 `Material + Ink/InkWell`，加入悬停放大（1.004× / 1.003×）、按下缩回（0.992×）、更明显的涟漪 / 高亮与指针忙碌态；按下态由 `Listener` 当帧驱动，不等待 Tap 判定。点击整卡、右上箭头、行动行与右侧箭头圆钮均有同一套反馈并进入对应页面。两个胶囊从 `GestureDetector` 改为独立 `InkWell + _TapPulse`（按下 0.97×、涟漪、悬停、`StadiumBorder`、按钮语义）；`home.shiftDeskLink` 仍进双线通关图，`home.academyOverview` 仍进通关总览 / 错题本，互不误触。新增 `test/features/home_card_feedback_test.dart` 验证箭头悬停 / 按下 / 松开导航和两个胶囊各自目标页。
- **Windows Ctrl / Alt 白环根因修复**：0.8.7 的阿游焦点环在深色主题为近白色；`_onDockKey` 原先在识别按键前清掉 `_focusRequestedByPointer`，所以鼠标点过阿游后按 Ctrl / Alt / Shift 等修饰键就会误显示白环。现在只有 Enter、Space、C、Escape、方向键等浮标操作 / 导航键才清除指针来源；修饰键与其它系统键直接忽略。鼠标点按后按 Ctrl / Alt 无环，真正方向键操作后仍显示中性细环，再指针按下立即隐藏；`ayou_global_assistant_test.dart` 增加 CtrlLeft / AltLeft 回归步骤。
- **版本 / 验证 / 文档**：`0.8.9+35`、`AppMeta.version=0.8.9`；`flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **481 passed / 1 skipped / 0 failed**；Web release 构建成功。更新 README，新增 [v0.8.9 发布说明](docs/release-notes-v0.8.9.md)。

## v0.8.8 — 键盘白框 / 双下划线、头像切标签、神经示范音、界面三语与答句切换（2026-12-19）

- **Ctrl / Alt 白框**：Flutter 键盘高亮模式会让已聚焦的 `InkWell` 叠默认 `focusColor`（深色主题 12% 白）。`AppTheme` 统一将 `focusColor` 设为透明，侧栏导航项、底部导航与折叠按钮显式透明焦点色；悬停 / 按下反馈与语义保留。测试断言主题与导航项样式不再出现白块。
- **侧栏「学习空间 / WORKSPACE」双下划线**：侧栏在 Navigator 外侧缺少 `Material` 默认文字样式，继承了兜底双下划线。`AppSideRail` 包透明 `Material`，`AppType.eyebrow` 明确 `TextDecoration.none`；测试锁定合并样式无 underline / double。
- **首页头像切标签**：`HomePage` 头像改为 `ShellNavigationScope.select(3)`，桌面侧栏 / 手机底栏直接切到「我的」标签，不压入新路由；`Routes.openProfile` 等独立页的返回修复保留但不从头像触发。宽屏 / 手机测试断言标签 index、canPop=false、可切回首页。
- **语音挑战示范音自然化**：根因是 `StagePlayerPage._ListenButton` 调系统 TTS（Windows System.Speech / flutter_tts），没走已生成的 Edge TTS mp3。扩展 `tools/tts_build.py` 从学院 catalog 提取 13 条听辨门 + 13 条语音挑战，用 `zh-CN-XiaoxiaoNeural`（-10%）生成 26 条随包 mp3（新增约 0.95MB），登记 `media.json` 共 **791 条**；`_ListenButton` 先查 `academy.<stageId>` 并 `playAsset`，缺失 / 失败才回退系统 TTS。新增音频覆盖测试、实际播放路径测试与英文 / 马来文界面测试。
- **外文界面中文提示**：新增 `academy_l10n.dart` 统一关卡类型标签 / hint、节点名与 13 个语音挑战的英 / 马提示与发音建议；`StagePlayerPage` 所有按钮、状态、计时环、自评与完成提示三语化；`TimerRing` 新增 `timer.running/target/semantics` 三语；`JourneyNodePage` / `AcademyHomePage` 的标题、入口、标签、统计与报告文案本地化。中文目标句、拼音、关键词、备选答句与详解仍保留中文学习内容。测试覆盖英文 / 马来文语音挑战无中文操作提示，修复马来文 streak 标签 4.3px 溢出。
- **可替换答句真正切换**：`_ExchangeList` 改为 Stateful，每个回合默认只显示选中的答句气泡；有多个答句时显示「可替换答句 / Switch reply」和「答法 1 / Reply 1 …」胶囊（`detail.replyOption.<exchangeId>.<n>`），点击即替换文本 / 拼音 / 英文 / 气泡 key / 播放音频 id；新增 `detail.answerOption` 三语文案与 `_AnswerChoice`。更新气泡测试为“默认 a1、切 a2 后 a1 消失且只播 a2、三答法依次替换、英文、暗色、布局右锚”。
- **版本 / 验证 / 文档**：`0.8.8+34`、`AppMeta.version=0.8.8`；`flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **480 passed / 1 skipped / 0 failed**；Web release 构建成功。更新 README、ASSETS / CONTENT / DESIGN 音频口径（765→791），新增 [v0.8.8 发布说明](docs/release-notes-v0.8.8.md)。

## v0.8.7 — 阿游焦点环修复、静默侧栏按钮、二级页常驻侧栏与返回键排查（2026-12-19）

- **Android / Windows 阿游异常蓝框**：根因是 0.8.6 新增的 `p.primary` 焦点环在点按 `requestFocus()` 后常驻，Windows 桌面传统高亮模式也会画出。`AyouGlobalAssistant` 现记录指针请求焦点状态：触屏 / 鼠标点按或拖动、以及鼠标点过后即使处于传统高亮模式都不画焦点环；只有真正键盘导航时才显示中性 `ink` 细环，再次指针按下立刻隐藏；键盘微调与读屏 `Semantics.focused` 保持。新增触屏 / 桌面鼠标 / 键盘 / 再次点按全链路测试。
- **侧栏收起按钮弱化**：`_RailToggleButton` 由 44px 浅底方块改为 32px 无底色弱化 chevron（`inkMuted`，hover 才出现轻提示底），三语 Tooltip / 读屏标签保留；测试锁定尺寸 ≤34。
- **宽屏二级页常驻侧栏**：新增 `lib/features/shell/app_shell_navigation.dart`（`ShellNavigationController` / `ShellNavigationScope` / `appShellNavItems`）与 `app_desktop_frame.dart`（`AppDesktopFrame`）。`MaterialApp.builder` 把桌面外壳放在根 Navigator 外侧，宽屏进入设置、课程、题目、详情等所有二级路由时仍保留同一个 `AppSideRail`；点击导航先 `popUntil(isFirst)` 回主框架并切到对应标签，二级页折叠只改宽度、不重置路由，折叠状态跨页保持；窄屏仍由 AppShell 显示底部导航；引导/加载页不显示。`app.dart` 给外壳稳定 `GlobalKey`，修复切换字号 / 主题 / 语言触发 `AyouGlobalAssistant` 内层重建时当前标签被重置（导致从「我的」设置后跳到首页）的问题。`AppShell` 移除自有侧栏、使用共享状态。
- **首页头像进入「我的」无法返回（“设置页偶尔没返回键”根因）**：`ProfilePage.embedded` 默认 `true` 用于主框架标签隐藏返回键，但 `Routes.openProfile` 从首页头像推入独立页面时用了默认构造，导致该「我的」页没有返回按钮；再进入设置后返回便停在没有返回键的「我的」页。现 `ProfilePage` 默认 `embedded=false`、`AppShell` 显式 `embedded:true`、`Routes.openProfile` 显式 `const ProfilePage(embedded:false)`，首页头像加 `home.avatar` key；宽屏与手机测试覆盖头像 →「我的」带返回 →设置→返回「我的」仍带返回→返回首页。另做防御性加固：非主框架路由给顶栏预留 96 逻辑像素，阿游浮标不能停到顶栏上遮住返回键（测试覆盖切英文 + 特大字号、把阿游拖到左上后返回键仍可见可点；点侧栏 Home 回主框架第 0 个标签）。
- **测试与验证**：`flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **476 passed / 1 skipped / 0 failed**；`flutter build web --release` 成功。参数化桌面布局测试更新为二级页也扣侧栏宽度；新增持久侧栏 / 首页头像「我的」逐级返回 / 返回键 / 焦点环 / 按钮尺寸断言。Windows / Android / Web 由标签 CI 构建并校验，真机与实际桌面渲染以设备验收为准。
- **版本与文档**：版本 `0.8.7+33` / `AppMeta.version=0.8.7`（继续三段版本号）；更新 README，新增 [v0.8.7 发布说明](docs/release-notes-v0.8.7.md)。

## v0.8.6 — 三段版本号、桌面侧栏折叠与阿游浮窗外观（2026-12-19）

- **版本号统一为三段，移除四段热修覆盖**：`pubspec.yaml` 升至 `0.8.6+32`，`AppMeta.version=0.8.6`，标签 `v0.8.6`，Android APK 由 Flutter 从 pubspec 生成 `versionCode=32`、`versionName=0.8.6`，三者与 Release 标签完全同源。移除 `android/gradle.properties` 的 `lvyu.versionName` 属性与 `android/app/build.gradle.kts` 的完整版本覆盖（恢复 `versionName = flutter.versionName`）；0.8.4 / 0.8.5.1 / 0.8.5.2 存量用户均可直接覆盖升级到 v0.8.6（同签名、code 32 更大、版本名一致），不卸载。`app_version_test.dart` 与 `android_update_config_test.dart` 改为锁定三段版本来源并禁止再次配置四段覆盖；PUBLISH / ANDROID_UPDATE 文档同步。
- **桌面侧栏去长滚动条并加展开/收起**：根因是原 `SingleChildScrollView` 最小内容高度少扣了 4px 上下内边距（实际 44px 只扣 40px），叠加桌面自动滚动条后出现贯穿整栏的长滑条。现按实际内边距精确计算最小高度，并用 `ScrollConfiguration(scrollbars:false, overscroll:false)` 去掉侧栏自动滚动条（仅极矮窗口可滚动且无滑条）。`AppSideRail` 增加 `collapsed` / `onToggle` 与 `sideRail.toggle` 按钮（三语 `nav.railCollapse/nav.railExpand` Tooltip），`AppLayout.sideRailCollapsedWidth=76`；展开 232px 显示品牌、标签、提示卡与标语，收起后仅保留品牌、44px 提示入口、带 Tooltip/语义的 48px 导航图标及当前项高亮；`AppShell` 保存当前会话的折叠状态，正文宽度随动，折叠/展开不改变已选页面。
- **阿游浮窗高亮与可调外观**：新增 `AyouFloatBadge`（浮层与设置预览共用）：默认暖阳金高亮光环 + 对比色圆环 + 双层光晕 + 实色名称徽标；`AyouBubbleView` 接受 `accentColor` / `highlight`，气泡标题图标、描边和光晕同步强调色，关闭高亮仍有强调色描边。新增 `AyouFloatPalette` 5 套配色（暖阳金 / 松石绿 / 珊瑚橙 / 紫藤 / 天空蓝）、`AyouFloatStyleLimits`（大小 0.85–1.25、透明度 0.55–1.0）与 `lib/features/settings/ayou_appearance_panel.dart`，在设置页「阿游的浮窗外观」提供实时预览、大小/透明度滑块、色块、高亮开关与恢复默认；`AyouAssistantController` 新增 `floatScale/floatOpacity/floatPalette/floatHighlight` 及 setter/reset，持久化到 `lvyu.assistant.v1`，加载时校验/夹取，损坏或旧存档回退默认。浮层定位按缩放后的浮标尺寸重新夹取；透明度只作用于浮标与气泡，对话面板保持不透明。三语文案与窄屏换行完整。
- **测试与验证**：`test/features/side_rail_collapse_test.dart`（无 Scrollbar、收起宽度/正文变宽/展开恢复）；`test/features/assistant/ayou_float_appearance_test.dart`（控制器默认/校验/持久化/损坏回退、面板交互/预览/三语窄屏、恢复默认）；`ayou_global_assistant_test.dart` 新增外观设置即时作用于浮标与气泡、缩放后尺寸和透明度验证。`flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **472 passed / 1 skipped / 0 failed**；`flutter build web --release` 成功。Windows / Android / Web 发布产物由标签 CI 构建并校验，真实桌面视觉与 Android 真机升级以实际设备验收为准。
- **文档**：更新 README、[PUBLISH](docs/PUBLISH.md)、[ANDROID_UPDATE](docs/ANDROID_UPDATE.md)，新增 [v0.8.6 发布说明](docs/release-notes-v0.8.6.md)。

## v0.8.5.2 — 修复 Android 热修版本名与安装包不匹配（2026-12-19）

- **问题**：0.8.4 / 0.8.5.1 在 Android 上检查更新到 v0.8.5.1 时，下载完成后提示“安装包与当前应用不匹配，已停止安装”。根因是 v0.8.5.1 的 `AppMeta.version` / Release 标签为四段 `0.8.5.1`，但 APK 的 `versionName` 仍由 pubspec `0.8.5+30` 生成，为 `0.8.5`；原生安装器严格比较二者不相等，返回 `version_name_mismatch`，Dart 映射为 `packageMismatch`。签名、包名、摘要与权限均无问题。
- **修复**：`android/gradle.properties` 增加 `lvyu.versionName=0.8.5.2`；`android/app/build.gradle.kts` 的 `defaultConfig` 优先使用该完整版本作为 `versionName`，未配置时才回退 `flutter.versionName`。`pubspec` 升至 `0.8.5+31`（versionCode 31），`AppMeta.version` 升至 `0.8.5.2`，标签 `v0.8.5.2`；新 APK 的 `versionName` 与 Release 版本一致。旧版 0.8.4（code 28）与 0.8.5.1（code 30）都会通过“版本名一致 + versionCode 严格增大 + 同一签名证书”的校验，不需要卸载或更换证书。
- **测试与文档**：`test/core/android_update_config_test.dart` 新增断言：Gradle 读取 `lvyu.versionName`、`gradle.properties` 的完整版本必须等于 `AppMeta.version`，且按旧版安装器的比较口径与 Release 标签版本逐字一致。更新 README、`docs/PUBLISH.md`、`docs/ANDROID_UPDATE.md` 与 [v0.8.5.2 发布说明](docs/release-notes-v0.8.5.2.md)，并在 [v0.8.5.1 发布说明](docs/release-notes-v0.8.5.1.md) 标注该版 Android APK 的版本名问题已被 0.8.5.2 取代。未改模型、互动按钮、提示逻辑、签名或其它平台更新实现。
- **验证**：`flutter analyze --no-fatal-infos` 无问题；全量测试 **467 passed / 1 skipped / 0 failed**；`flutter build web --release` 成功；标签 CI 构建 Windows / Android 产物并校验签名。发布后下载实际 APK 核对 `versionName=0.8.5.2` / `versionCode=31`、附件摘要和下载链接；真机安装器最终确认以设备验收为准。

## v0.8.5.1 — 内置互动按钮可用化、桌面单实例与按题提示（2026-12-19）

- **四个互动按钮重新分工，模型适配更诚实**：
  - **考考我**：不再把出题 / 判分交给 0.3B 小模型，改走本地互动题库（每语言 6 道文旅岗位题，每轮抽 4 道；A/B/C 选项也可输入关键词作答）。阿游逐题给正确答案解释，最后汇总答对数量；题目轮转，不重复同一题开局。消息 `isPractice=true`、`fromModel=false`，界面标识「互动练习」。
  - **情景陪练**：改走本地角色脚本（酒店入住、餐厅推荐与结账两个场景 × 3 回合），阿游扮演中国游客，按关键词组判断学员回应，给出鼓励或参考说法，再带出下一句；完成 3 回合给总结。全程离线可用，不再出现“小模型回复不够合格 / 规则模式只能先开个头”。
  - **换个说法 / 给我打气**：保留模型优先；只有模型就绪时才请求，输出校验更严格（换说法必须真的含礼貌表达，打气必须对学员说话且不能冒充学员“谢谢你的鼓励”等）。模型未就绪、输出不合格或调用失败时，直接静默使用内置范例 / 基于真实进度的鼓励，标记「互动练习」，不再显示“模型不合格”的说明，也不调用旧规则前缀。模型生成的合格回复仍标「本机模型」。控制器在单轮按钮后不保留旧活动。
  - 四个按钮不再把 0.3B 的失败草稿呈现给学员；0.8.5 的 `quickPlayId`、system 活动指令与输出质量校验仍保留给服务层与测试。`AyouChatMessage` 新增持久化字段 `isPractice`，气泡来源徽标支持「互动练习 / Practice activity / Latihan interaktif」。
- **桌面端只允许一个程序实例**：Windows runner 在创建窗口前用 `CreateMutexW("Local\\Lvyu.Desktop.SingleInstance")` 限制当前登录会话内只有一个实例；重复启动时关闭本进程并 `FindWindowW` 查找已有 `旅语 Lvyu` 窗口（首个实例正在启动时最多等 5 秒），`ShowWindow` / `BringWindowToTop` / `SetForegroundWindow` 唤回前台后退出，不再出现多个独立程序窗口；正常退出时释放互斥量；不同用户 / 远程桌面会话仍各自独立。`main.cpp` 统一窗口标题常量并新增静态契约测试，由发布 CI 的 Windows 构建验证。
- **阿游提示改为跟随当前作答的题目 / 回合**：
  - 根因是文化桥一页多张题卡在各自初始化时全部上报，最后一张覆盖了当前题；关卡对话 / Boss 一个小关含多回合却只在页面进入时上报；回炉卡片沿用同一个 `review:session` id；角色扮演首轮用整场摘要当提示；手动气泡还优先页面提示而非题目提示。
  - 文化桥改为用户真正作答某张卡时才上报该卡；对话 / Boss 用 `stage:${stage.id}:beatN`、当前游客句子与当前正确回应的反馈，并在进入下一回合时刷新；回炉 id 包含题 id 与复习轮次；角色扮演每轮用该轮最佳回应的反馈并在重练时回到第 1 轮；启蒙营沿用每步 id。
  - 控制器现在把“换到新题”视为题目上下文变更：重置该题的主动提示去重标记但保留跨题连续答错计数，让“连续错 2 次”仍能成立且弹的是刚答错这道题的反馈；答错时当前提示立即更新为该题反馈；手动点开阿游优先当前题提示，其次才是页面提示；`currentQuestion` / `pageHint` 快照对应最后作答的题。
- **版本与验证**：`pubspec` 为 `0.8.5+30`，对外与更新检查版本 `AppMeta.version=0.8.5.1`（四段热修版本，tag `v0.8.5.1`；`compareVersions` 按其第四段正确比较）。`flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **467 passed / 1 skipped / 0 failed**；本地 `flutter build web --release` 成功；真实缓存 MNN 0.3B 的 `LVYU_AI_LIVE=1` live 用例通过。新增测试覆盖四按钮本地/模型路径、三语互动引擎计分与完成、模型失败静默内置兜底、文化桥同页换题后的当前题提示、单实例静态契约与版本同源；Windows 可执行编译与真机单开行为由 CI 构建 / 实际运行验收。
- **文档**：更新 README、[端侧 AI 说明](docs/AI.md)，新增 [v0.8.5.1 发布说明](docs/release-notes-v0.8.5.1.md)。未改模型权重、下载源或推理运行时。

## v0.8.5 — 阿游互动质量兜底、同类表达不叠页、滚动不中断录音（2026-12-19）

- **阿游互动回答修复（根因 + 兜底）**：0.8.4 把「考考我 / 情景陪练」展开后的长指令直接当作学员的用户消息，并在历史里再次展开；0.3B / 0.5B 小模型把它当成待复述的文本，于是出现复述要求、先写“我理解您的需求 / 我无法提供”元说明、角色说反（阿游去演酒店前台而不是中国游客）或输出在 96 token 处截断。0.8.5 改为：用户消息与历史始终只保留短标签，控制器用独立的 `quickPlayId` 保存当前活动；`AyouPromptBuilder` 把活动指令放进 system 块（明确“直接进入任务、不要复述或引用”，学员转向别的问题就先正常回答），并将系统提示词上限从 1400 调到 1800 runes。新增 `ayouQuickPlayReplyUsable` 校验互动草稿：拒绝要求复述、元说明 / 拒绝套话、Markdown 草稿、过长开场、没有问句的所谓“题目”以及把角色说反的输出；不合格时回退到干净规则开头，`fromModel=false`、`lastFallbackReason='quick_play_output_rejected'`，并明确说明“小模型这次的互动回复不够合格”，不谎称模型未下载。规则开头不再写“下载本机模型后才能练”（模型已就绪但不合格时会造成误导）。规则回答后释放活动状态，普通追问不会被强行留在旧活动里；开放问答不受互动质量校验影响。**本地真实缓存的 MNN-Pocket 0.3B live 验证**：修复前 `考考我` 输出元说明并以 `**如何向客人推荐附近的餐厅？**` 开头、`情景陪练` 输出“我扮演酒店前台实习生…”；修复后两段草稿均被拒绝（`quick_play_output_rejected`）并返回干净规则开头，原有开放问答仍 `fromModel=true`。Qwen 0.5B 仅通过单元 / Fake 路径校验，未做本轮 live 复测。**
- **常用表达「同类表达」不再嵌套页面**：`Routes.openExpression` 新增 `replace` 参数，表达详情中的同类表达点击改用 `pushReplacement` 替换当前详情页；其他从首页 / 板块 / 岗位短句进入的入口仍正常 `push`。连续点同类表达只保留一层详情，返回一次直接回到进入详情前的页面；详情切换仍会记录已学内容并刷新当前表达。新增 `detail_related_navigation_test.dart` 连续点三句后验证一次返回即回入口页。
- **滚动不再中断录音**：根因是表达详情与口语练习页都使用 `AppScrollView` 的 `ListView`，录音条滚出缓存区后会被销毁，`dispose()` 按“离开页面”的兜底逻辑停掉录音 / 取消识别，识别文字与结果也随之丢失。`FollowReadBar` 与 `PracticeRecorder` 现混入 `AutomaticKeepAliveClientMixin`，在启动录音、录音中、识别中、评分中或已产生录音 / 识别 / 结果时 `wantKeepAlive=true`，并在 `build` 调用 `super.build(context)`；滚到长列表底部不再停麦，滚回后仍可停止并看到结果。真正离开页面时继续由 `dispose()` 安全收麦。新增两条长列表滚动回归测试（跟读 + 口语练习）。
- **版本与验证**：版本升至 `0.8.5+29`（`AppMeta.version = 0.8.5`）；`flutter analyze --no-fatal-infos` 无问题；`flutter test --no-pub` **463 passed / 1 skipped / 0 failed**；已完成 `flutter build web --release`；`LVYU_AI_LIVE=1 flutter test --no-pub test/ai/ayou_live_native_test.dart` 在真实缓存 MNN-Pocket 0.3B 上通过并输出上述拒绝 / 回退证据。跳过的是默认不运行的 live 用例。Windows 与 Android 产物由发布 CI 构建；本机没有 Android SDK / Visual Studio C++ 工具链，真机与安装版内聊天的最终冒烟仍以 CI 产物和实际设备为准。
- **文档**：更新 [端侧 AI 说明](docs/AI.md)（0.8.5 修正与 live 证据）、README，新增 [v0.8.5 发布说明](docs/release-notes-v0.8.5.md)。未改模型权重、模型目录、下载源或 llama.cpp 推理运行时；语音替换方案仅作调研，未改变现有语音实现。

## v0.8.4 — 字号小号、双模型切换与阿游互动玩法（2026-12-19）

- **正文字号新增「小号」**：`AppTextScales` 增加 `small = 0.9`，四档改为小号 / 标准 / 大 / 特大（0.9 / 1.0 / 1.12 / 1.25），默认仍为标准；设置页与「我的 → 字号与字体」共用同一个选择器，三语标签为「小号 / Small / Kecil」，点选即时作用于全应用并持久化。既有用户已存的字号值原样保留。
- **设置页可切换两种端侧模型**：新增「设置 → 阿游的 AI 模型」面板与 `AyouModelSettingsPanel`，列出 MNN-Pocket 0.3B（约 191.9 MB）与 Qwen2.5 0.5B（约 491 MB）的名称、说明、大小 / 量化 / 推荐 / 已下载 / 当前使用状态；支持下载并使用、切换已下载模型、切换时按需下载、加载与下载进度、失败原因、重试加载与暂忙提示。模型权重仍不随包分发，首次使用某个模型时才联网下载；切换只改变当前选择，不会在后台偷偷下载。选择写入本机 `lvyu.ai_model.v1`，重启后恢复，切换已下载模型不会重复下载；不支持的平台 / ABI 会明确提示并继续使用规则提示。为支持该面板，`AyouAiService` 端口新增 `modelChoices`、`selectedModelChoice`、`isModelInstalled()`、`switchModel()`，规则 / Fake 默认不可切换。
- **阿游新增四种互动玩法**：聊天面板在建议问题上方新增固定一行入口「考考我 / 情景陪练 / 换个说法 / 给我打气」，英文与马来语也有对应标签。「考考我」先出一道适合当前页面或推荐关卡的简短文旅中文题，答后点评再出下一题；「情景陪练」由阿游扮演中国游客、一次一轮对话；「换个说法」给出更礼貌自然的岗位中文并说明使用时机；「给我打气」结合学习进度、连续天数与已完成打卡给鼓励和一小步建议。界面只显示短标签，发送与历史中携带展开后的行为指令，后续追问时小模型仍能看到「一次一问 / 不要替我回答」等要求。规则模式为每种玩法提供可马上使用的开头，并如实说明暂不能逐轮点评或连续扮演；`fromModel` 仍如实区分规则与模型输出。
- **文档与说明**：更新 README、[端侧 AI 说明](docs/AI.md)，新增 [v0.8.4 发布说明](docs/release-notes-v0.8.4.md)；并补充面向使用者的 AI 功能说明与免费、更自然语音方案比较（仅调研，不改现有 TTS / 录音播放实现）。
- **验证**：版本升至 `0.8.4+28`（`AppMeta.version = 0.8.4`）；`flutter analyze --no-fatal-infos` 无问题，`flutter test --no-pub` **458 passed / 1 skipped / 0 failed**（跳过的是需 `LVYU_AI_LIVE=1` 的真实模型 live 用例），并完成 `flutter build web --release`。新增 / 更新测试覆盖小号档位与四档三语显示、模型目录与切换、选择持久化与重启恢复、已下载模型切换不重复下载、设置面板进度 / 禁用 / 失败提示、四种互动玩法在三语下的标签 / 展开指令 / 历史保留 / 规则兜底 / 不被快照规则误拦截；Windows 与 Android 安装包由发布 CI 构建并校验。

## v0.8.3 — Windows 应用内更新、全局阿游助手与端侧 AI 对话（2026-12-19）

- **阿游升级为全局浮层**：挂在 `MaterialApp.builder` 的 Overlay 层，主框架与所有 push 路由之上常驻；支持触屏 / 鼠标 / 触控板拖动，位置归一化存入 `lvyu.academy.v1` 的 `mascotDx/mascotDy`，窗口变化、键盘弹出时按状态栏、底部导航与安全区重新夹取。轻点 / 回车 / 空格展开收起，方向键微调，`C` 打开对话，带焦点环与读屏标签（按钮角色、状态、操作提示）。引导页、登录资料底部面板、弹窗与确认框打开时整层避让；交班台不再叠加第二个页面内桌宠，现场提示交由全局阿游展示。
- **主动气泡**：主页延迟提醒今日三项打卡进度与下一步推荐关卡，状态未变不重复骚扰；关卡、错题回炉、角色扮演、文化桥、启蒙营、口语练习等题目页停留过久或连续答错（默认 2 次）时给上下文提示。同一触发在本次页面访问内只出现一次，关闭或静默后不再主动弹出；静默开关与聊天历史一起持久化在 `lvyu.assistant.v1`，手动点开仍可看现场提示或对话。
- **对话面板**：支持聊天历史、建议问题、发送 / 加载态 / 错误重试 / 清空、模型状态区与关闭；打开时有可点击关闭的遮罩并随键盘上移，不遮挡输入。遵循 `AyouAiService` 端口并默认接入端侧 AI 适配器 `AyouOnDeviceAiService`（`lib/ai` 的 llama.cpp 引擎与模型下载）：未下载 / 加载中 / 失败 / 超时 / 语言不支持时诚实说明并只显示规则提示（`fromModel=false`，消息标注「规则提示」），「去下载模型」调用真实模型下载并展示进度 / 错误（服务未接手时回退打开设置页）；模型回复与状态变化由服务驱动。未改 Windows updater 与模型推理核心。
- **Windows 应用内更新**：安装版在「我的 → 检查更新」发现新版后，在应用内流式下载官方 `lvyu-windows-setup.exe`（进度 / MB、取消、超时、Content-Length 与 GitHub Release SHA-256），再复核磁盘摘要与官方来源并调用 `WinVerifyTrust` 验签，通过 `RegisterApplicationRestart` 登记后直接启动 Inno Setup（`/SILENT /CURRENTUSER /CLOSEAPPLICATIONS /RESTARTAPPLICATIONS /NORESTART`），由 Restart Manager 关闭旧进程、覆盖安装并自动重启，不跳浏览器。当前未商业签名安装包仅在「官方 GitHub Release + 摘要匹配」时按可信来源放行；签名无效、不受信任或验签不可用一律拒绝并清理。0.8.2 及更早 Windows 用户需手动安装一次 0.8.3；之后可由应用内更新。与 Android 共用下载状态机，取消后立即重试不破坏新任务。
- **真实端侧 AI 对话引擎**：`lib/ai/` 新增自写 llama.cpp `b13465` CPU 运行时 FFI + 独立 worker isolate：默认 **MNN-Pocket-0.3B-Instruct Q4_1**（约 192 MB，Apache-2.0，中英），可选 Qwen2.5-0.5B-Instruct Q4_K_M（约 491 MB，Apache-2.0）；模型首次点下载才联网，经 hf-mirror → Hugging Face 回退、流式写盘、长度与 SHA-256 校验后离线加载。带当前页面 / 题目 / 到期错题 / 今日任务 / 角色等学习快照与历史上下文；单次输出、上下文、历史与超时/取消/单飞/参数钳制均有限制。仅模型真实生成非空文本时 `fromModel=true`；未下载、加载/生成失败、超时、取消、空输出、马来语未评测、精确任务/错题/下一步问句（为避免小模型错报，确定性走规则）均返回规则提示并如实标注 `fromModel=false`。
- **Windows / Android 模型运行时随包**：Windows 打包 `llama.cpp b13465` 的 18 个 CPU DLL + 2 份许可证（`tools/fetch_ai_runtime.py` 拉取校验，CMake 强制检查，CI `Verify Windows bundle` 与 zip 断言）；Android arm64-v8a 打包 `libllama.so`、`libggml.so`、`libggml-base.so` 与 7 个 `ggml-cpu-android_*.so`（约 104.6 MB 未压缩，经官方归档 SHA-256 与逐库校验、16KB PT_LOAD 对齐检查，`tools/fetch_ai_android_runtime.py` + APK 校验），通过 `/proc/self/maps` 定位 native lib 目录显式加载最佳 CPU 后端。Android 其它 ABI 在下载前拒绝模型并直接规则回退，不浪费 192 MB 下载。模型文件不随包分发；Web 当前只使用规则提示。
- **版本与测试**：版本升至 `0.8.3+27`（`AppMeta.version = 0.8.3`）；`flutter analyze --no-fatal-infos` 无问题，`flutter test --no-pub` **448 passed / 1 skipped / 0 failed**（跳过为需 `LVYU_AI_LIVE=1` 的真实模型 live 用例；该 live 用例已在 Windows 真实下载缓存、worker 推理与适配器链路上跑通，返回 `fromModel=true`）。新增回归覆盖主页提醒、题目停留 / 连续答错去重、关闭静默、拖动位置持久化、引导 / 弹窗 / 登录面板避让、键盘与读屏、聊天历史、模型错误重试与规则降级，以及模型清单 / 下载校验 / 提示词预算 / FFI ABI / 状态机 / 取消超时 / Android ABI 门控、Windows 更新下载 / 验签 / iss 策略 / 真实 WinVerifyTrust 与 RegisterApplicationRestart 等。
- **文档**：新增 [端侧 AI 说明](docs/AI.md)、[Windows 应用内更新](docs/WINDOWS_UPDATE.md) 与 v0.8.3 发布说明；更新 README、Android 更新说明与资源清单。真实模型质量与平台验收边界见 AI 文档（小模型可能出错；Windows App 内与 Android 真机的最终冒烟仍需 CI 产物 / 真机确认）。

## v0.8.2 — 字号与字体合并、任务状态修正、选项随机化、移除声学相似评分（2026-12-18）

- **「我的」页字号与字体一起设置**：偏好入口改为「字号与字体」，弹层同时提供字号三档与当前界面语言的三款字体（系统默认 + 2 款随包字体）；任一项改动即时持久化并全局生效，入口副标题会同时回显当前字号与字体。设置页仍保留三语分组字体设置。
- **修复每日任务误报完成**：阿游每日任务卡此前误用 `dailyChallengeDone`（任意关卡得分即真）判断三项任务的完成态；现仅按 `allDailyDone`，三项全完成才显示完成提示，0–2/3 时列出剩余任务（如 2/3 显示「今日任务还差 1 项：情景对话。」）。移除与每日挑战混写的状态提示；同时修复学习报告的兜底判断，使全部阶段练完后不再重复推荐第一步。
- **选择题与连线题随机化**：新增统一 `AnswerShuffler`（Fisher–Yates，可注入随机种子或固定顺序）。听辨门、角色对话 / Boss、句型拼图、词汇桥右列、游客角色扮演、文化桥、错题回炉、启蒙营、经典交班台词块与交接栏选项均在进入、重试、再演、再回炉时重新洗牌；只重排展示顺序，正确项、反馈、错题种子与引擎判定仍按原始语义索引，结果不受影响。
- **移除声学相似评分**：删除与说话内容无关、长期集中在 57 分附近的声学相似 / DTW / MFCC / 音量稳定度评分，移除 `dtw.dart`、`mfcc.dart`、`reference_features.dart`、`guide_mfcc.json` 与 `tools/score_features.py`；仅保留逐帧能量用于停顿、有效发声和语速统计。
  - 跟读改为两维：读音对齐 70%（端侧 ASR 终稿 vs 目标句去声调拼音 F1，同音算对、近音按 0.6、漏 / 错 / 多分别计数）+ 流利节奏 30%（停顿与有效发声 65% + 语速合理性 35%）。
  - 口语闯关、讲解练习、随机问答、行程规划统一评分：内容对齐、要点覆盖、流利节奏；有要点题按 45% / 25% / 30%，无要点题重归一化为 65% / 35%，不再显示空要点维。
  - 无模型 / 识别失败 / 关闭识别 / 无可用文字 / 无声时不再生成低置信度伪分：所有分数为 `null`，结果卡只展示原因、录音事实与可操作建议，不保存最高分、不自动标记已练；录音回放、示范与手动自评仍保留。
  - 可信度与「先练这里」改为按内容重合、要点覆盖、有效发声和加权失分计算；建议具体对应漏词、错词、多词、缺失要点、长停顿或语速问题。三语文案同步。
- **Windows 打包校验同步**：`tools/verify_windows_bundle.ps1` 不再要求已删除的 `guide_mfcc.json`，改为检查随包字体 `NotoSansSC-Regular.ttf` 仍存在。
- **测试与文档**：`flutter analyze --no-fatal-infos` 无问题，全量 `flutter test` **340 例通过**（0 失败）；新增 / 重写选项随机化、每日任务三语状态、字号字体合并、评分与未出分卡三语等回归。重写 [评分说明](docs/scoring.md)，更新 [ASR 说明](docs/ASR.md)。

## v0.8.1 — 稳定性修复、Android 应用内更新、三语字体与评分重建（2026-12-18）

- **Android 应用内更新**：新增 `AppUpdateController` 与新版更新弹窗：流式下载 Release APK、实时进度 / MB、取消、Content-Length 与 GitHub 资产 SHA-256 校验；原生 `my.lvyu/updater` 校验缓存路径、包名、更高 `versionCode`、`versionName` 与签名证书后经 FileProvider 调起系统安装器。没有「安装未知应用」权限时引导授权并在回前台后继续。0.8.1 沿用与 v0.1.3–v0.8.0 相同的 `Lvyu App` 签名证书，可覆盖升级；v0.1.0–v0.1.2 的旧 debug 签名不兼容，需卸载重装。CI 新增 `tools/verify_android_signing.sh` 锁定签名指纹。
- **Android 语音模型下载**：release 主清单补上 `INTERNET` 权限（此前仅 debug/profile 有，正式包无法联网下载模型）；下载层增加响应头 / 流超时换源、307 重定向、HTTPS 约束、存储错误分类、可及时取消与并发/取消状态机修复。
- **Windows 播示范音闪退**：根因是 `flutter_tts 4.2.5` Windows 接口在从未 `speak` 时调用 `stop()` 会空指针解引用（0xC0000005）；Windows 改用独立 PowerShell / `System.Speech` 子进程朗读，`stop()` 终止子进程，原生异常不再拖垮主程序。Android / iOS 仍使用 `flutter_tts`。
- **场景课气泡**：修正 `_ExchangeList` 与 `_Bubble` 的锚定，问句真正靠左、答句靠右，气泡正文统一左对齐与 640px 最大宽度；修复备选答句标签重复，并增加行内播放态提示。
- **第二主导航与首页**：底部 / 侧栏第二个入口由「场景课」改为「通关」，直接呈现「南洋通关 · 阿游伴学」并保留双线通关图一步入口；场景课保留为首页推荐区「全部场景课」入口。
- **分语言字体**：设置 → 阅读 →「分语言字体」为中文（系统默认 / 思源黑体 / 思源宋体）、English（System / Inter / Merriweather）、Bahasa Melayu（Sistem / Noto Sans / Andika）各提供 3 项；6 族 12 个静态 OFL 字体（约 17 MB）随包离线分发，选择按界面语言持久化并全局应用，设置页即时预览。
- **口语、讲解与跟读评分重建**：口语闯关、讲解练习、随机问答与行程规划接入统一 `OralScorer`：内容覆盖（端侧 ASR 文本 vs 参考答案的不带声调拼音对齐、同音字宽容、近音部分计分、漏 / 错 / 多词计数与要点覆盖）50%、声学表现 20%、流利度 30%；跟读 `FollowScorer` 改为读音内容 50%（ASR 拼音对齐）、声学相似 20%（DTW 距离经校准并设下限，不再因声音不同直接判 0）、流利 30%（长停顿、有效发声、语速合理性）。绝对时长和参考时长不参与计分；无模型 / 识别失败 / 关闭识别时明确显示内容「未测」、总分封顶、低可信，不伪造 0 分内容。结果卡展示主分、可信度、证据、可执行建议与不计时的录音事实；讲解练习可选自评与自动参考分并存。
- **查看示范保留跟读结果**：跟读在听示范时只停自己的回放，不清空录音片段、识别文字与评分卡；口语页完成阶段保留回放与评分结果，只有重新录音 / 重练才清空。
- **测试与文档**：`flutter analyze --no-fatal-infos` 无问题，全量 `flutter test` **302 例通过**；内容校验 0 错误、2 条原有货币口径警告。新增 [评分说明](docs/scoring.md)、[离线字体](docs/FONTS.md)、[Android 应用内更新](docs/ANDROID_UPDATE.md) 与 v0.8.1 发布说明。

## v0.8.0 — 端侧离线识别、CEFR 三级与「南洋通关 · 阿游伴学」（2026-12-18）

- **端侧离线语音识别**：识别器从 `speech_to_text` 换成 `sherpa-onnx` 2.0.4 + Paraformer-small（约 82 MB，默认）/ SenseVoice（约 240 MB）离线模型；跟读、口语练习与录音条在录音结束后把 16 kHz 单声道 WAV 交给本机模型分窗转写，文字仅作参考、不参与评分、不上传。设置 → 语音新增模型管理（下载进度、取消、切换、重新下载、删除、失败回滚），模型流式写入用户数据目录并逐一校验字节数与 SHA-256，下载一次后可断网识别。Windows 运行时 `sherpa-onnx-c-api.dll` + `onnxruntime.dll`（1.28.2）随包并显式预加载；真实 Web 构建在 Chrome 中跑通全链路，Windows 原生 DLL 已通过 FFI 探针验证。
- **CEFR 三级标尺**：课程、岗位短句、口语任务、分级说明与学习档案由 Pre-A1 / A1 / A2 改为 A1 入门 / A2 基础 / B1 进阶；旧档案 A0 并入 A1，A1 / A2 保持，未知值安全回退。A1 内新增不计正式等级的零基础启蒙营六课。
- **南洋通关 · 阿游伴学**：首页票根卡直达推荐关卡，另有通关图（岗位线 8 关 × 听 / 词 / 句 / 对话 / 语音 / Boss 六步；地点线吉隆坡、槟城、马六甲、沙巴、砂拉越 5 站）与学习总览；新增阿游三语现场提示桌宠、6 个剧本的「游客来了」角色扮演、15 道题的文化桥、1 / 3 / 7 天错题回炉与薄弱场景推荐；星级、徽章、连续学习、每日任务与错题存于本机 `lvyu.academy.v1`。经典交班台 3 张值班卡保留为综合实战回访。
- **更克制的提示**：收敛各页面反复出现的「数据只保存在本机」「无需账号」等开发口径提示，仅保留必要说明。
- **桌面端与发布**：修复原生 `_NativeSpeech` 播完后播放态不复位；CI 新增 `tools/verify_windows_bundle.ps1` 强校验 Windows 产物的运行时 DLL、示范音与配图，Release 打包 zip 后再次确认识别运行时在内；`docs/PUBLISH.md` 补充桌面校验与模型离线说明，README 同步依赖、隐私与测试；版本 0.8.0+24，新增 `docs/ASR.md`、`docs/LEVEL_FRAMEWORK.md`、`docs/release-notes-v0.8.0.md`。
- **测试**：`flutter analyze --no-fatal-infos` 无问题，全量 221 个测试通过（新增 ASR 音频 / 模型存储 / 状态机 / 页面接线、CEFR 迁移、版本一致性、academy 控制器与走查、各题型「再练」重置、桌面宽屏布局等）。

## v0.7.0 — 交班台：回应会改变客人，表达会改变交接结果（2026-12-17）

- **新模块「交班台」原型**：不依赖录音，以岗位值班卡代替跟读任务；每张值班卡 3 轮回话，学习者从可用话块里选句回应。当前 3 张：前台陈姐的入住沟通、餐饮花生过敏客人、导览下雨天户外行程。
- **回应有后果**：引擎检查必需信息与避免信息，未覆盖或踩雷会得到客人的具体反应和提示；通过后，客人的下一句由学习者选中的表达标签决定，并把要记住的信息写入便笺，供后续回合和交接单使用。
- **档位改变可用话块**：A0 只给起步整句，A1 给起步与承接句，A2 给承接与周全句（不显示语气/功能标签）；同一张值班卡换档后需要不同的回应组合。
- **四栏交接单与本地留痕**：三轮回话后填写「今天为什么改路线 / 接下来要对接谁 / 已确认的安排 / 还可能要处理什么」，全部正确才算完成；记录写入本机 `lvyu.shifts.v1`，完成页展示最近交班条，首页与值班台显示已完成档位和交班条数量。
- **入口**：首页墨色「交班台」卡（含「值班台 · 3 张值班卡」按钮）、值班台 `ShiftDeskPage`、值班卡 `ShiftTaskPage`；路由新增 `/shift-desk` 与 `/shift-task`。其它页面与底部导航不变。
- **方案调整**：最初设想的「今日值班」录音自评方案不实施，原因与替代方向见新版 [交班台方案](docs/plans/2026-12-17-v0.7.0-handover-desk.md)；旧计划文档已移除。
- **测试与文档**：新增交班台引擎、持久化与 3 个端到端走查测试；`flutter analyze` 无问题、全量 152 个测试通过；README / DESIGN / CONTENT / CHANGELOG / `docs/release-notes-v0.7.0.md` 同步；版本 0.7.0+23。

## v0.6.4 — 更轻的设置入口、像样的 README、更稳的桌面端（2026-12-17）

- **「我的」偏好设置去掉重复的设置入口**：语言、外观快捷项保留；原来的「设置」列表项不再出现，改为「正文字号」——点开即可在标准 / 大 / 特大之间切换并即时预览，完成后面板收起、当前档位在卡片上回显。设置页仍从右上角齿轮进入，字号控件与设置页共用同一套 `TextScalePicker` 和同一份持久化偏好。
- **设置页只留左上角返回**：移除页面底部的「返回“我的”」按钮，避免与顶栏返回重复；系统返回键与左上角箭头仍回到进入前的页面，重置按钮保留。
- **README 按完整项目重构**：从逐版堆叠的变更记录改为一份可直接发布的工程文档——项目简介、主要功能、下载安装、快速开始、内容架构、技术栈、测试、目录、构建发布、隐私边界、当前限制、贡献与许可；移除工作区目录、仓库外文件与本地路径；`docs/CONTENT.md` 与 `docs/PUBLISH.md` 的过时入口和流程说明同步修正。
- **桌面端健壮性**：首页岗位短句卡的底部进度文案可换行，不再在较长英文 / 马来文译文下横向溢出；矮窗口下左侧导航栏整体可滚动，不再纵向溢出；顶栏返回按钮的提示文字随界面语言切换。
- **测试与文档**：新增 3 个桌面端健壮性回归测试与设置页 / 字号面板回归；`flutter analyze` 无问题、全量 141 个测试通过；版本 0.6.4+22，新增 `docs/release-notes-v0.6.4.md`。课程内容与示范音未变。

## v0.6.3 — 设置入口与返回路径（2026-12-17）

- **设置页有了明确入口**：「我的」页顶栏新增齿轮按钮，偏好设置卡片新增「设置」一项（说明语言、外观、字号、语音与学习数据）；移除关于卡片里那条红色且容易误解的「重置学习记录 →」入口。
- **设置页看得懂、回得去**：设置页顶栏标题改为「设置」（不再显示「我的」），保留左上角返回箭头并将返回行为写实；页面底部新增「返回“我的”」按钮，和顶栏、系统返回键一样回到进入前的页面。
- **测试与文档**：新增 `test/features/settings_navigation_test.dart` 两个导航回归测试，覆盖手机端齿轮进入 + 顶栏返回、桌面端偏好设置卡片进入 + 底部按钮返回；`flutter analyze` 无问题、135 个测试通过；README / CHANGELOG / `docs/release-notes-v0.6.3.md` 同步，版本 0.6.3+21。

## v0.6.2 — 更顺手的桌面端与更清楚的练习反馈（2026-12-17）

- **详情页只保留一个播放入口**：表达 / 词语 / 讲解详情页顶部 Hero 保留唯一的「听一遍」按钮，下方跟读条不再重复显示示范播放；录音、回放、跟读评分与识别文字仍可使用。
- **跟读也显示系统识别文字**：跟读录音结束后，若设备提供系统语音识别且已开启识别设置，会在跟读条下显示识别到的文字并标注「文字由系统语音服务识别，仅供参考」；未开启、设备不支持、无结果或识别出错都会给出明确说明，不影响录音回放与自评。识别结果仅作参考，不参与评分、不写入学习记录。
- **桌面端真正使用宽屏**：移除了 420 宽手机外框；视口 ≥900 时使用左侧导航栏（品牌、四个入口、本机学习说明），内容居中且正文最大 1000 宽，首页改为左侧问候 / 今日一句 / 继续学习 / 学习路线、右侧岗位卡 / 今日数据 / 口语训练台 / 场景推荐两栏；视口 <900 保持底部导航与单栏。引导页内容收敛到 760 宽并居中。
- **视觉层级升级**：首页新增深色渐变「今日开口一句」主卡、品牌页脚与更紧凑的问候区；内容详情 Hero 改为品牌渐变卡片、更大标题和明确的「听一遍」；课程页筛选区、标题与列表对齐到同一内容宽度；删除多套布局假设，减少手机框时代的留白浪费。
- **Windows 安装包**：新增 Inno Setup 安装包 `lvyu-windows-setup.exe`（安装版，可创建开始菜单与可选桌面快捷方式，支持无管理员权限安装在当前用户目录），Windows 下载图标与下载页默认指向安装版，保留免安装 `lvyu-windows.zip`；Windows 桌面窗口改为按工作区计算（最大 1280×820）并居中启动，标题修正为「旅语 Lvyu」。
- **检查更新**：Windows 同时存在安装包与压缩包时，优先跳转安装包。
- **测试与文档**：新增详情页单一播放入口、跟读识别文字 / 关闭识别回退、Windows 安装包优先等测试；`flutter analyze` 无问题、133 个测试通过；README / DESIGN / PUBLISH / 截图与下载页同步，版本 0.6.2+20。

## v0.6.1 — 等级看得懂，岗位改得了（2026-12-16）

- **一套面向学习者的等级语言**：内容源里的 `A0` 在界面统一显示为 `Pre-A1 · 起步`，`A1` / `A2` 显示为「入门 / 基础」；引导页、学习档案编辑器、个人页与课程页均可打开「查看等级标准」弹层，说明这是本 App 的自我评估参考（CEFR 描述参考欧洲委员会自我评估表，Pre-A1 不等同正式等级）。
- **岗位与水平可随时修改**：首次引导仍是默认推荐；「我的 → 学习档案」可改称呼、城市、岗位与水平，保存后同步学习档案与首页推荐。个人页身份行显示 `岗位 · 城市 · 等级`，并增加「岗位短句」入口。
- **7 个岗位 × 6 句岗位短句（42 句）**：导游 / 领队、酒店前台、客房服务、民宿主人、景点讲解、餐饮服务、免税零售各 6 句，覆盖 Pre-A1 / A1 / A2 各 2 句，新增 `07_岗位短句` 内容表并入常用表达。
- **示范音与跟读同步补齐**：42 条新示范音（765 条总计），离线参考特征重建为 765 条；岗位短句共用播放 / 跟读 / 收藏 / 学习记录。
- **首页与板块联动**：首页新增「按你的岗位」卡（该岗位 2 句今日句 + 已完成 / 6）；岗位排序调整开口句与推荐顺序；常用表达板块（含岗位分组）按岗位优先排序，岗位组显示等级区间 `Pre-A1–A2`；课程页与档案中的等级显示统一。
- **测试与文档**：新增等级标准 / 岗位短句 / 档案岗位持久化 / 岗位排序等测试；全量 129 个测试通过，`flutter analyze` 无问题；README、MATERIALS、CONTENT、DESIGN、ASSETS、scoring 文档与截图同步；版本 0.6.1+19。

## v0.6.0 — 首页与板块改版：从一句，到开口（2026-12-16）

- **首页重构为一条学习路线**：品牌刊头 + 日期问候 + 继续上次的课 → 「今日开口一句」→ 四步学习路线（学表达 / 讲一段 / 进场景 / 开口说）→ 口语训练台 → 场景推荐 → 今日学习记录。首页不再使用四宫格入口；`BoardGrid` 已移除。
- **今日开口一句按岗位推荐**：从引导页保存的岗位决定优先表达分组（如导游优先 `tour/dining/shopping`、前台优先 `checkin/room/emergency`），挑选该组第一条未完成的表达，可直接听示范、跟读或进入关联板块。
- **四板块页改版**：整幅头图 + 学习进度 + 导语 + 语义分组列表，并统一给出「接下来」入口；口语板块按随机问答 / 讲解练习 / 行程规划三类重新组织，情景对话按 A1 / A2 分两组展示；修复板块头图进度显示字面量 `{done}/{total}` 的问题。
- **跨板块「下一步」关系**：新增 `lib/content/learning_relations.dart`，打通表达组 ↔ 情景对话、导游表达 ↔ 景点讲解、讲解稿 ↔ 口语练习、对话 ↔ 同主题表达。表达、讲解、对话与口语页在内容结束处给出对应跳转；新增共享 `ScriptLinkCard`，让讲解练习页与口语详情页都能回到来源讲解。
- **引导设置真正落到首页**：`SettingsController` 持久化引导页的岗位 / 水平 / 每日目标并新增 `saveOnboardingProfile`；首页按岗位推荐内容，今日学习卡以每日目标为分母。
- **引导页实景照片**：三页价值卡的头图改用项目已有授权照片（国油双峰塔、前台入住、餐厅点单），叠深色渐变与图标徽标；图片加载失败时仍回退到原来的代码色块 `SceneCover`。
- **测试与文档**：新增 `test/content/learning_relations_test.dart`、`test/core/settings_profile_test.dart`，并更新首页 / 详情音频测试；`flutter analyze` 无问题、124 个测试通过。重写 README，补充 `MATERIALS.md` 当前素材状态、`docs/CONTENT.md` 关系说明与 `docs/DESIGN.md` 第 11 节；版本 0.6.0+18。

## v0.5.3 — 录音结束后彻底释放麦克风（2026-12-15）

- **修复手机录音后麦克风常驻 / 系统显示通话状态的问题**：原生录音改用 `AudioInterruptionMode.none` + 显式 `mic` 音源 + `manageBluetooth: false`，不再触发蓝牙 SCO / 通信设备切换；同时给录音启动/停止加操作令牌，权限、建目录或启动途中被取消时立刻回滚底层录音。
- **页面与系统级兜底**：跟读条、练习录音条、口语练习面板在 `dispose` 时都会停掉自己发起的录音与识别；`AudioRouteObserver` 在路由切换时同时停录音器与语音识别；应用切到后台/锁屏时也会停掉播放、录音与识别。
- **语音识别启动竞态**：`SpeechRecognitionService` 加操作令牌与取消回滚；识别尚未启动完就点「说完了」，启动结果会被自动取消，不会留在后台监听。
- **测试与文档**：新增 4 个回归测试（离开页面停录音、说完了取消未完成的识别、路由切换停录音并取消识别），全量 118 个测试通过；README / CHANGELOG / `docs/release-notes-v0.5.3.md` 同步。

## v0.5.2 — 时长估算、字号接入、识别配置与情景配图（2026-12-15）

- **参考时长统一修正**：`OralScorer.expectedSeconds` 改为约 2.2 字/秒（132 字/分钟）估算，并按题型保底——随机问答 10 秒、讲解练习 45 秒、行程规划 90 秒，最终不超过 `target_sec`。板块列表、口语详情、随机问答、讲解练习与行程页统一使用该值，不再出现「第一题只给 2 秒」或列表固定 45 秒的错位。
- **正文字号接入**：设置 → 阅读新增标准 / 大字 / 特大（1.0 / 1.12 / 1.25）三档与实时预览，经 `MediaQuery.textScaler` 作用于全局界面，选择随设置持久化；移除原占位说明。新增 `v052_settings_test.dart` 覆盖字号边界与持久化。
- **语音识别配置与检测**：设置 → 语音新增「识别文字」开关（关闭后口语闯关与练习只录音回放）、按平台（浏览器 / Android / iOS·macOS / Windows）的识别服务说明，以及「检测识别服务」按钮（`RecognizerPort.probe`）。说明本机识别不可用的常见原因（系统/浏览器不提供 Web Speech 或离线识别服务、未安装语言包、权限未授予、浏览器需 HTTPS）。识别文字仍仅作参考、不参与评分。
- **情景配图与卡片美化**：为 12 个情景对话话题新增 Wikimedia Commons 许可图片（`assets/images/scene/`），场景课左图、首页场景推荐卡、岗位场景与板块对话行改用 `ScenePhoto` / `SceneThumb` 展示，首页口语训练台入口改用讲解配图缩略图；首页推荐卡叠加等级角标。12 张图片来源、作者与许可记入 `docs/IMAGE_CREDITS.md`。
- **测试与文档**：新增参考时长、字号设置与 12 话题图片映射测试；README / CONTENT.md / scoring.md / ASSETS.md / MATERIALS.md / IMAGE_CREDITS.md 同步；版本 0.5.2+16（`AppMeta.version` = 0.5.2）。

## v0.5.1 — 练习录音条、识别文字与跟读范围调整（2026-12-15）

- **动静分开**：随机问答 / 讲解练习 / 行程规划三页改用 `practice_recorder.dart` 录音回放条（开始说 → 说完了 → 回放 / 再录一次），并新增 `AnswerReveal` 折叠示例答案；去掉与题目重复的跟读条与计时环，页面只展示一次题目与播放按钮，自评（内容 / 语言 / 流利）保留。
- **本机语音识别文字（仅参考）**：`speech_to_text` 接入；有识别能力时在录音条同步显示识别文字，不参与评分；不可用时提示「本机语音识别不可用」并只做录音回放。
- **参考时长按示例答案估算**：63 条口语任务的示例答案全部补齐；`OralScorer.expectedSeconds` 按答案字数（每分钟约 210 字）估算参考时长，代替固定目标秒数，问答与练习目标时间自动对齐。
- **流利度算法重做**：以发声帧占比为基础，只有 0.85 秒以上的长停顿才扣分，正常换气 / 句间停顿不再扣分；`docs/scoring.md` 同步。
- **跟读训练放在词语与短句**：生词卡与表达详情提供逐词 / 逐句跟读（示范音、录音、回放、本机对照打分），去掉讲解 / 行程练习页里对整段文字的跟读条。
- **路由切换立即停声**：`AudioRouteObserver` 在进出页面时停掉示范音、合成音与录音回放；关注 `lib/audio/test_env.dart` 注入测试环境伪装，避免 widget test 触碰平台通道。
- **测试与文档**：`practice_recorder_test.dart` 新增录音→识别→回放→再录与路由停声用例；`flutter analyze` 干净，110 个测试通过；README / CONTENT.md / scoring.md 同步。

## v0.5.0 — 配色主题、录音回放与口语自动参考分（2026-12-15）

- **四套配色主题 × 明暗**：新增「海岸绿松 / 暖砂陶土 / 槟城靛蓝 / 扶桑玫红」，可在「我的 → 外观」或「设置 → 配色主题」直接切换，选择随设置持久化。
- **口语闯关真实录音与回放**：口语练习不再手动三项自评——开始练习同时录音计时，结束自动分析；录音可回放 / 停止，录音只在本机。
- **口语自动参考分**：录音短于 1 秒或无声会给出重录提示；正常录音按「时长匹配 35% / 流利度 40% / 声音稳定 25%」生成 0–100 的**本机参考分**与改进提示，并折算为 0–6 分记入学习记录。不做语音识别，不评判用词与语法，界面明确标注。
- **所有跟读可回放**：跟读条的「回放我的录音」在播放中变为「停止播放」并显示跳动音条，Web 录音回放可真正停止。
- **测试与文档**：新增 `oral_scorer_test` / `theme_presets_test` / `theme_preset_picker_test` / `oral_auto_score_test`，`flutter analyze` 无问题，测试 106 个通过；`docs/scoring.md` 补充口语参考分算法与限制，README 同步新能力与未完成项（字号设置仍为占位）。

## v0.4.0 — 真实学习数据与体验修正（2026-12-15）

- **首页 / 进度页改用真实学习记录**：去掉「连续学习 12 天」「每周柱状图」等示例数据；
  每日学习时长与动作数由真实动作折算（打开内容 1 分钟、跟读/练习 2 分钟等），
  连续天数、近七日分钟、总分钟数、场景完成状态都来自本机持久化存档。
- **播放语音时有可见反馈**：详情页、跟读示范与随机问答按钮在播放期间显示跳动音条（`PlayingBars`）。
- **我的页偏好直改**：语言与外观不再跳到设置页，改为在当前页弹出选择面板。
- **生词本空状态纠偏**：提示改为「在生词本点收录词语；跟读、复习点『认识了』自动收录」，入口直达生词本。
- **场景课按大类分组**：12 个主题归并为「出行与接送 / 住宿服务 / 餐饮点单 / 购物与金融 / 其他场景」，筛选不再每组只有一个场景；修正场景完成标记的 id 前缀 bug。
- **难度说明**：`docs/CONTENT.md` 写明 A0–A2 是项目按句长与场景自定的难度，不是 HSK/CEFR 官方分级。

## v0.3.0 — 内容扩容、岗位场景与间隔重复（2026-12-15）

- **内容扩容到 642 条**：常用表达 90 句（9 组）、导览讲解 24 篇 129 句（覆盖 22 个景点 + 美食/手工艺/服务，含槟城、马六甲、沙巴、砂拉越、吉兰丹、登嘉楼）、情景对话 12 场景 60 回合（44 组一问多答，新增入住/房间/餐饮/购物/接机/打车/就医/银行）、口语任务 63 题（随机问答 40、讲解练习 20、行程规划 3）、词表 300 词（HSK 1–2）。
- **示范音 723 条**（12.6 MB）：新增 535 条 Edge TTS 配音（含 300 条词汇读音），全部登记进 `media.json`。
- **岗位场景**：新页面「四岗位 × 3 场景」（导游领队 / 酒店民宿 / 餐厅零售 / 应急生活），入口在场景课顶部。
- **HSK 1–2 生词本 + 间隔重复**：收录的词按 1/2/4/7 天间隔排期，忘词回第 0 级；词本顶栏「开始复习 N」进入复习模式，进度持久化；`test/core/srs_test.dart` 覆盖。
- **内容管线**：新增幂等导入脚本 `tools/import_v03.py`；对话新增 8 个主题、讲解新增 3 种类型（food/craft/service），schema 与校验器同步；构建 0 错误、31 条警告（29 草稿答案 + 2 货币语境）。
- **文档**：README / CONTENT / MATERIALS 同步规模与已知缺口；`flutter analyze` 无问题，测试通过。

## v0.2.1 — 三语对照补齐（2026-12-15）

- **马来文译文机翻回填**：新增 `content/source/translations_ms.json`（203 条），构建时按中文回填 `ms`，
  175 条内容的英文 / 马来文对照全部补齐，`W_EN_MISSING` / `W_MS_MISSING` 清零，警告剩 31 条（均为草稿示例答案）。
- **删去遗留提示**：移除讲解详情页的「真人示范音与跟读评分在 v0.2 接入」占位卡，
  播放失败提示改为「当前设备无法播放这段素材」；口语自评完成提示改为「已记录本次练习。」，
  并删除未使用的 `oral.startPending` 文案。

## v0.2.0 — 有对照、有记录、能收录（2026-12-15）

这一版把 v0.2 的收尾项补齐，并完善了几处使用细节：

- **关于页版本号**：改为读取 `AppMeta.version`（`0.2.0`），不再显示旧的 `0.1.0 (framework)`。
- **学习记录持久化**：完成项、跟读最佳分、口语自评、小测、收藏生词与录音统计统一经
  `JsonStore` 落到本机（Web localStorage / 原生 shared_preferences），启动时读回；
  存档损坏自动忽略，设置页「重置学习记录」会清空全部持久化记录（含跟读最佳分）。
- **拼音标注带标点与数字**：拼音逐字对齐原文，中文标点保留在拼音串里，
  原文的数字（`452`、`RM 35`）以原样保留，不再被吞掉或转成数字标调。
- **英文对照**：讲解逐句、对话气泡、表达与口语题头都显示英文对照；
  `content/source/translations_en.json` 按中文回填 161 个缺英文的文案节点（待校对），
  构建后 0 条缺英文，警告降至 31 条（均为草稿答案）。
- **引导页语言选择**：引导页设置页可选界面语言（中文 / English / Melayu），切换即生效；
  引导与设置里的硬编码中文改为三语文案。
- **生词本收录**：生词卡顶部「收录词语」打开全词表搜索面板，点一下即收录，已收录显示勾；
  `LearningController.saveVocab` 幂等并持久化。
- **三端同步**：Web / Android / Windows 共用同一套改动；版本号 `0.2.0+10`；
  `flutter analyze` 无问题，`flutter test` 84 个通过；发版由 GitHub Actions 产出
  三个安装包（`lvyu-android.apk` / `lvyu-web.zip` / `lvyu-windows.zip`）。

### v0.1.4 – v0.1.8 摘要（2026-12-14）

- v0.1.4：讲解配图、桌面端示范音与跟读、一键下载入口。
- v0.1.5：学习档案弹窗文案与首页问候去示例化；独立下载页。
- v0.1.6：首页改用真实内容，旧占位课程页不再出现在入口。
- v0.1.7：移除旧占位课程页与测验页。
- v0.1.8：Android 安装包改名为 `lvyu-android.apk`。

## v0.1.3 — 本机跟读打分、逐句讲解练习与真实配图（2026-12-14）

这一版解决「练口语到底练得怎么样」和「讲解页一张图都没有」两件事：

- **本机跟读打分**：录完一段，16k 单声道 PCM → MFCC（与离线脚本同参）→
  DTW 对齐参考示范音，给出综合分（发音 60% + 完整 22% + 流利 18%）
  和逐音节条。分数只取决于自己，不是模型编的；Windows 与网页旧浏览器保留三档自评兜底。
- **逐句跟读讲解练习**：讲解练习页可以点句子切换范句，跟读评分按这一句匹配
  `assets/content/features/guide_mfcc.json`（188 条参考特征，覆盖讲解 / 对话 / 问答 / 表达）。
- **真实配图**：10 个讲解专题各配一张真实照片，出处与许可逐张写在
  `docs/IMAGE_CREDITS.md`（CC0 / CC BY / CC BY-SA）；讲解练习页顶部直接显示。
- **细节**：iOS / Android 录音改为 16kHz WAV，网页录音走 PCM 通道，
  评分历史取最高分；进度页跟读次数照旧累计。

## v0.1.2 — 情景课接真内容，学习档案与检查更新（2026-12-14）

把「看起来能用」的地方补成「真的能用」：

- **情景课换成真实内容**：首页底栏的「场景课」不再跳模板期的 mock 课程页，
  改为读取 `assets/content/dialogue.json` 的 4 组情景对话，支持搜索、主题与等级筛选，
  点开任意一组进入详情页逐句听示范音。
- **随机问答补上「听一遍」**：18 道题都有 `qa.NNN.q` 示范音（总数增至 188 条），
  听不清时可先听再答。
- **本地学习档案**：我的 → 学习档案，填称呼 / 城市 / 水平即可；只存本机
  （Web 用 localStorage，原生用 shared_preferences），不上传、不需要手机号邮箱。
- **检查更新**：我的 → 检查更新，读取 GitHub Releases 最新版本并与当前构建比较；
  Android / Windows 给出对应安装包直链，网页版提示刷新页面。
- **引导页只出现一次**：完成后写入 `lvyu.onboarded.v1`，之后启动直接进主框架。
- 新增依赖 `http`、`shared_preferences`、`url_launcher`。
- 新增 `docs/plans/v0.2.0-follow-scoring.md`：跟读打分的实现方案（本地练习分优先，云端可选）。
- 放开 `AppMeta.version` 单一维护点；`flutter test` 72 个通过。

版本号遵循「框架版用 0.1.x」的约定；内容包与代码同一仓库，发布时一起打 tag。

## v0.1.1 — 手机端可听可说（2026-12-14）

把示范音与跟读从 Web 推到三端：

- 130 条示范音（30 表达 + 46 对话 + 54 讲解）入库，安装包离线可用。
- Android 原生实现：`audioplayers` 播 mp3、`flutter_tts` 兜底、`record` 录音回放；
  录音只写本机临时目录，不上传。
- Web 同步支持逐句点读；详情页新增「听一遍」。
- 桌面版仍为占位实现（0.1.x 的承诺面是 Web + 移动端）。
- 配合 `tools/tts_build.py` 可一条命令重生成全部示范音。

## v0.1.0 — 首个可用框架版（2026-12）

第一个可运行、可下载、可继续补内容的版本。目标读者是来华 / 在马的旅游从业者
（导游、酒店前台、餐厅服务），界面语言中文为主轴，英文 / 马来文为辅助释义。

### 内容

- 课本内容入库：`04_作业文档/APP内容开发.docx` → `content/source/lvyu_content.xlsx`
  → `assets/content/*.json`，共 **175 条**：常用表达 30、导览讲解 10 篇 54 句、
  情景对话 4 场景 20 回合（6 组一问多答）、口语任务 31（随机问答 18 / 讲解练习 10 / 行程规划 3）、
  词表 40、游客画像 3。
- 可重复执行的管线：`tools/migrate_docx.py` + `tools/content_build.py`，
  带 `--check` 与逐条校验报告（当前 0 错误 / 69 条翻译待补警告）。
- 三语字段贯通：中文 / 拼音 / 英文 / 马来文；缺译文时界面自动收起对应行，不显示空壳。

### 学习链路

- 首页四板块（常用表达 / 导览讲解 / 情景对话 / 口语闯关）+ 今日任务勾选。
- 板块浏览页与内容详情页：讲解逐句（拼音、译文、生词命中）、对话逐回合（一问多答并列）、表达同类句。
- **口语训练台**（本次新增）：
  - 随机问答：目标时长计时环、开口说、参考答案折叠、6 分制三维自评（内容 / 语言 / 流畅）、下一题。
  - 讲解练习：按讲解稿逐句跟读，计时环 + 自评。
  - 行程规划：从游客画像（人数 / 天数 / 出发城市 / 兴趣 / 预算档位）拼出行程骨架，再口述。
  - 所有页面接入 `FollowReadBar`：示范音（Web 用浏览器 TTS）、录音回放（Web 用 MediaRecorder）、
    三档跟读自评；不支持录音的端会明确提示，不假装录音。
- 学习进度页新增口语统计：练过的题、累计开口时长、自评均分。

### 工程

- Flutter 3.50 / Dart 3.10，零第三方运行时依赖；`flutter analyze` 无问题，61 条测试全绿。
- 设计系统：tokens + 15 个基础组件，明暗双主题，桌面端 420 宽手机框（视口 ≥600 时启用）。
- Web 音频桥：`web/lvyu_audio.js`（getUserMedia + MediaRecorder + speechSynthesis），
  通过 `lib/audio/audio_platform_web.dart` 调用；其它端走 `Fake` 实现，接口一致。
- 内容校验：`ContentValidator` 19 类检查 + `ContentReport` 生成完整性报告，CI 跑 `--check`。
- 文档：`docs/DESIGN.md`（设计决策）、`docs/CONTENT.md`（内容契约）、`docs/ASSETS.md`（素材清单）、
  `docs/MATERIALS.md`（待补录音/插画）、`MATERIALS.md`。
- CI：GitHub Actions 跑 analyze + test + build web，并在 windows-latest 出 Windows 包。

### 已知限制

- 无持久化：重启即清空（`shared_preferences` 在路线图）。
- 音频为浏览器 TTS / 录音，Android / iOS 尚未接 `just_audio` 与 `record`，走占位实现。
- 69 条译文、18 条口语参考答（14 条草稿）待教研补；无真实配音。
- iOS 缺 `Runner.xcodeproj`，需执行一次 `flutter create --platforms=ios .`。
