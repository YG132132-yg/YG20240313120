# -*- coding: utf-8 -*-
"""依据桌面课程模板生成《雾港灯塔》个人报告。仅填充模板已有结构，不重建封面。"""
import json
import os
import re
import shutil
import subprocess
from pathlib import Path
from types import SimpleNamespace

from docx import Document
from docx.shared import Cm, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.oxml import OxmlElement
from docx.oxml.ns import qn

ROOT = Path(r"D:\HarmonyProjects\StoryDecision")
TEMPLATE = Path(r"C:\Users\Administrator\Desktop\移动应用开发基础_期末大作业个人报告模板.docx")
OUT = ROOT / "docs" / "移动应用开发基础_期末大作业报告_颜果_20240313120.docx"
DESKTOP_OUT = Path(r"C:\Users\Administrator\Desktop") / OUT.name
IMG = ROOT / "docs" / "images"

doc = Document(str(TEMPLATE))

# ---------- 基础工具 ----------
def set_run_font(run, size=10.5, bold=False, color=None, ascii_font="Times New Roman", ea_font="宋体"):
    run.font.name = ascii_font
    run.font.size = Pt(size)
    run.bold = bold
    if color:
        run.font.color.rgb = RGBColor(*color)
    rpr = run._element.get_or_add_rPr()
    rfonts = rpr.find(qn("w:rFonts"))
    if rfonts is None:
        rfonts = OxmlElement("w:rFonts")
        rpr.append(rfonts)
    rfonts.set(qn("w:eastAsia"), ea_font)
    rfonts.set(qn("w:ascii"), ascii_font)
    rfonts.set(qn("w:hAnsi"), ascii_font)


def set_cell(cell, text, bold=False, size=8.5, align=None, shade=None):
    cell.text = ""
    lines = str(text).split("\n")
    for i, line in enumerate(lines):
        p = cell.paragraphs[0] if i == 0 else cell.add_paragraph()
        p.paragraph_format.space_before = Pt(0)
        p.paragraph_format.space_after = Pt(1)
        if align is not None:
            p.alignment = align
        r = p.add_run(line)
        set_run_font(r, size=size, bold=bold)
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    if shade:
        tcpr = cell._tc.get_or_add_tcPr()
        shd = tcpr.find(qn("w:shd"))
        if shd is None:
            shd = OxmlElement("w:shd")
            tcpr.append(shd)
        shd.set(qn("w:fill"), shade)


def fill_table(table, rows, sizes=None, header_size=9):
    # 保留表头，删除模板中的示例/空数据行
    for tr in list(table.rows)[1:]:
        tr._tr.getparent().remove(tr._tr)
    for ri, row in enumerate(rows):
        tr = table.add_row()
        for ci, value in enumerate(row):
            size = sizes[ci] if sizes else 8.5
            set_cell(tr.cells[ci], value, size=size)
    for cell in table.rows[0].cells:
        for p in cell.paragraphs:
            for r in p.runs:
                set_run_font(r, size=header_size, bold=True)
        shade_cell(cell, "D9EAF7")


def shade_cell(cell, fill):
    tcpr = cell._tc.get_or_add_tcPr()
    shd = tcpr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tcpr.append(shd)
    shd.set(qn("w:fill"), fill)


def find_heading(text):
    for p in doc.paragraphs:
        if text in p.text.strip():
            return p
    raise RuntimeError(f"未找到标题：{text}")


class Inserter:
    def __init__(self, anchor_paragraph):
        self.anchor = anchor_paragraph

    def paragraph(self, text="", bold=False, size=10.5, color=None, align=None,
                  before=2, after=4, first_indent=True):
        p = doc.add_paragraph()
        pf = p.paragraph_format
        pf.space_before = Pt(before)
        pf.space_after = Pt(after)
        pf.line_spacing = 1.25
        if first_indent and not bold:
            pf.first_line_indent = Pt(21)
        if align is not None:
            p.alignment = align
        r = p.add_run(text)
        set_run_font(r, size=size, bold=bold, color=color)
        self._move(p)
        return p

    def bullet(self, text, level=0):
        p = doc.add_paragraph()
        pf = p.paragraph_format
        pf.left_indent = Cm(0.74 + level * 0.5)
        pf.first_line_indent = Cm(-0.35)
        pf.space_after = Pt(2)
        pf.line_spacing = 1.2
        r = p.add_run(("• " if level == 0 else "– ") + text)
        set_run_font(r, size=10.2)
        self._move(p)
        return p

    def caption(self, text):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(2)
        p.paragraph_format.space_after = Pt(8)
        r = p.add_run(text)
        set_run_font(r, size=9, bold=True, color=(70, 90, 110))
        self._move(p)
        return p

    def image(self, path, width_cm=15.6):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(6)
        p.paragraph_format.space_after = Pt(2)
        p.add_run().add_picture(str(path), width=Cm(width_cm))
        self._move(p)
        return p

    def code_block(self, source_path, start_signature, end_signature=None, max_lines=95, title=None):
        if title:
            self.paragraph(title, bold=True, size=9.5, color=(31, 78, 145), before=5, after=2, first_indent=False)
        src = Path(source_path).read_text(encoding="utf-8").splitlines()
        start = None
        for i, line in enumerate(src):
            if start_signature in line:
                start = i
                break
        if start is None:
            raise RuntimeError(f"未找到方法 {start_signature} in {source_path}")
        if end_signature:
            end = None
            for j in range(start + 1, len(src)):
                if end_signature in src[j]:
                    end = j + 1
                    break
            if end is None:
                end = min(len(src), start + max_lines)
        else:
            depth = 0
            end = start
            seen = False
            for j in range(start, len(src)):
                for ch in src[j]:
                    if ch == "{":
                        depth += 1
                        seen = True
                    elif ch == "}":
                        depth -= 1
                if seen and depth == 0:
                    end = j + 1
                    break
        lines = src[start:min(end, start + max_lines)]
        for line in lines:
            p = doc.add_paragraph()
            pf = p.paragraph_format
            pf.space_before = Pt(0)
            pf.space_after = Pt(0)
            pf.line_spacing = 1.0
            pf.left_indent = Cm(0.15)
            # 浅灰底纹
            ppr = p._p.get_or_add_pPr()
            shd = OxmlElement("w:shd")
            shd.set(qn("w:fill"), "F5F7FA")
            ppr.append(shd)
            r = p.add_run(line if line else " ")
            set_run_font(r, size=7.7, ascii_font="Consolas", ea_font="宋体")
            self._move(p)

    def table(self, rows, sizes=None, widths=None, header_size=8.8):
        table = doc.add_table(rows=1, cols=len(rows[0]))
        table.style = "Table Grid"
        table.alignment = WD_TABLE_ALIGNMENT.CENTER
        table.autofit = True
        fill_table(table, rows, sizes=sizes, header_size=header_size)
        if widths:
            for row in table.rows:
                for i, w in enumerate(widths):
                    row.cells[i].width = Cm(w)
        self.anchor._p.addnext(table._tbl)
        self.anchor = type("A", (), {"_p": table._tbl})()
        # 表格后补一个空段落，避免与后续标题粘连
        spacer = doc.add_paragraph()
        spacer.paragraph_format.space_after = Pt(2)
        self._move(spacer)
        return table

    def _move(self, p):
        self.anchor._p.addnext(p._p)
        self.anchor = p


# 删除正文中的填写提示（封面评分说明表不删）
for p in list(doc.paragraphs):
    if p.text.strip().startswith("【填写提示】"):
        p._element.getparent().remove(p._element)

# ---------- 基本信息表 ----------
basic_rows = {
    "作品名称": "雾港灯塔——交互式剧情探索与分支决策系统",
    "指定主题": "主题一：交互式剧情探索与分支决策系统",
    "姓名（学号）": "颜果（20240313120）",
    "GitHub 账号": "YG132132-yg",
    "GitHub 仓库链接": "https://github.com/YG132132-yg/YG20240313120.git",
    "小组成员": "无（独立完成）",
    "开发环境": "DevEco Studio 5.0.13.240；HarmonyOS 5.0.5（API 17）；ArkTS、ArkUI、@kit.ArkData；Node.js 18.20.1、hvigor",
}
for table in doc.tables:
    hdr = [re.sub(r"\s+", "", c.text) for c in table.rows[0].cells]
    if hdr[:2] == ["项目要素", "填写内容"]:
        for row in table.rows[1:]:
            key = re.sub(r"\s+", "", row.cells[0].text)
            for prefix, value in basic_rows.items():
                prefix_norm = re.sub(r"\s+", "", prefix)
                if key.startswith(prefix_norm) or prefix_norm in key:
                    set_cell(row.cells[1], value, size=9)
        break

# ---------- 1 项目概述 ----------
ins = Inserter(find_heading("项目简介"))
ins.paragraph("《雾港灯塔》是一个以雨夜港口、废弃灯塔和地下设施为背景的交互式文字冒险应用。玩家通过剧情选项改变勇气、智慧、体力三项属性，获得火柴、铜钥匙、旧日记、齿轮和电池等道具，并积累帮助渔户、修复灯塔、获知密码等剧情标志。不同选择会解锁或锁定后续分支，最终进入黎明、真相、坚守、等待或体力耗尽等不同结局。")
ins.paragraph("系统不只展示静态文本，而是把剧情抽象为“节点—选项—条件—效果—状态”的数据模型，由独立规则引擎完成条件判断、属性结算、道具增减、标志更新、节点跳转、历史回退和存档校验。应用同时提供自动存档、3 个手动存档槽、存档删除、跨页面状态恢复以及内置 Mock 测试页，满足主题一对用户交互、条件判断、状态变化、多分支逻辑、进度保存与恢复的要求。")
ins.paragraph("工程采用 HarmonyOS Stage 模型和 ArkTS 严格语法，页面使用 ArkUI 声明式组件；持久化使用系统 Preferences 能力。代码、测试输出、架构图、流程图和 Git 提交记录均保存在同一仓库中，便于教师核查。")

ins = Inserter(find_heading("需求完成情况"))
for item in [
    "用户交互：首页、剧情页、存档页、测试页均完成可点击交互；剧情选项区分可选择、条件锁定和隐藏三种状态。",
    "条件判断：支持数值比较、道具拥有、标志位真假，以及 all/any 组合条件；条件不足时给出“缺少线索”等提示。",
    "状态变化：属性限制在 0–100，道具自动去重，标志位可被设置；每次有效选择写入历史快照，支持最多 30 步撤销。",
    "多分支逻辑：内置 19 个剧情节点、5 种结局、多个道具与标志分支；体力归零会被强制引导到失败结局。",
    "进度保存与恢复：自动槽和 1/2/3 手动槽均写入 Preferences；启动后可继续，存档页可读取、删除，损坏 JSON 或非法字段不会导致闪退。",
    "测试与工程化：15 项 Mock 用例覆盖正常、边界、异常三类；完成真实 hvigor 构建并保留 BUILD SUCCESSFUL 日志。",
]:
    ins.bullet(item)

# ---------- 2 系统架构 ----------
ins = Inserter(find_heading("整体架构"))
ins.paragraph("系统采用单模块内部分层结构：ArkUI 页面和自定义组件负责展示与事件转发；GameController 统一编排新游戏、选择、撤销、存档和测试；StoryEngine 负责纯规则计算；StoryData 提供剧情数据；SaveManager 与 GameSession 分别负责持久化和跨页面会话状态。EntryAbility 在创建时初始化 Preferences 存储。")
ins.image(IMG / "architecture.png", 15.8)

module_rows = [
    ["表现层", "完成首页、剧情页、存档页、测试页，以及属性条、道具标签、选项卡、存档槽卡；使用 ArkUI 声明式布局、@State/@Prop 状态绑定、router 路由和事件回调。", "输入：点击事件、路由参数、GameState、存档槽信息；\n输出：页面渲染、跳转、提示信息和用户操作回调。", "颜果"],
    ["控制层", "连接 UI、引擎、存储和测试，统一处理新游戏、选择、撤销、存档、读档、测试执行和自动保存；使用 async/await 与 GameSession 保持跨页状态。", "输入：页面操作及当前状态；\n输出：MoveResult、GameState、存档结果或错误信息。", "颜果"],
    ["规则层", "完成条件递归判断、效果结算、道具去重、属性钳制、节点跳转、结局判断、历史扁平快照和损坏状态归一化；剧情数据与规则分离。", "输入：GameState、Choice/Condition/Effect；\n输出：新状态、选项可用性、错误原因或回退状态。", "颜果"],
    ["数据层", "提供 19 个剧情节点、5 种结局、5 类道具、9 个标志和 4 个存档槽；通过 PreferencesKV 与 @kit.ArkData 完成持久化。", "输入：槽位、JSON 记录、系统 Context；\n输出：存档记录、槽位摘要、恢复后的 GameState。", "颜果"],
    ["测试与质量", "提供 15 项正常/边界/异常 Mock 用例、内存 KV、应用内测试页、Node 执行证据、构建日志和 Git 提交。", "输入：测试构造数据与断言；\n输出：逐项 PASS/FAIL、控制台文本和 JSON 结果。", "颜果"],
]
ins = Inserter(find_heading("模块划分"))
# 表格在标题之后，先插入说明，再填充已有表
for table in doc.tables:
    hdr = [re.sub(r"\s+", "", c.text) for c in table.rows[0].cells]
    if hdr[0] == "模块名称" and "主要职责" in hdr[1]:
        fill_table(table, module_rows, sizes=[1.8, 6.1, 5.1, 1.3])
        ins.anchor = SimpleNamespace(_p=table._tbl)
        break
ins.paragraph("分层后，页面不直接修改剧情字段，而是调用控制器；控制器也不解析具体剧情文本，而是调用引擎和存档管理器。这样剧情数据、规则和界面可以分别修改，也便于把 SaveManager 的真实 Preferences 替换为内存 KV 进行自动化测试。")

ins = Inserter(find_heading("本人职责"))
ins.paragraph("本项目由本人独立完成，包括需求分析、剧情设计、数据结构设计、ArkTS 规则引擎、Preferences 存档、ArkUI 页面与组件、Mock 测试、构建排错、Git 提交、报告撰写和运行说明。项目未使用第三方剧情引擎或现成业务代码；依赖中的 hypium/hamock 为工程模板自带测试框架，实际核心测试通过独立内存 KV 与 Node 转译执行。")

# ---------- 3 模块设计 ----------
ins = Inserter(find_heading("功能设计"))
ins.paragraph("玩家从首页开始，可选择继续自动存档或开启新游戏。剧情页根据当前节点渲染正文、章节标题、属性、道具、日志和选项；点击有效选项后，引擎先校验全部显示条件，再执行属性、道具、标志、日志和跳转效果。若体力归零或进入结局节点，界面切换到结局状态。每次有效选择会自动保存，玩家也可以手动写入三个槽位、撤销上一步或在存档页恢复进度。")
ins.image(IMG / "flow.png", 11.6)
ins.paragraph("条件判断采用“字段名 + 操作符 + 比较值”的结构化表达，组合条件通过 all/any 数组递归求值。效果执行采用统一的 effects 数组，支持 stat、flag、itemAdd、itemRemove、log、ending 六种类型，避免把剧情分支写成难以维护的嵌套 if-else 页面逻辑。")

data_rows = [
    ["StoryNode", "id、chapter、title、text、choices、onEnter、ending", "string/StoryChoice[]/Effect[]/boolean", "一个剧情节点；ending=true 表示结局节点。"],
    ["StoryChoice", "id、text、next、conditions、hideConditions、lockedText、effects", "string/Condition[]/Effect[]", "玩家可选择的分支；conditions 控制可选，hideConditions 控制是否隐藏。"],
    ["Condition", "op、key、value、all、any", "string/number/boolean/Condition[]", "支持 eq、ne、gte、lte、hasItem、noItem、hasFlag、noFlag 及 all/any 组合。"],
    ["Effect", "type、key、delta、value、text、itemId、endingId", "联合字段", "描述属性增减、道具增减、标志设置、日志追加和结局登记。"],
    ["GameState", "version、storyId、nodeId、stats、flags、items、history、logs、ended、endingId、updatedAt", "类与数组", "完整可序列化游戏状态；history 保存选择前的扁平快照。"],
    ["Stats/GameFlags", "courage、wisdom、health；helpedFisher、repairedLamp 等 9 个标志", "number/boolean", "显式字段类，保证 ArkTS 严格模式下的类型安全和 JSON 恢复。"],
    ["SaveRecord/SaveSlotInfo", "version、slot、savedAt、nodeId、nodeTitle、state；exists、corrupt、canSave", "接口", "单条存档记录和存档槽列表展示信息；损坏存档用 corrupt 标记。"],
]
ins = Inserter(find_heading("数据设计"))
for table in doc.tables:
    hdr = [re.sub(r"\s+", "", c.text) for c in table.rows[0].cells]
    if hdr[0] == "类/数据对象":
        fill_table(table, data_rows, sizes=[2.5, 4.8, 4.0, 3.9])
        break

api_rows = [
    ["StoryEngine.createInitial", "now: number", "GameState", "创建初始状态、起始节点、属性、日志和版本号；时间戳异常时由调用方保证为有效数字。"],
    ["StoryEngine.getChoiceViews", "state: GameState", "ChoiceView[]", "状态为空或当前节点缺失时返回空数组，避免页面渲染未定义节点。"],
    ["StoryEngine.choose", "prev: GameState；choiceId: string；now: number", "MoveResult", "选项不存在、条件不满足、目标节点缺失或体力归零时返回 ok=false 与 error；校验失败不改变原状态。"],
    ["StoryEngine.undo", "state: GameState；now: number", "GameState | null", "历史栈为空时返回 null，页面保持当前状态；快照字段缺失时由归一化逻辑修复。"],
    ["normalizeState", "raw: Object | null", "GameState | null", "null、非对象或关键字段无法恢复时返回 null；非法数值、道具和标志被钳制、剔除或重置。"],
    ["SaveManager.save", "slot: string；state: GameState；nodeTitle: string", "void", "存储未初始化或写入失败时由系统异常向上传递，页面可捕获并提示；正常写入后 flush 到 Preferences。"],
    ["SaveManager.load", "slot: string", "GameState | null", "空槽、非法 JSON、缺少 state 或状态无法修复时返回 null，不抛出异常。"],
    ["SaveManager.listSlots/remove", "canSave: boolean；slot: string", "SaveSlotInfo[] / void", "损坏存档标记 corrupt=true；删除不存在槽位或删除异常被隔离，不阻断存档列表。"],
    ["GameController.startNew/choose/undo", "now；state、choiceId；state", "Promise<GameState/MoveResult/GameState|null>", "统一处理自动保存、会话更新和错误消息；异步异常在页面事件中捕获，避免无提示崩溃。"],
    ["GameSession.setState/getState", "state: GameState", "void / GameState | null", "跨页面共享当前状态；页面重建或未进入剧情时读取为空，由首页重新开始或继续。"],
]
ins = Inserter(find_heading("接口设计"))
for table in doc.tables:
    hdr = [re.sub(r"\s+", "", c.text) for c in table.rows[0].cells]
    if hdr[0] == "接口/方法" and "输入参数" in hdr[1]:
        fill_table(table, api_rows, sizes=[3.2, 3.4, 2.8, 5.8])
        break

# ---------- 4 代码实现 ----------
ins = Inserter(find_heading("核心代码"))
ins.paragraph("以下代码均来自当前工程，省略了部分与报告无关的 import 和 UI 装饰代码。完整代码可在 GitHub 仓库对应提交中查看。", first_indent=True)
ins.code_block(ROOT / "entry/src/main/ets/engine/StoryEngine.ets", "matchCondition(",
               title="代码 4.1  条件递归判断（属性、道具、标志与 all/any 组合）")
ins.code_block(ROOT / "entry/src/main/ets/engine/StoryEngine.ets", "choose(prev: GameState",
               title="代码 4.2  有效选择的快照、效果结算、结局与跳转")
ins.code_block(ROOT / "entry/src/main/ets/storage/SaveManager.ets", "save(slot: string",
               title="代码 4.3  Preferences 存档写入")
ins.code_block(ROOT / "entry/src/main/ets/storage/SaveManager.ets", "load(slot: string",
               title="代码 4.4  存档读取、JSON 异常隔离与状态修复")
ins.code_block(ROOT / "entry/src/main/ets/controller/GameController.ets", "startNew()",
               title="代码 4.5  控制器统一开启新游戏")
ins.code_block(ROOT / "entry/src/main/ets/controller/GameController.ets", "choose(state: GameState",
               title="代码 4.6  控制器执行选择并自动保存")
ins.code_block(ROOT / "entry/src/main/ets/pages/StoryPage.ets", "applyState(state: GameState)",
               title="代码 4.7  剧情页状态同步")
ins.code_block(ROOT / "entry/src/main/ets/pages/StoryPage.ets", "async onPick(view: ChoiceView)",
               title="代码 4.8  剧情页选项点击事件")

ins = Inserter(find_heading("技术应用"))
for item in [
    "ArkUI 声明式开发：使用 Column、Row、Scroll、Text、Button、Image 等组件完成布局；自定义 StatBar、ItemChip、ChoiceCard、SaveSlotCard 复用界面。",
    "状态管理：剧情页使用 @State 保存当前 GameState 和提示信息，子组件通过 @Prop 接收不可变展示数据，通过普通函数属性把点击事件回传父组件。",
    "页面路由：使用 router 跳转首页、剧情页、存档页和测试页；GameSession 保存跨页面当前状态。",
    "持久化：使用 @kit.ArkData 的 preferences.getPreferencesSync、putSync、flushSync、getSync、deleteSync 完成同步读写。",
    "系统能力与生命周期：EntryAbility.onCreate 中初始化 SaveManager，使应用冷启动后即可读取自动存档。",
    "测试与构建：使用 Node 18 对 ArkTS 引擎和存储逻辑进行转译执行；使用 hvigor 执行 assembleHap，最终构建结果为 BUILD SUCCESSFUL。",
]:
    ins.bullet(item)

# Git 表：从真实 git log 取时间
git_log = subprocess.run(
    ["git", "log", "--reverse", "--format=%h|%s|%ad", "--date=format:%Y-%m-%d %H:%M"],
    cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True
).stdout.strip().splitlines()
git_map = {}
for line in git_log:
    h, subj, date = line.split("|", 2)
    git_map[h] = (subj, date)
commit_details = {
    "a2bf9f0": ("初始化 Stage 模型、模块配置、应用资源、入口 Ability、页面路由与基础主题资源。", "工程骨架"),
    "7b063ce": ("完成 StoryTypes、StoryData、StoryEngine、SaveManager、GameSession、GameController 和 15 项 Mock 测试。", "核心逻辑"),
    "fd07e52": ("完成首页、剧情页、存档页、测试页以及属性条、道具标签、选项卡、存档槽卡。", "ArkUI 界面"),
    "8c7cc8a": ("保存 Node 实际执行输出与 JSON 结果，明确正常、边界、异常测试覆盖。", "测试证据"),
    "e066afc": ("补充构建配置、备份能力、测试依赖与忽略规则，形成可复现构建工程。", "配置与文档"),
}
git_rows = []
for h, (subj, date) in git_map.items():
    detail, kind = commit_details.get(h, ("按提交信息完成对应功能。", "开发记录"))
    git_rows.append([h, f"{subj}\n提交时间：{date}", detail])
ins = Inserter(find_heading("Git 提交记录"))
for table in doc.tables:
    hdr = [re.sub(r"\s+", "", c.text) for c in table.rows[0].cells]
    if hdr[0] == "Commit短哈希":
        fill_table(table, git_rows, sizes=[2.0, 5.0, 8.2])
        ins.anchor = SimpleNamespace(_p=table._tbl)
        break
ins.paragraph("下表列出 5 个核心功能提交；README、架构图、测试证据、课程报告、GitHub 仓库信息及远程初始提交合并等后续记录，可在 GitHub 提交历史中查看。GitHub 账号、远程仓库地址和仓库链接已填写在基本信息表中。", size=9.5)

# ---------- 5 测试 ----------
ins = Inserter(find_heading("Mock测试设计"))
ins.paragraph("测试采用“真实规则引擎 + 内存键值存储”的方式：StoryEngine 不依赖界面，可直接构造 GameState 和 Choice 执行；SaveManager 依赖的 KVStore 是最小接口，正式环境使用 PreferencesKV，测试环境使用 Map 实现的 MemoryKV。每条用例记录类别、输入、预期、实际结果和通过状态，测试页可读取同一组结果并渲染。")
ins.paragraph("15 项用例分为三组：正常路径验证主流程；边界路径验证数值钳制、去重、历史上限、脏数据修复和缺失字段；异常路径验证非法选项、条件不足、跳转缺失、损坏存档、空槽位和删除失败等情况。实际执行命令的核心结果为 TOTAL=15、PASSED=15、FAILED=0。")

test_data = json.loads((ROOT / "docs/mock-test-results.json").read_text(encoding="utf-8"))
test_rows = []
for i, c in enumerate(test_data["cases"], 1):
    actual = c["actual"] + ("；PASS" if c["passed"] else "；FAIL")
    test_rows.append([
        f"{i}\n{c['category']}\n{c['name']}",
        c["input"], c["expected"], actual
    ])
ins = Inserter(find_heading("测试结果"))
for table in doc.tables:
    hdr = [re.sub(r"\s+", "", c.text) for c in table.rows[0].cells]
    if hdr[0] == "类别" and "Mock输入" in hdr[1]:
        fill_table(table, test_rows, sizes=[2.3, 4.3, 4.1, 4.5], header_size=8.5)
        ins.anchor = SimpleNamespace(_p=table._tbl)
        break
ins.paragraph("完整控制台输出保存于 docs/mock-test-output.txt，结构化结果保存于 docs/mock-test-results.json。若教师要求视频或模拟器截图，可运行应用内“模块测试”页补拍，页面会展示同样的 15 条结果。", size=9.5)

ins = Inserter(find_heading("问题与修复"))
for item in [
    "ArkTS 严格模式不接受字符串索引签名和动态字段下标：将动态属性、标志改为 Stats、GameFlags 显式字段类，并通过固定方法访问，避免 arkts-no-indexed-signatures 与 arkts-no-props-by-index。",
    "对象字面量类型不明确：为剧情、条件、效果、存档和反序列化结果定义接口；JSON.parse 后使用已知字段的 Raw 接口接收，再经 normalizeState 重建类实例。",
    "历史快照序列化体积随步数指数增长：每次保存前将快照自身的 history 置空，弹出时再把剩余栈挂回恢复状态，35 步循环选择的序列化长度恢复为线性量级。",
    "损坏存档可能导致读取或列表崩溃：SaveManager 的读取、删除和槽位汇总均捕获异常，损坏记录以 corrupt=true 展示，load 返回 null，保证应用可继续运行。",
    "模拟器与命令行签名限制：当前环境未发现已连接设备和签名材料，自动启动模拟器的参数与该版本不兼容；因此保留真实构建产物和测试证据，运行截图需在 DevEco 自动签名并启动模拟器后补拍。",
]:
    ins.bullet(item)

# ---------- 6 运行与总结 ----------
ins = Inserter(find_heading("运行效果"))
ins.paragraph("工程已通过 DevEco Studio 5.0.13.240 对应的 hvigor 构建，命令行输出 BUILD SUCCESSFUL。以下截图均来自 HarmonyOS 5.0.5（API 17）模拟器的真实运行结果，覆盖首页、剧情选择、状态变化、存档列表、重启恢复和模块测试。")
shot_table = doc.add_table(rows=4, cols=2)
shot_table.style = "Table Grid"
shot_table.alignment = WD_TABLE_ALIGNMENT.CENTER
shots = [
    ("01-home.jpg", "图 6.1-1 应用首页与继续游戏入口"),
    ("02-story.jpg", "图 6.1-2 剧情正文、属性条与可选分支"),
    ("03-after-choice.jpg", "图 6.1-3 选择后属性、剧情节点和回退状态变化"),
    ("04-archive.jpg", "图 6.1-4 自动存档、手动槽位与存档时间"),
    ("06-home-restore.jpg", "图 6.1-5 杀进程重启后的存档恢复入口"),
    ("08-restored.jpg", "图 6.1-6 继续游戏后恢复到原剧情节点"),
    ("07-test.jpg", "图 6.1-7 模块测试页显示 15/15 全部通过"),
    ("video/poster.jpg", "图 6.1-8 自动录屏中的手动存档成功提示；完整视频见 docs/video/story-decision-demo.mp4"),
]
for idx, (filename, caption) in enumerate(shots):
    cell = shot_table.cell(idx // 2, idx % 2)
    cell.width = Cm(7.8)
    first = cell.paragraphs[0]
    first.alignment = WD_ALIGN_PARAGRAPH.CENTER
    first.paragraph_format.space_after = Pt(2)
    first.add_run().add_picture(str(ROOT / "docs" / "screenshots" / filename), width=Cm(6.05))
    cap = cell.add_paragraph()
    cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    cap.paragraph_format.space_before = Pt(2)
    cap.paragraph_format.space_after = Pt(6)
    run = cap.add_run(caption)
    set_run_font(run, size=8.2, bold=True)
if len(shots) % 2 == 1:
    cell = shot_table.cell(3, 1)
    cell.add_paragraph("")
# 移动到运行效果说明之后、原“图6.1”题注之前
ins.anchor._p.addnext(shot_table._tbl)
ins.anchor = SimpleNamespace(_p=shot_table._tbl)
spacer = doc.add_paragraph()
spacer.paragraph_format.space_after = Pt(2)
ins._move(spacer)

ins = Inserter(find_heading("数据恢复与集成"))
ins.paragraph("存档采用 JSON 文本写入 Preferences，完整 SaveRecord 的核心结构如下（字段值随实际剧情状态变化）：")
ins.paragraph(
    '{\n  "version": 1,\n  "slot": "auto",\n  "savedAt": 1766400000000,\n  "nodeId": "mid",\n  "nodeTitle": "旧码头",\n  "state": {\n    "nodeId": "mid",\n    "stats": { "courage": 42, "wisdom": 30, "health": 80 },\n    "flags": { "helpedFisher": true, "repairedLamp": false },\n    "items": ["copperKey", "battery"],\n    "history": [],\n    "ended": false\n  }\n}',
    size=8.2, first_indent=False
)
ins.paragraph("应用启动时，EntryAbility 调用 SaveManager.init(context)；首页读取自动槽并决定是否显示“继续上次冒险”。选择继续或在存档页读取槽位后，控制器把 GameState 交给 GameSession，剧情页 onPageShow/初始化时重新渲染节点、属性、道具、日志和选项。若 JSON 损坏、属性越界或缺少必要字段，normalizeState 会进行修复或返回 null，避免页面渲染空对象。")
ins.paragraph("集成验证包括三部分：第一，hvigor 编译通过，证明 ArkTS 类型、资源和页面路由可被鸿蒙工具链接受；第二，Node 执行 15 项 Mock 测试全部通过，证明核心规则和存档容错符合预期；第三，已在 HarmonyOS 模拟器完成应用安装、启动、剧情选择、条件锁定、手动存档、自动存档、强制停止后重启、继续游戏恢复和模块测试页验证，关键界面如图 6.1 所示。同时通过 hdc 自动操作生成 53 秒 MP4 演示视频，文件位于 `docs/video/story-decision-demo.mp4`。")

ins = Inserter(find_heading("个人总结"))
ins.paragraph("通过本次大作业，我完成了从剧情需求到数据建模、规则引擎、持久化、ArkUI 交互、测试和 Git 提交的完整开发链路。相比直接把所有分支写在页面点击事件中，结构化节点、条件和效果模型让剧情扩展、锁定提示、状态修复和单元测试都更清晰；扁平历史快照也解决了连续回退时的序列化性能问题。")
ins.paragraph("开发中最明显的收获是理解了 ArkTS 严格模式对动态对象和索引访问的限制，以及“异常输入不能导致应用闪退”的重要性。当前工程仍有可改进空间：一是补充更多结局分支的自动遍历与异常恢复测试；二是把剧情文本与节点数据进一步迁移到 JSON 或独立配置，降低新增剧情时的代码改动；三是增加选项后果预览、音效和动画，提升交互表现。GitHub 账号、仓库链接、提交记录、模拟器截图和测试结果均已整理到仓库与本报告中。")

# 页脚/文档属性
doc.core_properties.title = "雾港灯塔——交互式剧情探索与分支决策系统报告"
doc.core_properties.author = "颜果"

doc.save(str(OUT))
shutil.copy2(OUT, DESKTOP_OUT)
print(f"REPORT_OK {OUT}")
print(f"DESKTOP_COPY {DESKTOP_OUT}")
