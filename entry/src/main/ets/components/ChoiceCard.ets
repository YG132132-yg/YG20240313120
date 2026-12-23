import { ChoiceView } from '../model/StoryTypes';

/** 分支选项卡片：可用时可点击，锁定时显示条件原因 */
@Component
export struct ChoiceCard {
  @Prop view: ChoiceView = {
    choice: { id: '', text: '', next: '' },
    enabled: true,
    reason: ''
  };
  onPick: (view: ChoiceView) => void = () => {};

  build() {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        Text(this.view.enabled ? '▸' : '×')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.view.enabled ? '#4FC3F7' : '#71869C')
        Text(this.view.choice.text)
          .fontSize(15)
          .fontColor(this.view.enabled ? '#EAF2FB' : '#7E93A8')
          .layoutWeight(1)
          .textAlign(TextAlign.Start)
      }
      .width('100%')

      if (!this.view.enabled) {
        Text(`条件不足：${this.view.reason}`)
          .fontSize(12)
          .fontColor('#FFB4A8')
          .width('100%')
          .textAlign(TextAlign.Start)
      }
    }
    .width('100%')
    .padding(14)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(this.view.enabled ? '#1B3149' : '#16263A')
    .borderRadius(14)
    .border({
      width: 1,
      color: this.view.enabled ? 'rgba(79,195,247,0.35)' : 'rgba(126,147,168,0.22)'
    })
    .opacity(this.view.enabled ? 1 : 0.72)
    .onClick(() => {
      this.onPick(this.view);
    })
  }
}
