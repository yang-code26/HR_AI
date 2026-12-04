// 统计卡：对应 Web 版 el-card + el-statistic 的驾驶舱四卡
import { Theme } from '../common/Theme'

@Component
export struct StatCard {
  @Prop label: string = ''
  @Prop value: string = ''
  @Prop accent: string = Theme.primary
  @Prop badge: string = ''
  @Prop valueColor: string = Theme.textMain

  build() {
    Row() {
      Text(this.badge)
        .width(44)
        .height(44)
        .borderRadius(8)
        .backgroundColor(this.accent)
        .fontColor('#FFFFFF')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .textAlign(TextAlign.Center)
        .lineHeight(44)
        .margin({ right: 12 })

      Column() {
        Text(this.value)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.valueColor)
        Text(this.label)
          .fontSize(13)
          .fontColor(Theme.textSub)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding(14)
    .backgroundColor(Theme.bgCard)
    .borderRadius(10)
  }
}
