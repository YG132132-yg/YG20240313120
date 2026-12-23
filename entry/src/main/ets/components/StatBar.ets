/** 属性条：标签 + 数值 + 进度条 */
@Component
export struct StatBar {
  @Prop label: string = '';
  @Prop value: number = 0;
  @Prop color: string = '#4FC3F7';

  build() {
    Column({ space: 4 }) {
      Row() {
        Text(this.label)
          .fontSize(12)
          .fontColor('#9FB6CC')
          .layoutWeight(1)
        Text(`${this.value}`)
          .fontSize(12)
          .fontColor('#EAF2FB')
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(8)
          .backgroundColor('#22384F')
          .borderRadius(4)

        Row()
          .width(`${Math.max(0, Math.min(100, this.value))}%`)
          .height(8)
          .backgroundColor(this.color)
          .borderRadius(4)
      }
      .width('100%')
      .height(8)
      .clip(true)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
  }
}
