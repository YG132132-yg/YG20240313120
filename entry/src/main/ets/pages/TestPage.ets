import { router } from '@kit.ArkUI';
import { GameController } from '../controller/GameController';
import { TestCase, TestSuiteResult } from '../model/StoryTypes';

@Entry
@Component
struct TestPage {
  private controller: GameController = new GameController();
  @State result: TestSuiteResult | null = null;

  aboutToAppear(): void {
    this.runTests();
  }

  runTests(): void {
    this.result = this.controller.runTests();
  }

  private categoryColor(category: string): string {
    if (category === '正常') {
      return '#173F35';
    }
    if (category === '边界') {
      return '#3A2E55';
    }
    return '#3D2630';
  }

  build() {
    Column() {
      Row() {
        Text('模块 Mock 测试')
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

      if (this.result === null) {
        Column() {
          LoadingProgress().color('#4FC3F7')
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 14 }) {
            Row({ space: 12 }) {
              Column({ space: 4 }) {
                Text(`${this.result.total}`)
                  .fontSize(26)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#EAF2FB')
                Text('总用例')
                  .fontSize(11)
                  .fontColor('#8FA6BD')
              }
              .layoutWeight(1)
              .padding(14)
              .borderRadius(14)
              .backgroundColor('#15263A')

              Column({ space: 4 }) {
                Text(`${this.result.passed}`)
                  .fontSize(26)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#5BE0B3')
                Text('通过')
                  .fontSize(11)
                  .fontColor('#8FA6BD')
              }
              .layoutWeight(1)
              .padding(14)
              .borderRadius(14)
              .backgroundColor('#15263A')

              Column({ space: 4 }) {
                Text(`${this.result.failed}`)
                  .fontSize(26)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.result.failed === 0 ? '#5BE0B3' : '#FF8A80')
                Text('失败')
                  .fontSize(11)
                  .fontColor('#8FA6BD')
              }
              .layoutWeight(1)
              .padding(14)
              .borderRadius(14)
              .backgroundColor('#15263A')
            }
            .width('100%')

            Button('重新执行')
              .width('100%')
              .height(42)
              .borderRadius(12)
              .backgroundColor('#1F6FEB')
              .onClick(() => this.runTests())

            ForEach(this.result.cases, (item: TestCase) => {
              Column({ space: 8 }) {
                Row({ space: 8 }) {
                  Text(item.passed ? 'PASS' : 'FAIL')
                    .fontSize(11)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(item.passed ? '#5BE0B3' : '#FF8A80')
                    .padding({ left: 7, right: 7, top: 3, bottom: 3 })
                    .borderRadius(8)
                    .backgroundColor(item.passed ? 'rgba(91,224,179,0.12)' : 'rgba(255,138,128,0.14)')
                  Text(item.name)
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#EAF2FB')
                    .layoutWeight(1)
                    .textAlign(TextAlign.Start)
                  Text(item.category)
                    .fontSize(11)
                    .fontColor('#C7B8FF')
                    .padding({ left: 7, right: 7, top: 3, bottom: 3 })
                    .borderRadius(8)
                    .backgroundColor(this.categoryColor(item.category))
                }
                .width('100%')

                this.DetailLine('输入', item.input)
                this.DetailLine('预期', item.expected)
                this.DetailLine('实际', item.actual)
              }
              .width('100%')
              .padding(14)
              .borderRadius(14)
              .backgroundColor('#15263A')
              .border({
                width: 1,
                color: item.passed ? 'rgba(91,224,179,0.22)' : 'rgba(255,138,128,0.32)'
              })
            }, (item: TestCase) => item.name)
          }
          .width('100%')
          .padding({ left: 18, right: 18, bottom: 28 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0E1B2A')
  }

  @Builder
  DetailLine(label: string, value: string) {
    Row({ space: 8 }) {
      Text(label)
        .fontSize(11)
        .fontColor('#71869C')
        .width(34)
      Text(value)
        .fontSize(12)
        .fontColor('#C6D6E6')
        .lineHeight(18)
        .layoutWeight(1)
        .textAlign(TextAlign.Start)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }
}
