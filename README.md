# 雾港灯塔 · 交互式剧情探索与分支决策系统

基于 HarmonyOS（ArkTS + ArkUI）开发的文字冒险与分支决策应用。玩家在雨夜码头、灯塔、地下室与灯器室之间探索，通过**属性、道具、标志位、条件判断、效果结算、状态快照和多结局**影响剧情走向，并支持自动存档、手动存档、读档、回退与损坏存档隔离。

- 主题：主题一「交互式剧情探索与分支决策系统」
- 剧情规模：19 个剧情节点、5 种结局、5 类道具、9 个布尔标志、3 项数值属性
- 测试：15 项 Mock 测试全部通过（正常 5 / 边界 5 / 异常 5）

## 功能一览

| 模块 | 说明 |
| --- | --- |
| 剧情引擎 | 结构化节点/选项/条件/效果；支持 `all`、`any` 组合条件、属性阈值、道具与标志判断 |
| 状态变更 | 属性钳制 0–100、道具去重、标志位、日志、结局登记；体力归零强制进入失败结局 |
| 分支交互 | 锁定选项显示条件原因；隐藏选项用于已使用道具等状态；结局页可重新开始 |
| 存档系统 | `@ohos.data.preferences` 持久化；1 个自动槽 + 3 个手动槽；损坏 JSON/非法字段不崩溃 |
| 进度恢复 | 启动首页可“继续上次冒险”；存档页可读取/删除；页面跳转后通过会话恢复状态 |
| 历史回退 | 每次选择保存扁平快照，支持连续撤销（上限 30 层） |
| 模块测试 | 应用内“模块测试”页 + 可在 Node 执行的引擎测试，覆盖正常/边界/异常 |
| 页面导航 | `router` 导航：首页、剧情页、存档页、测试页；自定义属性条、道具标签、选项卡、槽位卡 |

## 目录结构

```text
entry/src/main/ets/
├─ model/StoryTypes.ets       # 数据模型、Stats/GameFlags、存档与测试类型
├─ engine/
│  ├─ StoryEngine.ets         # 条件、效果、跳转、快照、存档校验
│  └─ SelfTest.ets            # 15 项 Mock 用例与内存 KV
├─ data/StoryData.ets         # 《雾港灯塔》完整剧情图
├─ storage/
│  ├─ SaveManager.ets         # preferences 存档、槽位、损坏隔离
│  └─ GameSession.ets        # 跨页面当前状态
├─ controller/GameController.ets
├─ common/Format.ets
├─ components/                # StatBar、ItemChip、ChoiceCard、SaveSlotCard
└─ pages/                     # Index、StoryPage、ArchivePage、TestPage
```

## 开发环境

- DevEco Studio `5.0.13.240`
- HarmonyOS `5.0.5(17)`，API 17
- Node.js `18.20.1`、hvigor（随 DevEco 安装）
- 仅使用系统能力：`@kit.ArkData`、`@kit.AbilityKit`、`@kit.ArkUI`，无第三方 ohpm 运行时依赖

## 构建与运行

使用 DevEco Studio 打开本工程，等待 Sync 完成后：

1. 在 `File > Project Structure > Signing Configs` 中勾选 **Automatically generate signature**（本地模拟器/真机调试需要签名）。
2. 启动本地模拟器或连接真机，点击 **Run**。
3. 命令行构建（在工程根目录）：

```powershell
$env:DEVECO_SDK_HOME="D:\DevEco\DevEco Studio\sdk"
$env:JAVA_HOME="D:\DevEco\DevEco Studio\jbr"
$env:Path="D:\DevEco\DevEco Studio\tools\node;$env:JAVA_HOME\bin;$env:Path"
& "D:\DevEco\DevEco Studio\tools\hvigor\bin\hvigorw.bat" assembleHap `
  --mode module -p product=default --no-daemon
```

构建成功时输出：

```text
> hvigor BUILD SUCCESSFUL
```

未配置签名时会出现 `Will skip sign 'hos_hap'` 警告，HAP 仍可编译，但不能直接安装到设备；在 DevEco 中自动签名后即可运行。

## 测试结果

应用内进入“模块测试”页可查看每条用例的输入、预期、实际结果与 PASS/FAIL。

也可在 Node 18 下把 ArkTS 逻辑转译为 CommonJS 后执行（仅用于本地验证，不参与鸿蒙构建）：

```text
TOTAL=15 PASSED=15 FAILED=0
```

完整输出见 [`docs/mock-test-output.txt`](docs/mock-test-output.txt)，结构化结果见 [`docs/mock-test-results.json`](docs/mock-test-results.json)。

测试覆盖：

- 正常：初始选项、选择结算、条件开关、存档读写、槽位列表。
- 边界：属性上下限、道具去重、30 层历史上限、非法数值、脏数据修复。
- 异常：不存在的选项、未满足条件、缺失跳转节点、损坏存档、空槽位读取与删除。

## 架构与流程

![系统架构图](docs/images/architecture.png)

![业务流程图](docs/images/flow.png)

## 运行截图与录屏

> 当前仓库未附带真机截图：命令行环境缺少可安装的调试签名，模拟器启动参数也与当前版本不兼容。请在 DevEco Studio 完成自动签名并运行后，按下列路径补拍，建议保存到 `docs/screenshots/`。

手动操作到目标界面后，也可使用脚本拉取当前设备屏幕：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\capture-screen.ps1 -Name 02-story
```

1. `01-home.png`：首页与“继续上次冒险”。
2. `02-story.png`：剧情正文、属性条、道具和可选分支。
3. `03-locked.png`：条件不足的锁定选项及原因。
4. `04-ending.png`：结局页。
5. `05-save.png`：三个手动槽位与自动存档。
6. `06-test.png`：15 项 Mock 测试全部通过。
7. `07-restore.png`：杀进程/关闭应用后重新进入并读档。

录屏建议覆盖：新游戏 → 条件分支 → 获得道具/属性变化 → 手动存档 → 杀进程 → 继续游戏 → 读档/回退 → 测试页。

## Git 提交

核心功能提交如下；文档、报告、GitHub 信息和远程初始提交合并记录可在 GitHub 历史中查看。

```text
e066afc chore: 补充模块构建配置、备份能力与测试骨架
8c7cc8a test: 新增15项正常/边界/异常Mock测试证据
fd07e52 feat: 实现剧情、存档、测试四个页面与ArkUI组件
7b063ce feat: 实现剧情数据模型、规则引擎、存档与控制器
a2bf9f0 chore: 初始化鸿蒙工程骨架与应用资源
```

## GitHub 提交说明

课程要求在学习通填写有效 GitHub 仓库链接与账号。本地已完成 5 次提交，创建远程仓库后执行：

```bash
git remote add origin https://github.com/YG132132-yg/YG20240313120.git
git branch -M main
git push -u origin main
```
