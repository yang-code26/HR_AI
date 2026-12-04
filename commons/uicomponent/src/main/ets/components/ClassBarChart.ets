// 各教学班综合得分柱状图 + 全体均值虚线
// 对应 Web 版 Report.vue 的 ECharts bar + markLine
import { ClassScore } from '@hrai/datastore'
import { Theme } from '../common/Theme'

@Component
export struct ClassBarChart {
  @Prop @Watch('redraw') scores: ClassScore[] = []
  @Prop chartHeight: number = 300
  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)

  redraw(): void {
    this.draw()
  }

  draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx
    const w: number = ctx.width
    const h: number = ctx.height
    if (w <= 0 || h <= 0 || this.scores.length === 0) {
      return
    }
    ctx.clearRect(0, 0, w, h)

    const left: number = 44
    const right: number = w - 14
    const top: number = 16
    const bottom: number = h - 30
    const plotW: number = right - left
    const plotH: number = bottom - top
    const slotW: number = plotW / this.scores.length
    const barW: number = Math.min(26, slotW * 0.55)
    const minV: number = 3.6
    const maxV: number = 4.5

    // 均值
    let sum: number = 0
    for (let i = 0; i < this.scores.length; i++) {
      sum += this.scores[i].value
    }
    const mean: number = sum / this.scores.length

    // 刻度
    ctx.font = '11px sans-serif'
    for (let v = 3.6; v <= 4.5; v += 0.3) {
      const y: number = bottom - (v - minV) / (maxV - minV) * plotH
      ctx.strokeStyle = '#EEF1F6'
      ctx.lineWidth = 1
      ctx.beginPath()
      ctx.moveTo(left, y)
      ctx.lineTo(right, y)
      ctx.stroke()
      ctx.fillStyle = Theme.textSub
      ctx.fillText(v.toFixed(1), 8, y + 4)
    }

    for (let i = 0; i < this.scores.length; i++) {
      const s: ClassScore = this.scores[i]
      const cx: number = left + slotW * (i + 0.5)
      const barH: number = (s.value - minV) / (maxV - minV) * plotH
      const color: string = s.value >= 4.1 ? Theme.accent : (s.value >= 3.98 ? Theme.warning : '#C0C4CC')
      ctx.fillStyle = color
      ctx.fillRect(cx - barW / 2, bottom - barH, barW, barH)

      ctx.fillStyle = Theme.textMain
      ctx.font = '10px sans-serif'
      const val: string = s.value.toFixed(2)
      ctx.fillText(val, cx - ctx.measureText(val).width / 2, bottom - barH - 5)

      ctx.fillStyle = Theme.textSub
      ctx.font = '10px sans-serif'
      ctx.fillText(s.cls, cx - ctx.measureText(s.cls).width / 2, bottom + 16)
    }

    const my: number = bottom - (mean - minV) / (maxV - minV) * plotH
    ctx.strokeStyle = Theme.warning
    ctx.lineWidth = 1
    ctx.setLineDash([5, 4])
    ctx.beginPath()
    ctx.moveTo(left, my)
    ctx.lineTo(right, my)
    ctx.stroke()
    ctx.setLineDash([])
    ctx.fillStyle = Theme.warning
    ctx.font = '11px sans-serif'
    ctx.fillText('均值 ' + mean.toFixed(3), right - 84, my - 5)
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
