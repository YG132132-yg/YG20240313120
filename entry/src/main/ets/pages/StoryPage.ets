import { router, promptAction } from '@kit.ArkUI';
import { GameController } from '../controller/GameController';
import { GameSession } from '../storage/GameSession';
import { ChoiceView, GameState, StoryNode } from '../model/StoryTypes';
import { itemName } from '../common/Format';
import { StatBar } from '../components/StatBar';
import { ItemChip } from '../components/ItemChip';
import { ChoiceCard } from '../components/ChoiceCard';

@Entry
@Component
struct StoryPage {
  private controller: GameController = new GameController();
  @State state: GameState | null = null;
  @State node: StoryNode | null = null;
  @State views: ChoiceView[] = [];
  @State historyCount: number = 0;
  @State busy: boolean = false;

  async aboutToAppear(): Promise<void> {
    const existing = GameSession.getState();
    if (existing !== null) {
      this.applyState(existing);
    } else {
      const started = await this.controller.startNew();
      this.applyState(started);
    }
  }

  onPageShow(): void {
    const current = GameSession.getState();
    if (current !== null) {
      this.applyState(current);
    }
  }

  private applyState(state: GameState): void {
    this.state = state;
    const currentNode = this.controller.getEngine().getNode(state.nodeId);
    this.node = currentNode;
    if (currentNode === null) {
      this.views = [];
    } else {
      this.views = this.controller.getEngine().getChoiceViews(currentNode, state);
    }
    this.historyCount = state.history.length;
  }

  async onPick(view: ChoiceView): Promise<void> {
    if (this.busy || this.state === null) {
      return;
    }
    if (!view.enabled) {
      promptAction.showToast({ message: view.reason, duration: 1800 });
      return;
    }
    this.busy = true;
    const result = await this.controller.choose(this.state, view.choice.id);
    this.busy = false;
    if (result.ok) {
      this.applyState(result.state);
      if (result.state.endingId.length > 0) {
        promptAction.showToast({ message: '你抵达了一个结局', duration: 1500 });
      }
    } else {
      promptAction.showToast({ message: result.error, duration: 2000 });
    }
  }

  async onUndo(): Promise<void> {
    if (this.busy || this.state === null || this.historyCount === 0) {
      return;
    }
    this.busy = true;
    const previous = await this.controller.undo(this.state);
    this.busy = false;
    if (previous !== null) {
      this.applyState(previous);
      promptAction.showToast({ message: '已回退到上一步', duration: 1200 });
    }
  }

  async onRestart(): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    const fresh = await this.controller.startNew();
    this.busy = false;
    this.applyState(fresh);
  }

  private endingColor(tone: string): string {
    if (tone === 'good') {
      return '#173F35';
    }
    if (tone === 'bad') {
      return '#3D2630';
    }
    return '#2A3550';
  }

  build() {
    Column() {
      Row() {
        Text('雾港灯塔')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#EAF2FB')
          .layoutWeight(1)
        Text('存档')
          .fontSize(13)
          .fontColor('#7FD1FF')
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .onClick(() => router.pushUrl({ url: 'pages/ArchivePage' }))
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 14, bottom: 10 })

      if (this.state === null || this.node === null) {
        Column({ space: 12 }) {
          LoadingProgress()
            .width(36)
            .height(36)
            .color('#4FC3F7')
          Text('正在加载剧情…')
            .fontSize(13)
            .fontColor('#8FA6BD')
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 16 }) {
            Column({ space: 8 }) {
              Text(this.node.chapter)
                .fontSize(12)
                .fontColor('#6FB7E8')
                .width('100%')
                .textAlign(TextAlign.Start)
              Text(this.node.title)
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor('#F2F8FF')
                .width('100%')
                .textAlign(TextAlign.Start)
            }
            .width('100%')

            Column({ space: 10 }) {
              Row({ space: 16 }) {
                StatBar({ label: '勇气', value: this.state.stats.courage ?? 0, color: '#FF8A65' })
                StatBar({ label: '智慧', value: this.state.stats.wisdom ?? 0, color: '#4FC3F7' })
                StatBar({ label: '体力', value: this.state.stats.health ?? 0, color: '#5BE0B3' })
              }
              .width('100%')

              if (this.state.items.length > 0) {
                Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
                  ForEach(this.state.items, (id: string) => {
                    ItemChip({ name: itemName(id) })
                      .margin({ right: 8, bottom: 8 })
                  }, (id: string) => id)
                }
                .width('100%')
              }
            }
            .width('100%')
            .padding(14)
            .borderRadius(16)
            .backgroundColor('#132438')
            .border({ width: 1, color: 'rgba(126,147,168,0.16)' })

            Column({ space: 12 }) {
              ForEach(this.node.paragraphs, (paragraph: string, index: number) => {
                Text(paragraph)
                  .fontSize(15)
                  .fontColor('#D4E1EE')
                  .lineHeight(26)
                  .width('100%')
                  .textAlign(TextAlign.Start)
              }, (paragraph: string, index: number) => `${index}-${paragraph.length}`)
            }
            .width('100%')
            .padding(16)
            .borderRadius(16)
            .backgroundColor('#15263A')
            .border({ width: 1, color: 'rgba(126,147,168,0.14)' })

            if (this.node.ending !== undefined) {
              Column({ space: 10 }) {
                Text(this.node.ending.title)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                  .width('100%')
                  .textAlign(TextAlign.Start)
                Text(this.node.ending.desc)
                  .fontSize(13)
                  .fontColor('#D7E6F5')
                  .lineHeight(21)
                  .width('100%')
                  .textAlign(TextAlign.Start)
                Button('重新开始')
                  .width('100%')
                  .height(42)
                  .margin({ top: 6 })
                  .borderRadius(12)
                  .backgroundColor('#1F6FEB')
                  .onClick(() => this.onRestart())
              }
              .width('100%')
              .padding(16)
              .borderRadius(16)
              .backgroundColor(this.endingColor(this.node.ending.tone))
              .border({ width: 1, color: 'rgba(255,255,255,0.12)' })
            } else {
              Column({ space: 10 }) {
                Text('你的选择')
                  .fontSize(13)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#9FB6CC')
                  .width('100%')
                  .textAlign(TextAlign.Start)
                ForEach(this.views, (view: ChoiceView) => {
                  ChoiceCard({ view, onPick: (v: ChoiceView) => this.onPick(v) })
                }, (view: ChoiceView) => view.choice.id)
              }
              .width('100%')
            }
          }
          .width('100%')
          .padding({ left: 18, right: 18, top: 6, bottom: 24 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }

      Row({ space: 10 }) {
        Button(`回退一步（${this.historyCount}）`)
          .layoutWeight(1)
          .height(42)
          .fontSize(13)
          .borderRadius(12)
          .backgroundColor(this.historyCount > 0 ? '#24364B' : '#182638')
          .fontColor(this.historyCount > 0 ? '#C6D6E6' : '#5E7186')
          .enabled(this.historyCount > 0)
          .onClick(() => this.onUndo())
        Button('手动存档')
          .layoutWeight(1)
          .height(42)
          .fontSize(13)
          .borderRadius(12)
          .backgroundColor('#173F35')
          .fontColor('#5BE0B3')
          .onClick(() => router.pushUrl({ url: 'pages/ArchivePage' }))
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 8, bottom: 14 })
      .backgroundColor('#0E1B2A')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0E1B2A')
  }
}
