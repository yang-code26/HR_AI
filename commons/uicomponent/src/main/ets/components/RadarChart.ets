// 能力画像雷达图：6 维、5 层网格
// 对应 Web 版 RadarChart.vue（ECharts radar）
import { RadarItem } from '@hrai/datastore'
import { Theme } from '../common/Theme'

@Component
export struct RadarChart {
  @Prop @Watch('redraw') data: RadarItem[] = []
  @Prop chartHeight: number = 360
  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)

  redraw(): void {
    this.draw()
  }

  draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx
    const w: number = ctx.width
    const h: number = ctx.height
    if (w <= 0 || h <= 0 || this.data.length === 0) {
      return
    }
    ctx.clearRect(0, 0, w, h)

    const cx: number = w / 2
    const cy: number = h / 2 + 6
    const radius: number = Math.min(w, h) * 0.32
    const n: number = this.data.length
    const angleStep: number = Math.PI * 2 / n

    // 同心网格（5 层，间隔填充交替色）
    for (let layer = 5; layer >= 1; layer--) {
      const r: number = radius * layer / 5
      ctx.beginPath()
      for (let i = 0; i < n; i++) {
        const a: number = -Math.PI / 2 + angleStep * i
        const x: number = cx + Math.cos(a) * r
        const y: number = cy + Math.sin(a) * r
        if (i === 0) {
          ctx.moveTo(x, y)
        } else {
          ctx.lineTo(x, y)
        }
      }
      ctx.closePath()
      ctx.fillStyle = layer % 2 === 0 ? '#F8F9FA' : '#FFFFFF'
      ctx.fill()
      ctx.strokeStyle = '#DFE3EA'
      ctx.lineWidth = 1
      ctx.stroke()
    }

    // 轴线
    for (let i = 0; i < n; i++) {
      const a: number = -Math.PI / 2 + angleStep * i
      ctx.beginPath()
      ctx.moveTo(cx, cy)
      ctx.lineTo(cx + Math.cos(a) * radius, cy + Math.sin(a) * radius)
      ctx.strokeStyle = '#DFE3EA'
      ctx.stroke()
    }

    // 数据多边形
    ctx.beginPath()
    for (let i = 0; i < n; i++) {
      const item: RadarItem = this.data[i]
      const ratio: number = Math.max(0, Math.min(1, item.value / (item.max > 0 ? item.max : 5)))
      const a: number = -Math.PI / 2 + angleStep * i
      const x: number = cx + Math.cos(a) * radius * ratio
      const y: number = cy + Math.sin(a) * radius * ratio
      if (i === 0) {
        ctx.moveTo(x, y)
      } else {
        ctx.lineTo(x, y)
      }
    }
    ctx.closePath()
    ctx.fillStyle = 'rgba(46, 134, 171, 0.28)'
    ctx.fill()
    ctx.strokeStyle = Theme.accent
    ctx.lineWidth = 2
    ctx.stroke()

    // 顶点
    for (let i = 0; i < n; i++) {
      const item: RadarItem = this.data[i]
      const ratio: number = Math.max(0, Math.min(1, item.value / (item.max > 0 ? item.max : 5)))
      const a: number = -Math.PI / 2 + angleStep * i
      const x: number = cx + Math.cos(a) * radius * ratio
      const y: number = cy + Math.sin(a) * radius * ratio
      ctx.beginPath()
      ctx.arc(x, y, 3, 0, Math.PI * 2)
      ctx.fillStyle = Theme.accent
      ctx.fill()
    }

    // 指标名
    ctx.font = '12px sans-serif'
    ctx.fillStyle = Theme.textMain
    for (let i = 0; i < n; i++) {
      const item: RadarItem = this.data[i]
      const a: number = -Math.PI / 2 + angleStep * i
      const x: number = cx + Math.cos(a) * (radius + 18)
      const y: number = cy + Math.sin(a) * (radius + 18) + 4
      const label: string = item.name
      const tw: number = ctx.measureText(label).width
      ctx.fillText(label, x - tw / 2, y)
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
