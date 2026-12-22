import { common } from '@kit.AbilityKit';
import { emitter } from '@kit.BasicServicesKit';
import { promptAction } from '@kit.ArkUI';
import { ChoiceDef, ClueDef, GameState, SceneDef, SuspectDef, VerifyResult } from '../game/GameTypes';
import { CLUES, CORE_CLUE_IDS, SCENES, SUSPECTS } from '../game/GameData';
import {
  applyChoice,
  backToScene,
  buildEndingParagraphs,
  createInitialState,
  formatClock,
  getChoiceHint,
  getClue,
  getEnding,
  getEndingStateNote,
  getNode,
  getNodeExtraNotes,
  getNodeNarrative,
  getOverallPercent,
  getSceneClueCollected,
  getSceneClueTotal,
  getSceneTotalCount,
  getSceneVisitedCount,
  getStageName,
  getSuspect,
  getSuspectNotes,
  getVisibleChoices,
  getVisitedNodeIds,
  getVisitedStoryCount,
  goReasoning,
  goToNode,
  hasClue,
  isChoiceLocked,
  isSceneVisited,
  markVerified,
  REASONING_NODE,
  submitJudgment,
  verifyReasoning
} from '../game/GameEngine';
import { EVENT_SAVE_OK, StorageService } from '../service/StorageService';

const C_BG: string = '#0B1119';
const C_PANEL: string = '#0F1823';
const C_CARD: string = '#172331';
const C_CARD_SOFT: string = '#141F2B';
const C_BORDER: string = '#26374A';
const C_GOLD: string = '#D9B977';
const C_TEXT: string = '#E9E4D8';
const C_MUTED: string = '#8DA0B5';
const C_DIM: string = '#5F7389';
const C_GREEN: string = '#6FCF97';
const C_RED: string = '#C8553D';
const C_BLUE: string = '#78B0C9';

@Entry
@Component
struct Index {
  @State state: GameState = createInitialState();
  @State currentTab: number = 0;
  @State verifyAttempted: boolean = false;
  @State selectedSuspect: string = '';
  @State lastSavedText: string = '尚未存档';
  @State loading: boolean = true;
  private scroller: Scroller = new Scroller();

  /* ====================== 生命周期与存档接入 ====================== */

  aboutToAppear(): void {
    const context = getContext(this) as common.UIAbilityContext;
    StorageService.init(context);
    const loaded = StorageService.load();
    if (loaded !== null) {
      this.state = loaded;
      this.selectedSuspect = loaded.suspect;
      this.verifyAttempted = loaded.verified;
      this.lastSavedText = formatClock(loaded.savedAt);
    } else {
      this.state = createInitialState();
      this.lastSavedText = '尚未存档';
      if (!StorageService.isReady()) {
        promptAction.showToast({ message: '本地存储未就绪，存档可能不可用', duration: 2000 });
      }
    }
    this.loading = false;
    emitter.on({ eventId: EVENT_SAVE_OK }, () => {
      this.lastSavedText = formatClock(Date.now());
    });
  }

  aboutToDisappear(): void {
    emitter.off(EVENT_SAVE_OK);
  }

  /** 统一提交状态：写入 Preferences → 广播事件 → 动画更新界面 → 弹出提示 */
  commit(next: GameState, toastMsg: string): void {
    next.savedAt = Date.now();
    next.saveCount = this.state.saveCount + 1;
    StorageService.save(next);
    animateTo({ duration: 240, curve: Curve.EaseOut }, () => {
      this.state = next;
    });
    this.lastSavedText = formatClock(next.savedAt);
    if (toastMsg.length > 0) {
      promptAction.showToast({ message: toastMsg, duration: 1700 });
    }
  }

  /* ====================== 交互动作 ====================== */

  switchTab(index: number): void {
    this.currentTab = index;
    this.scroller.scrollEdge(Edge.Top);
  }

  onChoose(choice: ChoiceDef): void {
    if (isChoiceLocked(this.state, choice)) {
      promptAction.showToast({ message: getChoiceHint(choice), duration: 2300 });
      return;
    }
    const next = applyChoice(this.state, choice);
    let msg: string = '';
    for (let i = 0; i < next.clues.length; i++) {
      if (this.state.clues.indexOf(next.clues[i]) < 0) {
        msg = '获得线索：' + getClue(next.clues[i]).name;
      }
    }
    if (msg.length === 0 && choice.addFlags !== undefined) {
      if (choice.addFlags.indexOf('zhouLied') >= 0) {
        msg = '证词更新：老周承认 22:45 提前离岗';
      } else if (choice.addFlags.indexOf('paintMatched') >= 0) {
        msg = '比对完成：蓝色颜料来自美术教室';
      } else if (choice.addFlags.indexOf('knowDismantle') >= 0) {
        msg = '已记录：摆锤需先卸下安全销才能拆走';
      }
    }
    if (choice.target === REASONING_NODE) {
      msg = '进入推理台：验证推理链并作出最终判断';
      this.currentTab = 0;
    }
    this.scroller.scrollEdge(Edge.Top);
    this.commit(next, msg);
  }

  onVerify(): void {
    const next = markVerified(this.state);
    this.verifyAttempted = true;
    this.scroller.scrollEdge(Edge.Top);
    this.commit(next, next.verified ? '推理链验证成功：四项关键证据互相印证' : '推理链尚未成立，仍缺少关键证据');
  }

  onSubmit(): void {
    if (this.selectedSuspect.length === 0) {
      promptAction.showToast({ message: '请先选择你指认的对象', duration: 1800 });
      return;
    }
    const next = submitJudgment(this.state, this.selectedSuspect);
    this.verifyAttempted = true;
    this.currentTab = 0;
    this.scroller.scrollEdge(Edge.Top);
    if (next.ending === 'A') {
      this.commit(next, '结局 A · 真相大白');
    } else {
      this.commit(next, '结局 B · 迷雾未散');
    }
  }

  onGoReasoning(): void {
    const next = goReasoning(this.state);
    this.currentTab = 0;
    this.scroller.scrollEdge(Edge.Top);
    this.commit(next, '进入推理台');
  }

  onBackToScene(): void {
    const next = backToScene(this.state);
    this.currentTab = 0;
    this.scroller.scrollEdge(Edge.Top);
    this.commit(next, '返回现场继续搜集线索');
  }

  onSceneClick(scene: SceneDef): void {
    if (this.state.ending.length > 0) {
      return;
    }
    if (!isSceneVisited(this.state, scene.id)) {
      promptAction.showToast({ message: '尚未发现前往' + scene.name + '的线索，先在当前现场寻找吧', duration: 2000 });
      return;
    }
    if (this.state.currentNode === scene.entryNode) {
      return;
    }
    const next = goToNode(this.state, scene.entryNode);
    this.scroller.scrollEdge(Edge.Top);
    this.commit(next, '前往 ' + scene.name + ' · ' + scene.subtitle);
  }

  confirmReset(): void {
    AlertDialog.show({
      title: '重新调查？',
      message: '将清空当前进度、已收集线索与结局记录，从第一现场重新开始，且无法恢复。',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: {
        value: '继续调查',
        action: () => {
        }
      },
      secondaryButton: {
        value: '清空并重开',
        fontColor: '#E0604A',
        action: () => {
          this.doReset();
        }
      }
    });
  }

  doReset(): void {
    StorageService.clear();
    const fresh = createInitialState();
    this.verifyAttempted = false;
    this.selectedSuspect = '';
    this.currentTab = 0;
    this.scroller.scrollEdge(Edge.Top);
    this.commit(fresh, '已重新立案：进度已清空');
  }

  /* ====================== 计算辅助 ====================== */

  verifyResultView(): VerifyResult {
    return verifyReasoning(this.state);
  }

  coreFoundCount(): number {
    return verifyReasoning(this.state).coreFound;
  }

  missingCoreNames(): string {
    const result = verifyReasoning(this.state);
    if (result.missingNames.length === 0) {
      return '无';
    }
    return result.missingNames.join('、');
  }

  isCurrentScene(scene: SceneDef): boolean {
    if (this.state.currentNode === REASONING_NODE) {
      return false;
    }
    return getNode(this.state.currentNode).sceneId === scene.id;
  }

  sceneProgressText(scene: SceneDef): string {
    return '线索 ' + getSceneClueCollected(this.state, scene.id) + '/' + getSceneClueTotal(scene.id);
  }

  sceneStatusText(scene: SceneDef): string {
    if (!isSceneVisited(this.state, scene.id)) {
      return '未踏足 · 待发现';
    }
    const visited = getSceneVisitedCount(this.state, scene.id);
    const total = getSceneTotalCount(scene.id);
    const clueDone = getSceneClueCollected(this.state, scene.id) >= getSceneClueTotal(scene.id);
    if (visited >= total && clueDone) {
      return '勘查完毕';
    }
    return '调查中 · 事件 ' + visited + '/' + total;
  }

  suspectDisplayName(): string {
    if (this.selectedSuspect.length === 0) {
      return '尚未指认';
    }
    return getSuspect(this.selectedSuspect).name;
  }

  /* ====================== 页面骨架 ====================== */

  build() {
    Column() {
      this.HeaderBar()
      Stack() {
        if (this.loading) {
          Column() {
            Text('正在翻阅封存的卷宗…').fontSize(13).fontColor(C_MUTED)
          }.width('100%').height('100%').justifyContent(FlexAlign.Center)
        } else if (this.currentTab === 0) {
          this.ExploreTab()
        } else if (this.currentTab === 1) {
          this.ClueTab()
        } else {
          this.DossierTab()
        }
      }.width('100%').layoutWeight(1)
      this.TabBar()
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
  }

  @Builder
  HeaderBar() {
    Column() {
      Row() {
        Text('雾隐档案')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_GOLD)
          .letterSpacing(2)
        Blank()
        Text('CASE 2026-12')
          .fontSize(10)
          .fontColor(C_MUTED)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .border({ width: 1, color: C_BORDER, radius: 10 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text('旧钟楼失窃谜案 · 校园线索推理与多结局探索')
        .fontSize(11.5)
        .fontColor(C_MUTED)
        .margin({ top: 5 })
        .width('100%')

      Row() {
        Text(getStageName(this.state))
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_BG)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .backgroundColor(C_GOLD)
          .borderRadius(4)
        Text('事件 ' + getVisitedStoryCount(this.state) + '/12')
          .fontSize(11)
          .fontColor(C_TEXT)
          .margin({ left: 10 })
        Text('线索 ' + this.state.clues.length + '/6')
          .fontSize(11)
          .fontColor(C_TEXT)
          .margin({ left: 8 })
        Blank()
        Text('推理链 ' + this.coreFoundCount() + '/4')
          .fontSize(11)
          .fontColor(C_MUTED)
      }
      .width('100%')
      .margin({ top: 10 })
      .alignItems(VerticalAlign.Center)

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(4)
          .backgroundColor('#1C2A39')
          .borderRadius(2)
        Row()
          .width(getOverallPercent(this.state) + '%')
          .height(4)
          .backgroundColor(C_GOLD)
          .borderRadius(2)
          .animation({ duration: 320, curve: Curve.EaseOut })
      }
      .width('100%')
      .height(4)
      .margin({ top: 8 })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 12 })
    .backgroundColor(C_PANEL)
    .border({ width: { bottom: 1 }, color: C_BORDER })
  }

  @Builder
  TabBar() {
    Row() {
      this.TabItem(0, '探', '现场')
      this.TabItem(1, '证', '线索板')
      this.TabItem(2, '卷', '卷宗')
    }
    .width('100%')
    .height(62)
    .backgroundColor(C_PANEL)
    .border({ width: { top: 1 }, color: C_BORDER })
  }

  @Builder
  TabItem(index: number, glyph: string, label: string) {
    Column() {
      Text(glyph)
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.currentTab === index ? C_BG : C_MUTED)
        .width(26)
        .height(26)
        .textAlign(TextAlign.Center)
        .backgroundColor(this.currentTab === index ? C_GOLD : '#1A2838')
        .borderRadius(8)
      Text(label)
        .fontSize(11)
        .fontColor(this.currentTab === index ? C_GOLD : C_MUTED)
        .margin({ top: 4 })
    }
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.switchTab(index);
    })
  }

  /* ====================== 现场探索页 ====================== */

  @Builder
  ExploreTab() {
    Scroll(this.scroller) {
      Column({ space: 12 }) {
        if (this.state.ending.length > 0) {
          this.EndingCard()
        } else if (this.state.currentNode === REASONING_NODE) {
          this.ReasoningCard()
        } else {
          this.SceneStrip()
          this.EventCard()
        }
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 12, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  SceneStrip() {
    Column({ space: 8 }) {
      Row() {
        Text('可探索场景')
          .fontSize(12)
          .fontColor(C_MUTED)
          .layoutWeight(1)
        Text('3 个场景 · 12 个事件节点')
          .fontSize(10)
          .fontColor(C_DIM)
      }
      .width('100%')

      Row({ space: 8 }) {
        ForEach(SCENES, (scene: SceneDef) => {
          Column() {
            Row() {
              Text(scene.badge)
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.isCurrentScene(scene) ? C_BG : scene.accent)
                .width(22)
                .height(22)
                .textAlign(TextAlign.Center)
                .backgroundColor(this.isCurrentScene(scene) ? scene.accent : '#1B2A3A')
                .borderRadius(6)
              Text(scene.name)
                .fontSize(11.5)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.isCurrentScene(scene) ? C_TEXT : C_MUTED)
                .margin({ left: 5 })
            }
            .alignItems(VerticalAlign.Center)

            Text(this.sceneProgressText(scene))
              .fontSize(10)
              .fontColor(C_DIM)
              .margin({ top: 6 })
              .width('100%')
            Text(this.sceneStatusText(scene))
              .fontSize(10)
              .fontColor(this.isCurrentScene(scene) ? scene.accent : C_DIM)
              .margin({ top: 2 })
              .width('100%')
          }
          .layoutWeight(1)
          .padding(9)
          .borderRadius(10)
          .backgroundColor(this.isCurrentScene(scene) ? '#1B2A3A' : C_CARD_SOFT)
          .border({ width: 1, color: this.isCurrentScene(scene) ? scene.accent : '#1E2D3D', radius: 10 })
          .alignItems(HorizontalAlign.Start)
          .onClick(() => {
            this.onSceneClick(scene);
          })
        }, (scene: SceneDef) => scene.id)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
  }

  @Builder
  EventCard() {
    Column() {
      Row() {
        Text(getNode(this.state.currentNode).place)
          .fontSize(11)
          .fontColor(C_GOLD)
          .layoutWeight(1)
        Text('EVENT ' + getNode(this.state.currentNode).id + ' · ' + getNode(this.state.currentNode).sceneId.toUpperCase())
          .fontSize(9.5)
          .fontColor(C_DIM)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(getNode(this.state.currentNode).title)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(C_TEXT)
        .margin({ top: 8 })
      Row()
        .width(34)
        .height(3)
        .backgroundColor(C_GOLD)
        .borderRadius(2)
        .margin({ top: 8, bottom: 12 })
        .alignSelf(ItemAlign.Start)

      Text(getNodeNarrative(this.state, getNode(this.state.currentNode)))
        .fontSize(14.5)
        .fontColor('#D7DEE6')
        .lineHeight(25)
        .width('100%')

      if (getNodeExtraNotes(this.state, this.state.currentNode).length > 0) {
        Column({ space: 6 }) {
          ForEach(getNodeExtraNotes(this.state, this.state.currentNode), (note: string, idx: number) => {
            Text(note)
              .fontSize(11.5)
              .fontColor('#E6C98C')
              .lineHeight(18)
              .width('100%')
          }, (note: string, idx: number) => idx + '_' + note)
        }
        .width('100%')
        .padding(10)
        .margin({ top: 12 })
        .backgroundColor('#1B2C27')
        .borderRadius(8)
        .border({ width: 1, color: '#355244', radius: 8 })
        .alignItems(HorizontalAlign.Start)
      }

      Row() {
        Text('你的选择')
          .fontSize(11)
          .fontColor(C_MUTED)
      }
      .width('100%')
      .margin({ top: 18, bottom: 8 })

      Column({ space: 9 }) {
        ForEach(getVisibleChoices(this.state, this.state.currentNode), (choice: ChoiceDef, index: number) => {
          this.ChoiceRow(choice, index)
        }, (choice: ChoiceDef) => choice.id)
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor(C_CARD)
    .borderRadius(14)
    .border({ width: 1, color: C_BORDER })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  ChoiceRow(choice: ChoiceDef, index: number) {
    Column() {
      Row() {
        Text('0' + (index + 1))
          .fontSize(10)
          .fontColor(isChoiceLocked(this.state, choice) ? C_DIM : C_GOLD)
          .width(22)
        Text(choice.text)
          .fontSize(13.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(isChoiceLocked(this.state, choice) ? C_DIM : C_TEXT)
          .layoutWeight(1)
          .lineHeight(20)
        if (isChoiceLocked(this.state, choice)) {
          Text('锁定')
            .fontSize(10)
            .fontColor('#C99A6B')
            .margin({ left: 6 })
        } else if (choice.grantClue !== undefined) {
          Text('可取证')
            .fontSize(10)
            .fontColor(C_GOLD)
            .margin({ left: 6 })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (isChoiceLocked(this.state, choice)) {
        Text('未解锁：' + getChoiceHint(choice))
          .fontSize(10.5)
          .fontColor('#B08968')
          .margin({ top: 6, left: 22 })
          .width('100%')
          .lineHeight(16)
      }
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 11, bottom: 11 })
    .borderRadius(10)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(isChoiceLocked(this.state, choice) ? '#111A24' :
      (choice.tone === 'primary' ? '#1F3142' : '#182736'))
    .border({
      width: 1,
      color: isChoiceLocked(this.state, choice) ? '#1C2A38' :
        (choice.tone === 'primary' ? '#4D6E8C' : '#2A3E52'),
      radius: 10
    })
    .onClick(() => {
      this.onChoose(choice);
    })
  }

  /* ====================== 线索板页 ====================== */

  @Builder
  ClueTab() {
    Scroll(this.scroller) {
      Column({ space: 12 }) {
        Row() {
          Text('线索板')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(C_TEXT)
          Blank()
          Text('已收集 ' + this.state.clues.length + '/6')
            .fontSize(12)
            .fontColor(C_GOLD)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .margin({ top: 4 })

        Text('标为“关键证据”的四条线索是验证推理链的必要条件；标为“待甄别”的线索需交叉比对，避免被表面痕迹误导。')
          .fontSize(11.5)
          .fontColor(C_MUTED)
          .lineHeight(18)
          .width('100%')

        Column({ space: 10 }) {
          ForEach(CLUES, (clue: ClueDef) => {
            this.ClueCard(clue)
          }, (clue: ClueDef) => clue.id)
        }
        .width('100%')

        this.ClueAdviceCard()
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 12, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  ClueCard(clue: ClueDef) {
    Column() {
      Row() {
        Text(clue.code)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_BG)
          .padding({ left: 7, right: 7, top: 3, bottom: 3 })
          .backgroundColor(hasClue(this.state, clue.id) ? (clue.core ? C_GOLD : C_BLUE) : '#33465B')
          .borderRadius(4)
        Text(clue.name)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(hasClue(this.state, clue.id) ? C_TEXT : C_DIM)
          .margin({ left: 8 })
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(clue.core ? '关键证据' : '待甄别')
          .fontSize(10)
          .fontColor(clue.core ? C_GOLD : C_BLUE)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .borderRadius(4)
          .border({ width: 1, color: clue.core ? '#6B5A36' : '#33566B' })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (hasClue(this.state, clue.id)) {
        Text(clue.summary)
          .fontSize(13)
          .fontColor('#CFD8E2')
          .lineHeight(20)
          .margin({ top: 9 })
          .width('100%')
        Text('来源：' + clue.source)
          .fontSize(10.5)
          .fontColor(C_DIM)
          .margin({ top: 8 })
          .width('100%')
        if (!clue.core && clue.excludeNote.length > 0) {
          Text('甄别：' + clue.excludeNote)
            .fontSize(10.5)
            .fontColor('#D9A76A')
            .lineHeight(16)
            .margin({ top: 6 })
            .width('100%')
        }
      } else {
        Text('尚未发现。继续勘查现场，留意与案件相关的物证或记录。')
          .fontSize(12)
          .fontColor(C_DIM)
          .lineHeight(18)
          .margin({ top: 8 })
          .width('100%')
      }
    }
    .width('100%')
    .padding(13)
    .backgroundColor(hasClue(this.state, clue.id) ? C_CARD : C_CARD_SOFT)
    .borderRadius(12)
    .alignItems(HorizontalAlign.Start)
    .border({
      width: 1,
      color: hasClue(this.state, clue.id) ? (clue.core ? '#5C4B2C' : C_BORDER) : '#1B2836'
    })
    .opacity(hasClue(this.state, clue.id) ? 1 : 0.82)
    .animation({ duration: 260, curve: Curve.EaseOut })
  }

  @Builder
  ClueAdviceCard() {
    Column() {
      Text('推理链提示')
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(C_TEXT)
        .width('100%')
      if (this.coreFoundCount() < 4) {
        Text('尚缺关键证据：' + this.missingCoreNames())
          .fontSize(12)
          .fontColor('#E0B079')
          .lineHeight(19)
          .margin({ top: 6 })
          .width('100%')
      } else {
        Text('四项关键证据已全部掌握：断钥匙 KZ-07、涂改借阅单、零点录音带、钥匙移交簿。')
          .fontSize(12)
          .fontColor(C_GREEN)
          .lineHeight(19)
          .margin({ top: 6 })
          .width('100%')
        if (this.state.verified) {
          Text('推理链已验证成立，可以前往推理台作出最终判断。')
            .fontSize(12)
            .fontColor(C_GREEN)
            .lineHeight(19)
            .margin({ top: 4 })
            .width('100%')
        } else {
          Text('前往推理台验证推理链，再决定是否提交最终判断。')
            .fontSize(12)
            .fontColor(C_MUTED)
            .lineHeight(19)
            .margin({ top: 4 })
            .width('100%')
        }
      }
      Button('前往推理台 · 验证并判断 →')
        .fontSize(13)
        .fontColor(C_BG)
        .backgroundColor(C_GOLD)
        .height(40)
        .width('100%')
        .margin({ top: 12 })
        .onClick(() => {
          this.onGoReasoning();
        })
    }
    .width('100%')
    .padding(14)
    .backgroundColor(C_CARD)
    .borderRadius(12)
    .border({ width: 1, color: C_BORDER })
    .alignItems(HorizontalAlign.Start)
  }

  /* ====================== 推理台（验证 + 最终判断） ====================== */

  @Builder
  ReasoningCard() {
    Column({ space: 12 }) {
      Column() {
        Row() {
          Text('推理台')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(C_TEXT)
            .layoutWeight(1)
          Text(getStageName(this.state))
            .fontSize(11)
            .fontColor(C_GOLD)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        Text('验证推理条件、串起证据链，然后作出最终判断。')
          .fontSize(11.5)
          .fontColor(C_MUTED)
          .margin({ top: 4 })
          .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor('#162230')
      .borderRadius(14)
      .border({ width: 1, color: C_BORDER })
      .alignItems(HorizontalAlign.Start)

      // 第一步：验证推理条件
      Column() {
        Row() {
          Text('①')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(C_GOLD)
          Text('验证推理链')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_TEXT)
            .margin({ left: 6 })
          Blank()
          Text('关键证据 ' + this.verifyResultView().coreFound + '/' + this.verifyResultView().coreTotal)
            .fontSize(11)
            .fontColor(this.verifyResultView().ok ? C_GREEN : C_MUTED)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Column({ space: 9 }) {
          ForEach(CORE_CLUE_IDS, (clueId: string) => {
            Row() {
              Text(hasClue(this.state, clueId) ? '已掌握' : '缺失')
                .fontSize(9.5)
                .fontColor(hasClue(this.state, clueId) ? C_GREEN : '#C28B6B')
                .width(42)
                .textAlign(TextAlign.Center)
                .padding({ top: 3, bottom: 3 })
                .borderRadius(4)
                .backgroundColor(hasClue(this.state, clueId) ? '#17352A' : '#33231F')
              Column() {
                Text(getClue(clueId).name)
                  .fontSize(12.5)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(hasClue(this.state, clueId) ? C_TEXT : C_DIM)
                  .width('100%')
                Text(getClue(clueId).summary)
                  .fontSize(10.5)
                  .fontColor(hasClue(this.state, clueId) ? C_MUTED : C_DIM)
                  .lineHeight(15)
                  .margin({ top: 2 })
                  .width('100%')
              }
              .margin({ left: 8 })
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .alignItems(VerticalAlign.Top)
            .opacity(hasClue(this.state, clueId) ? 1 : 0.62)
          }, (clueId: string) => clueId)
        }
        .width('100%')
        .margin({ top: 12 })

        Button(this.state.verified ? '推理链已验证（可重新验证）' : '验证推理链')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.state.verified ? C_GREEN : C_BG)
          .backgroundColor(this.state.verified ? '#17352A' : C_GOLD)
          .border({ width: 1, color: this.state.verified ? '#2F6B52' : C_GOLD, radius: 20 })
          .height(40)
          .width('100%')
          .margin({ top: 14 })
          .onClick(() => {
            this.onVerify();
          })
      }
      .width('100%')
      .padding(14)
      .backgroundColor(C_CARD)
      .borderRadius(14)
      .border({ width: 1, color: C_BORDER })
      .alignItems(HorizontalAlign.Start)

      if (this.state.verified || this.verifyAttempted) {
        Column() {
          Text(this.verifyResultView().ok ? '推理链成立 · 四项关键证据互相印证' :
            '推理链尚未成立 · 还缺 ' + this.verifyResultView().missingIds.length + ' 项关键证据')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.verifyResultView().ok ? C_GREEN : '#E0A97B')
            .width('100%')
          if (!this.verifyResultView().ok) {
            Text('缺失：' + this.verifyResultView().missingNames.join('、'))
              .fontSize(11.5)
              .fontColor('#E0A97B')
              .lineHeight(18)
              .margin({ top: 5 })
              .width('100%')
          }
          Column({ space: 5 }) {
            ForEach(this.verifyResultView().notes, (note: string, idx: number) => {
              Text('· ' + note)
                .fontSize(11)
                .fontColor('#B9C7D6')
                .lineHeight(17)
                .width('100%')
            }, (note: string, idx: number) => idx + '_' + note)
          }
          .width('100%')
          .margin({ top: 8 })
        }
        .width('100%')
        .padding(13)
        .backgroundColor(this.verifyResultView().ok ? '#13251F' : '#241E19')
        .borderRadius(12)
        .border({ width: 1, color: this.verifyResultView().ok ? '#2F5A49' : '#4A3A2C' })
        .alignItems(HorizontalAlign.Start)
      }

      // 第二步：最终判断
      Column() {
        Row() {
          Text('②')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(C_GOLD)
          Text('最终判断')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_TEXT)
            .margin({ left: 6 })
          Blank()
          Text('谁拿走了青铜摆锤？')
            .fontSize(10.5)
            .fontColor(C_MUTED)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Column({ space: 8 }) {
          ForEach(SUSPECTS, (suspect: SuspectDef) => {
            this.SuspectOption(suspect)
          }, (suspect: SuspectDef) => suspect.id)
        }
        .width('100%')
        .margin({ top: 12 })

        if (this.selectedSuspect.length > 0 && !this.state.verified) {
          Text('提示：当前推理链尚未验证成立，贸然提交可能让真凶脱身（进入结局 B）。')
            .fontSize(10.5)
            .fontColor('#E0A97B')
            .lineHeight(16)
            .margin({ top: 10 })
            .width('100%')
        }

        Button('提交最终判断')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .backgroundColor('#B5483A')
          .height(44)
          .width('100%')
          .margin({ top: 14 })
          .onClick(() => {
            this.onSubmit();
          })
        Button('返回现场继续搜集线索')
          .fontSize(12.5)
          .fontColor(C_MUTED)
          .backgroundColor('transparent')
          .height(36)
          .width('100%')
          .margin({ top: 4 })
          .onClick(() => {
            this.onBackToScene();
          })
      }
      .width('100%')
      .padding(14)
      .backgroundColor(C_CARD)
      .borderRadius(14)
      .border({ width: 1, color: C_BORDER })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
  }

  @Builder
  SuspectOption(suspect: SuspectDef) {
    Row() {
      Row() {
        if (this.selectedSuspect === suspect.id) {
          Row()
            .width(8)
            .height(8)
            .backgroundColor(C_GOLD)
            .borderRadius(4)
        }
      }
      .width(18)
      .height(18)
      .justifyContent(FlexAlign.Center)
      .borderRadius(9)
      .border({ width: 1, color: this.selectedSuspect === suspect.id ? C_GOLD : '#4A6178' })

      Column() {
        Row() {
          Text(suspect.name)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.selectedSuspect === suspect.id ? C_TEXT : '#D2DAE4')
          Text(suspect.role)
            .fontSize(10.5)
            .fontColor(C_MUTED)
            .margin({ left: 6, top: 2 })
        }
        .alignItems(VerticalAlign.Center)

        Text(getSuspectNotes(this.state, suspect.id).join('\n'))
          .fontSize(10.5)
          .fontColor('#9CB0C4')
          .lineHeight(15)
          .margin({ top: 4 })
          .width('100%')
      }
      .margin({ left: 10 })
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(10)
    .borderRadius(10)
    .backgroundColor(this.selectedSuspect === suspect.id ? '#1E2F40' : '#15212E')
    .border({ width: 1, color: this.selectedSuspect === suspect.id ? C_GOLD : '#223445', radius: 10 })
    .onClick(() => {
      this.selectedSuspect = suspect.id;
    })
  }

  /* ====================== 结局卡片 ====================== */

  @Builder
  EndingCard() {
    Column() {
      Row() {
        Text(getEnding(this.state.ending).label)
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_BG)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .backgroundColor(getEnding(this.state.ending).accent)
          .borderRadius(4)
        Blank()
        Text('案件归档')
          .fontSize(10.5)
          .fontColor(C_DIM)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(getEnding(this.state.ending).title)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(getEnding(this.state.ending).accent)
        .margin({ top: 12 })
        .width('100%')
      Text(getEnding(this.state.ending).tagline)
        .fontSize(12)
        .fontColor(C_MUTED)
        .margin({ top: 4 })
        .width('100%')

      Row()
        .width(36)
        .height(3)
        .backgroundColor(getEnding(this.state.ending).accent)
        .borderRadius(2)
        .margin({ top: 12, bottom: 12 })
        .alignSelf(ItemAlign.Start)

      Column({ space: 10 }) {
        ForEach(buildEndingParagraphs(this.state), (para: string, idx: number) => {
          Text(para)
            .fontSize(14)
            .fontColor('#D8E0E8')
            .lineHeight(24)
            .width('100%')
        }, (para: string, idx: number) => idx + '_' + para)
      }
      .width('100%')

      Column({ space: 5 }) {
        Text(getEndingStateNote(this.state))
          .fontSize(11.5)
          .fontColor(C_GOLD)
          .lineHeight(17)
          .width('100%')
        Text('事件节点 ' + getVisitedStoryCount(this.state) + '/12 · 线索 ' + this.state.clues.length +
          '/6 · 已于 ' + formatClock(this.state.savedAt) + ' 自动归档')
          .fontSize(10.5)
          .fontColor(C_MUTED)
          .lineHeight(16)
          .width('100%')
      }
      .width('100%')
      .padding(11)
      .margin({ top: 16 })
      .backgroundColor('#152230')
      .borderRadius(10)
      .border({ width: 1, color: C_BORDER })
      .alignItems(HorizontalAlign.Start)

      Row({ space: 10 }) {
        Button('重新调查')
          .fontSize(13)
          .fontColor(C_BG)
          .backgroundColor(C_GOLD)
          .height(40)
          .layoutWeight(1)
          .onClick(() => {
            this.confirmReset();
          })
        Button('查看卷宗')
          .fontSize(13)
          .fontColor(C_TEXT)
          .backgroundColor('#1D2C3C')
          .height(40)
          .layoutWeight(1)
          .onClick(() => {
            this.switchTab(2);
          })
      }
      .width('100%')
      .margin({ top: 16 })
    }
    .width('100%')
    .padding(18)
    .backgroundColor(C_CARD)
    .borderRadius(16)
    .border({ width: 1, color: getEnding(this.state.ending).accent })
    .alignItems(HorizontalAlign.Start)
  }

  /* ====================== 卷宗页（存档 / 人物 / 记录） ====================== */

  @Builder
  DossierTab() {
    Scroll(this.scroller) {
      Column({ space: 12 }) {
        Row() {
          Text('卷宗')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(C_TEXT)
            .layoutWeight(1)
          Text('个人调查档案')
            .fontSize(10.5)
            .fontColor(C_DIM)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .margin({ top: 4 })

        Column() {
          Text('案件概览')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_GOLD)
            .margin({ bottom: 8 })
            .width('100%')
          this.DossierRow('案卷编号', 'CASE-2026-12')
          this.DossierRow('案件名称', '旧钟楼青铜摆锤失窃案')
          this.DossierRow('当前阶段', getStageName(this.state))
          this.DossierRow('调查进度', '事件 ' + getVisitedStoryCount(this.state) + '/12 · 线索 ' + this.state.clues.length + '/6')
          this.DossierRow('推理状态', this.state.verified ? '推理链已成立' : '关键证据 ' + this.coreFoundCount() + '/4')
          this.DossierRow('指认对象', this.suspectDisplayName())
          this.DossierRow('结案状态', this.state.ending.length > 0 ? getEnding(this.state.ending).title : '尚未结案')
        }
        .width('100%')
        .padding(14)
        .backgroundColor(C_CARD)
        .borderRadius(14)
        .border({ width: 1, color: C_BORDER })
        .alignItems(HorizontalAlign.Start)

        Column({ space: 9 }) {
          Text('人物速写（随证词更新）')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_GOLD)
            .width('100%')
          ForEach(SUSPECTS, (suspect: SuspectDef) => {
            Column() {
              Row() {
                Text(suspect.name)
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(C_TEXT)
                Text(suspect.role)
                  .fontSize(10.5)
                  .fontColor(C_MUTED)
                  .margin({ left: 6, top: 2 })
              }
              .alignItems(VerticalAlign.Center)
              Text(suspect.profile)
                .fontSize(11.5)
                .fontColor('#B4C4D4')
                .lineHeight(18)
                .margin({ top: 4 })
                .width('100%')
              Text('调查备注：' + getSuspectNotes(this.state, suspect.id).join(' '))
                .fontSize(11)
                .fontColor('#D9B977')
                .lineHeight(17)
                .margin({ top: 5 })
                .width('100%')
            }
            .width('100%')
            .padding(11)
            .backgroundColor('#15212E')
            .borderRadius(10)
            .border({ width: 1, color: '#223445' })
            .alignItems(HorizontalAlign.Start)
          }, (suspect: SuspectDef) => suspect.id)
        }
        .width('100%')
        .padding(14)
        .backgroundColor(C_CARD)
        .borderRadius(14)
        .border({ width: 1, color: C_BORDER })
        .alignItems(HorizontalAlign.Start)

        Column() {
          Row() {
            Text('已踏足的事件节点')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_GOLD)
              .layoutWeight(1)
            Text(getVisitedStoryCount(this.state) + '/12')
              .fontSize(11)
              .fontColor(C_MUTED)
          }
          .width('100%')
          .margin({ bottom: 8 })

          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(getVisitedNodeIds(this.state), (nodeId: string) => {
              Row() {
                Text(nodeId)
                  .fontSize(10)
                  .fontColor(C_GOLD)
                Text(getNode(nodeId).title)
                  .fontSize(10.5)
                  .fontColor('#C7D3DF')
                  .margin({ left: 4 })
              }
              .padding({ left: 7, right: 7, top: 5, bottom: 5 })
              .margin({ right: 6, bottom: 6 })
              .backgroundColor('#16242F')
              .borderRadius(6)
              .border({ width: 1, color: '#26394B' })
            }, (nodeId: string) => nodeId)
          }
          .width('100%')
        }
        .width('100%')
        .padding(14)
        .backgroundColor(C_CARD)
        .borderRadius(14)
        .border({ width: 1, color: C_BORDER })
        .alignItems(HorizontalAlign.Start)

        Column() {
          Text('存档与恢复')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_GOLD)
            .width('100%')
          Text('存储方式：Preferences 轻量级存储（mist_archive_store / game_save_v1）')
            .fontSize(11.5)
            .fontColor('#B9C7D6')
            .lineHeight(18)
            .margin({ top: 6 })
            .width('100%')
          Text('最近存档：' + this.lastSavedText + ' · 累计写入 ' + this.state.saveCount + ' 次')
            .fontSize(11.5)
            .fontColor(C_GOLD)
            .lineHeight(18)
            .margin({ top: 5 })
            .width('100%')
          Text('每次选择、验证推理链、提交判断与重新调查后都会自动保存。结束应用进程后重新打开，将从上次所在的事件节点、已收集线索与判断进度继续调查。')
            .fontSize(11)
            .fontColor(C_MUTED)
            .lineHeight(17)
            .margin({ top: 5 })
            .width('100%')
          if (!StorageService.isReady()) {
            Text('警告：' + StorageService.getLastError())
              .fontSize(11)
              .fontColor('#E0604A')
              .margin({ top: 5 })
              .width('100%')
          }
          Button('重新调查（清空存档）')
            .fontSize(13)
            .fontColor('#E08A6E')
            .backgroundColor('transparent')
            .border({ width: 1, color: '#7A4038', radius: 20 })
            .height(40)
            .width('100%')
            .margin({ top: 12 })
            .onClick(() => {
              this.confirmReset();
            })
        }
        .width('100%')
        .padding(14)
        .backgroundColor(C_CARD)
        .borderRadius(14)
        .border({ width: 1, color: C_BORDER })
        .alignItems(HorizontalAlign.Start)

        Text('玩法：在“现场”探索三个场景、收集六条线索并作出选择；在“线索板”查看已获得证据；关键证据齐全后前往“推理台”验证推理链并指认嫌疑人。不同的证据完整度与指认对象会进入不同结局。')
          .fontSize(10.5)
          .fontColor(C_DIM)
          .lineHeight(16)
          .width('100%')
          .padding({ left: 2, right: 2 })
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 12, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  DossierRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(11.5)
        .fontColor(C_MUTED)
        .width(68)
      Text(value)
        .fontSize(12)
        .fontColor(C_TEXT)
        .layoutWeight(1)
        .lineHeight(18)
    }
    .width('100%')
    .padding({ top: 4, bottom: 4 })
    .alignItems(VerticalAlign.Top)
  }
}
