// 各分组 AI 推荐通过率柱状图 + 4/5 法则基准虚线
// 对应 Web 版 BiasDetection.vue 的 ECharts bar + markLine
import { BiasGroup } from '@hrai/utils'
import { Theme } from '../common/Theme'

@Component
export struct BiasBarChart {
  @Prop @Watch('redraw') groups: BiasGroup[] = []
  @Prop @Watch('redraw') baseline: number = 0
  @Prop chartHeight: number = 320
  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)

  redraw(): void {
    this.draw()
  }

  draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx
    const w: number = ctx.width
    const h: number = ctx.height
    if (w <= 0 || h <= 0 || this.groups.length === 0) {
      return
    }
    ctx.clearRect(0, 0, w, h)

    // 按通过率升序，与 Web 版一致
    const sorted: BiasGroup[] = this.groups.slice().sort((a: BiasGroup, b: BiasGroup) => a.rate - b.rate)
    const left: number = 48
    const right: number = w - 16
    const top: number = 18
    const bottom: number = h - 34
    const plotW: number = right - left
    const plotH: number = bottom - top
    const slotW: number = plotW / sorted.length
    const barW: number = Math.min(46, slotW * 0.55)

    // 横向网格 + 百分比刻度
    ctx.font = '11px sans-serif'
    for (let p = 0; p <= 100; p += 20) {
      const y: number = bottom - p / 100 * plotH
      ctx.strokeStyle = '#EEF1F6'
      ctx.lineWidth = 1
      ctx.beginPath()
      ctx.moveTo(left, y)
      ctx.lineTo(right, y)
      ctx.stroke()
      ctx.fillStyle = Theme.textSub
      ctx.fillText(p + '%', 10, y + 4)
    }

    // 柱体
    for (let i = 0; i < sorted.length; i++) {
      const g: BiasGroup = sorted[i]
      const cx: number = left + slotW * (i + 0.5)
      const barH: number = g.rate / 1.0 * plotH
      ctx.fillStyle = g.flagged ? Theme.danger : Theme.primary
      ctx.fillRect(cx - barW / 2, bottom - barH, barW, barH)

      ctx.fillStyle = Theme.textMain
      ctx.font = '11px sans-serif'
      const val: string = (g.rate * 100).toFixed(1) + '%'
      ctx.fillText(val, cx - ctx.measureText(val).width / 2, bottom - barH - 6)

      ctx.fillStyle = Theme.textSub
      const name: string = g.name
      ctx.fillText(name, cx - ctx.measureText(name).width / 2, bottom + 18)
    }

    // 4/5 基准虚线
    const by: number = bottom - this.baseline * plotH
    ctx.strokeStyle = Theme.danger
    ctx.lineWidth = 1
    ctx.setLineDash([5, 4])
    ctx.beginPath()
    ctx.moveTo(left, by)
    ctx.lineTo(right, by)
    ctx.stroke()
    ctx.setLineDash([])

    const tip: string = '4/5 基准 ' + (this.baseline * 100).toFixed(1) + '%'
    ctx.fillStyle = Theme.danger
    ctx.font = '11px sans-serif'
    ctx.fillText(tip, right - ctx.measureText(tip).width, by - 6)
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
