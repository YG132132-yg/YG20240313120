/**
 * 《雾港灯塔》剧情数据。
 * 节点、选项、条件与效果均为结构化数据：新增剧情只需修改本文件，
 * 不需要改动引擎与界面。条件支持道具、标志位、属性阈值以及 all/any 组合。
 */
import { Condition, StoryGraph } from '../model/StoryTypes';

function hasItem(key: string): Condition {
  return { op: 'hasItem', key };
}

function noItem(key: string): Condition {
  return { op: 'noItem', key };
}

function hasFlag(key: string): Condition {
  return { op: 'hasFlag', key };
}

function statGte(key: string, value: number): Condition {
  return { op: 'gte', key, value };
}

function allOf(...conditions: Condition[]): Condition {
  return { op: 'eq', all: conditions };
}

function anyOf(...conditions: Condition[]): Condition {
  return { op: 'eq', any: conditions };
}

export const STORY_GRAPH: StoryGraph = {
  startId: 'start',
  nodes: [
    {
      id: 'start',
      chapter: '第一章 · 雨夜码头',
      title: '熄灭的灯塔',
      paragraphs: [
        '暴雨把雾港撕成一片灰白。你按照旧信上的地址赶到码头时，海面上只有浪涛声，远处灯塔的旋转灯已经熄灭了整整一夜。',
        '一个穿雨衣的老渔民被倾倒的货箱压在码头边，他抬头望向灯塔，声音被风切碎：“灯不亮，今晚的渔船会触礁……求你，帮帮我。”'
      ],
      choices: [
        {
          id: 'help_cargo',
          text: '直接搬开货箱救人',
          next: 'dock_help',
          effects: [
            { type: 'stat', key: 'health', delta: -10 },
            { type: 'stat', key: 'courage', delta: 5 },
            { type: 'log', text: '你顶着暴雨搬开货箱，手臂被铁锈划出一道口子。' }
          ]
        },
        {
          id: 'use_pulley',
          text: '利用码头滑轮组省力施救',
          next: 'dock_think',
          effects: [
            { type: 'stat', key: 'wisdom', delta: 8 },
            { type: 'log', text: '你检查钢缆和滑轮，用最小的力气把货箱吊到一旁。' }
          ]
        }
      ]
    },

    {
      id: 'dock_help',
      chapter: '第一章 · 雨夜码头',
      title: '老陈的谢礼',
      paragraphs: [
        '老陈获救后缓过一口气，把一盒防水火柴和一把铜钥匙塞进你手里。',
        '“灯塔的铁门一直锁着，钥匙是我儿子留下的。塔顶的灯器坏了，地下室或许还有备件。”他指着悬崖上的灯塔。'
      ],
      choices: [
        {
          id: 'go_tower',
          text: '接过火柴和铜钥匙，走向灯塔',
          next: 'tower_door',
          effects: [
            { type: 'itemAdd', key: 'matches' },
            { type: 'itemAdd', key: 'copperKey' },
            { type: 'flag', key: 'helpedFisher', value: true },
            { type: 'log', text: '获得道具：防水火柴、铜钥匙。老陈对你更加信任。' }
          ]
        }
      ]
    },

    {
      id: 'dock_think',
      chapter: '第一章 · 雨夜码头',
      title: '旧日记与铜钥匙',
      paragraphs: [
        '滑轮组吱呀转动，货箱被稳稳吊起。老陈没有受太重的伤，他从怀里掏出一本被海水浸过的航海日记，又递来铜钥匙。',
        '“我儿子最后一页写着灯塔应急电码，你拿着。万一灯修不好，也许还能发出别的信号。”'
      ],
      choices: [
        {
          id: 'go_tower',
          text: '收下旧日记和铜钥匙，走向灯塔',
          next: 'tower_door',
          effects: [
            { type: 'itemAdd', key: 'oldDiary' },
            { type: 'itemAdd', key: 'copperKey' },
            { type: 'flag', key: 'cleverFisher', value: true },
            { type: 'log', text: '获得道具：旧航海日记、铜钥匙。' }
          ]
        }
      ]
    },

    {
      id: 'tower_door',
      chapter: '第二章 · 灯塔之门',
      title: '生锈的铁门',
      paragraphs: [
        '灯塔底部的铁门被海水泡得发胀，门缝里渗出阴冷的潮气。门上的铜锁已经氧化，但锁孔看起来还能转动。'
      ],
      choices: [
        {
          id: 'use_key',
          text: '用铜钥匙打开铁门',
          next: 'stair',
          conditions: [hasItem('copperKey')],
          lockedText: '需要铜钥匙：也许该先帮助码头上的老渔民。',
          effects: [{ type: 'log', text: '铜钥匙严丝合缝，铁门缓缓打开。' }]
        },
        {
          id: 'pry_lock',
          text: '用撬棍强行撬开门锁',
          next: 'stair',
          effects: [
            { type: 'stat', key: 'health', delta: -15 },
            { type: 'stat', key: 'courage', delta: 3 },
            { type: 'log', text: '撬棍震得虎口发麻，门锁终于被撬开。' }
          ]
        },
        {
          id: 'climb_side',
          text: '绕到侧面，从通风窗翻进去',
          next: 'stair',
          effects: [
            { type: 'stat', key: 'health', delta: -10 },
            { type: 'log', text: '你踩着湿滑的岩架翻进通风窗，险些摔进海里。' }
          ]
        }
      ]
    },

    {
      id: 'stair',
      chapter: '第二章 · 灯塔之门',
      title: '旋转楼梯',
      paragraphs: [
        '螺旋楼梯在脚下发出空洞的回响。楼梯中段有一扇半掩的木门，通往堆满旧物的地下室；头顶的灯器室则传来金属碰撞的声音。'
      ],
      choices: [
        {
          id: 'go_cellar',
          text: '先下到地下室寻找备件',
          next: 'basement'
        },
        {
          id: 'go_lamp',
          text: '直接登上灯器室查看故障',
          next: 'lamp_room'
        }
      ]
    },

    {
      id: 'basement',
      chapter: '第三章 · 黑暗地下室',
      title: '没有光的储藏室',
      paragraphs: [
        '地下室里堆满渔网、锈蚀的油桶和木箱，停电后伸手不见五指。你能闻到机油和霉味，脚边似乎踢到了金属零件。'
      ],
      choices: [
        {
          id: 'light_match',
          text: '划燃防水火柴，仔细搜索',
          next: 'basement_light',
          conditions: [hasItem('matches')],
          lockedText: '需要防水火柴：没有光源时搜索风险很高。'
        },
        {
          id: 'feel_around',
          text: '摸着墙壁和木箱艰难前进',
          next: 'basement_dark',
          effects: [
            { type: 'stat', key: 'health', delta: -18 },
            { type: 'log', text: '你在黑暗中撞上铁架，手臂和小腿添了新的擦伤。' }
          ]
        }
      ]
    },

    {
      id: 'basement_light',
      chapter: '第三章 · 黑暗地下室',
      title: '油灯下的备件箱',
      paragraphs: [
        '火柴的光虽然微弱，却足以照亮一个带锁的备件箱。你在里面找到一枚完好的灯器齿轮，还有一节密封的电台电池。',
        '墙上的值班记录写着：“应急电码 731，若主灯失效，可启用短波电台。”'
      ],
      choices: [
        {
          id: 'take_and_go',
          text: '带上齿轮和电池，返回楼梯',
          next: 'lamp_room',
          effects: [
            { type: 'itemAdd', key: 'gear' },
            { type: 'itemAdd', key: 'battery' },
            { type: 'stat', key: 'wisdom', delta: 5 },
            { type: 'log', text: '获得道具：备用齿轮、电台电池；你还记下了应急电码 731。' }
          ]
        }
      ]
    },

    {
      id: 'basement_dark',
      chapter: '第三章 · 黑暗地下室',
      title: '摸索中的收获',
      paragraphs: [
        '你忍着疼痛翻找，终于在一个木箱边缘摸到一枚冰冷的齿轮。至于电池，在黑暗中无法确认位置，只能暂时放弃。'
      ],
      choices: [
        {
          id: 'take_gear',
          text: '带走齿轮，返回楼梯',
          next: 'lamp_room',
          effects: [
            { type: 'itemAdd', key: 'gear' },
            { type: 'log', text: '获得道具：备用齿轮。没有找到电台电池。' }
          ]
        }
      ]
    },

    {
      id: 'lamp_room',
      chapter: '第四章 · 灯器室',
      title: '停转的巨型透镜',
      paragraphs: [
        '巨大的菲涅尔透镜蒙着盐霜，驱动齿轮明显断裂。控制台旁有一个三位电码锁，红灯一闪一闪，像在等待最后的指令。',
        '窗外的海面上隐约有渔船的轮廓，再晚一些，他们就会顺着暗礁驶过来。'
      ],
      choices: [
        {
          id: 'replace_gear',
          text: '更换备用齿轮并重新校准透镜',
          next: 'mara_event',
          conditions: [hasItem('gear')],
          lockedText: '需要备用齿轮：可先搜索地下室。',
          effects: [
            { type: 'flag', key: 'repairedLamp', value: true },
            { type: 'stat', key: 'wisdom', delta: 5 },
            { type: 'log', text: '齿轮咬合的声音重新响起，主灯的光芒划破雨幕。' }
          ]
        },
        {
          id: 'use_code',
          text: '用旧日记上的应急电码启动备用电源',
          next: 'code_panel',
          conditions: [hasItem('oldDiary')],
          lockedText: '需要旧航海日记：老渔民的智慧也许能帮上忙。'
        },
        {
          id: 'manual_turn',
          text: '徒手转动卡死的主轴（高风险）',
          next: 'mara_event',
          conditions: [statGte('courage', 55)],
          lockedText: '勇气不足（需至少 55）：强行转动可能造成严重伤害。',
          effects: [
            { type: 'flag', key: 'repairedLamp', value: true },
            { type: 'stat', key: 'health', delta: -20 },
            { type: 'log', text: '你用尽全身力气推动主轴，手掌被磨得鲜血淋漓，但灯终于亮了。' }
          ]
        },
        {
          id: 'wait_dawn',
          text: '放弃维修，在灯器室等待天亮',
          next: 'end_wait'
        }
      ]
    },

    {
      id: 'code_panel',
      chapter: '第四章 · 灯器室',
      title: '三位电码锁',
      paragraphs: [
        '电码锁的金属按键冰凉。旧日记的最后一页画着一个被海水晕开的数字，旁边写着“灯灭时，先报航标”。',
        '你只能凭记忆和判断输入三位数字。'
      ],
      choices: [
        {
          id: 'input_correct',
          text: '输入 731',
          next: 'lamp_ready',
          effects: [
            { type: 'flag', key: 'knowsCode', value: true },
            { type: 'flag', key: 'emergencyPower', value: true },
            { type: 'stat', key: 'wisdom', delta: 5 },
            { type: 'log', text: '密码正确，备用电源启动，应急信号灯开始规律闪烁。' }
          ]
        },
        {
          id: 'input_wrong',
          text: '输入 317',
          next: 'code_wrong',
          effects: [
            { type: 'stat', key: 'health', delta: -12 },
            { type: 'flag', key: 'wrongCode', value: true },
            { type: 'log', text: '错误电码触发了短路警报，电火花灼伤了你的手臂。' }
          ]
        }
      ]
    },

    {
      id: 'code_wrong',
      chapter: '第四章 · 灯器室',
      title: '刺耳的警报',
      paragraphs: [
        '红灯急促闪烁，焦糊味弥漫开来。电码锁暂时无法再次输入，但机械结构或许还能手动修复。'
      ],
      choices: [
        {
          id: 'retry_code',
          text: '冷静下来，重新查看线索',
          next: 'code_panel'
        },
        {
          id: 'give_up_code',
          text: '放弃电码，改用机械方式',
          next: 'lamp_room'
        }
      ]
    },

    {
      id: 'lamp_ready',
      chapter: '第四章 · 灯器室',
      title: '备用灯光',
      paragraphs: [
        '应急电源供给的灯光虽然不如主灯明亮，却足够在雾中划出一道稳定的航标。控制台的电台似乎也可以被激活。',
        '楼梯口传来急促的脚步声，一个浑身湿透的女人推门进来。'
      ],
      choices: [
        {
          id: 'meet_mara',
          text: '走向来人，确认她的身份',
          next: 'mara_event'
        }
      ]
    },

    {
      id: 'mara_event',
      chapter: '第五章 · 不速之客',
      title: '自称水手的女人',
      paragraphs: [
        '女人叫玛拉，自称是遇险渔船上的水手。她盯着控制台说：“我知道怎么把求救信号发出去，但你要相信我。”',
        '你注意到她手腕上有一个被水冲淡的纹身，和老陈描述过的走私团伙标记很像。'
      ],
      choices: [
        {
          id: 'trust_mara',
          text: '相信她，把应急电码和频率告诉她',
          next: 'radio_room',
          effects: [
            { type: 'flag', key: 'trustMara', value: true },
            { type: 'log', text: '玛拉的眼神放松下来，她迅速调出了电台频率。' }
          ]
        },
        {
          id: 'doubt_mara',
          text: '保持警惕，只让她在外面等候',
          next: 'radio_room',
          effects: [
            { type: 'flag', key: 'warnedMara', value: true },
            { type: 'stat', key: 'wisdom', delta: 3 },
            { type: 'log', text: '你挡住控制台，要求她先说明真实身份。' }
          ]
        }
      ]
    },

    {
      id: 'radio_room',
      chapter: '第五章 · 最后信号',
      title: '雾中的抉择',
      paragraphs: [
        '电台、信号灯和窗外的渔船都在等待最后的指令。海雾越来越浓，每一个选择都可能决定船上人的命运，也可能揭开这个港口隐藏多年的秘密。'
      ],
      choices: [
        {
          id: 'send_rescue',
          text: '安装电池发电报，同时点亮主灯引导航线',
          next: 'end_dawn',
          conditions: [
            allOf(
              hasItem('battery'),
              anyOf(hasFlag('repairedLamp'), hasFlag('knowsCode'))
            )
          ],
          lockedText: '需要电台电池，并且主灯或应急信号灯处于可用状态。',
          effects: [
            { type: 'log', text: '求救电报与灯光同时穿透海雾，渔船收到了准确的转向指令。' }
          ]
        },
        {
          id: 'send_light',
          text: '不依赖电台，用灯光发送摩斯信号',
          next: 'end_light',
          conditions: [anyOf(hasFlag('repairedLamp'), hasFlag('knowsCode'))],
          lockedText: '需要先恢复主灯，或通过应急电码点亮信号灯。',
          effects: [{ type: 'log', text: '你按照节奏明灭灯光，向黑暗中的渔船传递航标。' }]
        },
        {
          id: 'send_intel',
          text: '发送旧日记中的走私船情报',
          next: 'end_truth',
          conditions: [allOf(hasItem('battery'), hasFlag('knowsCode'))],
          lockedText: '需要电台电池和正确的应急电码，才能加密发送情报。',
          effects: [
            { type: 'flag', key: 'sentIntel', value: true },
            { type: 'log', text: '你把走私船的航线和时间编码进电报，发往海岸警卫队。' }
          ]
        },
        {
          id: 'wait_sunrise',
          text: '关闭设备，等待天亮后再求助',
          next: 'end_wait'
        }
      ]
    },

    {
      id: 'end_dawn',
      chapter: '终章 · 黎明',
      title: '结局一：黎明的航标',
      paragraphs: [
        '凌晨四点，渔船沿着灯光标出的安全航道驶出暗礁区。老陈在码头上挥着手，玛拉也摘下雨帽——她其实是海岸警卫队的线人。',
        '救援船的汽笛声中，你意识到自己不仅救了一船人，也让雾港等待多年的真相迎来了黎明。'
      ],
      choices: [],
      ending: {
        id: 'end_dawn',
        title: '黎明的航标',
        desc: '你同时恢复了灯光与通讯，渔船安全脱险，走私网络也被锁定。',
        tone: 'good'
      },
      onEnter: [{ type: 'log', text: '达成结局：黎明的航标（最佳结局）。' }]
    },

    {
      id: 'end_light',
      chapter: '终章 · 守夜人',
      title: '结局二：独自守夜',
      paragraphs: [
        '没有电台，你只能用灯光一遍遍重复方位。渔船最终看见了信号，但救援来得很晚，一名船员在混乱中受了伤。',
        '天快亮时，你靠在冰冷的透镜旁睡着。灯塔仍在旋转，像一只没有闭上的眼睛。'
      ],
      choices: [],
      ending: {
        id: 'end_light',
        title: '独自守夜',
        desc: '灯光为渔船指明了方向，但缺少通讯让救援付出了额外代价。',
        tone: 'normal'
      },
      onEnter: [{ type: 'log', text: '达成结局：独自守夜（普通结局）。' }]
    },

    {
      id: 'end_truth',
      chapter: '终章 · 雾散之时',
      title: '结局三：迷雾中的真相',
      paragraphs: [
        '加密电报发出后，海岸警卫队在天亮前截获了走私船队。玛拉向你亮出证件，老陈儿子的旧日记也终于完成了最后的使命。',
        '雾散了。你没有等到渔船的感谢，却等到了一个被掩埋多年的答案。'
      ],
      choices: [],
      ending: {
        id: 'end_truth',
        title: '迷雾中的真相',
        desc: '你选择发送情报，揭开了雾港的走私秘密，也完成了旧日记的嘱托。',
        tone: 'good'
      },
      onEnter: [{ type: 'log', text: '达成结局：迷雾中的真相（真相结局）。' }]
    },

    {
      id: 'end_wait',
      chapter: '终章 · 迟来的天亮',
      title: '结局四：迟来的天亮',
      paragraphs: [
        '你把自己藏在灯塔的角落，听着风浪一点点平息。天亮后，海面上只剩下破碎的木板和漂浮的渔网。',
        '老陈没有再说话。有些信号一旦错过，就再也无法发出。'
      ],
      choices: [],
      ending: {
        id: 'end_wait',
        title: '迟来的天亮',
        desc: '等待没有带来转机，渔船在夜间失去了航标。',
        tone: 'bad'
      },
      onEnter: [{ type: 'log', text: '达成结局：迟来的天亮（失败结局）。' }]
    },

    {
      id: 'end_exhausted',
      chapter: '终章 · 力竭',
      title: '结局五：倒在黎明前',
      paragraphs: [
        '持续的伤口、寒冷和剧烈消耗终于压垮了你的身体。你沿着旋转楼梯滑坐在地，灯光在视野里一点点变暗。',
        '在失去意识前，你似乎听见远处传来了汽笛。这一次，幸运没有站在你这边。'
      ],
      choices: [],
      ending: {
        id: 'end_exhausted',
        title: '倒在黎明前',
        desc: '体力归零，你无法继续行动。适当保留体力、合理使用道具会改变结果。',
        tone: 'bad'
      },
      onEnter: [{ type: 'log', text: '达成结局：倒在黎明前（体力耗尽）。' }]
    }
  ]
};
