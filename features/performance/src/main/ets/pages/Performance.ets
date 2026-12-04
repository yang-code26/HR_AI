// 绩效预测：三张统计卡 + SHAP 归因 + 预警名单
// 教师视角 = 216 人预警名单；学生视角 = 本人预测结果与绩效输入
import { Theme } from '@hrai/uicomponent'
import { StatCard } from '@hrai/uicomponent'
import { ShapBarChart } from '@hrai/uicomponent'
import { Prediction, predictAll, highRiskCount, avgPredictedKpi } from '@hrai/utils'
import {
  SHAP_MAIN, PerfRec, ViewerRole, getViewer, perfAt, classKpiAvgOf, classNameOf,
  CLASSES, classIndexOf
} from '@hrai/datastore'

@Component
export struct Performance {
  @State predictions: Prediction[] = []
  @State shown: Prediction[] = []
  @State filterKlass: number = -1
  @State highRisk: number = 0
  @State avgKpi: number = 0
  @State role: ViewerRole = 'teacher'
  @State myIdx: number = -1
  @State myKpi: number = 0
  @State myLevel: string = ''
  @State classKpi: number = 0

  aboutToAppear(): void {
    const v = getViewer()
    this.role = v.role
    this.myIdx = v.index
    this.predictions = predictAll()
    this.shown = this.predictions
    this.highRisk = highRiskCount(this.predictions)
    this.avgKpi = avgPredictedKpi(this.predictions)
    if (v.role === 'student') {
      const p: Prediction = this.predictions[v.index]
      this.myKpi = p.kpi
      this.myLevel = p.level
      const kpis: number[] = this.predictions.map((x: Prediction) => x.kpi)
      this.classKpi = classKpiAvgOf(v.index, kpis)
    }
  }

  /** 教师：按教学班筛选预警名单（-1 = 全部），统计卡同步跟随 */
  private applyFilter(k: number): void {
    this.filterKlass = k
    if (k < 0) {
      this.shown = this.predictions
    } else {
      const out: Prediction[] = []
      for (let i = 0; i < this.predictions.length; i++) {
        if (classIndexOf(i) === k) {
          out.push(this.predictions[i])
        }
      }
      this.shown = out
    }
    this.highRisk = highRiskCount(this.shown)
    this.avgKpi = avgPredictedKpi(this.shown)
  }

  private me(): PerfRec {
    return perfAt(this.myIdx)
  }

  private myPred(): Prediction {
    return this.predictions.length > this.myIdx && this.myIdx >= 0
      ? this.predictions[this.myIdx]
      : { studentId: '', employeeId: '', kpi: 0, level: '' }
  }

  private kpiColor(v: number): string {
    if (v < 70) {
      return Theme.danger
    }
    if (v < 80) {
      return Theme.warning
    }
    return Theme.success
  }

  private levelColor(level: string): string {
    if (level === '高风险') {
      return Theme.danger
    }
    if (level === '中风险') {
      return Theme.warning
    }
    return Theme.success
  }

  @Styles card() {
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(10)
    .padding(14)
    .margin({ bottom: 12 })
  }

  @Builder kvLine(k: string, v: string) {
    Row() {
      Text(k).fontSize(12).fontColor(Theme.textSub).layoutWeight(1)
      Text(v).fontSize(12).fontWeight(FontWeight.Medium).fontColor(Theme.textMain).width(96).textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .border({ width: { bottom: 1 }, color: Theme.border })
  }

  @Builder rowOf(p: Prediction) {
    Row() {
      Text(p.studentId).fontSize(12).fontColor(Theme.textMain).width('30%')
      Text(p.employeeId).fontSize(12).fontColor(Theme.textSub).width('22%')
      Text('' + p.kpi)
        .fontSize(12)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.kpiColor(p.kpi))
        .width('22%')
      Row() {
        Text(p.level)
          .fontSize(11)
          .fontColor('#FFFFFF')
          .backgroundColor(this.levelColor(p.level))
          .borderRadius(4)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .border({ width: { bottom: 1 }, color: Theme.border })
  }

  @Builder listHeader() {
    Row() {
      Text('学生ID').fontSize(11).fontColor(Theme.textSub).width('30%')
      Text('员工号').fontSize(11).fontColor(Theme.textSub).width('22%')
      Text('预测KPI').fontSize(11).fontColor(Theme.textSub).width('22%')
      Text('等级').fontSize(11).fontColor(Theme.textSub).layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 4, bottom: 6 })
    .border({ width: { bottom: 1 }, color: Theme.border })
  }

  @Builder myView() {
    Column() {
      Row() {
        Text('个人视图')
          .fontSize(11)
          .fontColor(Theme.primary)
          .backgroundColor('#EAF1FF')
          .borderRadius(4)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
        Text(this.myPred().studentId + ' · ' + classNameOf(this.myIdx))
          .fontSize(11)
          .fontColor(Theme.textSub)
          .margin({ left: 8 })
          .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 12 })

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        StatCard({ label: '我的预测 KPI', value: '' + this.myKpi, accent: Theme.primary, badge: 'K' })
          .width('100%').margin({ bottom: 10 })
        StatCard({
          label: '我的风险等级', value: this.myLevel, accent: this.levelColor(this.myLevel), badge: '!',
          valueColor: this.levelColor(this.myLevel)
        })
          .width('49%').margin({ bottom: 10 })
        StatCard({ label: '本班平均预测', value: '' + this.classKpi, accent: Theme.success, badge: '班' })
          .width('49%').margin({ bottom: 10 })
      }
      .width('100%')

      Column() {
        Text('我的绩效输入')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.textMain)
          .margin({ bottom: 6 })
        this.kvLine('OKR 完成率', (this.me().okr * 100).toFixed(0) + '%')
        this.kvLine('协作频次', '' + this.me().collab + ' 次/月')
        this.kvLine('AI 建议采纳率', '' + this.me().aiView + '%')
        this.kvLine('平均响应时长', this.me().respTime.toFixed(1) + ' 小时')
        this.kvLine('目标调整次数', '' + this.me().adjust + ' 次')
        this.kvLine('环境冲击事件', '' + this.me().events + ' 次')
        Text('预测 KPI 由上述六项输入线性打分得到，与预警名单中同一套权重。')
          .fontSize(11)
          .fontColor(Theme.textSub)
          .lineHeight(18)
          .width('100%')
          .margin({ top: 8 })
      }
      .card()

      Column() {
        Text('绩效影响因素（模型全局归因）')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.textMain)
          .margin({ bottom: 8 })
        ShapBarChart({ features: SHAP_MAIN, chartHeight: 260 })
        Text('SHAP 为全体样本的归因排序，用于理解模型，不代表个人得分构成。')
          .fontSize(11)
          .fontColor(Theme.textSub)
          .margin({ top: 6 })
          .width('100%')
      }
      .card()

      Column() {
        Text('我的预测记录')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.textMain)
          .margin({ bottom: 8 })
        this.listHeader()
        this.rowOf(this.myPred())
        Text('我 ' + this.myKpi + ' 分，' + this.myLevel + '；本班平均预测 ' + this.classKpi + ' 分。')
          .fontSize(12)
          .fontColor(Theme.textMain)
          .lineHeight(19)
          .width('100%')
          .margin({ top: 10 })
      }
      .card()
    }
    .width('100%')
  }

  @Builder chip(label: string, k: number) {
    Text(label)
      .fontSize(11)
      .fontColor(this.filterKlass === k ? '#FFFFFF' : Theme.textMain)
      .backgroundColor(this.filterKlass === k ? Theme.primary : '#F0F2F7')
      .borderRadius(14)
      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
      .margin({ right: 8 })
      .onClick(() => {
        this.applyFilter(k)
      })
  }

  @Builder teacherView() {
    Column() {
      Scroll() {
        Row() {
          this.chip('全部', -1)
          ForEach(CLASSES, (c: string, idx: number) => {
            this.chip(c, idx)
          }, (c: string) => c)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .margin({ bottom: 12 })

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        StatCard({ label: '预测员工数', value: '' + this.shown.length, accent: Theme.primary, badge: '数' })
          .width('100%').margin({ bottom: 10 })
        StatCard({ label: '高风险员工', value: '' + this.highRisk, accent: Theme.danger, badge: '!', valueColor: Theme.danger })
          .width('49%').margin({ bottom: 10 })
        StatCard({ label: '平均预测KPI', value: '' + this.avgKpi, accent: Theme.success, badge: 'K' })
          .width('49%').margin({ bottom: 10 })
      }
      .width('100%')

      Column() {
        Text('绩效影响因素（SHAP 归因）')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.textMain)
          .margin({ bottom: 8 })
        ShapBarChart({ features: SHAP_MAIN, chartHeight: 260 })
      }
      .card()

      Column() {
        Text('预警名单（' + this.shown.length + ' 人）')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.textMain)
          .margin({ bottom: 8 })
        this.listHeader()
        List() {
          ForEach(this.shown, (p: Prediction) => {
            ListItem() {
              this.rowOf(p)
            }
          }, (p: Prediction) => p.studentId)
        }
        .width('100%')
        .height(420)
        .scrollBar(BarState.Off)
      }
      .card()
    }
    .width('100%')
  }

  build() {
    Scroll() {
      Column() {
        if (this.role === 'student') {
          this.myView()
        } else {
          this.teacherView()
        }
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
