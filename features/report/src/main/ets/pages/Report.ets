// 实验报告：概况、各班均分、ANOVA、效应量、结论
// 教师视角 = 全班实验结论 + 学生云端操作记录；学生视角 = 顶部多一张本人成绩单
import { Theme } from '@hrai/uicomponent'
import { ClassBarChart } from '@hrai/uicomponent'
import { AnovaItem, ClassScore, EffectItem, ANOVA, CLASS_SCORES, EFFECTS } from '@hrai/datastore'
import {
  ViewerRole, ClassStat, getViewer, classStatOf
} from '@hrai/datastore'
import { API_BASE_URLS, ProgressItem } from '@hrai/utils'
import { http } from '@kit.NetworkKit'

interface ProgressResp {
  ok: boolean
  progress?: ProgressItem[]
}

@Extend(Text)
function paraText() {
  .fontSize(12)
  .fontColor('#303133')
  .lineHeight(20)
  .width('100%')
  .margin({ bottom: 6 })
}
// @Entry
@Component
export struct Report {
  @State anova: AnovaItem[] = ANOVA
  @State scores: ClassScore[] = CLASS_SCORES
  @State effects: EffectItem[] = EFFECTS
  @State role: ViewerRole = 'teacher'
  @State myIdx: number = -1
  @State myStat: ClassStat = { cls: '', size: 0, avg: 0, myScore: 0, rank: 0 }
  @State progress: ProgressItem[] = []
  @State progressState: string = ''   // '' = 不展示 / loading / ok / offline

  aboutToAppear(): void {
    const v = getViewer()
    this.role = v.role
    this.myIdx = v.index
    if (v.role === 'student') {
      this.myStat = classStatOf(v.index)
    } else {
      this.fetchProgress()
    }
  }

  /** 教师：拉取学生云端操作记录（静默失败） */
  private async fetchProgress(): Promise<void> {
    this.progressState = 'loading'
    for (let i = 0; i < API_BASE_URLS.length; i++) {
      const req = http.createHttp()
      try {
        const resp = await req.request(API_BASE_URLS[i] + '/api/progress', {
          method: http.RequestMethod.GET,
          connectTimeout: 3000,
          readTimeout: 4000
        })
        if (resp.responseCode === 200) {
          const r = JSON.parse(resp.result as string) as ProgressResp
          if (r.ok && r.progress !== undefined) {
            this.progress = r.progress
            this.progressState = this.progress.length > 0 ? 'ok' : 'empty'
            return
          }
        }
      } catch (e) {
        // 换下一个地址
      } finally {
        req.destroy()
      }
    }
    this.progressState = 'offline'
  }

  private fmtTs(ts: string): string {
    // 2026-11-25T14:52:30.752Z → 11-25 14:52
    if (ts.length < 16) {
      return ts
    }
    return ts.substring(5, 10) + ' ' + ts.substring(11, 16)
  }

  /** 我的班级在 10 个班中的名次（按综合得分均分降序） */
  private classRank(): number {
    let rank: number = 1
    for (let i = 0; i < this.scores.length; i++) {
      if (this.scores[i].value > this.myStat.avg) {
        rank++
      }
    }
    return rank
  }

  private passText(): string {
    return this.myStat.myScore >= 4.0 ? '通过' : '未通过'
  }

  private passColor(): string {
    return this.myStat.myScore >= 4.0 ? Theme.success : Theme.danger
  }

  @Builder myScoreCard() {
    Column() {
      Row() {
        Text('个人视图')
          .fontSize(11)
          .fontColor(Theme.primary)
          .backgroundColor('#EAF1FF')
          .borderRadius(4)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
        Text(this.myStat.cls + ' · 本人成绩单')
          .fontSize(11)
          .fontColor(Theme.textSub)
          .margin({ left: 8 })
          .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Column() {
          Text('' + this.myStat.myScore)
            .fontSize(30)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.primary)
          Text('我的综合得分')
            .fontSize(11)
            .fontColor(Theme.textSub)
            .margin({ top: 4 })
        }
        .layoutWeight(1)

        Column() {
          Text(this.myStat.rank + ' / ' + this.myStat.size)
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.textMain)
          Text('班内排名')
            .fontSize(11)
            .fontColor(Theme.textSub)
            .margin({ top: 4 })
        }
        .layoutWeight(1)

        Column() {
          Text('' + this.myStat.avg)
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.textMain)
          Text('班级均分')
            .fontSize(11)
            .fontColor(Theme.textSub)
            .margin({ top: 4 })
        }
        .layoutWeight(1)

        Column() {
          Text(this.classRank() + ' / ' + this.scores.length)
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.textMain)
          Text('班级在 10 班排名')
            .fontSize(11)
            .fontColor(Theme.textSub)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 10 })

      Row() {
        Text('AI 推荐通过线 4.0（5 点量表）：' + this.passText())
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .backgroundColor(this.passColor())
          .borderRadius(4)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
        Blank()
      }
      .width('100%')

      Text('下面的群体结论是全班 216 人的统计结果，我这一份成绩单来自同一批测评记录。')
        .fontSize(11)
        .fontColor(Theme.textSub)
        .lineHeight(18)
        .width('100%')
        .margin({ top: 8 })
    }
    .card()
  }

  private pText(p: number): string {
    return p < 0.001 ? '<0.001' : p.toFixed(4)
  }

  private effectColor(level: string): string {
    if (level === '大') {
      return Theme.danger
    }
    if (level === '中') {
      return Theme.warning
    }
    return '#909399'
  }

  @Styles card() {
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(10)
    .padding(14)
    .margin({ bottom: 12 })
  }

  @Builder kv(k: string, v: string) {
    Row() {
      Text(k)
        .fontSize(12)
        .fontColor(Theme.textSub)
        .width(96)
      Text(v)
        .fontSize(12)
        .fontColor(Theme.textMain)
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
    .border({ width: { bottom: 1 }, color: Theme.border })
  }

  @Builder title(t: string) {
    Text(t)
      .fontSize(15)
      .fontWeight(FontWeight.Medium)
      .fontColor(Theme.textMain)
      .margin({ bottom: 8 })
  }

  build() {
    Scroll() {
      Column() {
        if (this.role === 'student') {
          this.myScoreCard()
        } else {
          Column() {
            Row() {
              this.title('〇、学生实验记录（云端上报）')
              Blank()
              Text('刷新')
                .fontSize(12)
                .fontColor(Theme.accent)
                .onClick(() => {
                  this.fetchProgress()
                })
            }
            .width('100%')

            if (this.progressState === 'loading') {
              Text('正在读取云端记录……')
                .fontSize(12)
                .fontColor(Theme.textSub)
                .width('100%')
            } else if (this.progressState === 'offline') {
              Text('云端服务未启动，暂无法读取记录（启动 HR_AI/server 后点「刷新」）。')
                .fontSize(12)
                .fontColor(Theme.textSub)
                .width('100%')
            } else if (this.progressState === 'empty') {
              Text('还没有学生上报记录。学生登录并浏览页面后会自动上报。')
                .fontSize(12)
                .fontColor(Theme.textSub)
                .width('100%')
            } else {
              Row() {
                Text('学号').fontSize(11).fontColor(Theme.textSub).width('26%')
                Text('操作次数').fontSize(11).fontColor(Theme.textSub).width('20%').textAlign(TextAlign.Center)
                Text('最近动作').fontSize(11).fontColor(Theme.textSub).width('28%')
                Text('最近时间').fontSize(11).fontColor(Theme.textSub).layoutWeight(1).textAlign(TextAlign.End)
              }
              .width('100%')
              .padding({ top: 4, bottom: 4 })
              .border({ width: { bottom: 1 }, color: Theme.border })
              ForEach(this.progress, (p: ProgressItem) => {
                Row() {
                  Text(p.studentNo).fontSize(12).fontColor(Theme.textMain).width('26%')
                  Text('' + p.count).fontSize(12).fontColor(Theme.accent).width('20%').textAlign(TextAlign.Center)
                  Text(p.lastAction).fontSize(12).fontColor(Theme.textMain).width('28%')
                  Text(this.fmtTs(p.lastTs)).fontSize(11).fontColor(Theme.textSub).layoutWeight(1).textAlign(TextAlign.End)
                }
                .width('100%')
                .padding({ top: 6, bottom: 6 })
                .border({ width: { bottom: 1 }, color: Theme.border })
              }, (p: ProgressItem) => p.studentNo)
              Text('学生在端上每次登录与切换页面都会上报；此处按操作次数降序展示。')
                .fontSize(11)
                .fontColor(Theme.textSub)
                .lineHeight(18)
                .width('100%')
                .margin({ top: 8 })
            }
          }
          .card()
        }

        Column() {
          this.title('一、实验概况')
          this.kv('参与班级', 'HR2401 ~ HR2410（10 个班级）')
          this.kv('样本量', '216 人（10 个班，每班 20~23 人）')
          this.kv('数据来源', '智享杯 HR-AI 测评数据集（216 案例）')
          this.kv('分析方法', '单因素 ANOVA + Cohen\'s d 效应量')
          this.kv('前测均值区间', '80.4 ~ 84.1 分（各班基线可比）')
          this.kv('测评维度', '数据敏感度、伦理判断、沟通、决策质量、AI 协作')
        }
        .card()

        Column() {
          this.title('二、各班级综合得分对比')
          ClassBarChart({ scores: this.scores, chartHeight: 260 })
        }
        .card()

        Column() {
          this.title('三、组间显著性检验（单因素 ANOVA）')
          Row() {
            Text('测评指标').fontSize(11).fontColor(Theme.textSub).width('34%')
            Text('F 统计量').fontSize(11).fontColor(Theme.textSub).width('22%')
            Text('p 值').fontSize(11).fontColor(Theme.textSub).width('24%')
            Text('判定').fontSize(11).fontColor(Theme.textSub).layoutWeight(1)
          }
          .width('100%')
          .padding({ top: 4, bottom: 6 })
          .border({ width: { bottom: 1 }, color: Theme.border })

          ForEach(this.anova, (a: AnovaItem) => {
            Row() {
              Text(a.metric).fontSize(12).fontColor(Theme.textMain).width('34%')
              Text('' + a.f).fontSize(12).fontColor(Theme.textMain).width('22%')
              Text(this.pText(a.p)).fontSize(12).fontColor(Theme.textMain).width('24%')
              Row() {
                Text(a.sig ? '显著' : '不显著')
                  .fontSize(11)
                  .fontColor('#FFFFFF')
                  .backgroundColor(a.sig ? Theme.success : '#C0C4CC')
                  .borderRadius(4)
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              }
              .layoutWeight(1)
            }
            .width('100%')
            .padding({ top: 8, bottom: 8 })
            .border({ width: { bottom: 1 }, color: Theme.border })
          }, (a: AnovaItem) => a.metric)
        }
        .card()

        Column() {
          this.title('四、组间效应量（Cohen\'s d，按 |d| 降序）')
          ForEach(this.effects, (e: EffectItem) => {
            Row() {
              Text(e.pair).fontSize(12).fontColor(Theme.textMain).layoutWeight(1)
              Text('d = ' + e.d).fontSize(12).fontColor(Theme.textMain).width(80).textAlign(TextAlign.End)
              Text(e.level)
                .fontSize(11)
                .fontColor('#FFFFFF')
                .backgroundColor(this.effectColor(e.level))
                .borderRadius(4)
                .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                .margin({ left: 10 })
            }
            .width('100%')
            .padding({ top: 8, bottom: 8 })
            .border({ width: { bottom: 1 }, color: Theme.border })
          }, (e: EffectItem) => e.pair)
        }
        .card()

        Column() {
          this.title('五、结论与建议')
          Text('1. 十个教学班前测总分无显著差异（F=0.399, p=0.754），四组前测亦无显著差异，组间基线可比，实验设计有效。')
            .paraText()
          Text('2. 实验组A 在决策质量、数据敏感度、AI 协作及综合得分上显著优于对照组B（决策质量 F=12.35, p<0.001），验证 H1。')
            .paraText()
          Text('3. 实验组D 与对照组B 的效应量 Cohen\'s d=0.83（大效应），实验组A 与对照组B 为 0.78（中等偏大），说明 AI 沙盘对 HR 决策能力有实质提升。')
            .paraText()
          Text('4. 实验组D 在伦理判断维度显著高于实验组A（d=0.51），验证 H4；建议保持 AI 建议采纳率在 60%~70% 的适度区间，并继续强化伦理判断模块。')
            .paraText()
        }
        .card()

        Column() {
          this.title('六、局限与展望')
          Text('1. 沟通能力指标未达统计显著（F=1.926, p=0.126），可能与单班样本量（20~23 人）有关，后续可扩大样本复核。')
            .paraText()
          Text('2. 数据为两学期单轮测评截面，缺少逐轮纵向追踪，尚不能推断因果。')
            .paraText()
          Text('3. 未来可补充逐轮前后测配对比较，进一步验证干预效果的持续性。')
            .paraText()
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
