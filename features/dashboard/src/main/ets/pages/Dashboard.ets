// 实验驾驶舱：四张统计卡 + 聚类散点 + 能力雷达 + SHAP
// 教师视角 = 全班 216 人；学生视角 = 本人档案（认知、年限、预测 KPI、风险、班级位置）
import { Theme, TYPE_LIST, TYPE_COLOR_LIST } from '@hrai/uicomponent'
import { StatCard } from '@hrai/uicomponent'
import { ScatterChart } from '@hrai/uicomponent'
import { RadarChart } from '@hrai/uicomponent'
import { ShapBarChart } from '@hrai/uicomponent'
import {
  TalentItem, Prediction, ClusterSummary, groupCandidates, predictAll, highRiskCount, clusterSummary
} from '@hrai/utils'
import {
  RADAR_C001, SHAP_MAIN, DECISION_TOTAL, DECISION_HIRED, AVG_KPI, RadarItem,
  ViewerRole, ClassStat, ClassOverview, CandidateRec, getViewer, classStatOf, classNameOf,
  majorNameOf, candidateAt, classOverview
} from '@hrai/datastore'

@Component
export struct Dashboard {
  @State items: TalentItem[] = []
  @State predictions: Prediction[] = []
  @State radar: RadarItem[] = []
  @State role: ViewerRole = 'teacher'
  @State myIdx: number = -1
  @State myStat: ClassStat = { cls: '', size: 0, avg: 0, myScore: 0, rank: 0 }
  @State classStats: ClassOverview[] = []

  aboutToAppear(): void {
    const v = getViewer()
    this.role = v.role
    this.myIdx = v.index
    this.items = groupCandidates(4)
    this.predictions = predictAll()
    this.radar = RADAR_C001
    if (v.role === 'student') {
      this.myStat = classStatOf(v.index)
    } else {
      const kpis: number[] = []
      for (let i = 0; i < this.predictions.length; i++) {
        kpis.push(this.predictions[i].kpi)
      }
      this.classStats = classOverview(kpis)
    }
  }

  private me(): CandidateRec {
    return candidateAt(this.myIdx)
  }

  private myPred(): Prediction {
    return this.predictions.length > this.myIdx && this.myIdx >= 0
      ? this.predictions[this.myIdx]
      : { studentId: '', employeeId: '', kpi: 0, level: '' }
  }

  private myItem(): TalentItem {
    return this.items.length > this.myIdx && this.myIdx >= 0
      ? this.items[this.myIdx]
      : { id: '', cognitive: 0, years: 0, type: '' }
  }

  private riskColor(): string {
    const lv: string = this.myPred().level
    if (lv === '高风险') {
      return Theme.danger
    }
    if (lv === '中风险') {
      return Theme.warning
    }
    return Theme.success
  }

  private clusterOf(type: string): ClusterSummary {
    const list: ClusterSummary[] = clusterSummary(this.items)
    for (let i = 0; i < list.length; i++) {
      if (list[i].type === type) {
        return list[i]
      }
    }
    return { type: type, count: 0, avgCognitive: 0 }
  }

  @Styles card() {
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(10)
    .padding(14)
    .margin({ bottom: 12 })
  }

  @Builder sectionTitle(t: string) {
    Text(t)
      .fontSize(15)
      .fontWeight(FontWeight.Medium)
      .fontColor(Theme.textMain)
      .margin({ bottom: 10 })
  }

  @Builder legendRow() {
    Row() {
      ForEach(TYPE_LIST, (t: string, i: number) => {
        Row() {
          Circle()
            .width(8)
            .height(8)
            .fill(TYPE_COLOR_LIST[i])
            .margin({ right: 4 })
          Text(t)
            .fontSize(11)
            .fontColor(Theme.textSub)
        }
        .margin({ right: 10, bottom: 4 })
      }, (t: string) => t)
    }
    .width('100%')
    .margin({ bottom: 6 })
  }

  // 学生视角：我的一份档案
  @Builder myView() {
    Column() {
      Row() {
        Text('个人视图')
          .fontSize(11)
          .fontColor(Theme.primary)
          .backgroundColor('#EAF1FF')
          .borderRadius(4)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
        Text(this.myPred().studentId + ' · ' + this.myStat.cls + ' · ' + majorNameOf(this.myIdx))
          .fontSize(11)
          .fontColor(Theme.textSub)
          .margin({ left: 8 })
          .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 12 })

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        StatCard({ label: '我的认知能力', value: '' + this.me().cognitive, accent: Theme.primary, badge: '认' })
          .width('49%').margin({ bottom: 10 })
        StatCard({ label: '工作年限', value: '' + this.me().years + ' 年', accent: Theme.accent, badge: '年' })
          .width('49%').margin({ bottom: 10 })
        StatCard({ label: '我的预测 KPI', value: '' + this.myPred().kpi, accent: Theme.success, badge: 'K' })
          .width('49%').margin({ bottom: 10 })
        StatCard({
          label: '风险等级', value: this.myPred().level, accent: this.riskColor(), badge: '!',
          valueColor: this.riskColor()
        })
          .width('49%').margin({ bottom: 10 })
      }
      .width('100%')

      Text('以上四项取自《智享杯_HR_AI测评数据集》中本人档案（' + this.myPred().studentId + '），非全班汇总。')
        .fontSize(11)
        .fontColor(Theme.textSub)
        .lineHeight(18)
        .width('100%')
        .padding(10)
        .backgroundColor(Theme.bgNote)
        .borderRadius(8)
        .margin({ bottom: 12 })

      Column() {
        this.sectionTitle('我在班级中的位置')
        Row() {
          this.kvBlock('班级', this.myStat.cls)
          this.kvBlock('我的综合得分', '' + this.myStat.myScore)
          this.kvBlock('班级均分', '' + this.myStat.avg)
          this.kvBlock('班内排名', this.myStat.rank + '/' + this.myStat.size)
        }
        .width('100%')
        .margin({ bottom: 10 })
        Text('我 ' + this.myStat.myScore + ' 分，班级均分 ' + this.myStat.avg + ' 分；在 ' + this.myStat.size +
          ' 名同学中排第 ' + this.myStat.rank + ' 位。')
          .fontSize(12)
          .fontColor(Theme.textMain)
          .lineHeight(19)
          .width('100%')
      }
      .card()

      Column() {
        this.sectionTitle('我的人才分群')
        Row() {
          Text(this.myItem().type)
            .fontSize(12)
            .fontColor('#FFFFFF')
            .backgroundColor(Theme.primary)
            .borderRadius(4)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          Text('同群 ' + this.clusterOf(this.myItem().type).count + ' 人，平均认知 ' +
            this.clusterOf(this.myItem().type).avgCognitive)
            .fontSize(12)
            .fontColor(Theme.textSub)
            .margin({ left: 10 })
            .layoutWeight(1)
        }
        .width('100%')
        .margin({ bottom: 8 })
        Text('分群由 216 名候选人的认知能力与工作年限做 k-means 得到，我在图中的位置已标为「我」。')
          .fontSize(11)
          .fontColor(Theme.textSub)
          .lineHeight(18)
          .width('100%')
      }
      .card()

      Column() {
        this.sectionTitle('全班人才分布（我的位置已标注）')
        this.legendRow()
        ScatterChart({ items: this.items, chartHeight: 260, highlightId: this.myItem().id })
      }
      .card()

      Column() {
        this.sectionTitle('绩效影响因素（模型全局归因）')
        ShapBarChart({ features: SHAP_MAIN, chartHeight: 280 })
        Text('SHAP 反映整个模型对全体样本的归因排序，不是对我一个人的评分解释。')
          .fontSize(11)
          .fontColor(Theme.textSub)
          .margin({ top: 6 })
          .width('100%')
      }
      .card()
    }
    .width('100%')
  }

  @Builder kvBlock(k: string, v: string) {
    Column() {
      Text(v)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.textMain)
      Text(k)
        .fontSize(11)
        .fontColor(Theme.textSub)
        .margin({ top: 3 })
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }

  // 教师视角：全班汇总
  @Builder teacherView() {
    Column() {
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        StatCard({ label: '候选人总数', value: '' + DECISION_TOTAL, accent: Theme.primary, badge: '人' })
          .width('49%').margin({ bottom: 10 })
        StatCard({ label: '已录用', value: '' + DECISION_HIRED, accent: Theme.success, badge: '录' })
          .width('49%').margin({ bottom: 10 })
        StatCard({ label: '平均KPI', value: '' + AVG_KPI, accent: Theme.warning, badge: 'K' })
          .width('49%').margin({ bottom: 10 })
        StatCard({ label: '高风险员工', value: '' + highRiskCount(this.predictions), accent: Theme.danger, badge: '!', valueColor: Theme.danger })
          .width('49%').margin({ bottom: 10 })
      }
      .width('100%')

      Text('数据来源：《智享杯_HR_AI测评数据集》候选人信息表 216 例、绩效管理过程数据表 216 条、学生操作行为表 864 条，均为真实记录，页面数值刷新不变。本次实验候选人池 216 例，平台累计脱敏实训案例 5000+。')
        .fontSize(11)
        .fontColor(Theme.textSub)
        .lineHeight(18)
        .width('100%')
        .padding(10)
        .backgroundColor(Theme.bgNote)
        .borderRadius(8)
        .margin({ bottom: 12 })

      Column() {
        this.sectionTitle('班级概览（10 个教学班）')
        Row() {
          Text('班级').fontSize(11).fontColor(Theme.textSub).width('34%')
          Text('人数').fontSize(11).fontColor(Theme.textSub).width('22%').textAlign(TextAlign.End)
          Text('平均预测KPI').fontSize(11).fontColor(Theme.textSub).layoutWeight(1).textAlign(TextAlign.End)
        }
        .width('100%')
        .padding({ top: 4, bottom: 4 })
        .border({ width: { bottom: 1 }, color: Theme.border })
        ForEach(this.classStats, (c: ClassOverview, idx: number) => {
          Row() {
            Text(c.cls).fontSize(12).fontColor(Theme.textMain).width('34%')
            Text(c.size + ' 人').fontSize(12).fontColor(Theme.textMain).width('22%').textAlign(TextAlign.End)
            Text('' + c.avgKpi).fontSize(12).fontColor(Theme.accent).layoutWeight(1).textAlign(TextAlign.End)
          }
          .width('100%')
          .padding({ top: 6, bottom: 6 })
          .border({ width: { bottom: 1 }, color: Theme.border })
          .onClick(() => {
            // 跳转人才画像页并自动筛选到该班
            AppStorage.setOrCreate('pendingTalentFilter', idx)
            AppStorage.setOrCreate('navTab', 1)
          })
        }, (c: ClassOverview) => c.cls)
        Text('KPI 为各班学员对应档案的预测绩效均值，供横向比较；点击任一班可到「画像」页查看该班明细。')
          .fontSize(11)
          .fontColor(Theme.textSub)
          .lineHeight(18)
          .width('100%')
          .margin({ top: 8 })
      }
      .card()

      Column() {
        this.sectionTitle('人才聚类分群')
        Text('X 轴：认知能力　Y 轴：工作年限')
          .fontSize(11)
          .fontColor(Theme.textSub)
          .width('100%')
          .margin({ bottom: 6 })
        this.legendRow()
        ScatterChart({ items: this.items, chartHeight: 260 })
      }
      .card()

      Column() {
        this.sectionTitle('能力画像雷达图（示例候选人 C001）')
        RadarChart({ data: this.radar, chartHeight: 300 })
      }
      .card()

      Column() {
        this.sectionTitle('绩效影响因素（SHAP）')
        ShapBarChart({ features: SHAP_MAIN, chartHeight: 280 })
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
