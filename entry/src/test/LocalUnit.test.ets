import { describe, it, expect } from '@ohos/hypium';
import {
  ChoiceDef,
  ClueDef,
  GameState,
  VerifyResult
} from '../main/ets/game/GameTypes';
import {
  CLUES,
  CORE_CLUE_IDS,
  ENDINGS,
  NODES,
  SCENES,
  SUSPECTS
} from '../main/ets/game/GameData';
import {
  applyChoice,
  backToScene,
  buildEndingParagraphs,
  cloneState,
  computeStage,
  createInitialState,
  getChoiceHint,
  getClue,
  getNode,
  getNodeExtraNotes,
  getNodeNarrative,
  getOverallPercent,
  getSceneClueCollected,
  getSceneTotalCount,
  getStageName,
  getSuspectNotes,
  getVisibleChoices,
  getVisitedStoryCount,
  goReasoning,
  goToNode,
  hasClue,
  hasFlag,
  isChoiceLocked,
  isSceneVisited,
  markVerified,
  REASONING_NODE,
  submitJudgment,
  verifyReasoning
} from '../main/ets/game/GameEngine';

function stateWithClues(clueIds: string[]): GameState {
  const state = createInitialState();
  state.clues = clueIds.slice();
  return state;
}

function pickChoice(nodeId: string, choiceId: string): ChoiceDef | null {
  const node = getNode(nodeId);
  for (let i = 0; i < node.choices.length; i++) {
    if (node.choices[i].id === choiceId) {
      return node.choices[i];
    }
  }
  return null;
}

/** 模拟一次真实点击（从当前节点按选项 id 行动） */
function tap(state: GameState, choiceId: string): GameState {
  const current = getNode(state.currentNode);
  const choice = pickChoice(current.id, choiceId);
  if (choice === null) {
    return state;
  }
  return applyChoice(state, choice);
}

export default function localUnitTest() {
  describe('MistArchiveRuleEngine', () => {

    it('T01_normal_full_core_evidence_and_chen_gets_ending_A', 0, () => {
      const state = stateWithClues(['C1', 'C3', 'C4', 'C6']);
      const result: VerifyResult = verifyReasoning(state);
      expect(result.ok).assertTrue();
      expect(result.coreFound).assertEqual(4);
      expect(result.missingIds.length).assertEqual(0);

      // 在推理台（REASONING 节点）点击“验证推理链”后进入最终判断阶段
      const verified = markVerified(goReasoning(state));
      expect(verified.verified).assertTrue();
      expect(computeStage(verified)).assertEqual(3);

      const ended = submitJudgment(verified, 'chen');
      expect(ended.ending).assertEqual('A');
      expect(computeStage(ended)).assertEqual(4);
      expect(getStageName(ended)).assertEqual('已结案');
      const paragraphs: string[] = buildEndingParagraphs(ended);
      expect(paragraphs.length > 0).assertTrue();
      expect(paragraphs[0].indexOf('陈默') >= 0).assertTrue();
    });

    it('T02_normal_choice_changes_flag_and_following_event', 0, () => {
      const start = createInitialState();
      const atE02 = tap(tap(start, 'E01_1'), 'E02_1');
      expect(atE02.currentNode).assertEqual('E04');
      expect(hasFlag(atE02, 'zhouLied')).assertTrue();
      expect(hasClue(atE02, 'C1')).assertFalse();

      // 老周的动态记录与卷宗备注随选择变化
      const extra: string[] = getNodeExtraNotes(atE02, 'E04');
      expect(extra.length).assertEqual(1);
      expect(extra[0].indexOf('22:45') >= 0).assertTrue();
      expect(getSuspectNotes(atE02, 'zhou').join(' ').indexOf('提前离岗') >= 0).assertTrue();
    });

    it('T03_normal_choices_require_clues_and_clues_change_later_events', 0, () => {
      // 未取得 C1 时，图书馆的两个调档选项被锁定
      const noKey = goToNode(createInitialState(), 'E05');
      const libChoices0 = getVisibleChoices(noKey, 'E05');
      expect(isChoiceLocked(noKey, libChoices0[1])).assertTrue();
      expect(getChoiceHint(libChoices0[1]).indexOf('钥匙编号') >= 0).assertTrue();
      const lockedTry = tap(noKey, 'E05_2');
      expect(lockedTry.currentNode).assertEqual('E05');

      // 拿到 C1 后同一选项解锁，并能进入 E07 取得 C6
      const withKey = stateWithClues(['C1']);
      withKey.currentNode = 'E05';
      const libChoices1 = getVisibleChoices(withKey, 'E05');
      expect(isChoiceLocked(withKey, libChoices1[1])).assertFalse();
      const atE07 = tap(withKey, 'E05_2');
      expect(atE07.currentNode).assertEqual('E07');
      const gotC6 = tap(atE07, 'E07_1');
      expect(hasClue(gotC6, 'C6')).assertTrue();

      // 收集完 C1 后，“把断钥匙装进证物袋”从选项中隐藏
      const e04 = tap(tap(createInitialState(), 'E01_1'), 'E02_2');
      expect(e04.currentNode).assertEqual('E04');
      const collected = tap(e04, 'E04_1');
      expect(hasClue(collected, 'C1')).assertTrue();
      expect(getVisibleChoices(collected, 'E04').length).assertEqual(3);

      // 拿到 C5 后解锁艺术楼的“检查抹布”，E10 的比对选项同样需要 C5
      const noPrint = goToNode(createInitialState(), 'E09');
      expect(isChoiceLocked(noPrint, pickChoice('E09', 'E09_3') as ChoiceDef)).assertTrue();
      const withPrint = stateWithClues(['C5']);
      withPrint.currentNode = 'E09';
      expect(isChoiceLocked(withPrint, pickChoice('E09', 'E09_3') as ChoiceDef)).assertFalse();

      // 持有 C2 后，林晚的证词内容发生实质变化
      const before = getNodeNarrative(createInitialState(), getNode('E12'));
      const after = getNodeNarrative(stateWithClues(['C2']), getNode('E12'));
      expect(before !== after).assertTrue();
      expect(after.indexOf('陈默') >= 0).assertTrue();
      expect(before.indexOf('陈默') < 0).assertTrue();
    });

    it('T04_boundary_missing_one_core_clue_fails_verification_and_ends_B', 0, () => {
      const state = stateWithClues(['C1', 'C3', 'C4']); // 缺少 C6 钥匙移交簿
      const result = verifyReasoning(state);
      expect(result.ok).assertFalse();
      expect(result.coreFound).assertEqual(3);
      expect(result.missingIds.length).assertEqual(1);
      expect(result.missingIds[0]).assertEqual('C6');
      expect(result.missingNames[0]).assertEqual('钥匙移交簿');

      // 即便指认陈默，证据链不完整也只能进入结局 B
      const ended = submitJudgment(state, 'chen');
      expect(ended.ending).assertEqual('B');
      const paragraphs = buildEndingParagraphs(ended);
      expect(paragraphs[0].indexOf('证据链并不完整') >= 0).assertTrue();
      expect(paragraphs[2].indexOf('钥匙移交簿') >= 0).assertTrue();
    });

    it('T05_boundary_full_evidence_but_wrong_suspect_gets_ending_B', 0, () => {
      const state = markVerified(stateWithClues(['C1', 'C3', 'C4', 'C6']));
      const ended = submitJudgment(state, 'zhou'); // 证据齐全却指认老周
      expect(ended.suspect).assertEqual('zhou');
      expect(ended.ending).assertEqual('B');
      const paragraphs = buildEndingParagraphs(ended);
      expect(paragraphs[0].indexOf('错误') >= 0).assertTrue();
      expect(paragraphs[1].indexOf('陈默') >= 0).assertTrue();
    });

    it('T06_boundary_red_herring_exclusion_conditions', 0, () => {
      // 只有抹布 C2，缺少鞋印/画板比对：干扰项未排除
      const onlyRag = stateWithClues(['C2']);
      expect(verifyReasoning(onlyRag).redHerringResolved).assertFalse();

      // 抹布 C2 + 窗台鞋印 C5：可交叉比对并排除
      const ragAndPrint = stateWithClues(['C2', 'C5']);
      const resolved = verifyReasoning(ragAndPrint);
      expect(resolved.redHerringResolved).assertTrue();
      expect(resolved.notes.join(' ').indexOf('干扰项已排除') >= 0).assertTrue();
      expect(onlyRag.clues.length).assertEqual(1); // 原状态未被验证函数修改

      // 抹布 C2 + 画板比对标记（paintMatched）同样可以排除
      const withBoard = stateWithClues(['C2']);
      withBoard.flags = ['paintMatched'];
      expect(verifyReasoning(withBoard).redHerringResolved).assertTrue();
    });

    it('T07_exception_invalid_suspect_or_locked_choice_is_rejected', 0, () => {
      // 非法嫌疑人 id 不会误判为结局 A
      const full = stateWithClues(['C1', 'C3', 'C4', 'C6']);
      const badSuspect = submitJudgment(full, 'nobody');
      expect(badSuspect.ending).assertEqual('B');

      // 直接对锁定选项调用 applyChoice：状态必须原样返回（防御式）
      const state = createInitialState();
      const locked = pickChoice('E05', 'E05_2') as ChoiceDef;
      const guarded = applyChoice(goToNode(state, 'E05'), locked);
      expect(guarded.currentNode).assertEqual('E05');
      expect(guarded.visitedNodes.indexOf('E07') < 0).assertTrue();

      // 未知 id 查询回退到安全默认对象，不抛异常
      const fallbackClue: ClueDef = getClue('NOT_EXIST');
      expect(fallbackClue.id).assertEqual('C1');
      expect(getNode('NOT_EXIST').id).assertEqual('E01');
    });

    it('T08_boundary_stage_transitions_and_restore_helpers', 0, () => {
      const fresh = createInitialState();
      expect(computeStage(fresh)).assertEqual(0);
      expect(getStageName(fresh)).assertEqual('接受调查');
      expect(fresh.currentNode).assertEqual('E01');
      expect(getVisitedStoryCount(fresh)).assertEqual(1);

      const collecting = tap(tap(fresh, 'E01_2'), 'E03_1');
      expect(computeStage(collecting)).assertEqual(1);
      expect(hasClue(collecting, 'C5')).assertTrue();
      expect(getVisitedStoryCount(collecting) >= 2).assertTrue();

      const reasoning = goReasoning(collecting);
      expect(reasoning.currentNode).assertEqual(REASONING_NODE);
      expect(computeStage(reasoning)).assertEqual(2);

      // 推理台返回现场后回到之前的事件节点（采集 C5 后进入值班室 E04）
      const back = backToScene(reasoning);
      expect(back.currentNode).assertEqual('E04');

      // 克隆隔离：修改副本不影响原状态
      const cloned = cloneState(collecting);
      cloned.clues.push('C1');
      expect(collecting.clues.indexOf('C1') < 0).assertTrue();
    });

    it('T09_data_integrity_3_scenes_12_nodes_6_clues_2_endings', 0, () => {
      expect(SCENES.length).assertEqual(3);
      expect(NODES.length).assertEqual(12);
      expect(CLUES.length).assertEqual(6);
      expect(ENDINGS.length).assertEqual(2);
      expect(SUSPECTS.length).assertEqual(3);
      expect(CORE_CLUE_IDS.length).assertEqual(4);

      // 每条线索的来源场景都存在，且三个场景均有事件与线索
      for (let i = 0; i < CLUES.length; i++) {
        let found = false;
        for (let j = 0; j < SCENES.length; j++) {
          if (SCENES[j].id === CLUES[i].sceneId) {
            found = true;
          }
        }
        expect(found).assertTrue();
      }
      for (let s = 0; s < SCENES.length; s++) {
        expect(getSceneTotalCount(SCENES[s].id) >= 3).assertTrue();
        let clueCount = 0;
        for (let c = 0; c < CLUES.length; c++) {
          if (CLUES[c].sceneId === SCENES[s].id) {
            clueCount++;
          }
        }
        expect(clueCount >= 1).assertTrue();
      }
    });

    it('T10_data_integrity_all_choices_reachable_and_all_clues_collectable', 0, () => {
      // 所有选项 target 必须合法
      for (let i = 0; i < NODES.length; i++) {
        let choiceCount = 0;
        for (let j = 0; j < NODES[i].choices.length; j++) {
          const target = NODES[i].choices[j].target;
          let validTarget = target === REASONING_NODE;
          for (let k = 0; k < NODES.length; k++) {
            if (NODES[k].id === target) {
              validTarget = true;
            }
          }
          expect(validTarget).assertTrue();
          choiceCount++;
        }
        expect(choiceCount >= 3).assertTrue();
      }

      // BFS 检查从 E01 可到达全部 12 个事件节点
      const reached: string[] = ['E01'];
      const queue: string[] = ['E01'];
      while (queue.length > 0) {
        const currentId: string = queue.shift() as string;
        const node = getNode(currentId);
        for (let i = 0; i < node.choices.length; i++) {
          const target = node.choices[i].target;
          if (target !== REASONING_NODE && reached.indexOf(target) < 0) {
            reached.push(target);
            queue.push(target);
          }
        }
      }
      expect(reached.length).assertEqual(12);

      // 全部 6 条线索均存在可获得它们的选项
      for (let c = 0; c < CLUES.length; c++) {
        let grantable = false;
        for (let i = 0; i < NODES.length; i++) {
          for (let j = 0; j < NODES[i].choices.length; j++) {
            if (NODES[i].choices[j].grantClue === CLUES[c].id) {
              grantable = true;
            }
          }
        }
        expect(grantable).assertTrue();
      }
    });

    it('T11_progress_and_scene_helpers', 0, () => {
      const full = createInitialState();
      full.clues = ['C1', 'C2', 'C3', 'C4', 'C5', 'C6'];
      for (let i = 0; i < NODES.length; i++) {
        full.visitedNodes.push(NODES[i].id);
      }
      expect(getOverallPercent(full)).assertEqual(100);
      expect(getVisitedStoryCount(full)).assertEqual(12);
      expect(isSceneVisited(full, 'tower')).assertTrue();
      expect(isSceneVisited(full, 'arts')).assertTrue();
      expect(getSceneClueCollected(full, 'library')).assertEqual(2);

      const empty = createInitialState();
      empty.clues = [];
      empty.visitedNodes = ['E01'];
      expect(isSceneVisited(empty, 'arts')).assertFalse();
      expect(getSceneClueCollected(empty, 'arts')).assertEqual(0);
      expect(getOverallPercent(empty) >= 0 && getOverallPercent(empty) < 10).assertTrue();
    });
  });
}
