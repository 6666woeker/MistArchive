import {
  ChoiceDef,
  ClueDef,
  EndingDef,
  EventNodeDef,
  GameState,
  SceneDef,
  SuspectDef,
  VerifyResult
} from './GameTypes';
import {
  CLUES,
  CORE_CLUE_IDS,
  ENDINGS,
  LIN_TESTIMONY_WITH_RAG,
  NODES,
  SCENES,
  SUSPECTS
} from './GameData';

export const REASONING_NODE: string = 'REASONING';
export const STAGE_NAMES: string[] = ['接受调查', '搜集线索', '推理验证', '最终判断', '已结案'];

/* ====================== 基础查询 ====================== */

export function getClue(id: string): ClueDef {
  for (let i = 0; i < CLUES.length; i++) {
    if (CLUES[i].id === id) {
      return CLUES[i];
    }
  }
  return CLUES[0];
}

export function getScene(id: string): SceneDef {
  for (let i = 0; i < SCENES.length; i++) {
    if (SCENES[i].id === id) {
      return SCENES[i];
    }
  }
  return SCENES[0];
}

export function getNode(id: string): EventNodeDef {
  for (let i = 0; i < NODES.length; i++) {
    if (NODES[i].id === id) {
      return NODES[i];
    }
  }
  return NODES[0];
}

export function getSuspect(id: string): SuspectDef {
  for (let i = 0; i < SUSPECTS.length; i++) {
    if (SUSPECTS[i].id === id) {
      return SUSPECTS[i];
    }
  }
  return SUSPECTS[0];
}

export function getEnding(id: string): EndingDef {
  for (let i = 0; i < ENDINGS.length; i++) {
    if (ENDINGS[i].id === id) {
      return ENDINGS[i];
    }
  }
  return ENDINGS[0];
}

export function getSceneOfNode(nodeId: string): SceneDef {
  if (nodeId === REASONING_NODE) {
    return SCENES[0];
  }
  return getScene(getNode(nodeId).sceneId);
}

export function hasClue(state: GameState, clueId: string): boolean {
  return state.clues.indexOf(clueId) >= 0;
}

export function hasFlag(state: GameState, flag: string): boolean {
  return state.flags.indexOf(flag) >= 0;
}

/* ====================== 状态创建与克隆 ====================== */

export function createInitialState(): GameState {
  const state = new GameState();
  state.currentNode = 'E01';
  state.returnNode = 'E01';
  state.clues = [];
  state.flags = [];
  state.visitedNodes = ['E01'];
  state.suspect = '';
  state.verified = false;
  state.ending = '';
  state.startedAt = Date.now();
  state.savedAt = 0;
  state.saveCount = 0;
  return state;
}

export function cloneState(state: GameState): GameState {
  const next = new GameState();
  next.currentNode = state.currentNode;
  next.returnNode = state.returnNode;
  next.clues = state.clues.slice();
  next.flags = state.flags.slice();
  next.visitedNodes = state.visitedNodes.slice();
  next.suspect = state.suspect;
  next.verified = state.verified;
  next.ending = state.ending;
  next.startedAt = state.startedAt;
  next.savedAt = state.savedAt;
  next.saveCount = state.saveCount;
  return next;
}

function pushUnique(list: string[], value: string): void {
  if (list.indexOf(value) < 0) {
    list.push(value);
  }
}

/* ====================== 选项与节点流转 ====================== */

/** 当前节点下可见的选项（处理 hideIfClue / hideIfFlag） */
export function getVisibleChoices(state: GameState, nodeId: string): ChoiceDef[] {
  const node = getNode(nodeId);
  const list: ChoiceDef[] = [];
  for (let i = 0; i < node.choices.length; i++) {
    const choice = node.choices[i];
    if (choice.hideIfClue !== undefined && hasClue(state, choice.hideIfClue)) {
      continue;
    }
    if (choice.hideIfFlag !== undefined && hasFlag(state, choice.hideIfFlag)) {
      continue;
    }
    list.push(choice);
  }
  return list;
}

/** 选项是否因缺少线索而锁定 */
export function isChoiceLocked(state: GameState, choice: ChoiceDef): boolean {
  if (choice.requiresClue !== undefined && !hasClue(state, choice.requiresClue)) {
    return true;
  }
  return false;
}

/** 锁定提示文案 */
export function getChoiceHint(choice: ChoiceDef): string {
  if (choice.hint !== undefined && choice.hint.length > 0) {
    return choice.hint;
  }
  return '需要先掌握相关线索，才能进行该行动';
}

/** 事件节点展示文本（部分节点随已获线索变化） */
export function getNodeNarrative(state: GameState, node: EventNodeDef): string {
  if (node.id === 'E12' && hasClue(state, 'C2')) {
    return LIN_TESTIMONY_WITH_RAG;
  }
  return node.narrative;
}

/** 事件节点的动态补充记录 */
export function getNodeExtraNotes(state: GameState, nodeId: string): string[] {
  const notes: string[] = [];
  if (nodeId === 'E04' && hasFlag(state, 'zhouLied')) {
    notes.push('动态记录：老周已承认 22:45 提前离岗去接孙子，他“一直在岗”的说法不再可信。');
  }
  if (nodeId === 'E10' && hasFlag(state, 'paintMatched')) {
    notes.push('比对结果：画板上的群青颜料与窗台鞋印颜色一致，蓝色痕迹来自美术教室。');
  }
  if (nodeId === 'E11' && hasClue(state, 'C5')) {
    notes.push('比对结果：抹布上的群青与窗台鞋印颜色一致，但抹布干硬，不是案发当晚留下的。');
  }
  if (nodeId === 'E08' && hasFlag(state, 'knowDismantle')) {
    notes.push('已记录：摆锤需先卸下安全销才能拆走，说明作案者熟悉机械钟结构。');
  }
  return notes;
}

/** 执行一个已解锁的选项，返回新的状态（纯函数，不修改入参） */
export function applyChoice(state: GameState, choice: ChoiceDef): GameState {
  const next = cloneState(state);
  if (isChoiceLocked(state, choice)) {
    return next;
  }
  if (choice.grantClue !== undefined) {
    pushUnique(next.clues, choice.grantClue);
  }
  if (choice.addFlags !== undefined) {
    for (let i = 0; i < choice.addFlags.length; i++) {
      pushUnique(next.flags, choice.addFlags[i]);
    }
  }
  if (choice.target === REASONING_NODE) {
    next.returnNode = state.currentNode === REASONING_NODE ? state.returnNode : state.currentNode;
    next.currentNode = REASONING_NODE;
    return next;
  }
  next.currentNode = choice.target;
  next.returnNode = choice.target;
  pushUnique(next.visitedNodes, choice.target);
  return next;
}

/** 直接前往指定事件节点（仅限场景入口等已解锁节点） */
export function goToNode(state: GameState, nodeId: string): GameState {
  const next = cloneState(state);
  next.currentNode = nodeId;
  next.returnNode = nodeId;
  pushUnique(next.visitedNodes, nodeId);
  return next;
}

/** 前往推理台（线索板快捷入口） */
export function goReasoning(state: GameState): GameState {
  const next = cloneState(state);
  if (state.currentNode !== REASONING_NODE) {
    next.returnNode = state.currentNode;
  }
  next.currentNode = REASONING_NODE;
  return next;
}

/** 从推理台返回之前所在的事件节点 */
export function backToScene(state: GameState): GameState {
  const next = cloneState(state);
  next.currentNode = state.returnNode.length > 0 ? state.returnNode : 'E01';
  return next;
}

/* ====================== 推理验证与结局 ====================== */

/** 验证推理条件：四条关键证据 C1、C3、C4、C6 必须全部掌握 */
export function verifyReasoning(state: GameState): VerifyResult {
  const missingIds: string[] = [];
  const missingNames: string[] = [];
  const notes: string[] = [];
  let coreFound = 0;

  for (let i = 0; i < CORE_CLUE_IDS.length; i++) {
    const clue = getClue(CORE_CLUE_IDS[i]);
    if (hasClue(state, clue.id)) {
      coreFound++;
      notes.push(explainCoreClue(clue.id));
    } else {
      missingIds.push(clue.id);
      missingNames.push(clue.name);
    }
  }

  if (hasFlag(state, 'zhouLied')) {
    notes.push('老周证词存在瑕疵：22:45 提前离岗，值班记录 22:40 后无签字——其谎言可解释，但不等同于作案。');
  }
  if (hasFlag(state, 'knowDismantle')) {
    notes.push('失窃清单与结构图显示：拆走 6.8 公斤的青铜摆锤需先卸下安全销，作案者熟悉机械钟结构。');
  }

  const redHerringResolved = hasClue(state, 'C2') && (hasClue(state, 'C5') || hasFlag(state, 'paintMatched'));
  if (redHerringResolved) {
    notes.push('干扰项已排除：窗台蓝色鞋印与松节油抹布都来自美术教室，且抹布干硬、水渍在傍晚，不指向林晚。');
  } else if (hasClue(state, 'C2') || hasClue(state, 'C5') || hasFlag(state, 'paintMatched')) {
    notes.push('干扰项待甄别：蓝色痕迹尚需与美术教室的颜料、抹布交叉比对，才能排除林晚。');
  }

  return {
    ok: missingIds.length === 0,
    coreFound: coreFound,
    coreTotal: CORE_CLUE_IDS.length,
    missingIds: missingIds,
    missingNames: missingNames,
    redHerringResolved: redHerringResolved,
    notes: notes
  };
}

function explainCoreClue(clueId: string): string {
  if (clueId === 'C1') {
    return '断钥匙 KZ-07 带“广播站”字样 → 指向广播站的钥匙来源。';
  }
  if (clueId === 'C3') {
    return '借阅单涂改处为“陈默”，借走《钟楼机械结构图》→ 有预谋地研究钟楼结构。';
  }
  if (clueId === 'C4') {
    return '零点播放“钟声垫片”录音 → 有人伪造钟声仍在的假象，具备作案时机与手段。';
  }
  if (clueId === 'C6') {
    return '移交簿显示陈默借走钟楼侧门备用钥匙 KZ-07 未还 → 具备进入现场的条件。';
  }
  return '';
}

/** 点击“验证推理链”：记录验证结果 */
export function markVerified(state: GameState): GameState {
  const next = cloneState(state);
  const result = verifyReasoning(state);
  next.verified = result.ok;
  return next;
}

/**
 * 提交最终判断。
 * 结局 A 条件：核心证据链完整 且 指认陈默；
 * 其余情况（证据不足/未验证完整/指认错误）均进入结局 B。
 */
export function submitJudgment(state: GameState, suspectId: string): GameState {
  const next = cloneState(state);
  const result = verifyReasoning(state);
  next.suspect = suspectId;
  next.verified = result.ok;
  next.ending = (result.ok && suspectId === 'chen') ? 'A' : 'B';
  next.currentNode = REASONING_NODE;
  return next;
}

/** 当前阶段：0 接受调查 / 1 搜集线索 / 2 推理验证 / 3 最终判断 / 4 已结案 */
export function computeStage(state: GameState): number {
  if (state.ending.length > 0) {
    return 4;
  }
  if (state.currentNode === REASONING_NODE) {
    return state.verified ? 3 : 2;
  }
  if (state.clues.length > 0 || state.visitedNodes.length > 1) {
    return 1;
  }
  return 0;
}

export function getStageName(state: GameState): string {
  const stage = computeStage(state);
  if (stage < 0 || stage >= STAGE_NAMES.length) {
    return STAGE_NAMES[0];
  }
  return STAGE_NAMES[stage];
}

/** 已访问的剧情事件节点数量（最多 12） */
export function getVisitedStoryCount(state: GameState): number {
  let count = 0;
  for (let i = 0; i < NODES.length; i++) {
    if (state.visitedNodes.indexOf(NODES[i].id) >= 0) {
      count++;
    }
  }
  return count;
}

export function isNodeVisited(state: GameState, nodeId: string): boolean {
  return state.visitedNodes.indexOf(nodeId) >= 0;
}

/** 总体探索进度百分比（事件 55% + 线索 45%） */
export function getOverallPercent(state: GameState): number {
  const eventPart = getVisitedStoryCount(state) / NODES.length;
  const cluePart = state.clues.length / CLUES.length;
  return Math.round((eventPart * 0.55 + cluePart * 0.45) * 100);
}

/* ====================== 场景与人物状态 ====================== */

/** 某场景是否已经踏足 */
export function isSceneVisited(state: GameState, sceneId: string): boolean {
  for (let i = 0; i < NODES.length; i++) {
    if (NODES[i].sceneId === sceneId && state.visitedNodes.indexOf(NODES[i].id) >= 0) {
      return true;
    }
  }
  return false;
}

/** 某场景已访问事件节点数量 */
export function getSceneVisitedCount(state: GameState, sceneId: string): number {
  let count = 0;
  for (let i = 0; i < NODES.length; i++) {
    if (NODES[i].sceneId === sceneId && state.visitedNodes.indexOf(NODES[i].id) >= 0) {
      count++;
    }
  }
  return count;
}

/** 某场景的事件节点总数 */
export function getSceneTotalCount(sceneId: string): number {
  let count = 0;
  for (let i = 0; i < NODES.length; i++) {
    if (NODES[i].sceneId === sceneId) {
      count++;
    }
  }
  return count;
}

/** 某场景已收集线索数量 / 总数 */
export function getSceneClueCollected(state: GameState, sceneId: string): number {
  let count = 0;
  for (let i = 0; i < CLUES.length; i++) {
    if (CLUES[i].sceneId === sceneId && hasClue(state, CLUES[i].id)) {
      count++;
    }
  }
  return count;
}

export function getSceneClueTotal(sceneId: string): number {
  let count = 0;
  for (let i = 0; i < CLUES.length; i++) {
    if (CLUES[i].sceneId === sceneId) {
      count++;
    }
  }
  return count;
}

/** 人物卡片上随调查进度变化的备注 */
export function getSuspectNotes(state: GameState, suspectId: string): string[] {
  const notes: string[] = [];
  if (suspectId === 'zhou') {
    if (hasFlag(state, 'zhouLied')) {
      notes.push('已承认 22:45 提前离岗去接孙子，并隐瞒了此事。');
      notes.push('值班记录 22:40 后没有夜巡签字。');
    } else {
      notes.push('自称 23:00 后一直在岗，钟声整夜正常。');
    }
  } else if (suspectId === 'lin') {
    if (hasClue(state, 'C2') || hasClue(state, 'C5') || hasFlag(state, 'paintMatched')) {
      notes.push('蓝色颜料与鞋印来自美术教室，属傍晚绘画活动留下的痕迹。');
    } else {
      notes.push('自称整晚在美术教室准备校庆海报。');
    }
    if (hasClue(state, 'C2')) {
      notes.push('看到陈默深夜抱着一卷广播线从钟楼侧门出来。');
    }
  } else {
    if (hasClue(state, 'C6')) {
      notes.push('移交簿：借走钟楼侧门备用钥匙 KZ-07，至今未还。');
    }
    if (hasClue(state, 'C3')) {
      notes.push('涂改借阅单借走《钟楼机械结构图》，有预谋地研究钟楼结构。');
    }
    if (hasClue(state, 'C4')) {
      notes.push('零点播放“钟声垫片”录音，伪造钟声仍在的假象。');
    }
    if (notes.length === 0) {
      notes.push('暂未发现与其直接相关的证据。');
    }
  }
  return notes;
}

/* ====================== 结局文本 ====================== */

export function buildEndingParagraphs(state: GameState): string[] {
  const paragraphs: string[] = [];
  const result = verifyReasoning(state);
  if (state.ending === 'A') {
    paragraphs.push('你提交的判断与完整的证据链指向同一个人——广播站播音员陈默。');
    paragraphs.push('面对 KZ-07 的断钥匙和移交簿上“陈默”的签收记录，他无从抵赖：以“校庆钟声直播测试”为由借走钟楼侧门备用钥匙，又借阅《钟楼机械结构图》，摸清了安全销的位置。');
    paragraphs.push('零点零五分，他在广播站用“钟声垫片”循环播放钟声，制造钟还在走的假象，自己则从侧门拆走了 6.8 公斤的青铜摆锤。');
    let distraction: string = '老周的离岗与林晚的蓝色颜料，都只是被真凶利用的烟雾。';
    if (hasFlag(state, 'zhouLied') && (result.redHerringResolved || hasClue(state, 'C5'))) {
      distraction = '老周因擅自离岗而说了谎，林晚的蓝色颜料与鞋印也只是傍晚画室里留下的痕迹——两条干扰线被逐一排除。';
    } else if (hasFlag(state, 'zhouLied')) {
      distraction = '老周因擅自离岗而说了谎，但值班记录与证人证词都无法把盗窃指向他。';
    } else if (result.redHerringResolved) {
      distraction = '林晚的蓝色颜料与鞋印只是傍晚画室留下的痕迹，与盗窃无关。';
    }
    paragraphs.push(distraction);
    paragraphs.push('天亮前，摆锤在广播站器材柜里被找到，完好无损。校庆的钟声重新敲响，雾散了。');
  } else {
    if (!result.ok) {
      paragraphs.push('你提交了判断，但支撑它的证据链并不完整。');
    } else {
      paragraphs.push('你指认了错误的人。真正的线索被忽略，真凶趁着混乱脱身。');
    }
    paragraphs.push('陈默连夜辞去了广播站的工作，器材柜里那卷“广播线”再没人见过。青铜摆锤的去向，成了校庆前夜最大的谜。');
    if (!result.ok) {
      paragraphs.push('缺失的关键证据：' + result.missingNames.join('、') + '。也许该回到现场，把 KZ-07、涂改的借阅单、零点录音带与钥匙移交簿逐一找齐。');
    } else {
      paragraphs.push('重新看看证据吧：KZ-07 的断钥匙、涂改的借阅单、零点的钟声录音带与钥匙移交簿，都指向同一个名字。');
    }
    paragraphs.push('雾还没有散。重新梳理线索、立案调查，钟声才有再次响起的可能。');
  }
  return paragraphs;
}

export function getEndingStateNote(state: GameState): string {
  const result = verifyReasoning(state);
  if (state.ending === 'A') {
    return '核心证据链 ' + result.coreFound + '/' + result.coreTotal + ' 完整，指认陈默正确。';
  }
  if (!result.ok) {
    return '证据链未成立（关键证据 ' + result.coreFound + '/' + result.coreTotal + '），未能锁定真凶。';
  }
  return '证据链完整，但指认了 ' + getSuspect(state.suspect).name + '，真凶脱身。';
}

/** 已访问事件节点的编号列表（用于卷宗展示） */
export function getVisitedNodeIds(state: GameState): string[] {
  const list: string[] = [];
  for (let i = 0; i < NODES.length; i++) {
    if (state.visitedNodes.indexOf(NODES[i].id) >= 0) {
      list.push(NODES[i].id);
    }
  }
  return list;
}

export function formatClock(timestamp: number): string {
  if (timestamp <= 0) {
    return '尚未存档';
  }
  const date = new Date(timestamp);
  const month = date.getMonth() + 1;
  const day = date.getDate();
  const hour = date.getHours();
  const minute = date.getMinutes();
  const second = date.getSeconds();
  const mm = month < 10 ? '0' + month : '' + month;
  const dd = day < 10 ? '0' + day : '' + day;
  const hh = hour < 10 ? '0' + hour : '' + hour;
  const mi = minute < 10 ? '0' + minute : '' + minute;
  const ss = second < 10 ? '0' + second : '' + second;
  return mm + '-' + dd + ' ' + hh + ':' + mi + ':' + ss;
}
