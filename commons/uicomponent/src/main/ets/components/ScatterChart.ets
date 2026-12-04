// 候选人聚类散点图：X 轴认知能力（40~100），Y 轴工作年限（0~10）
// 对应 Web 版 ClusterChart.vue（ECharts scatter）
import { TalentItem } from '@hrai/utils'
import { Theme, typeColor } from '../common/Theme'

@Component
export struct ScatterChart {
  @Prop @Watch('redraw') items: TalentItem[] = []
  @Prop chartHeight: number = 360
  // 学生视角：把本人的点画大并标注，其余点作为全班底图
  @Prop @Watch('redraw') highlightId: string = ''
  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)

  redraw(): void {
    this.draw()
  }

  draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx
    const w: number = ctx.width
    const h: number = ctx.height
    if (w <= 0 || h <= 0) {
      return
    }
    ctx.clearRect(0, 0, w, h)

    const left: number = 46
    const right: number = w - 18
    const top: number = 16
    const bottom: number = h - 30
    const plotW: number = right - left
    const plotH: number = bottom - top

    // 网格与刻度
    ctx.strokeStyle = '#E8EAF0'
    ctx.lineWidth = 1
    ctx.font = '11px sans-serif'
    ctx.fillStyle = Theme.textSub
    for (let v = 40; v <= 100; v += 10) {
      const x: number = left + (v - 40) / 60 * plotW
      ctx.beginPath()
      ctx.moveTo(x, top)
      ctx.lineTo(x, bottom)
      ctx.stroke()
      ctx.fillText('' + v, x - 8, bottom + 16)
    }
    for (let y = 0; y <= 10; y += 2) {
      const py: number = bottom - y / 10 * plotH
      ctx.beginPath()
      ctx.moveTo(left, py)
      ctx.lineTo(right, py)
      ctx.stroke()
      ctx.fillText('' + y, left - 18, py + 4)
    }

    // 轴名
    ctx.fillStyle = Theme.textMain
    ctx.font = '12px sans-serif'
    ctx.fillText('认知能力', left + plotW / 2 - 24, h - 8)
    ctx.save()
    ctx.translate(12, top + plotH / 2 + 20)
    ctx.rotate(-Math.PI / 2)
    ctx.fillText('工作年限', 0, 0)
    ctx.restore()

    // 散点（先画全班，再单独强调本人，避免被后画的点盖住）
    for (let i = 0; i < this.items.length; i++) {
      const it: TalentItem = this.items[i]
      if (this.highlightId.length > 0 && it.id === this.highlightId) {
        continue
      }
      const cx: number = left + (Math.max(40, Math.min(100, it.cognitive)) - 40) / 60 * plotW
      const cy: number = bottom - Math.max(0, Math.min(10, it.years)) / 10 * plotH
      ctx.beginPath()
      ctx.arc(cx, cy, 4, 0, Math.PI * 2)
      ctx.fillStyle = typeColor(it.type)
      ctx.fill()
      ctx.strokeStyle = '#FFFFFF'
      ctx.lineWidth = 1
      ctx.stroke()
    }

    if (this.highlightId.length > 0) {
      for (let i = 0; i < this.items.length; i++) {
        const it: TalentItem = this.items[i]
        if (it.id !== this.highlightId) {
          continue
        }
        const cx: number = left + (Math.max(40, Math.min(100, it.cognitive)) - 40) / 60 * plotW
        const cy: number = bottom - Math.max(0, Math.min(10, it.years)) / 10 * plotH
        // 外圈光晕
        ctx.beginPath()
        ctx.arc(cx, cy, 11, 0, Math.PI * 2)
        ctx.fillStyle = 'rgba(47, 107, 255, 0.16)'
        ctx.fill()
        ctx.beginPath()
        ctx.arc(cx, cy, 6.5, 0, Math.PI * 2)
        ctx.fillStyle = Theme.primary
        ctx.fill()
        ctx.strokeStyle = '#FFFFFF'
        ctx.lineWidth = 2
        ctx.stroke()
        ctx.fillStyle = Theme.primary
        ctx.font = 'bold 11px sans-serif'
        ctx.fillText('我', cx + 13, cy + 4)
      }
    }
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height(this.chartHeight)
      .backgroundColor(Theme.bgCard)
      .onReady(() => {
        this.draw()
      })
  }
}
