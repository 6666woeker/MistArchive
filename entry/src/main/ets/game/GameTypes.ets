/**
 * 雾隐档案 - 数据模型定义
 * 所有业务对象均使用显式接口/类声明，满足 ArkTS 严格类型要求。
 */

/** 可探索场景 */
export interface SceneDef {
  id: string;
  name: string;
  subtitle: string;
  badge: string;
  accent: string;
  entryNode: string;
}

/** 线索定义（6 条） */
export interface ClueDef {
  id: string;
  code: string;
  name: string;
  summary: string;
  source: string;
  core: boolean;          // 是否属于推理链关键证据
  sceneId: string;
  excludeNote: string;    // 干扰线索的排除说明
}

/** 事件节点中的一个选择 */
export interface ChoiceDef {
  id: string;
  text: string;
  target: string;          // 目标节点 id，或 'REASONING' 表示推理台
  grantClue?: string;      // 选择后获得的线索 id
  addFlags?: string[];     // 选择后写入的剧情标记
  requiresClue?: string;   // 需要已持有的线索，否则锁定
  hint?: string;           // 锁定原因提示
  hideIfClue?: string;     // 已持有该线索时隐藏（用于“收集”类选项）
  hideIfFlag?: string;     // 已拥有该标记时隐藏
  tone?: string;           // 'primary' | 'danger' | 'normal'
}

/** 有意义的剧情事件节点（12 个） */
export interface EventNodeDef {
  id: string;
  sceneId: string;
  title: string;
  place: string;
  narrative: string;
  choices: ChoiceDef[];
}

/** 嫌疑人 */
export interface SuspectDef {
  id: string;
  name: string;
  role: string;
  profile: string;
}

/** 结局定义（2 个） */
export interface EndingDef {
  id: string;
  label: string;
  title: string;
  tagline: string;
  accent: string;
}

/** 推理验证结果 */
export interface VerifyResult {
  ok: boolean;
  coreFound: number;
  coreTotal: number;
  missingIds: string[];
  missingNames: string[];
  redHerringResolved: boolean;
  notes: string[];
}

/** 存档 + 运行时游戏状态（持久化到 Preferences） */
export class GameState {
  currentNode: string = 'E01';
  returnNode: string = 'E01';
  clues: string[] = [];
  flags: string[] = [];
  visitedNodes: string[] = [];
  suspect: string = '';
  verified: boolean = false;
  ending: string = '';
  startedAt: number = 0;
  savedAt: number = 0;
  saveCount: number = 0;
}
