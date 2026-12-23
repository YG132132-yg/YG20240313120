/**
 * 雾港灯塔——交互式剧情决策系统
 * 核心数据模型：剧情节点、分支选项、条件、效果、游戏状态与存档结构。
 * ArkTS 不支持索引签名与动态下标，因此动态属性/标志使用显式字段类。
 */

/** 条件比较运算符；hasItem/hasFlag 等为状态查询类条件 */
export type CondOp =
  'eq' | 'ne' | 'gte' | 'lte' |
  'hasItem' | 'noItem' | 'hasFlag' | 'noFlag';

/**
 * 结构化条件。
 * 简单条件：op + key + value；
 * 组合条件：all 表示“全部满足”，any 表示“任一满足”。
 */
export interface Condition {
  op: CondOp;
  key?: string;
  value?: number | string | boolean;
  all?: Condition[];
  any?: Condition[];
}

/** 选择产生的状态变化类型 */
export type EffectType =
  'stat' | 'flag' | 'itemAdd' | 'itemRemove' | 'log' | 'ending';

/** 一次选择或进入节点时执行的状态变更 */
export interface Effect {
  type: EffectType;
  /** 数值键（属性/标志位/道具 id） */
  key?: string;
  /** 数值增减量 */
  delta?: number;
  /** 直接赋值、标志位布尔值或结局 id */
  value?: number | string | boolean;
  /** 日志文本 */
  text?: string;
}

/** 分支选项 */
export interface StoryChoice {
  id: string;
  text: string;
  /** 跳转的下一个节点 id */
  next: string;
  /** 满足后才可点击；不满足时以锁定状态展示 */
  conditions?: Condition[];
  /** 满足时直接隐藏该选项（例如已经使用过的道具） */
  hideConditions?: Condition[];
  /** 条件不满足时展示的原因 */
  lockedText?: string;
  effects?: Effect[];
}

/** 结局信息 */
export interface EndingInfo {
  id: string;
  title: string;
  desc: string;
  /** good 好结局 / normal 普通结局 / bad 坏结局 */
  tone: 'good' | 'normal' | 'bad';
}

/** 剧情节点 */
export interface StoryNode {
  id: string;
  chapter: string;
  title: string;
  paragraphs: string[];
  choices: StoryChoice[];
  /** 进入节点时自动执行的效果 */
  onEnter?: Effect[];
  /** 非空表示该节点为结局节点 */
  ending?: EndingInfo;
}

/** 剧情图：起始节点 + 节点数组 */
export interface StoryGraph {
  startId: string;
  nodes: StoryNode[];
}

/** 数值属性（显式字段，取值统一钳制在 0-100） */
export class Stats {
  courage: number = 30;
  wisdom: number = 30;
  health: number = 80;

  getNumber(key: string): number {
    if (key === 'courage') {
      return this.courage;
    }
    if (key === 'wisdom') {
      return this.wisdom;
    }
    if (key === 'health') {
      return this.health;
    }
    return 0;
  }

  setNumber(key: string, value: number): void {
    const clamped = Math.max(0, Math.min(100, value));
    if (key === 'courage') {
      this.courage = clamped;
    } else if (key === 'wisdom') {
      this.wisdom = clamped;
    } else if (key === 'health') {
      this.health = clamped;
    }
  }

  add(key: string, delta: number): void {
    this.setNumber(key, this.getNumber(key) + delta);
  }
}

/** 布尔标志位：剧情中会出现的标志均在此显式声明 */
export class GameFlags {
  helpedFisher: boolean = false;
  cleverFisher: boolean = false;
  repairedLamp: boolean = false;
  knowsCode: boolean = false;
  emergencyPower: boolean = false;
  wrongCode: boolean = false;
  trustMara: boolean = false;
  warnedMara: boolean = false;
  sentIntel: boolean = false;

  isTrue(key: string): boolean {
    switch (key) {
      case 'helpedFisher':
        return this.helpedFisher === true;
      case 'cleverFisher':
        return this.cleverFisher === true;
      case 'repairedLamp':
        return this.repairedLamp === true;
      case 'knowsCode':
        return this.knowsCode === true;
      case 'emergencyPower':
        return this.emergencyPower === true;
      case 'wrongCode':
        return this.wrongCode === true;
      case 'trustMara':
        return this.trustMara === true;
      case 'warnedMara':
        return this.warnedMara === true;
      case 'sentIntel':
        return this.sentIntel === true;
      default:
        return false;
    }
  }

  setFlag(key: string, value: boolean): void {
    switch (key) {
      case 'helpedFisher':
        this.helpedFisher = value;
        break;
      case 'cleverFisher':
        this.cleverFisher = value;
        break;
      case 'repairedLamp':
        this.repairedLamp = value;
        break;
      case 'knowsCode':
        this.knowsCode = value;
        break;
      case 'emergencyPower':
        this.emergencyPower = value;
        break;
      case 'wrongCode':
        this.wrongCode = value;
        break;
      case 'trustMara':
        this.trustMara = value;
        break;
      case 'warnedMara':
        this.warnedMara = value;
        break;
      case 'sentIntel':
        this.sentIntel = value;
        break;
      default:
        // 未知标志不写入，避免脏数据影响规则
        break;
    }
  }
}

/**
 * 可序列化的游戏运行时状态。
 * history 保存每次选择前的状态快照，用于“回退一步”。
 */
export interface GameState {
  version: number;
  nodeId: string;
  /** 数值属性 */
  stats: Stats;
  /** 布尔标志位 */
  flags: GameFlags;
  /** 已获得的道具 id 列表 */
  items: string[];
  /** 剧情日志/操作记录 */
  logs: string[];
  /** 状态快照栈（栈顶为最近一次选择前的状态） */
  history: GameState[];
  startedAt: number;
  updatedAt: number;
  /** 到达结局后写入结局 id */
  endingId: string;
}

/** 提供给 UI 的“选项 + 是否可用 + 不可用原因”视图模型 */
export interface ChoiceView {
  choice: StoryChoice;
  enabled: boolean;
  reason: string;
}

/** 选择执行结果 */
export interface MoveResult {
  ok: boolean;
  state: GameState;
  error: string;
}

/** 存档记录（一个槽位一条） */
export interface SaveRecord {
  version: number;
  slot: string;
  savedAt: number;
  nodeId: string;
  nodeTitle: string;
  state: GameState;
}

/** 存档槽位摘要，用于存档列表 */
export interface SaveSlotInfo {
  slot: string;
  label: string;
  exists: boolean;
  corrupt: boolean;
  savedAt: number;
  nodeId: string;
  nodeTitle: string;
  /** 当前槽位是否允许保存（游戏进行中才允许） */
  canSave: boolean;
}

/** Mock 测试用例 */
export interface TestCase {
  name: string;
  category: '正常' | '边界' | '异常';
  input: string;
  expected: string;
  actual: string;
  passed: boolean;
}

/** 测试套件执行结果 */
export interface TestSuiteResult {
  total: number;
  passed: number;
  failed: number;
  cases: TestCase[];
}
