import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { emitter } from '@kit.BasicServicesKit';
import { GameState } from '../game/GameTypes';
import { createInitialState, REASONING_NODE } from '../game/GameEngine';
import { NODES } from '../game/GameData';

/** 存储档案名与键名（Preferences 轻量级持久化） */
export const STORE_NAME: string = 'mist_archive_store';
export const SAVE_KEY: string = 'game_save_v1';
/** 存档成功事件（事件通信：服务层 → 页面层） */
export const EVENT_SAVE_OK: number = 1001;

/**
 * 本地存档服务：
 * 使用 HarmonyOS Preferences 将整个调查进度序列化为 JSON 字符串，保存在应用沙箱内；
 * 每次选择/验证/判断/重开后调用 save/clear，进程被杀后重启仍可恢复。
 */
export class StorageService {
  private static store: preferences.Preferences | null = null;
  private static lastError: string = '';

  static init(context: common.UIAbilityContext): void {
    try {
      StorageService.store = preferences.getPreferencesSync(context, { name: STORE_NAME });
      StorageService.lastError = '';
    } catch (err) {
      StorageService.store = null;
      StorageService.lastError = 'Preferences 初始化失败';
    }
  }

  static isReady(): boolean {
    return StorageService.store !== null;
  }

  static getLastError(): string {
    return StorageService.lastError;
  }

  /**
   * 读取存档。文件不存在/为空/JSON 损坏/字段非法时返回 null，由页面回退到全新开局。
   */
  static load(): GameState | null {
    if (StorageService.store === null) {
      return null;
    }
    try {
      const raw = StorageService.store.getSync(SAVE_KEY, '') as string;
      if (raw.length === 0) {
        return null;
      }
      const parsed = JSON.parse(raw) as GameState;
      const safe = createInitialState();
      safe.currentNode = StorageService.normalizeNode(parsed.currentNode);
      safe.returnNode = StorageService.normalizeStoryNode(parsed.returnNode);
      safe.clues = StorageService.sanitizeList(parsed.clues, ['C1', 'C2', 'C3', 'C4', 'C5', 'C6']);
      safe.flags = StorageService.sanitizeList(parsed.flags, ['zhouLied', 'paintMatched', 'knowDismantle']);
      safe.visitedNodes = StorageService.normalizeVisited(parsed.visitedNodes, safe.currentNode);
      safe.suspect = StorageService.normalizeSuspect(parsed.suspect);
      safe.verified = parsed.verified === true;
      safe.ending = (parsed.ending === 'A' || parsed.ending === 'B') ? parsed.ending : '';
      safe.startedAt = (typeof parsed.startedAt === 'number' && parsed.startedAt > 0)
        ? parsed.startedAt : Date.now();
      safe.savedAt = (typeof parsed.savedAt === 'number' && parsed.savedAt > 0)
        ? parsed.savedAt : Date.now();
      safe.saveCount = (typeof parsed.saveCount === 'number' && parsed.saveCount >= 0)
        ? parsed.saveCount : 0;
      StorageService.lastError = '';
      return safe;
    } catch (err) {
      StorageService.lastError = '存档数据损坏，已回退到全新开局';
      return null;
    }
  }

  /** 写入存档，并广播存档成功事件 */
  static save(state: GameState): boolean {
    if (StorageService.store === null) {
      return false;
    }
    try {
      StorageService.store.putSync(SAVE_KEY, JSON.stringify(state));
      StorageService.store.flush();
      emitter.emit({ eventId: EVENT_SAVE_OK });
      return true;
    } catch (err) {
      StorageService.lastError = '存档写入失败';
      return false;
    }
  }

  /** 清空存档（重新调查） */
  static clear(): boolean {
    if (StorageService.store === null) {
      return false;
    }
    try {
      StorageService.store.deleteSync(SAVE_KEY);
      StorageService.store.flush();
      return true;
    } catch (err) {
      StorageService.lastError = '清空存档失败';
      return false;
    }
  }

  private static normalizeNode(value: string): string {
    if (value === REASONING_NODE) {
      return REASONING_NODE;
    }
    return StorageService.normalizeStoryNode(value);
  }

  private static normalizeStoryNode(value: string): string {
    for (let i = 0; i < NODES.length; i++) {
      if (NODES[i].id === value) {
        return value;
      }
    }
    return 'E01';
  }

  private static normalizeSuspect(value: string): string {
    if (value === 'zhou' || value === 'lin' || value === 'chen') {
      return value;
    }
    return '';
  }

  private static sanitizeList(value: string[], whitelist: string[]): string[] {
    const list: string[] = [];
    if (!Array.isArray(value)) {
      return list;
    }
    for (let i = 0; i < value.length; i++) {
      if (whitelist.indexOf(value[i]) >= 0 && list.indexOf(value[i]) < 0) {
        list.push(value[i]);
      }
    }
    return list;
  }

  private static normalizeVisited(value: string[], currentNode: string): string[] {
    const stories: string[] = [];
    for (let i = 0; i < NODES.length; i++) {
      if (Array.isArray(value) && value.indexOf(NODES[i].id) >= 0) {
        stories.push(NODES[i].id);
      }
    }
    if (stories.indexOf('E01') < 0) {
      stories.unshift('E01');
    }
    if (currentNode !== REASONING_NODE && stories.indexOf(currentNode) < 0) {
      stories.push(currentNode);
    }
    return stories;
  }
}
