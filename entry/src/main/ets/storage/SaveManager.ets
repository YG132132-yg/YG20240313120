/**
 * 存档管理：基于 @ohos.data.preferences 实现槽位持久化。
 * 同时定义 KVStore 抽象，单元测试时可替换为内存 Mock 实现。
 */
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { GameState, SaveRecord, SaveSlotInfo } from '../model/StoryTypes';
import { normalizeState } from '../engine/StoryEngine';

const PREF_NAME = 'story_decision_prefs';
const KEY_PREFIX = 'save_record_';

/** 最小键值存储接口，便于注入内存 Mock */
export interface KVStore {
  getString(key: string): string;
  putString(key: string, value: string): void;
  delete(key: string): void;
}

/** 系统偏好存储实现 */
export class PreferencesKV implements KVStore {
  private prefs: preferences.Preferences;

  constructor(context: common.Context) {
    this.prefs = preferences.getPreferencesSync(context, { name: PREF_NAME });
  }

  getString(key: string): string {
    const value = this.prefs.getSync(key, '');
    return typeof value === 'string' ? value : '';
  }

  putString(key: string, value: string): void {
    this.prefs.putSync(key, value);
    this.prefs.flushSync();
  }

  delete(key: string): void {
    this.prefs.deleteSync(key);
    this.prefs.flushSync();
  }
}

export const SLOT_AUTO = 'auto';
export const SLOT_1 = '1';
export const SLOT_2 = '2';
export const SLOT_3 = '3';
export const SLOT_IDS: string[] = [SLOT_AUTO, SLOT_1, SLOT_2, SLOT_3];

export function slotLabel(slot: string): string {
  if (slot === SLOT_AUTO) {
    return '自动存档';
  }
  return `手动存档 ${slot}`;
}

export class SaveManager {
  private static instance: SaveManager | null = null;
  private kv: KVStore | null = null;

  static getInstance(): SaveManager {
    if (SaveManager.instance === null) {
      SaveManager.instance = new SaveManager();
    }
    return SaveManager.instance;
  }

  /** 在 EntryAbility.onCreate 中注入系统上下文 */
  init(context: common.Context): void {
    this.kv = new PreferencesKV(context);
  }

  /** 测试用：直接注入内存 KV */
  initForTest(kv: KVStore): void {
    this.kv = kv;
  }

  private ensureReady(): KVStore {
    if (this.kv === null) {
      throw new Error('SaveManager 尚未初始化，请先在 EntryAbility 中调用 init');
    }
    return this.kv;
  }

  private key(slot: string): string {
    return `${KEY_PREFIX}${slot}`;
  }

  /** 保存完整状态；nodeTitle 用于存档列表展示 */
  save(slot: string, state: GameState, nodeTitle: string): void {
    const record: SaveRecord = {
      version: state.version,
      slot,
      savedAt: Date.now(),
      nodeId: state.nodeId,
      nodeTitle,
      state
    };
    this.ensureReady().putString(this.key(slot), JSON.stringify(record));
  }

  /**
   * 读取并校验存档。
   * 不存在返回 null；JSON 损坏或关键字段非法时同样返回 null（异常被隔离，不导致闪退）。
   */
  load(slot: string): GameState | null {
    try {
      const raw = this.ensureReady().getString(this.key(slot));
      if (raw.length === 0) {
        return null;
      }
      const parsed = JSON.parse(raw) as SaveRecord;
      if (parsed === null || typeof parsed !== 'object' || parsed.state === undefined) {
        return null;
      }
      return normalizeState(parsed.state as Object);
    } catch (error) {
      return null;
    }
  }

  remove(slot: string): void {
    try {
      this.ensureReady().delete(this.key(slot));
    } catch (error) {
      // 删除失败不应阻断界面流程
    }
  }

  /** 汇总所有槽位信息；损坏存档以 corrupt=true 标记 */
  listSlots(canSave: boolean): SaveSlotInfo[] {
    const result: SaveSlotInfo[] = [];
    for (let i = 0; i < SLOT_IDS.length; i++) {
      const slot = SLOT_IDS[i];
      const info: SaveSlotInfo = {
        slot,
        label: slotLabel(slot),
        exists: false,
        corrupt: false,
        savedAt: 0,
        nodeId: '',
        nodeTitle: '',
        canSave
      };
      try {
        const raw = this.ensureReady().getString(this.key(slot));
        if (raw.length > 0) {
          const parsed = JSON.parse(raw) as SaveRecord;
          const validState = normalizeState(parsed.state as Object);
          if (validState === null) {
            info.exists = true;
            info.corrupt = true;
          } else {
            info.exists = true;
            info.savedAt = parsed.savedAt ?? validState.updatedAt;
            info.nodeId = validState.nodeId;
            info.nodeTitle = parsed.nodeTitle ?? '';
          }
        }
      } catch (error) {
        info.exists = true;
        info.corrupt = true;
      }
      result.push(info);
    }
    return result;
  }
}
