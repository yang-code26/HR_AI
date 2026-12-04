// 人才画像：k-means 分群汇总 + 候选人明细（点行看雷达）
// 教师视角 = 216 例明细；学生视角 = 本人档案与所在分群
import { Theme, typeColor } from '@hrai/uicomponent'
import { ScatterChart } from '@hrai/uicomponent'
import { RadarChart } from '@hrai/uicomponent'
import {
  TalentItem, ClusterSummary, groupCandidates, clusterSummary
} from '@hrai/utils'
import {
  RadarItem, ViewerRole, getViewer, candidateAt, classNameOf, majorNameOf, classStatOf, ClassStat,
  CLASSES, classIndexOf
} from '@hrai/datastore'

@Component
export struct TalentProfile {
  @State items: TalentItem[] = []
  @State allItems: TalentItem[] = []
  @State filterKlass: number = -1
  @State summary: ClusterSummary[] = []
  @State showRadar: boolean = false
  @State radarTitle: string = ''
  @State radarData: RadarItem[] = []
  @State role: ViewerRole = 'teacher'
  @State myIdx: number = -1
  @State myStat: ClassStat = { cls: '', size: 0, avg: 0, myScore: 0, rank: 0 }

  aboutToAppear(): void {
    const v = getViewer()
    this.role = v.role
    this.myIdx = v.index
    const all: TalentItem[] = groupCandidates(4)
    this.allItems = all
    this.items = all
    this.summary = clusterSummary(all)
    if (v.role === 'student') {
      this.myStat = classStatOf(v.index)
      this.radarTitle = '我的能力画像（' + candidateAt(v.index).id + '）'
      this.radarData = this.radarOf(all[v.index])
      this.showRadar = true
    } else {
      // 消费驾驶舱「班级概览」行的跳转请求：自动选中对应班级
      const pending: number | undefined = AppStorage.get<number>('pendingTalentFilter')
      if (pending !== undefined && pending >= 0) {
        this.applyFilter(pending)
        AppStorage.setOrCreate('pendingTalentFilter', -1)
      }
    }
  }

  private radarOf(it: TalentItem): RadarItem[] {
    return [
      { name: '认知能力', value: Number((it.cognitive / 20).toFixed(2)), max: 5 },
      { name: '工作经验', value: Math.min(it.years / 2, 5), max: 5 },
      { name: '开放性', value: 4.0, max: 5 },
      { name: '尽责性', value: 4.2, max: 5 },
      { name: '外向性', value: 3.5, max: 5 },
      { name: '宜人性', value: 4.0, max: 5 }
    ]
  }

  private onRowClick(it: TalentItem): void {
    this.radarTitle = '候选人 ' + it.id
    this.radarData = this.radarOf(it)
    this.showRadar = true
  }

  /** 教师：按教学班筛选散点图与明细列表（-1 = 全部） */
  private applyFilter(k: number): void {
    this.filterKlass = k
    if (k < 0) {
      this.items = this.allItems
      return
    }
    const out: TalentItem[] = []
    for (let i = 0; i < this.allItems.length; i++) {
      if (classIndexOf(i) === k) {
        out.push(this.allItems[i])
      }
    }
    this.items = out
  }

  private myItem(): TalentItem {
    return this.items.length > this.myIdx && this.myIdx >= 0
      ? this.items[this.myIdx]
      : { id: '', cognitive: 0, years: 0, type: '' }
  }

  private clusterOf(type: string): ClusterSummary {
    for (let i = 0; i < this.summary.length; i++) {
      if (this.summary[i].type === type) {
        return this.summary[i]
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

  @Builder headerRow() {
    Row() {
      Text('ID').fontSize(11).fontColor(Theme.textSub).width('22%')
      Text('人才类型').fontSize(11).fontColor(Theme.textSub).width('30%')
      Text('认知').fontSize(11).fontColor(Theme.textSub).width('20%')
      Text('年限').fontSize(11).fontColor(Theme.textSub).width('18%')
      Text('雷达').fontSize(11).fontColor(Theme.textSub).layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
    .border({ width: { bottom: 1 }, color: Theme.border })
  }

  @Builder rowOf(it: TalentItem) {
    Row() {
      Text(it.id).fontSize(12).fontColor(Theme.textMain).width('22%')
      Row() {
        Text(it.type)
          .fontSize(11)
          .fontColor('#FFFFFF')
          .backgroundColor(typeColor(it.type))
          .borderRadius(4)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
      }
      .width('30%')
      Text('' + it.cognitive).fontSize(12).fontColor(Theme.textMain).width('20%')
      Text('' + it.years + ' 年').fontSize(12).fontColor(Theme.textMain).width('18%')
      Text('查看').fontSize(12).fontColor(Theme.accent).layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .border({ width: { bottom: 1 }, color: Theme.border })
  }

  @Builder viewTag() {
    Row() {
      Text('个人视图')
        .fontSize(11)
        .fontColor(Theme.primary)
        .backgroundColor('#EAF1FF')
        .borderRadius(4)
        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
      Text(this.myItem().id + ' · ' + classNameOf(this.myIdx) + ' · ' + majorNameOf(this.myIdx) +
        ' · 班内第 ' + this.myStat.rank + '/' + this.myStat.size)
        .fontSize(11)
        .fontColor(Theme.textSub)
        .margin({ left: 8 })
        .layoutWeight(1)
    }
    .width('100%')
    .margin({ bottom: 12 })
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

  build() {
    Scroll() {
      Column() {
        if (this.role === 'student') {
          this.viewTag()
        } else {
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
        }

        Column() {
          Text(this.role === 'student' ? '我的位置（全班 216 人分群）' : 'AI 人才画像分析')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.textMain)
            .margin({ bottom: 10 })
          ScatterChart({
            items: this.items,
            chartHeight: 240,
            highlightId: this.role === 'student' ? this.myItem().id : ''
          })
        }
        .card()

        if (this.role === 'student') {
          Column() {
            Text('我所在的分群')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.textMain)
              .margin({ bottom: 10 })
            Row() {
              Circle().width(8).height(8).fill(typeColor(this.myItem().type)).margin({ right: 8 })
              Text(this.myItem().type).fontSize(13).fontColor(Theme.textMain).layoutWeight(1)
              Text('同群 ' + this.clusterOf(this.myItem().type).count + ' 人')
                .fontSize(13)
                .fontColor(Theme.textMain)
                .width(80)
                .textAlign(TextAlign.End)
              Text('平均认知 ' + this.clusterOf(this.myItem().type).avgCognitive)
                .fontSize(12)
                .fontColor(Theme.textSub)
                .width(100)
                .textAlign(TextAlign.End)
            }
            .width('100%')
            .padding({ top: 7, bottom: 7 })
            .border({ width: { bottom: 1 }, color: Theme.border })
            Text('我的认知能力 ' + this.myItem().cognitive + '，工作年限 ' + this.myItem().years + ' 年。')
              .fontSize(12)
              .fontColor(Theme.textSub)
              .margin({ top: 8 })
              .width('100%')
          }
          .card()
        } else {
          Column() {
            Text('人才分群汇总')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.textMain)
              .margin({ bottom: 10 })
            ForEach(this.summary, (s: ClusterSummary) => {
              Row() {
                Circle().width(8).height(8).fill(typeColor(s.type)).margin({ right: 8 })
                Text(s.type).fontSize(13).fontColor(Theme.textMain).layoutWeight(1)
                Text('' + s.count + ' 人').fontSize(13).fontColor(Theme.textMain).width(66).textAlign(TextAlign.End)
                Text('平均认知 ' + s.avgCognitive).fontSize(12).fontColor(Theme.textSub).width(100).textAlign(TextAlign.End)
              }
              .width('100%')
              .padding({ top: 7, bottom: 7 })
              .border({ width: { bottom: 1 }, color: Theme.border })
            }, (s: ClusterSummary) => s.type)
          }
          .card()
        }

        Column() {
          if (this.showRadar) {
            Text(this.radarTitle)
              .fontSize(14)
              .fontColor(Theme.accent)
              .margin({ bottom: 8 })
            RadarChart({ data: this.radarData, chartHeight: 280 })
            Text('认知能力、工作经验取自本人档案；开放性、尽责性、外向性、宜人性为课程画像模板示例值。')
              .fontSize(11)
              .fontColor(Theme.textSub)
              .lineHeight(18)
              .width('100%')
              .margin({ top: 6 })
          } else {
            Text('点击下方任一候选人行，查看其能力雷达图')
              .fontSize(12)
              .fontColor(Theme.textSub)
              .margin({ bottom: 4 })
          }
        }
        .card()

        Column() {
          Text(this.role === 'student' ? '我的档案' : '候选人详情（' + this.items.length + ' 例）')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.textMain)
            .margin({ bottom: 6 })
          this.headerRow()
          if (this.role === 'student') {
            this.rowOf(this.myItem())
          } else {
            List() {
              ForEach(this.items, (it: TalentItem) => {
                ListItem() {
                  this.rowOf(it)
                }
                .onClick(() => {
                  this.onRowClick(it)
                })
              }, (it: TalentItem) => it.id)
            }
            .width('100%')
            .height(360)
            .scrollBar(BarState.Off)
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
