import { router, promptAction } from '@kit.ArkUI';
import { GameController } from '../controller/GameController';
import { GameSession } from '../storage/GameSession';
import { SaveSlotInfo } from '../model/StoryTypes';
import { SaveSlotCard } from '../components/SaveSlotCard';

@Entry
@Component
struct ArchivePage {
  private controller: GameController = new GameController();
  @State slots: SaveSlotInfo[] = [];
  @State canSave: boolean = false;
  @State saving: boolean = false;

  aboutToAppear(): void {
    this.refresh();
  }

  onPageShow(): void {
    this.refresh();
  }

  refresh(): void {
    this.canSave = GameSession.getState() !== null;
    this.slots = this.controller.listSlots(this.canSave);
  }

  async onSave(slot: string): Promise<void> {
    const state = GameSession.getState();
    if (state === null || this.saving) {
      promptAction.showToast({ message: '当前没有进行中的剧情' });
      return;
    }
    this.saving = true;
    await this.controller.saveTo(slot, state);
    this.saving = false;
    this.refresh();
    promptAction.showToast({ message: '存档成功' });
  }

  async onLoad(slot: string): Promise<void> {
    const state = await this.controller.loadFrom(slot);
    if (state === null) {
      promptAction.showToast({ message: '存档损坏或不存在，无法读取' });
      this.refresh();
      return;
    }
    promptAction.showToast({ message: '读档成功，正在返回剧情' });
    router.back();
  }

  async onDelete(slot: string): Promise<void> {
    const result = await promptAction.showDialog({
      title: '确认删除存档',
      message: `确定删除该槽位的进度吗？此操作不可恢复。`,
      buttons: [
        { text: '取消', color: '#9FB6CC' },
        { text: '删除', color: '#FF8A80' }
      ]
    });
    if (result.index === 1) {
      await this.controller.deleteSlot(slot);
      this.refresh();
      promptAction.showToast({ message: '存档已删除' });
    }
  }

  build() {
    Column() {
      Row() {
        Text('存档管理')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#F2F8FF')
          .layoutWeight(1)
        Text('返回')
          .fontSize(13)
          .fontColor('#7FD1FF')
          .padding({ left: 8, right: 8, top: 6, bottom: 6 })
          .onClick(() => router.back())
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 10 })

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 6 }) {
            Text(this.canSave ? '当前剧情可写入手动槽位；每次选择后会自动保存到“自动存档”。' : '当前没有进行中的剧情，仅可读取或删除已有存档。')
              .fontSize(12)
              .fontColor('#8FA6BD')
              .lineHeight(18)
              .width('100%')
          }
          .width('100%')
          .padding(14)
          .borderRadius(14)
          .backgroundColor('rgba(79,195,247,0.08)')

          ForEach(this.slots, (info: SaveSlotInfo) => {
            SaveSlotCard({
              info,
              onSave: (slot: string) => this.onSave(slot),
              onLoad: (slot: string) => this.onLoad(slot),
              onDelete: (slot: string) => this.onDelete(slot)
            })
          }, (info: SaveSlotInfo) => info.slot)
        }
        .width('100%')
        .padding({ left: 18, right: 18, bottom: 28 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0E1B2A')
  }
}
