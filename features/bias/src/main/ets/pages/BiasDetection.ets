// 偏见检测：维度切换（性别/专业/教学班）+ 4/5 法则 + 分组通过率
// 教师视角 = 全班三个维度的公平性分析；学生视角 = 额外显示本人所属分组的位置
import { Theme } from '@hrai/uicomponent'
import { BiasBarChart } from '@hrai/uicomponent'
import { BiasResult, BiasGroup, detectBias } from '@hrai/utils'
import {
  ViewerRole, getViewer, genderNameOf, majorNameOf, classNameOf, studentAt
} from '@hrai/datastore'

interface MyBiasRow {
  dimName: string
  groupName: string
  rate: number
  samples: number
  passed: number
  best: number
  flagged: boolean
}

@Component
export struct BiasDetection {
  @State dim: string = 'gender'
  @State result: BiasResult = {
    dimension: 'gender',
    dimName: '性别',
    groups: [],
    baseline: 0,
    ratio: 0,
    flaggedNames: [],
    total: 0,
    protectedDim: true,
    message: ''
  }
  @State role: ViewerRole = 'teacher'
  @State myIdx: number = -1
  @State myScore: number = 0
  @State myRows: MyBiasRow[] = []

  aboutToAppear(): void {
    const v = getViewer()
    this.role = v.role
    this.myIdx = v.index
    this.result = detectBias(this.dim)
    if (v.role === 'student') {
      this.myScore = studentAt(v.index).score
      this.myRows = [
        this.rowOf('gender', '性别', genderNameOf(v.index)),
        this.rowOf('major', '专业', majorNameOf(v.index)),
        this.rowOf('klass', '教学班', classNameOf(v.index))
      ]
    }
  }

  private rowOf(dim: string, dimName: string, groupName: string): MyBiasRow {
    const r: BiasResult = detectBias(dim)
    let best: number = 0
    let hit: BiasGroup | null = null
    for (let i = 0; i < r.groups.length; i++) {
      best = Math.max(best, r.groups[i].rate)
      if (r.groups[i].name === groupName) {
        hit = r.groups[i]
      }
    }
    if (hit === null) {
      return { dimName: dimName, groupName: groupName, rate: 0, samples: 0, passed: 0, best: best, flagged: false }
    }
    return {
      dimName: dimName,
      groupName: groupName,
      rate: hit.rate,
      samples: hit.samples,
      passed: hit.passed,
      best: best,
      flagged: hit.flagged
    }
  }

  private switchDim(d: string): void {
    this.dim = d
    this.result = detectBias(d)
  }

  private passText(): string {
    return this.myScore >= 4.0 ? '本人已通过（≥ 4.0）' : '本人未通过（< 4.0）'
  }

  @Styles card() {
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(10)
    .padding(14)
    .margin({ bottom: 12 })
  }

  @Builder dimButton(label: string, value: string) {
    Text(label)
      .fontSize(13)
      .fontColor(this.dim === value ? '#FFFFFF' : Theme.textMain)
      .backgroundColor(this.dim === value ? Theme.primary : '#F2F3F5')
      .borderRadius(6)
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .margin({ right: 8 })
      .onClick(() => {
        this.switchDim(value)
      })
  }

  @Builder statBlock(label: string, value: string, color: string) {
    Column() {
      Text(value)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
      Text(label)
        .fontSize(12)
        .fontColor(Theme.textSub)
        .margin({ top: 4 })
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder myPosition() {
    Column() {
      Row() {
        Text('个人视图')
          .fontSize(11)
          .fontColor(Theme.primary)
          .backgroundColor('#EAF1FF')
          .borderRadius(4)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
        Text(this.passText())
          .fontSize(11)
          .fontColor(this.myScore >= 4.0 ? '#3C7A3C' : Theme.danger)
          .backgroundColor(this.myScore >= 4.0 ? '#E8F5E9' : '#FDECEA')
          .borderRadius(4)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .margin({ left: 8 })
        Blank()
      }
      .width('100%')
      .margin({ bottom: 10 })

      Text('我所属分组在三个维度中的通过率')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.textMain)
        .margin({ bottom: 4 })
      Text('通过 = 综合得分 ≥ 4.0（5 点量表）。全组数据的判定见下方 4/5 法则。')
        .fontSize(11)
        .fontColor(Theme.textSub)
        .lineHeight(18)
        .width('100%')
        .margin({ bottom: 8 })

      Row() {
        Text('维度').fontSize(11).fontColor(Theme.textSub).width('18%')
        Text('我所属').fontSize(11).fontColor(Theme.textSub).width('26%')
        Text('组通过率').fontSize(11).fontColor(Theme.textSub).width('22%')
        Text('全班最高').fontSize(11).fontColor(Theme.textSub).width('20%')
        Text('判定').fontSize(11).fontColor(Theme.textSub).layoutWeight(1)
      }
      .width('100%')
      .padding({ top: 4, bottom: 6 })
      .border({ width: { bottom: 1 }, color: Theme.border })

      ForEach(this.myRows, (r: MyBiasRow) => {
        Row() {
          Text(r.dimName).fontSize(12).fontColor(Theme.textSub).width('18%')
          Text(r.groupName).fontSize(12).fontColor(Theme.textMain).width('26%')
          Text((r.rate * 100).toFixed(1) + '%').fontSize(12).fontWeight(FontWeight.Bold).fontColor(Theme.textMain).width('22%')
          Text((r.best * 100).toFixed(1) + '%').fontSize(12).fontColor(Theme.textSub).width('20%')
          Text(r.flagged ? '组内预警' : '正常')
            .fontSize(11)
            .fontColor('#FFFFFF')
            .backgroundColor(r.flagged ? Theme.danger : Theme.success)
            .borderRadius(4)
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
        }
        .width('100%')
        .padding({ top: 9, bottom: 9 })
        .border({ width: { bottom: 1 }, color: Theme.border })
      }, (r: MyBiasRow) => r.dimName)

      Text('我所在分组通过率 = 组内 ' + '通过人数 / 组内样本数；全班最高 = 该维度通过率最高的分组。两者差距超过 20% 即触发 4/5 法则预警。')
        .fontSize(11)
        .fontColor(Theme.textSub)
        .lineHeight(18)
        .width('100%')
        .margin({ top: 8 })
    }
    .card()
  }

  build() {
    Scroll() {
      Column() {
        if (this.role === 'student') {
          this.myPosition()
        }

        Column() {
          Text('AI 偏见检测（群体公平性分析）')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.textMain)
            .margin({ bottom: 10 })
          Row() {
            this.dimButton('性别', 'gender')
            this.dimButton('专业', 'major')
            this.dimButton('教学班', 'klass')
          }
          .width('100%')
          .margin({ bottom: 12 })
          Text('数据与口径：基于 216 名学员真实测评记录（智享杯_HR_AI测评数据集）；综合得分 ≥ 4.0（5 点量表）记为「AI 推荐通过」，按 4/5 法则（EEOC）判定不利影响——任一分组通过率低于最高分组的 80% 即触发预警。')
            .fontSize(11)
            .fontColor(Theme.textSub)
            .lineHeight(18)
            .width('100%')
            .padding(10)
            .backgroundColor('#F4F8FF')
            .borderRadius(8)
        }
        .card()

        Column() {
          Row() {
            this.statBlock('检测样本总数', '' + this.result.total, Theme.textMain)
            this.statBlock('分组通过率极值比', '' + this.result.ratio.toFixed(3), Theme.textMain)
            this.statBlock('预警分组数', '' + this.result.flaggedNames.length,
              this.result.flaggedNames.length > 0 ? Theme.danger : Theme.success)
          }
          .width('100%')
          .margin({ bottom: 10 })
          BiasBarChart({
            groups: this.result.groups,
            baseline: this.result.baseline,
            chartHeight: 280
          })
        }
        .card()

        Column() {
          Text('分组明细')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.textMain)
            .margin({ bottom: 8 })
          Row() {
            Text(this.result.dimName).fontSize(11).fontColor(Theme.textSub).width('22%')
            Text('样本').fontSize(11).fontColor(Theme.textSub).width('16%')
            Text('通过').fontSize(11).fontColor(Theme.textSub).width('16%')
            Text('通过率').fontSize(11).fontColor(Theme.textSub).width('22%')
            Text('判定').fontSize(11).fontColor(Theme.textSub).layoutWeight(1)
          }
          .width('100%')
          .padding({ top: 4, bottom: 6 })
          .border({ width: { bottom: 1 }, color: Theme.border })

          ForEach(this.result.groups, (g: BiasGroup) => {
            Row() {
              Text(g.name).fontSize(12).fontColor(Theme.textMain).width('22%')
              Text('' + g.samples).fontSize(12).fontColor(Theme.textSub).width('16%')
              Text('' + g.passed).fontSize(12).fontColor(Theme.textSub).width('16%')
              Text((g.rate * 100).toFixed(1) + '%')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(g.flagged ? Theme.danger : Theme.textMain)
                .width('22%')
              Row() {
                Text(g.flagged ? '触发 4/5 预警' : '正常')
                  .fontSize(11)
                  .fontColor('#FFFFFF')
                  .backgroundColor(g.flagged ? Theme.danger : Theme.success)
                  .borderRadius(4)
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              }
              .layoutWeight(1)
            }
            .width('100%')
            .padding({ top: 9, bottom: 9 })
            .border({ width: { bottom: 1 }, color: Theme.border })
          }, (g: BiasGroup) => g.name)
        }
        .card()

        Column() {
          Text(this.result.message)
            .fontSize(12)
            .fontColor(this.result.flaggedNames.length > 0 ? '#8A6D3B' : '#3C7A3C')
            .lineHeight(19)
            .width('100%')
          if (this.result.flaggedNames.length > 0 && !this.result.protectedDim) {
            Text('解读提示：4/5 法则针对的是性别、民族等受法律保护的人口学属性。专业/教学班不属于受保护属性，此处的分组差异应解读为教学干预效果不均，改进方向是教学设计而非算法。')
              .fontSize(11)
              .fontColor(Theme.textSub)
              .lineHeight(18)
              .width('100%')
              .margin({ top: 8 })
          }
        }
        .card()
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 72 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.bgPage)
    .scrollBar(BarState.Off)
  }
}
