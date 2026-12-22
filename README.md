# 雾隐档案：旧钟楼失窃谜案

> 《鸿蒙高级应用开发工程师认证》期末大作业 · 主题一「迷雾档案——校园线索推理与多结局探索 App」
> 独立完成：需求分析、数据建模、规则引擎、ArkUI 界面、Preferences 持久化、单元测试与文档全部由本人完成。

一个运行在 HarmonyOS（Stage 模型）上的校园推理探索 App。校庆前夜，旧钟楼机械钟的百年青铜摆锤失窃。你作为学生会委托的校园调查员，在 **旧钟楼、校史图书馆、艺术楼** 三个场景中调查 **12 个事件节点**、收集 **6 条线索**、甄别 **2 条干扰线索**，在推理台验证推理链后指认嫌疑人；证据是否完整、指认是否正确，将分别触发 **结局 A「真相大白 · 钟声重现」** 与 **结局 B「迷雾未散 · 钟声远去」**。

## 一、功能清单

| 模块 | 说明 |
| --- | --- |
| 现场探索 | 3 个可探索场景（旧钟楼 / 校史图书馆 / 艺术楼）共 12 个事件节点（E01–E12），42 个选项；事件卡展示地点、编号、叙事与动态记录 |
| 条件与后果 | 选项可要求持有指定线索（未满足则“锁定”并提示原因）；取证类选项收集后隐藏；剧情标记（`zhouLied`、`paintMatched`、`knowDismantle`）会改变动态记录、人物备注与结局文案 |
| 线索板 | 6 条线索：关键证据 C1 断钥匙、C3 借阅单、C4 录音带、C6 钥匙移交簿；待甄别干扰项 C2 松节油抹布、C5 窗台蓝色鞋印（含甄别说明） |
| 推理台 | 逐条列出四项关键证据的掌握/缺失与推理说明；点击“验证推理链”给成立/失败结果与缺失清单；选择老周 / 林晚 / 陈默并提交最终判断 |
| 双结局 | 结局 A：证据链成立且指认陈默；结局 B：证据不足、未验证完整或指认错误。两类结局文案均随已获线索动态变化 |
| 卷宗 | 案件概览、当前阶段、调查进度、人物速写（随证词更新）、已踏足事件节点（12 枚标签）、存档信息与重新调查入口 |
| 持久化 | Preferences（`mist_archive_store` / `game_save_v1`）自动保存每次选择、线索、验证与结局；**结束应用进程重启后自动恢复**；`AlertDialog` 二次确认后清空存档重开 |
| 事件通信 | 存档成功通过 `emitter.emit(EVENT_SAVE_OK)` 广播，页面监听并刷新“最近存档”时间 |
| UI 体验 | 深色档案风、自定义底部 Tab、进度条/卡片过渡动画（`animateTo` + `.animation`）、`promptAction.showToast` 关键状态提示 |

### 12 个事件节点
- 旧钟楼：E01 封锁线前的值班员 → E02 老周的夜班记录 → E03 二楼窗台的痕迹 → E04 值班室抽屉里的断钥匙
- 校史图书馆：E05 阅览室管理员的提醒 → E06 被涂改的借阅单 → E07 钥匙移交簿 → E08 校史馆的失窃清单
- 艺术楼：E09 零点的钟声录音 → E10 林晚的画板 → E11 松节油与蓝抹布 → E12 林晚的证词（持有 C2 后追加关键证词）

### 推理验证与结局条件
- 关键证据（4 项）：`C1` 断钥匙 KZ-07、`C3` 涂改借阅单、`C4` 零点钟声录音带、`C6` 钥匙移交簿。
- 干扰项排除：`C2` 松节油蓝抹布 +（`C5` 窗台鞋印 或 画板比对标记 `paintMatched`）→ 排除林晚。
- 结局 A：`verifyReasoning(state).ok === true && suspect === 'chen'`；其余情况进入结局 B。

## 二、开发环境

- DevEco Studio 5.0.13.240（Windows 11）
- HarmonyOS SDK 5.0.5（API 17，`compatibleSdkVersion: 5.0.5(17)`）
- Stage 模型，ArkTS + ArkUI 声明式范式，`@kit.ArkUI` / `@kit.ArkData` / `@kit.AbilityKit` / `@kit.BasicServicesKit`
- 设备类型：phone / tablet / 2in1
- 包名：`com.example.mistarchive`；应用名：雾隐档案
- 测试框架：`@ohos/hypium 1.0.21`（本地单元测试，无需真机）

## 三、运行方法

### 方式 A：DevEco Studio（推荐，本次截图/录屏均来自 Previewer 真实运行）
1. 使用 DevEco Studio 5.0.13.240 打开工程目录 `MistArchive`（`File > Open`）。
2. 等待 Sync 成功（`ohpm install` 已完成，离线可用）。
3. 打开 `entry/src/main/ets/pages/Index.ets`。
4. 点击右侧工具栏 **预览器（Previewer）**，选择 `Phone (medium)` 预览；等待 10–20 秒完成首次预览编译。
5. 使用鼠标点击 / 在手机画面内按住拖动（模拟触摸滑动）即可操作；每次点击都会自动存档。可关闭再打开预览器或重启 Previewer 进程验证恢复。

### 方式 B：命令行预览构建（无 IDE 界面时编译校验）
```powershell
$env:DEVECO_SDK_HOME = "E:\DevEco Studio\sdk"
$env:JAVA_HOME = "E:\DevEco Studio\jbr"
$env:NODE_HOME = "E:\DevEco Studio\tools\node"
$env:PATH = "E:\DevEco Studio\tools\node;E:\DevEco Studio\tools\ohpm\bin;E:\DevEco Studio\tools\hvigor\bin;$env:PATH"
hvigorw --mode module -p module=entry@default -p product=default -p pageType=page -p compileResInc=true -p previewMode=true -p buildRoot=.preview PreviewBuild --no-daemon
```
构建成功后会在 `entry/.preview/` 生成预览产物（实测 `PreviewBuild` 18 秒成功；ArkTS 编译与资源编译均通过）。

### 方式 C：运行本地单元测试（无需设备）
```powershell
hvigorw --mode module -p module=entry@default -p product=default -p isLocalTest=true test --no-daemon
```
- 测试用例：`entry/src/test/LocalUnit.test.ets`（11 条）
- 文本结果：`entry/.test/default/intermediates/test/coverage_data/test_result.txt`（已复制至 `docs/evidence/local_unit_test_result.txt`）
- 覆盖率 HTML 报告：`entry/.test/default/outputs/test/reports/index.html`
- 实测结果：**Tests run: 11, Failure: 0, Error: 0, Pass: 11, Ignore: 0**；覆盖率：行 65.6%（225/343）、函数 60.4%（29/48）、分支 52.2%（72/138）。

## 四、项目结构

```
MistArchive/
├─ AppScope/                                  应用级配置（bundleName、应用名、图标）
├─ entry/
│  ├─ src/main/
│  │  ├─ ets/
│  │  │  ├─ entryability/EntryAbility.ets     应用入口，加载 pages/Index
│  │  │  ├─ entrybackupability/…              备份扩展（模板保留）
│  │  │  ├─ game/
│  │  │  │  ├─ GameTypes.ets                  8 个接口/类：SceneDef/ClueDef/ChoiceDef/EventNodeDef/SuspectDef/EndingDef/VerifyResult/GameState
│  │  │  │  ├─ GameData.ets                   3 场景、12 节点（42 选项）、6 线索、3 嫌疑人、2 结局、动态证词文案
│  │  │  │  └─ GameEngine.ets                 纯函数规则引擎：选项可见/锁定、状态克隆与流转、验证、结局、阶段、进度、动态叙事
│  │  │  ├─ service/StorageService.ets        Preferences 存档（load/save/clear/校验）+ emitter 存档成功事件
│  │  │  └─ pages/Index.ets                   @Entry 页面：Header/TabBar/现场探索/线索板/推理台/结局/卷宗（@Builder 复用）
│  │  ├─ module.json5 / resources/            模块配置、字符串/颜色/图标
│  │  └─ …
│  ├─ src/test/LocalUnit.test.ets             hypium 本地单元测试（11 条）
│  ├─ src/ohosTest/…                          模板自带设备测试占位
│  └─ build-profile.json5 / hvigorfile.ts / oh-package.json5
├─ docs/
│  ├─ 软件需求说明书.md                        需求、规则、数据、接口、异常、验收
│  ├─ 测试用例与结果.md                        11 条用例与 Mock 输入/预期/实测
│  ├─ diagrams/                                architecture.png（图2.1）、flow.png（图3.1）、running_effect.png（图6.1 拼图）、restore_effect.png（图6.2 拼图）
│  ├─ screenshots/                             30 张 Previewer 真实运行截图（405×803）
│  ├─ evidence/                                local_unit_test_result.txt、coverageReport.json
│  ├─ demo.mp4                                 运行演示视频（由 30 张真实运行画面按流程顺序合成，约 1 分钟）
│  └─ 鸿蒙高级应用开发工程师认证-20230105204-惠靖涵-期末大作业报告.docx   按模板生成的个人报告
├─ build-profile.json5 / oh-package.json5 / hvigor/ / oh_modules/
└─ README.md
```

## 五、关键实现说明

### 1. 纯函数规则引擎（`GameEngine.ets`）
- `applyChoice(state, choice)`：先 `cloneState` 再写入 `grantClue` / `addFlags`，按 `target` 跳转；目标为 `REASONING` 时保留 `returnNode` 以便“返回现场”；对锁定选项原样返回，防御式避免非法状态。
- `getVisibleChoices` 按 `hideIfClue` / `hideIfFlag` 隐藏已完成选项；`isChoiceLocked` 按 `requiresClue` 锁定并 `getChoiceHint` 给原因（例：没有 KZ-07 编号不能调取钥匙移交簿）。
- `verifyReasoning(state)` 返回 `VerifyResult`：关键证据 `C1/C3/C4/C6`、缺失清单、推理说明、老周证词瑕疵、干扰项是否排除。
- `submitJudgment(state, suspectId)`：`ending = (ok && suspectId === 'chen') ? 'A' : 'B'`，非法嫌疑人 id 也不会误入 A；`buildEndingParagraphs` 依据线索/标记/排除状态生成对应结局文案。

### 2. Preferences 持久化与恢复（`StorageService.ets`）
```ts
// 写入
store.putSync('game_save_v1', JSON.stringify(state));
store.flush();
emitter.emit({ eventId: EVENT_SAVE_OK });
// 读取（损坏/非法字段自动回退，不崩溃）
const raw = store.getSync('game_save_v1', '') as string;
const parsed = JSON.parse(raw) as GameState;
```
`Index.aboutToAppear` 初始化 Preferences → `load()`：成功则恢复节点、线索、指认、验证、结局与存档时间；返回 null 则 `createInitialState()` 全新开局。`commit()` 统一完成“写入存档 → 动画更新 UI → 提示”。

### 3. ArkUI 页面（`pages/Index.ets`）
- 单一 `@Entry` 页面 + 自定义底部 Tab（探 / 证 / 卷）+ `@Builder` 复用组件；`@State state: GameState`、`currentTab`、`verifyAttempted`、`selectedSuspect`、`lastSavedText`。
- 现场探索：场景进度条（当前场景高亮、已踏足可点击返回入口）、事件卡（叙事 + 动态记录 + 选项）；选项行区分普通/重点色/锁定态与“可取证”标签。
- 推理台：第 ① 步关键证据逐条列出 + 验证按钮 + 结果与备注面板；第 ② 步嫌疑人单选卡（实时调查备注）+ 提交判断（未验证时给出结局 B 风险提示）+ 返回现场。
- 结局卡片、卷宗页（存档与恢复、人物速写、事件节点标签）、`AlertDialog` 重开确认。

## 六、运行截图（真实 Previewer 采集，节选）

> 全部 30 张原图位于 `docs/screenshots/`（405×803，未作后期绘制），演示视频见 `docs/demo.mp4`。

| | | |
| --- | --- | --- |
| ![初始现场](docs/screenshots/01_start_E01.png) 初始现场 E01 | ![断钥匙](docs/screenshots/03_E04_key_clue.png) 取得 C1 断钥匙 | ![借阅单](docs/screenshots/07_E06_collect_slip.png) 取得 C3 借阅单 |
| ![全部线索](docs/screenshots/17_E04_all_clues.png) 12/12 事件、6/6 线索 | ![线索板](docs/screenshots/19_clue_board_bottom.png) 线索板与甄别 | ![推理验证](docs/screenshots/21_verify_success.png) 推理链验证成功 |
| ![最终判断](docs/screenshots/22_reasoning_result.png) 最终判断与嫌疑人 | ![结局A](docs/screenshots/24_ending_A.png) 结局 A 真相大白 | ![重启恢复](docs/screenshots/27_restored_ending_A_after_restart.png) 进程重启后自动恢复 |

其他关键证据：
- 线索/条件改变后续事件：`docs/screenshots/15_E12_lin_testimony.png`（持有 C2 后林晚追加“看到陈默抱广播线”证词）、`docs/screenshots/03_E04_key_clue.png`（E04 动态记录：老周承认 22:45 提前离岗）。
- 边界/异常：`docs/screenshots/28_verify_failed.png`（零证据验证失败：缺少 4 项关键证据）、`docs/screenshots/30_ending_B.png`（错误指认老周 → 结局 B）。
- 持久化：`docs/screenshots/26_dossier_storage.png`（最近存档 12-23 01:28:11 · 累计写入 42 次）→ 结束 Previewer 进程 PID 38884、点击刷新重启（新 PID 41460）→ `27_restored_ending_A_after_restart.png`（直接恢复结局 A、事件 12/12、线索 6/6、推理链 4/4）。

## 七、测试

| 编号 | 类别 | 用例 | 结果 |
| --- | --- | --- | --- |
| T01 | 正常 | 四项关键证据齐全 + 指认陈默 → 验证成立、阶段 3→4、结局 A | Pass |
| T02 | 正常 | E02 追问空白签字 → 写入 `zhouLied`、E04 动态记录与老周备注改变 | Pass |
| T03 | 正常 | 无线索锁定的调档选项、持 C1 解锁并取得 C6；取证选项隐藏；C5 解锁比对；C2 改变林晚证词 | Pass |
| T04 | 边界 | 缺少 C6 时验证失败并返回缺失名称；仍指认陈默 → 结局 B（文案含缺失清单） | Pass |
| T05 | 边界 | 证据齐全但指认老周 → 结局 B（文案指出错误指认） | Pass |
| T06 | 边界 | 干扰项排除：仅 C2 不排除；C2+C5 或 C2+`paintMatched` 可排除，验证不修改入参 | Pass |
| T07 | 异常 | 非法嫌疑人 `nobody` → 结局 B；对锁定选项直接 `applyChoice` 状态不变；未知线索/节点 id 安全回退 | Pass |
| T08 | 边界 | 阶段 0→1→2→3 迁移；返回现场回到 E04；克隆隔离修改副本不影响原状态 | Pass |
| T09 | 数据完整性 | 3 场景 / 12 节点 / 6 线索 / 2 结局 / 3 嫌疑人；每场景 ≥1 线索、各节点归属合法 | Pass |
| T10 | 数据完整性 | 所有选项 target 合法且每节点 ≥3 选项；BFS 从 E01 可达全部 12 节点；6 条线索均有 `grantClue` 选项 | Pass |
| T11 | 边界 | 进度与场景统计：全收集 100%、12/12；空存档仅 E01 时艺术楼未踏足 | Pass |

- 实测：`Tests run: 11, Failure: 0, Error: 0, Pass: 11, Ignore: 0`（`docs/evidence/local_unit_test_result.txt`）。
- 覆盖率：`docs/evidence/coverageReport.json`（行 65.6%、函数 60.4%、分支 52.2%）。

### 开发中真实问题与修复
1. **E11 选项目标写错**：在 E11「松节油与蓝抹布」点击“去广播站看看”最初跳到了 E08（图书馆失窃清单）。原因是 `target` 误写为 `E08`；对照 `GameData.ets` 节点表确认广播站入口是 `E09` 后改为 `E09`，并在 T10 增加“所有 target 合法 + 12 节点 BFS 可达 + 6 线索均可授予”的数据完整性回归测试，后续测试全部通过。
2. **阶段计算测试前提错误**：T01 首轮 `computeStage(verified)` 返回 1 而非 3。定位发现测试只把线索塞进状态却未让节点处于 `REASONING`，而引擎按设计仅在推理台且已验证时进入“最终判断”阶段；将测试改为 `markVerified(goReasoning(state))` 后通过，并在真实 Previewer 走查中确认阶段徽标从“推理验证”切到“最终判断”。

## 八、交付与说明

- 个人报告 Word：按学校模板生成，位于 `docs/`（文件名：`鸿蒙高级应用开发工程师认证-20230105204-惠靖涵-期末大作业报告.docx`）。
- 软件需求说明书：`docs/软件需求说明书.md`；测试用例：`docs/测试用例与结果.md`。
- 演示视频：`docs/demo.mp4`（由真实运行截图序列合成，覆盖“探索→线索板→推理台→结局 A→重启恢复→结局 B”完整流程）。
- GitHub 仓库：`https://github.com/6666woeker/MistArchive`；个人 GitHub 账号：`6666woeker`。学习通作业答案处需同时填写这两项，缺一项按评分标准计 0 分。
- 本人 Git 提交记录见报告“表4.1 本人Git提交记录”，与 `git log` 一致；本机已通过真实运行验证功能与持久化恢复。
