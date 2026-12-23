import { router, promptAction } from '@kit.ArkUI';
import { GameController } from '../controller/GameController';
import { GameSession } from '../storage/GameSession';
import { SLOT_AUTO } from '../storage/SaveManager';
import { formatTime } from '../common/Format';

@Entry
@Component
struct Index {
  private controller: GameController = new GameController();
  @State hasAuto: boolean = false;
  @State autoTime: string = '';
  @State autoTitle: string = '';

  aboutToAppear(): void {
    this.refreshAuto();
  }

  onPageShow(): void {
    this.refreshAuto();
  }

  async refreshAuto(): Promise<void> {
    const slots = this.controller.listSlots(false);
    const auto = slots.find((item) => item.slot === SLOT_AUTO);
    if (auto !== undefined && auto.exists && !auto.corrupt) {
      this.hasAuto = true;
      this.autoTime = formatTime(auto.savedAt);
      this.autoTitle = auto.nodeTitle;
    } else {
      this.hasAuto = false;
      this.autoTime = '';
      this.autoTitle = '';
    }
  }

  async startNewGame(): Promise<void> {
    const state = await this.controller.startNew();
    GameSession.setState(state, SLOT_AUTO);
    router.pushUrl({ url: 'pages/StoryPage' });
  }

  async continueGame(): Promise<void> {
    const state = await this.controller.loadAuto();
    if (state === null) {
      promptAction.showToast({ message: '没有可恢复的自动存档' });
      this.hasAuto = false;
      return;
    }
    GameSession.setState(state, SLOT_AUTO);
    router.pushUrl({ url: 'pages/StoryPage' });
  }

  build() {
    Column({ space: 0 }) {
      Scroll() {
        Column({ space: 22 }) {
          Column({ space: 14 }) {
            Text('雾港灯塔')
              .fontSize(34)
              .fontWeight(FontWeight.Bold)
              .fontColor('#F2F8FF')
              .letterSpacing(2)
            Text('交互式剧情探索 · 分支决策系统')
              .fontSize(14)
              .fontColor('#8FB0CC')
            Text('你的每个选择都会改变属性、道具、标志位与最终结局，进度可自动保存、手动存档并随时恢复。')
              .fontSize(13)
              .fontColor('#9FB6CC')
              .lineHeight(22)
              .textAlign(TextAlign.Center)
              .width('88%')
          }
          .width('100%')
          .margin({ top: 56, bottom: 18 })
          .alignItems(HorizontalAlign.Center)

          Column({ space: 12 }) {
            Button(this.hasAuto ? '继续上次冒险' : '开始新的冒险')
              .width('100%')
              .height(50)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .borderRadius(16)
              .backgroundColor('#1F6FEB')
              .enabled(true)
              .onClick(() => {
                if (this.hasAuto) {
                  this.continueGame();
                } else {
                  this.startNewGame();
                }
              })

            if (this.hasAuto) {
              Column({ space: 4 }) {
                Text(`上次停留：${this.autoTitle}`)
                  .fontSize(12)
                  .fontColor('#7FD1FF')
                Text(`保存时间：${this.autoTime}`)
                  .fontSize(11)
                  .fontColor('#71869C')
              }
              .width('100%')
              .padding(12)
              .borderRadius(12)
              .backgroundColor('rgba(79,195,247,0.08)')
              .alignItems(HorizontalAlign.Start)
            }

            Row({ space: 12 }) {
              Button('存档管理')
                .layoutWeight(1)
                .height(44)
                .fontSize(14)
                .borderRadius(14)
                .backgroundColor('#173F35')
                .fontColor('#5BE0B3')
                .onClick(() => router.pushUrl({ url: 'pages/ArchivePage' }))

              Button('模块测试')
                .layoutWeight(1)
                .height(44)
                .fontSize(14)
                .borderRadius(14)
                .backgroundColor('#3A2E55')
                .fontColor('#C7B8FF')
                .onClick(() => router.pushUrl({ url: 'pages/TestPage' }))
            }
            .width('100%')
          }
          .width('100%')

          Column({ space: 10 }) {
            Text('玩法说明')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#D7E6F5')
              .width('100%')
            this.FeatureLine('属性与道具', '勇气、智慧、体力和物品会影响选项是否可用。')
            this.FeatureLine('分支与结局', '19 个剧情节点、5 种结局，错误操作可能耗尽体力。')
            this.FeatureLine('保存与恢复', '每次选择自动存档，另有 3 个手动槽位和回退功能。')
          }
          .width('100%')
          .padding(16)
          .borderRadius(18)
          .backgroundColor('rgba(255,255,255,0.04)')
          .border({ width: 1, color: 'rgba(159,182,204,0.16)' })
          .margin({ top: 8 })
        }
        .width('100%')
        .padding({ left: 22, right: 22, bottom: 40 })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0E1B2A')
  }

  @Builder
  FeatureLine(title: string, desc: string) {
    Row({ space: 10 }) {
      Circle()
        .width(7)
        .height(7)
        .fill('#4FC3F7')
      Column({ space: 3 }) {
        Text(title)
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor('#EAF2FB')
          .width('100%')
        Text(desc)
          .fontSize(12)
          .fontColor('#8FA6BD')
          .lineHeight(18)
          .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }
}
