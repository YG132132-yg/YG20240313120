/**
 * 游戏控制器：连接规则引擎、存档管理器与页面。
 * 页面不直接操作存储和剧情图，所有状态变更都经过这里，保证规则一致。
 */
import { GameState, MoveResult, SaveSlotInfo, TestSuiteResult } from '../model/StoryTypes';
import { StoryEngine } from '../engine/StoryEngine';
import { STORY_GRAPH } from '../data/StoryData';
import { SaveManager, SLOT_AUTO } from '../storage/SaveManager';
import { GameSession } from '../storage/GameSession';
import { runSelfTests } from '../engine/SelfTest';

export class GameController {
  private engine: StoryEngine;
  private saveManager: SaveManager;

  constructor() {
    this.engine = new StoryEngine(STORY_GRAPH);
    this.saveManager = SaveManager.getInstance();
  }

  getEngine(): StoryEngine {
    return this.engine;
  }

  /** 开始新游戏，并立即写入自动存档 */
  async startNew(): Promise<GameState> {
    const state = this.engine.createInitial(Date.now());
    this.persistAuto(state);
    GameSession.setState(state, SLOT_AUTO);
    return state;
  }

  /** 执行选择，成功后自动存档并更新全局会话 */
  async choose(state: GameState, choiceId: string): Promise<MoveResult> {
    const result = this.engine.choose(state, choiceId, Date.now());
    if (result.ok) {
      this.persistAuto(result.state);
      GameSession.setState(result.state, SLOT_AUTO);
    }
    return result;
  }

  /** 回退一步并自动存档 */
  async undo(state: GameState): Promise<GameState | null> {
    const previous = this.engine.undo(state, Date.now());
    if (previous !== null) {
      this.persistAuto(previous);
      GameSession.setState(previous, SLOT_AUTO);
    }
    return previous;
  }

  async saveTo(slot: string, state: GameState): Promise<void> {
    const node = this.engine.getNode(state.nodeId);
    const title = node === null ? state.nodeId : node.title;
    this.saveManager.save(slot, state, title);
  }

  async loadFrom(slot: string): Promise<GameState | null> {
    const state = this.saveManager.load(slot);
    if (state !== null) {
      GameSession.setState(state, slot);
    }
    return state;
  }

  async deleteSlot(slot: string): Promise<void> {
    this.saveManager.remove(slot);
  }

  listSlots(canSave: boolean): SaveSlotInfo[] {
    return this.saveManager.listSlots(canSave);
  }

  /** 读取自动存档（首页“继续游戏”） */
  async loadAuto(): Promise<GameState | null> {
    return this.loadFrom(SLOT_AUTO);
  }

  /** 执行内置 Mock 模块测试 */
  runTests(): TestSuiteResult {
    return runSelfTests();
  }

  private persistAuto(state: GameState): void {
    const node = this.engine.getNode(state.nodeId);
    const title = node === null ? state.nodeId : node.title;
    this.saveManager.save(SLOT_AUTO, state, title);
  }
}
