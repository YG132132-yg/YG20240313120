/**
 * 剧情规则引擎（纯 ArkTS，不依赖任何 UI 与系统能力）。
 * 负责：条件判断、效果执行、节点跳转、状态快照与回退、存档反序列化校验。
 * UI 与持久化层只通过本类的公开方法修改状态，避免“用界面假逻辑代替真实规则”。
 */
import {
  ChoiceView,
  Condition,
  Effect,
  GameFlags,
  GameState,
  MoveResult,
  Stats,
  StoryChoice,
  StoryGraph,
  StoryNode
} from '../model/StoryTypes';

/** 状态属性上下限 */
export const STAT_MIN = 0;
export const STAT_MAX = 100;
/** 回退快照最大层数 */
export const HISTORY_LIMIT = 30;
/** 日志最大条数 */
export const LOG_LIMIT = 50;
/** 存档数据版本 */
export const STATE_VERSION = 1;

export class StoryEngine {
  private graph: StoryGraph;

  constructor(graph: StoryGraph) {
    this.graph = graph;
  }

  getStartId(): string {
    return this.graph.startId;
  }

  getNode(nodeId: string): StoryNode | null {
    const nodes = this.graph.nodes;
    for (let i = 0; i < nodes.length; i++) {
      if (nodes[i].id === nodeId) {
        return nodes[i];
      }
    }
    return null;
  }

  /** 创建新游戏初始状态，并执行起始节点的进入效果 */
  createInitial(now: number): GameState {
    const state: GameState = {
      version: STATE_VERSION,
      nodeId: this.graph.startId,
      stats: new Stats(),
      flags: new GameFlags(),
      items: [],
      logs: ['雨夜，你抵达了封闭的雾港，灯塔的光已经熄灭。'],
      history: [],
      startedAt: now,
      updatedAt: now,
      endingId: ''
    };
    this.enterNode(state, this.graph.startId, now);
    return state;
  }

  /** 深拷贝状态；JSON 解析后通过 normalize 恢复 Stats/GameFlags 类实例 */
  clone(state: GameState): GameState {
    const raw = JSON.parse(JSON.stringify(state)) as Object;
    const revived = normalizeState(raw);
    return revived === null ? state : revived;
  }

  /** 评估单个条件；未知运算符与缺失字段按“不成立”处理，保证不崩溃 */
  matchCondition(cond: Condition, state: GameState): boolean {
    if (cond.all !== undefined && cond.all.length > 0) {
      for (let i = 0; i < cond.all.length; i++) {
        if (!this.matchCondition(cond.all[i], state)) {
          return false;
        }
      }
      return true;
    }
    if (cond.any !== undefined && cond.any.length > 0) {
      for (let i = 0; i < cond.any.length; i++) {
        if (this.matchCondition(cond.any[i], state)) {
          return true;
        }
      }
      return false;
    }

    const key: string = cond.key ?? '';
    const op = cond.op;
    if (op === 'hasItem') {
      return state.items.indexOf(key) >= 0;
    }
    if (op === 'noItem') {
      return state.items.indexOf(key) < 0;
    }
    if (op === 'hasFlag') {
      return state.flags.isTrue(key);
    }
    if (op === 'noFlag') {
      return !state.flags.isTrue(key);
    }

    if (op === 'gte' || op === 'lte' || op === 'eq' || op === 'ne') {
      const current: number = state.stats.getNumber(key);
      let target = 0;
      if (typeof cond.value === 'number') {
        target = cond.value;
      } else if (typeof cond.value === 'string') {
        target = Number(cond.value);
      }
      if (Number.isNaN(target)) {
        return false;
      }
      if (op === 'gte') {
        return current >= target;
      }
      if (op === 'lte') {
        return current <= target;
      }
      if (op === 'eq') {
        return current === target;
      }
      return current !== target;
    }
    return false;
  }

  /** 判断选项是否因 hideConditions 被隐藏 */
  isHidden(choice: StoryChoice, state: GameState): boolean {
    if (choice.hideConditions === undefined) {
      return false;
    }
    for (let i = 0; i < choice.hideConditions.length; i++) {
      if (this.matchCondition(choice.hideConditions[i], state)) {
        return true;
      }
    }
    return false;
  }

  /** 生成当前节点可见选项的视图模型（含锁定原因） */
  getChoiceViews(node: StoryNode, state: GameState): ChoiceView[] {
    const result: ChoiceView[] = [];
    for (let i = 0; i < node.choices.length; i++) {
      const choice = node.choices[i];
      if (this.isHidden(choice, state)) {
        continue;
      }
      let enabled = true;
      let reason = '';
      if (choice.conditions !== undefined) {
        for (let j = 0; j < choice.conditions.length; j++) {
          if (!this.matchCondition(choice.conditions[j], state)) {
            enabled = false;
            reason = choice.lockedText ?? '当前条件不满足';
            break;
          }
        }
      }
      result.push({ choice, enabled, reason });
    }
    return result;
  }

  /** 顺序执行一组效果，返回无法识别的效果告警（不中断主流程） */
  applyEffects(state: GameState, effects: Effect[] | undefined): string[] {
    const warnings: string[] = [];
    if (effects === undefined) {
      return warnings;
    }
    for (let i = 0; i < effects.length; i++) {
      const effect = effects[i];
      const key: string = effect.key ?? '';
      switch (effect.type) {
        case 'stat': {
          if (effect.delta !== undefined) {
            state.stats.add(key, effect.delta);
          } else if (typeof effect.value === 'number') {
            state.stats.setNumber(key, effect.value);
          } else {
            warnings.push(`属性效果缺少数值: ${key}`);
          }
          break;
        }
        case 'flag': {
          state.flags.setFlag(key, effect.value === true || effect.value === 'true');
          break;
        }
        case 'itemAdd': {
          if (key.length > 0 && state.items.indexOf(key) < 0) {
            state.items.push(key);
          }
          break;
        }
        case 'itemRemove': {
          state.items = state.items.filter((item: string) => item !== key);
          break;
        }
        case 'log': {
          if (effect.text !== undefined && effect.text.length > 0) {
            state.logs.push(effect.text);
            if (state.logs.length > LOG_LIMIT) {
              state.logs.splice(0, state.logs.length - LOG_LIMIT);
            }
          }
          break;
        }
        case 'ending': {
          if (typeof effect.value === 'string') {
            state.endingId = effect.value;
          }
          break;
        }
        default:
          warnings.push(`未知效果类型: ${String(effect.type)}`);
      }
    }
    return warnings;
  }

  /** 进入节点：更新节点 id、执行 onEnter，并登记结局 */
  enterNode(state: GameState, nodeId: string, now: number): string {
    const node = this.getNode(nodeId);
    if (node === null) {
      return `目标节点不存在: ${nodeId}`;
    }
    state.nodeId = nodeId;
    state.updatedAt = now;
    this.applyEffects(state, node.onEnter);
    if (node.ending !== undefined) {
      state.endingId = node.ending.id;
    }
    return '';
  }

  /** 执行一次选择：校验 -> 压入快照 -> 执行效果 -> 跳转 -> 异常状态兜底 */
  choose(prev: GameState, choiceId: string, now: number): MoveResult {
    const currentNode = this.getNode(prev.nodeId);
    if (currentNode === null) {
      return { ok: false, state: prev, error: `当前节点已损坏: ${prev.nodeId}` };
    }

    let target: StoryChoice | null = null;
    for (let i = 0; i < currentNode.choices.length; i++) {
      if (currentNode.choices[i].id === choiceId) {
        target = currentNode.choices[i];
        break;
      }
    }
    if (target === null) {
      return { ok: false, state: prev, error: `选项不存在: ${choiceId}` };
    }

    const view: ChoiceView = { choice: target, enabled: true, reason: '' };
    const views = this.getChoiceViews(currentNode, prev);
    for (let i = 0; i < views.length; i++) {
      if (views[i].choice.id === choiceId) {
        view.enabled = views[i].enabled;
        view.reason = views[i].reason;
        break;
      }
    }
    if (!view.enabled) {
      return { ok: false, state: prev, error: view.reason };
    }

    // 先保存选择前快照，支持回退。
    // 快照只保存当前业务字段，history 置空，避免递归嵌套造成指数级体积；
    // 真正的“剩余回退栈”在 undo 时重新挂接。
    const state = this.clone(prev);
    const snapshot = this.clone(prev);
    snapshot.history = [];
    state.history.push(snapshot);
    if (state.history.length > HISTORY_LIMIT) {
      state.history.shift();
    }

    this.applyEffects(state, target.effects);
    const enterError = this.enterNode(state, target.next, now);
    if (enterError.length > 0) {
      // 跳转失败时不提交本次变更，返回原状态
      return { ok: false, state: prev, error: enterError };
    }

    // 规则兜底：体力归零强制进入失败结局，避免非法状态继续游戏
    if (state.stats.health <= 0 && state.endingId.length === 0) {
      const failNode = this.getNode('end_exhausted');
      if (failNode !== null) {
        this.enterNode(state, 'end_exhausted', now);
      }
    }

    return { ok: true, state, error: '' };
  }

  /** 回退到上一步；没有历史时返回 null */
  undo(state: GameState, now: number): GameState | null {
    if (state.history.length === 0) {
      return null;
    }
    const previous = state.history.pop();
    if (previous === undefined || previous === null) {
      return null;
    }
    previous.updatedAt = now;
    // 弹出的是扁平快照，这里把剩余回退栈重新挂回，保证可连续撤销
    previous.history = state.history;
    return previous;
  }
}

/** 存档反序列化时的宽松数值结构（字段均可能缺失或类型错误） */
interface RawStats {
  courage?: Object;
  wisdom?: Object;
  health?: Object;
}

/** 存档反序列化时的宽松标志结构 */
interface RawFlags {
  helpedFisher?: Object;
  cleverFisher?: Object;
  repairedLamp?: Object;
  knowsCode?: Object;
  emergencyPower?: Object;
  wrongCode?: Object;
  trustMara?: Object;
  warnedMara?: Object;
  sentIntel?: Object;
}

/** 存档反序列化时的完整原始结构 */
interface RawGameState {
  version?: Object;
  nodeId?: Object;
  stats?: Object;
  flags?: Object;
  items?: Object;
  logs?: Object;
  history?: Object;
  startedAt?: Object;
  updatedAt?: Object;
  endingId?: Object;
}

function toNumber(value: Object | undefined, fallback: number): number {
  if (typeof value === 'number' && Number.isFinite(value)) {
    return Math.max(STAT_MIN, Math.min(STAT_MAX, value));
  }
  return fallback;
}

function toBoolean(value: Object | undefined): boolean {
  return value === true;
}

function toStringArray(value: Object | undefined, dedupe: boolean): string[] {
  const result: string[] = [];
  if (!Array.isArray(value)) {
    return result;
  }
  const arr = value as Object[];
  for (let i = 0; i < arr.length; i++) {
    if (typeof arr[i] === 'string') {
      const text = arr[i] as string;
      if (!dedupe || result.indexOf(text) < 0) {
        result.push(text);
      }
    }
  }
  return result;
}

/**
 * 校验并修复从偏好存储读出的原始对象。
 * 致命字段缺失或类型错误时返回 null，由上层按“损坏存档”处理。
 * 已知字段逐个校验，未知字段直接忽略，避免动态下标访问。
 */
export function normalizeState(raw: Object | null): GameState | null {
  if (raw === null || typeof raw !== 'object') {
    return null;
  }
  const rec = raw as RawGameState;
  if (typeof rec.nodeId !== 'string' || rec.nodeId.length === 0) {
    return null;
  }

  const stats = new Stats();
  if (rec.stats !== null && typeof rec.stats === 'object') {
    const rawStats = rec.stats as RawStats;
    stats.courage = toNumber(rawStats.courage, 30);
    stats.wisdom = toNumber(rawStats.wisdom, 30);
    stats.health = toNumber(rawStats.health, 80);
  }

  const flags = new GameFlags();
  if (rec.flags !== null && typeof rec.flags === 'object') {
    const rawFlags = rec.flags as RawFlags;
    flags.helpedFisher = toBoolean(rawFlags.helpedFisher);
    flags.cleverFisher = toBoolean(rawFlags.cleverFisher);
    flags.repairedLamp = toBoolean(rawFlags.repairedLamp);
    flags.knowsCode = toBoolean(rawFlags.knowsCode);
    flags.emergencyPower = toBoolean(rawFlags.emergencyPower);
    flags.wrongCode = toBoolean(rawFlags.wrongCode);
    flags.trustMara = toBoolean(rawFlags.trustMara);
    flags.warnedMara = toBoolean(rawFlags.warnedMara);
    flags.sentIntel = toBoolean(rawFlags.sentIntel);
  }

  const items = toStringArray(rec.items, true);
  const logs = toStringArray(rec.logs, false);

  const history: GameState[] = [];
  if (Array.isArray(rec.history)) {
    const arr = rec.history as Object[];
    for (let i = 0; i < arr.length; i++) {
      const normalized = normalizeState(arr[i]);
      if (normalized !== null) {
        history.push(normalized);
      }
    }
  }

  const startedAt = typeof rec.startedAt === 'number' ? rec.startedAt : Date.now();
  const updatedAt = typeof rec.updatedAt === 'number' ? rec.updatedAt : startedAt;
  const endingId = typeof rec.endingId === 'string' ? rec.endingId : '';
  const version = typeof rec.version === 'number' ? rec.version : STATE_VERSION;

  const normalized: GameState = {
    version,
    nodeId: rec.nodeId as string,
    stats,
    flags,
    items,
    logs,
    history,
    startedAt,
    updatedAt,
    endingId
  };
  return normalized;
}
