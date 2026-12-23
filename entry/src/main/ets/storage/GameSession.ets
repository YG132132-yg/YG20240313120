/**
 * 跨页面共享的当前游戏会话。
 * 页面跳转后，StoryPage 可在 onPageShow 中读取最新状态，
 * 存档页读取其他槽位后也能写回当前会话。
 */
import { GameState } from '../model/StoryTypes';

export class GameSession {
  private static currentState: GameState | null = null;
  private static currentSlot: string = 'auto';

  static setState(state: GameState | null, slot: string = 'auto'): void {
    GameSession.currentState = state;
    GameSession.currentSlot = slot;
  }

  static getState(): GameState | null {
    return GameSession.currentState;
  }

  static getSlot(): string {
    return GameSession.currentSlot;
  }

  static clear(): void {
    GameSession.currentState = null;
    GameSession.currentSlot = 'auto';
  }
}
