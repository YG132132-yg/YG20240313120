/**
 * 模块 Mock 测试：使用最小剧情图、内存 KV 存储，对规则引擎与存档管理器
 * 覆盖正常、边界、异常三类用例。结果可在“模块测试”页面直接查看，也可作为报告证据。
 */
import {
  Condition,
  GameState,
  StoryGraph,
  TestCase,
  TestSuiteResult
} from '../model/StoryTypes';
import { StoryEngine, normalizeState } from './StoryEngine';
import { KVStore, SaveManager } from '../storage/SaveManager';

const TEST_GRAPH: StoryGraph = {
  startId: 'start',
  nodes: [
    {
      id: 'start',
      chapter: '测试',
      title: '起始',
      paragraphs: ['测试用起始节点'],
      choices: [
        {
          id: 'need_flag',
          text: '需要标志位的选项',
          next: 'mid',
          conditions: [{ op: 'hasFlag', key: 'helpedFisher' }],
          lockedText: '缺少线索'
        },
        { id: 'normal', text: '普通选项', next: 'mid' },
        { id: 'to_loop', text: '进入循环节点', next: 'loop' },
        { id: 'bad_next', text: '跳转不存在的节点', next: 'ghost' }
      ]
    },
    {
      id: 'mid',
      chapter: '测试',
      title: '中间',
      paragraphs: ['测试用中间节点'],
      choices: [
        {
          id: 'reward',
          text: '获得奖励',
          next: 'end',
          effects: [
            { type: 'stat', key: 'courage', delta: 15 },
            { type: 'itemAdd', key: 'key' },
            { type: 'flag', key: 'repairedLamp', value: true }
          ]
        }
      ]
    },
    {
      id: 'loop',
      chapter: '测试',
      title: '循环',
      paragraphs: ['用于验证历史快照上限'],
      choices: [{ id: 'again', text: '继续', next: 'loop' }]
    },
    {
      id: 'end',
      chapter: '测试',
      title: '结束',
      paragraphs: ['测试用结局'],
      choices: [],
      ending: { id: 'end', title: '测试结局', desc: 'ok', tone: 'normal' }
    }
  ]
};

class MemoryKV implements KVStore {
  private data: Map<string, string> = new Map<string, string>();

  getString(key: string): string {
    return this.data.get(key) ?? '';
  }

  putString(key: string, value: string): void {
    this.data.set(key, value);
  }

  delete(key: string): void {
    this.data.delete(key);
  }
}

function record(
  list: TestCase[],
  name: string,
  category: '正常' | '边界' | '异常',
  input: string,
  expected: string,
  actual: string,
  passed: boolean
): void {
  list.push({ name, category, input, expected, actual, passed });
}

function stateSummary(s: GameState): string {
  return `node=${s.nodeId}; courage=${s.stats.courage}; health=${s.stats.health}; ` +
    `items=[${s.items.join(',')}]; flags.repairedLamp=${s.flags.repairedLamp === true}; history=${s.history.length}`;
}

export function runSelfTests(): TestSuiteResult {
  const cases: TestCase[] = [];
  const engine = new StoryEngine(TEST_GRAPH);
  const now = 1_700_000_000_000;

  // ---------- 正常用例 ----------
  try {
    const s = engine.createInitial(now);
    const views = engine.getChoiceViews(engine.getNode('start')!, s);
    const enabledCount = views.filter((v) => v.enabled).length;
    record(cases, '初始节点与可用选项', '正常',
      '新游戏状态；统计初始值 30/30/80，起始节点有 4 个选项',
      'node=start；可用选项数=3（need_flag 锁定）',
      `${stateSummary(s)}; enabled=${enabledCount}`,
      s.nodeId === 'start' && enabledCount === 3);
  } catch (e) {
    record(cases, '初始节点与可用选项', '正常', '初始化', '不抛异常', `异常:${String(e)}`, false);
  }

  try {
    let s = engine.createInitial(now);
    const r1 = engine.choose(s, 'normal', now + 1);
    s = r1.state;
    const r2 = engine.choose(s, 'reward', now + 2);
    s = r2.state;
    const pass = r1.ok && r2.ok && s.nodeId === 'end' &&
      s.stats.courage === 45 && s.items.indexOf('key') >= 0 && s.flags.repairedLamp === true;
    record(cases, '有效选择驱动状态变更', '正常',
      'start→mid→end；奖励 courage+15、道具 key、标志 done',
      'node=end；courage=45；含 key；done=true',
      stateSummary(s), pass);
  } catch (e) {
    record(cases, '有效选择驱动状态变更', '正常', '连续选择', '状态正确', `异常:${String(e)}`, false);
  }

  try {
    const s = engine.createInitial(now);
    const before = engine.getChoiceViews(engine.getNode('start')!, s)
      .find((v) => v.choice.id === 'need_flag')!;
    s.flags.helpedFisher = true;
    const after = engine.getChoiceViews(engine.getNode('start')!, s)
      .find((v) => v.choice.id === 'need_flag')!;
    record(cases, '条件判断控制选项可用性', '正常',
      '设置 flags.helpedFisher=true 前后比较锁定选项',
      '设置前 enabled=false；设置后 enabled=true',
      `before=${before.enabled}; after=${after.enabled}; reason=${before.reason}`,
      before.enabled === false && after.enabled === true);
  } catch (e) {
    record(cases, '条件判断控制选项可用性', '正常', '标志位条件', '布尔切换', `异常:${String(e)}`, false);
  }

  try {
    const kv = new MemoryKV();
    const sm = new SaveManager();
    sm.initForTest(kv);
    const s = engine.createInitial(now);
    s.stats.courage = 42;
    s.items.push('battery');
    sm.save('1', s, '测试节点');
    const loaded = sm.load('1');
    const pass = loaded !== null && loaded.nodeId === 'start' &&
      loaded.stats.courage === 42 && loaded.items.indexOf('battery') >= 0;
    record(cases, '存档写入与读取恢复', '正常',
      'courage=42、items=[battery] 写入槽位 1 后重新读取',
      '字段完全一致，node=start、courage=42、含 battery',
      loaded === null ? 'loaded=null' : stateSummary(loaded), pass);
  } catch (e) {
    record(cases, '存档写入与读取恢复', '正常', '偏好存储 Mock', '读写一致', `异常:${String(e)}`, false);
  }

  try {
    const kv = new MemoryKV();
    const sm = new SaveManager();
    sm.initForTest(kv);
    sm.save('auto', engine.createInitial(now), '起始');
    const list = sm.listSlots(true);
    const auto = list.find((i) => i.slot === 'auto');
    record(cases, '存档槽位列表与时间', '正常',
      '保存 auto 后列出 4 个槽位',
      '共 4 个槽位，auto.exists=true、nodeTitle=起始',
      `count=${list.length}; autoExists=${auto?.exists}; title=${auto?.nodeTitle}`,
      list.length === 4 && auto?.exists === true && auto.nodeTitle === '起始');
  } catch (e) {
    record(cases, '存档槽位列表与时间', '正常', '列出槽位', '4 条记录', `异常:${String(e)}`, false);
  }

  // ---------- 边界用例 ----------
  try {
    const s = engine.createInitial(now);
    engine.applyEffects(s, [
      { type: 'stat', key: 'courage', delta: 100 },
      { type: 'stat', key: 'health', delta: -999 }
    ]);
    record(cases, '属性上下限钳制', '边界',
      'courage+100、health-999（初始 30/80）',
      'courage=100；health=0',
      `courage=${s.stats.courage}; health=${s.stats.health}`,
      s.stats.courage === 100 && s.stats.health === 0);
  } catch (e) {
    record(cases, '属性上下限钳制', '边界', '超界数值', '限制在 0-100', `异常:${String(e)}`, false);
  }

  try {
    const s = engine.createInitial(now);
    engine.applyEffects(s, [
      { type: 'itemAdd', key: 'key' },
      { type: 'itemAdd', key: 'key' }
    ]);
    record(cases, '道具去重', '边界',
      '连续两次添加同一道具 key',
      'items.length=1',
      `length=${s.items.length}; items=[${s.items.join(',')}]`,
      s.items.length === 1 && s.items[0] === 'key');
  } catch (e) {
    record(cases, '道具去重', '边界', '重复添加', '只保留一个', `异常:${String(e)}`, false);
  }

  try {
    let s = engine.createInitial(now);
    s = engine.choose(s, 'to_loop', now).state;
    for (let i = 0; i < 35; i++) {
      const r = engine.choose(s, 'again', now + i);
      if (!r.ok) {
        throw new Error(r.error);
      }
      s = r.state;
    }
    record(cases, '历史快照栈上限', '边界',
      '进入循环节点后连续选择 35 次',
      `history.length=${30}（HISTORY_LIMIT）`,
      `history.length=${s.history.length}; node=${s.nodeId}`,
      s.history.length === 30 && s.nodeId === 'loop');
  } catch (e) {
    record(cases, '历史快照栈上限', '边界', '35 次连续选择', '最多保留 30 层', `异常:${String(e)}`, false);
  }

  try {
    const s = engine.createInitial(now);
    const missingFlag: Condition = { op: 'hasFlag', key: 'not_exist' };
    const nonNumberCompare: Condition = { op: 'gte', key: 'courage', value: 'not-a-number' };
    const r1 = engine.matchCondition(missingFlag, s);
    const r2 = engine.matchCondition(nonNumberCompare, s);
    record(cases, '缺失字段与非法数值容错', '边界',
      '查询不存在的标志位；数值比较传入无法转换的字符串',
      '均返回 false 且不抛异常',
      `missingFlag=${r1}; invalidNumber=${r2}`,
      r1 === false && r2 === false);
  } catch (e) {
    record(cases, '缺失字段与非法数值容错', '边界', '非法条件', '安全返回 false', `异常:${String(e)}`, false);
  }

  try {
    // 通过 JSON 解析构造脏数据，避免在源码中为非法字段编写强类型对象
    const partial: Object = JSON.parse(
      '{"version":1,"nodeId":"start","stats":{"courage":"bad","health":200},' +
      '"items":["a",1,"b"],"flags":{"trustMara":"yes"}}'
    ) as Object;
    const normalized = normalizeState(partial);
    const pass = normalized !== null &&
      normalized.stats.courage === 30 &&
      normalized.stats.health === 100 &&
      normalized.items.length === 2 &&
      normalized.flags.trustMara === false;
    record(cases, '损坏/越界字段修复', '边界',
      '字符串属性、超上限体力、数字型道具、非布尔标志',
      'courage 回退 30；health 钳为 100；非法道具剔除；非 true 标志为 false',
      normalized === null ? 'normalized=null' : stateSummary(normalized), pass);
  } catch (e) {
    record(cases, '损坏/越界字段修复', '边界', '脏数据', '自动修复或安全回退', `异常:${String(e)}`, false);
  }

  // ---------- 异常用例 ----------
  try {
    const s = engine.createInitial(now);
    const r = engine.choose(s, 'not_exist_choice', now);
    record(cases, '选择不存在的选项', '异常',
      'choiceId=not_exist_choice',
      'ok=false，原状态不变',
      `ok=${r.ok}; node=${r.state.nodeId}; error=${r.error}`,
      r.ok === false && r.state.nodeId === 'start' && r.error.length > 0);
  } catch (e) {
    record(cases, '选择不存在的选项', '异常', '非法 choiceId', '返回错误且不修改状态', `异常:${String(e)}`, false);
  }

  try {
    const s = engine.createInitial(now);
    const r = engine.choose(s, 'need_flag', now);
    record(cases, '未满足条件的选择被拒绝', '异常',
      '未获得 clue 标志时选择 need_flag',
      'ok=false，提示缺少线索，节点不变',
      `ok=${r.ok}; node=${r.state.nodeId}; error=${r.error}`,
      r.ok === false && r.state.nodeId === 'start' && r.error.includes('线索'));
  } catch (e) {
    record(cases, '未满足条件的选择被拒绝', '异常', '条件不满足', '拒绝并给出原因', `异常:${String(e)}`, false);
  }

  try {
    const s = engine.createInitial(now);
    const r = engine.choose(s, 'bad_next', now);
    record(cases, '跳转目标不存在时不提交', '异常',
      '选项 next=ghost（节点缺失）',
      'ok=false，状态回滚为选择前（history=0、node=start）',
      `ok=${r.ok}; node=${r.state.nodeId}; history=${r.state.history.length}; error=${r.error}`,
      r.ok === false && r.state.nodeId === 'start' && r.state.history.length === 0);
  } catch (e) {
    record(cases, '跳转目标不存在时不提交', '异常', '缺失目标节点', '错误返回且状态不变', `异常:${String(e)}`, false);
  }

  try {
    const kv = new MemoryKV();
    const sm = new SaveManager();
    sm.initForTest(kv);
    kv.putString('save_record_2', '{这不是合法JSON');
    const corrupted = sm.load('2');
    const list = sm.listSlots(true);
    const info = list.find((i) => i.slot === '2');
    record(cases, '损坏存档隔离', '异常',
      '槽位 2 写入非法 JSON 后读取并列出',
      'load=null 不抛异常；槽位标记 corrupt=true',
      `load=${corrupted === null ? 'null' : '非null'}; corrupt=${info?.corrupt}`,
      corrupted === null && info?.corrupt === true);
  } catch (e) {
    record(cases, '损坏存档隔离', '异常', '非法 JSON', '返回 null 并标记损坏', `异常:${String(e)}`, false);
  }

  try {
    const kv = new MemoryKV();
    const sm = new SaveManager();
    sm.initForTest(kv);
    const missing = sm.load('3');
    sm.remove('3');
    sm.remove('not_exist_slot');
    record(cases, '空槽位读取与删除容错', '异常',
      '读取从未保存的槽位 3，并删除不存在的槽位',
      'load=null；删除不抛异常',
      `load=${missing === null ? 'null' : '非null'}`,
      missing === null);
  } catch (e) {
    record(cases, '空槽位读取与删除容错', '异常', '缺失键/重复删除', '安全处理', `异常:${String(e)}`, false);
  }

  const passed = cases.filter((c) => c.passed).length;
  return { total: cases.length, passed, failed: cases.length - passed, cases };
}
