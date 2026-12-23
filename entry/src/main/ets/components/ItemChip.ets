/** 道具标签 */
@Component
export struct ItemChip {
  @Prop name: string = '';

  build() {
    Row({ space: 4 }) {
      Circle()
        .width(6)
        .height(6)
        .fill('#FFD166')
      Text(this.name)
        .fontSize(12)
        .fontColor('#F4E4BC')
    }
    .padding({ left: 10, right: 10, top: 5, bottom: 5 })
    .backgroundColor('rgba(255,209,102,0.14)')
    .borderRadius(14)
    .border({ width: 1, color: 'rgba(255,209,102,0.35)' })
  }
}
