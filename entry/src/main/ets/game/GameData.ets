import { ClueDef, SceneDef, EventNodeDef, SuspectDef, EndingDef } from './GameTypes';

/** 推理链关键证据（顺序即展示顺序） */
export const CORE_CLUE_IDS: string[] = ['C1', 'C3', 'C4', 'C6'];

/** 三个可探索场景 */
export const SCENES: SceneDef[] = [
  {
    id: 'tower',
    name: '旧钟楼',
    subtitle: '案发现场 · 百年机械钟',
    badge: '钟',
    accent: '#D7B46A',
    entryNode: 'E01'
  },
  {
    id: 'library',
    name: '校史图书馆',
    subtitle: '借阅与钥匙档案',
    badge: '书',
    accent: '#78B0C9',
    entryNode: 'E05'
  },
  {
    id: 'arts',
    name: '艺术楼',
    subtitle: '广播站与美术教室',
    badge: '艺',
    accent: '#B48ED9',
    entryNode: 'E09'
  }
];

/** 六条可查阅线索 */
export const CLUES: ClueDef[] = [
  {
    id: 'C1',
    code: '物证 01',
    name: '断在锁孔的钥匙',
    summary: '半截折断的铜钥匙，断口很新；柄上压着编号 KZ-07 与“广播站”三个小字。',
    source: '钟楼值班室抽屉',
    core: true,
    sceneId: 'tower',
    excludeNote: ''
  },
  {
    id: 'C2',
    code: '物证 02',
    name: '松节油蓝抹布',
    summary: '蘸着松节油的抹布，群青颜料与窗台鞋印颜色一致；但抹布干硬，水渍是傍晚留下的。',
    source: '艺术楼美术教室画架旁',
    core: false,
    sceneId: 'arts',
    excludeNote: '抹布已干硬，水渍是傍晚留下的，与案发时段不符，不能指向林晚。'
  },
  {
    id: 'C3',
    code: '书证 03',
    name: '被涂改的借阅单',
    summary: '《钟楼机械结构图》的借阅人被墨水涂改，透光辨认出“陈默”，日期为昨天下午。',
    source: '校史图书馆借阅台',
    core: true,
    sceneId: 'library',
    excludeNote: ''
  },
  {
    id: 'C4',
    code: '物证 04',
    name: '零点钟声录音带',
    summary: '磁带标签“00:05 钟声垫片”，录着钟楼钟声并循环播放三分钟，伪造出钟仍正常的假象。',
    source: '艺术楼广播站调音台',
    core: true,
    sceneId: 'arts',
    excludeNote: ''
  },
  {
    id: 'C5',
    code: '痕迹 05',
    name: '窗台的蓝色鞋印',
    summary: '钟楼二楼窗台边缘的 41 码蓝色鞋印，颜料未干时踩上，正下方是通往艺术楼的连廊。',
    source: '钟楼二楼窗台',
    core: false,
    sceneId: 'tower',
    excludeNote: '蓝色颜料来自美术教室的《雾中的钟楼》画板，是林晚傍晚进出时沾上的。'
  },
  {
    id: 'C6',
    code: '书证 06',
    name: '钥匙移交簿',
    summary: '《值班钥匙移交簿》KZ-07 一栏：上周五由广播站陈默签收借出，归还栏空白。',
    source: '校史图书馆档案柜',
    core: true,
    sceneId: 'library',
    excludeNote: ''
  }
];

/** 三位嫌疑人 */
export const SUSPECTS: SuspectDef[] = [
  {
    id: 'zhou',
    name: '老周',
    role: '钟楼值班员',
    profile: '在钟楼守了十二年夜班，对每一声钟响都了如指掌，昨晚负责锁门。'
  },
  {
    id: 'lin',
    name: '林晚',
    role: '美术生',
    profile: '校庆海报主笔，昨晚独自在美术教室画《雾中的钟楼》，收工很晚。'
  },
  {
    id: 'chen',
    name: '陈默',
    role: '广播站播音员',
    profile: '负责校庆钟声直播，最近总向人打听钟楼机械钟的结构。'
  }
];

/** 十二个事件节点，分属三个场景 */
export const NODES: EventNodeDef[] = [
  // ================= 旧钟楼 =================
  {
    id: 'E01',
    sceneId: 'tower',
    title: '封锁线前的值班员',
    place: '旧钟楼 · 一层门厅',
    narrative: '校庆前夜，钟楼机械钟的百年青铜摆锤失窃。值班员老周守在封锁线前，反复搓着手：“昨晚一切正常，钟声一直响到天亮。”\n\n你亮出学生会的调查委托，决定从现场开始查起。',
    choices: [
      { id: 'E01_1', text: '询问老周昨晚的值班经过', target: 'E02' },
      { id: 'E01_2', text: '先绕到钟楼侧面查看现场', target: 'E03' },
      { id: 'E01_3', text: '直接去校史图书馆查档案', target: 'E05' }
    ]
  },
  {
    id: 'E02',
    sceneId: 'tower',
    title: '老周的夜班记录',
    place: '旧钟楼 · 一层门厅',
    narrative: '老周把夜班记录本递过来：22:40 之后夜巡签字栏全是空白。他眼神躲闪：“后面……后面我一直在岗，只是忘了签。”',
    choices: [
      {
        id: 'E02_1',
        text: '追问空白签字，让老周说实话',
        target: 'E04',
        addFlags: ['zhouLied'],
        tone: 'primary'
      },
      { id: 'E02_2', text: '让老周打开值班室，查看现场物品', target: 'E04' },
      { id: 'E02_3', text: '回到楼外，查看二楼窗台', target: 'E03' }
    ]
  },
  {
    id: 'E03',
    sceneId: 'tower',
    title: '二楼窗台的痕迹',
    place: '旧钟楼 · 侧外墙',
    narrative: '你绕到钟楼侧面，二楼窗台边缘蹭着一枚蓝色鞋印，窗闩从里面被打开过。窗台正下方，正是通往艺术楼的连廊。',
    choices: [
      {
        id: 'E03_1',
        text: '采集蓝色鞋印样本，再进值班室',
        target: 'E04',
        grantClue: 'C5',
        tone: 'primary'
      },
      { id: 'E03_2', text: '不碰痕迹，先向老周了解情况', target: 'E02' },
      { id: 'E03_3', text: '前往校史图书馆查钥匙档案', target: 'E05' }
    ]
  },
  {
    id: 'E04',
    sceneId: 'tower',
    title: '值班室抽屉里的断钥匙',
    place: '旧钟楼 · 值班室',
    narrative: '值班室的旧木桌抽屉没有上锁。角落里躺着半截折断的铜钥匙，断口很新；钥匙柄上压着编号 KZ-07，旁边还有“广播站”三个小字。老周摇头：“这不是钟楼的钥匙，我从没见过。”',
    choices: [
      { id: 'E04_1', text: '把断钥匙装进证物袋', target: 'E04', grantClue: 'C1', hideIfClue: 'C1', tone: 'primary' },
      { id: 'E04_2', text: '去校史图书馆核对借阅与钥匙记录', target: 'E05' },
      { id: 'E04_3', text: '去艺术楼广播站看看', target: 'E09' },
      { id: 'E04_4', text: '回到楼外窗台', target: 'E03' }
    ]
  },
  // ================= 校史图书馆 =================
  {
    id: 'E05',
    sceneId: 'library',
    title: '阅览室管理员的提醒',
    place: '校史图书馆 · 阅览室',
    narrative: '校史阅览室里，管理员推了推眼镜：“昨晚闭馆前，只有广播站的陈默来翻过资料。他借走一本《钟楼机械结构图》，登记得急急忙忙的。”',
    choices: [
      { id: 'E05_1', text: '翻查借阅登记单', target: 'E06' },
      {
        id: 'E05_2',
        text: '请管理员打开档案柜，调取钥匙移交簿',
        target: 'E07',
        requiresClue: 'C1',
        hint: '需要先在钟楼找到钥匙编号，才能调出对应档案'
      },
      { id: 'E05_3', text: '顺便看看校史馆失窃清单', target: 'E08' },
      { id: 'E05_4', text: '去艺术楼广播站', target: 'E09' }
    ]
  },
  {
    id: 'E06',
    sceneId: 'library',
    title: '被涂改的借阅单',
    place: '校史图书馆 · 借阅台',
    narrative: '《钟楼机械结构图》的借阅人一栏被墨水涂改过。你把纸举到灯下——涂改层下面透出两个字：陈默。借阅日期正是昨天下午。',
    choices: [
      { id: 'E06_1', text: '把借阅单收入证物袋', target: 'E06', grantClue: 'C3', hideIfClue: 'C3', tone: 'primary' },
      {
        id: 'E06_2',
        text: '拿 KZ-07 的断钥匙编号调取钥匙移交簿',
        target: 'E07',
        requiresClue: 'C1',
        hint: '还没有可用于调档的钥匙编号，先回钟楼现场找找'
      },
      { id: 'E06_3', text: '去查看校史馆失窃清单', target: 'E08' },
      { id: 'E06_4', text: '去艺术楼广播站', target: 'E09' }
    ]
  },
  {
    id: 'E07',
    sceneId: 'library',
    title: '钥匙移交簿',
    place: '校史图书馆 · 档案柜',
    narrative: '蓝布封皮的《值班钥匙移交簿》上，KZ-07 一栏写得清楚：上周五，广播站备用钥匙 KZ-07 由陈默签收借出，归还栏空白。管理员倒吸一口凉气：“他借走的是钟楼侧门的钥匙。”',
    choices: [
      { id: 'E07_1', text: '复印移交记录作为证据', target: 'E07', grantClue: 'C6', hideIfClue: 'C6', tone: 'primary' },
      { id: 'E07_2', text: '去问管理员失窃清单', target: 'E08' },
      { id: 'E07_3', text: '去艺术楼广播站核实', target: 'E09' },
      { id: 'E07_4', text: '回钟楼值班室', target: 'E04' }
    ]
  },
  {
    id: 'E08',
    sceneId: 'library',
    title: '校史馆的失窃清单',
    place: '校史图书馆 · 校史陈列角',
    narrative: '失窃清单上只有一件物品：钟楼机械钟的青铜摆锤，重 6.8 公斤。展柜与侧门都没有撬痕；备注写着“拆卸需先卸下安全销，非专业人员难以在不触发报时装置的情况下完成”。',
    choices: [
      {
        id: 'E08_1',
        text: '拍下清单与机械钟拆卸说明',
        target: 'E08',
        addFlags: ['knowDismantle'],
        hideIfFlag: 'knowDismantle',
        tone: 'primary'
      },
      { id: 'E08_2', text: '去借阅台核对借阅单', target: 'E06' },
      { id: 'E08_3', text: '去艺术楼广播站', target: 'E09' },
      { id: 'E08_4', text: '回钟楼值班室', target: 'E04' }
    ]
  },
  // ================= 艺术楼 =================
  {
    id: 'E09',
    sceneId: 'arts',
    title: '零点的钟声录音',
    place: '艺术楼 · 广播站',
    narrative: '广播站没有锁门。调音台上摆着一盘磁带，标签写着“00:05 钟声垫片”；值班日志上昨晚的签名是陈默。磁带里录的正是钟楼的钟声——循环播放了整整三分钟。',
    choices: [
      { id: 'E09_1', text: '带走磁带作为证据', target: 'E09', grantClue: 'C4', hideIfClue: 'C4', tone: 'primary' },
      { id: 'E09_2', text: '查看美术教室里的画板', target: 'E10' },
      {
        id: 'E09_3',
        text: '检查走廊窗边画架上的抹布',
        target: 'E11',
        requiresClue: 'C5',
        hint: '先去钟楼二楼窗台采集蓝色鞋印，才能比对这里的颜料'
      },
      { id: 'E09_4', text: '找正在洗画具的美术生聊聊', target: 'E12' }
    ]
  },
  {
    id: 'E10',
    sceneId: 'arts',
    title: '林晚的画板',
    place: '艺术楼 · 美术教室',
    narrative: '美术教室后排的画架上，一幅未完成的《雾中的钟楼》铺着大片群青色。颜料还没干透，画板下的旧报纸上蹭着几枚同样颜色的鞋印——和钟楼窗台那枚很像。',
    choices: [
      {
        id: 'E10_1',
        text: '比对画板与鞋印的颜色',
        target: 'E10',
        requiresClue: 'C5',
        hint: '还没有窗台鞋印样本，无法比对',
        addFlags: ['paintMatched'],
        hideIfFlag: 'paintMatched',
        tone: 'primary'
      },
      { id: 'E10_2', text: '查看画架旁的抹布', target: 'E11' },
      { id: 'E10_3', text: '找林晚聊聊', target: 'E12' },
      { id: 'E10_4', text: '去广播站', target: 'E09' }
    ]
  },
  {
    id: 'E11',
    sceneId: 'arts',
    title: '松节油与蓝抹布',
    place: '艺术楼 · 美术教室',
    narrative: '画架旁的抹布蘸着松节油，上面的群青颜料与窗台鞋印颜色几乎一致。可抹布已经干硬，边缘还留着昨天傍晚的水渍——它不是昨晚留下的。',
    choices: [
      { id: 'E11_1', text: '将抹布与鞋印一并记录', target: 'E11', grantClue: 'C2', hideIfClue: 'C2', tone: 'primary' },
      { id: 'E11_2', text: '找林晚仔细聊聊', target: 'E12' },
      { id: 'E11_3', text: '去广播站看看', target: 'E09' },
      { id: 'E11_4', text: '回美术教室看画板', target: 'E10' }
    ]
  },
  {
    id: 'E12',
    sceneId: 'arts',
    title: '林晚的证词',
    place: '艺术楼 · 走廊',
    narrative: '林晚把画笔一支支洗净，语气平淡：“我昨晚一直在美术教室准备校庆海报，快十二点才回宿舍。”她似乎还知道些什么，却不肯多说。',
    choices: [
      { id: 'E12_1', text: '整理线索，前往推理台', target: 'REASONING', tone: 'primary' },
      { id: 'E12_2', text: '还有现场没查完，回广播站继续调查', target: 'E09' },
      { id: 'E12_3', text: '去校史图书馆补查档案', target: 'E05' }
    ]
  }
];

/** 林晚在拿到蓝抹布后的追加证词 */
export const LIN_TESTIMONY_WITH_RAG: string = '你把干硬的蓝抹布放到林晚面前。她愣了一下，随即开口：“这是昨天傍晚留下的。昨晚快十二点我去倒洗笔水，看见陈默抱着一卷广播线，从钟楼侧门匆匆出来，还回头看了一眼钟楼。”';

/** 两种结局定义 */
export const ENDINGS: EndingDef[] = [
  {
    id: 'A',
    label: '结局 A',
    title: '真相大白 · 钟声重现',
    tagline: '真凶落网，雾散了',
    accent: '#6FCF97'
  },
  {
    id: 'B',
    label: '结局 B',
    title: '迷雾未散 · 钟声远去',
    tagline: '证据不足或指认错误，悬案未结',
    accent: '#E08A6E'
  }
];
