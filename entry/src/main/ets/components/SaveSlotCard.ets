import { SaveSlotInfo } from '../model/StoryTypes';
import { formatTime } from '../common/Format';

/** 存档槽位卡片 */
@Component
export struct SaveSlotCard {
  @Prop info: SaveSlotInfo = {
    slot: '',
    label: '',
    exists: false,
    corrupt: false,
    savedAt: 0,
    nodeId: '',
    nodeTitle: '',
    canSave: false
  };
  onSave: (slot: string) => void = () => {};
  onLoad: (slot: string) => void = () => {};
  onDelete: (slot: string) => void = () => {};

  build() {
    Column({ space: 10 }) {
      Row() {
        Text(this.info.label)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor('#EAF2FB')
          .layoutWeight(1)
        if (this.info.corrupt) {
          Text('存档损坏')
            .fontSize(11)
            .fontColor('#FF8A80')
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .borderRadius(10)
            .backgroundColor('rgba(255,107,107,0.14)')
        } else if (this.info.exists) {
          Text('已保存')
            .fontSize(11)
            .fontColor('#5BE0B3')
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .borderRadius(10)
            .backgroundColor('rgba(70,211,154,0.12)')
        } else {
          Text('空槽位')
            .fontSize(11)
            .fontColor('#8AA0B6')
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .borderRadius(10)
            .backgroundColor('rgba(138,160,182,0.12)')
        }
      }
      .width('100%')

      Column({ space: 4 }) {
        if (this.info.exists && !this.info.corrupt) {
          Text(this.info.nodeTitle.length > 0 ? `当前位置：${this.info.nodeTitle}` : '当前位置：未知节点')
            .fontSize(13)
            .fontColor('#C6D6E6')
            .width('100%')
            .textAlign(TextAlign.Start)
          Text(formatTime(this.info.savedAt))
            .fontSize(12)
            .fontColor('#7E93A8')
            .width('100%')
            .textAlign(TextAlign.Start)
        } else if (this.info.corrupt) {
          Text('存档数据无法解析，读取将被安全拒绝，可删除后重新保存。')
            .fontSize(12)
            .fontColor('#FFB4A8')
            .width('100%')
            .textAlign(TextAlign.Start)
        } else {
          Text('尚未保存任何进度。')
            .fontSize(12)
            .fontColor('#7E93A8')
            .width('100%')
            .textAlign(TextAlign.Start)
        }
      }
      .width('100%')

      Row({ space: 8 }) {
        Button('保存')
          .fontSize(13)
          .height(34)
          .layoutWeight(1)
          .backgroundColor(this.info.canSave ? '#1F6FEB' : '#24364B')
          .fontColor(this.info.canSave ? '#FFFFFF' : '#6E8298')
          .enabled(this.info.canSave)
          .onClick(() => this.onSave(this.info.slot))

        Button('读取')
          .fontSize(13)
          .height(34)
          .layoutWeight(1)
          .backgroundColor('#173F35')
          .fontColor(this.info.exists && !this.info.corrupt ? '#5BE0B3' : '#5E7186')
          .enabled(this.info.exists && !this.info.corrupt)
          .onClick(() => this.onLoad(this.info.slot))

        Button('删除')
          .fontSize(13)
          .height(34)
          .layoutWeight(1)
          .backgroundColor('#3D2630')
          .fontColor(this.info.exists ? '#FF9B92' : '#6E8298')
          .enabled(this.info.exists)
          .onClick(() => this.onDelete(this.info.slot))
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor('#15263A')
    .borderRadius(16)
    .border({ width: 1, color: 'rgba(126,147,168,0.18)' })
  }
}
