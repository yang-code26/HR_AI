// SHAP 特征重要性横向条形图（升序排列，条越长影响越大）
// 对应 Web 版 ShapChart.vue
import { ShapItem } from '@hrai/datastore'
import { Theme } from '../common/Theme'

@Component
export struct ShapBarChart {
  @Prop @Watch('redraw') features: ShapItem[] = []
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
    if (w <= 0 || h <= 0 || this.features.length === 0) {
      return
    }
    ctx.clearRect(0, 0, w, h)

    const sorted: ShapItem[] = this.features.slice().sort((a: ShapItem, b: ShapItem) => a.importance - b.importance)
    const left: number = 108
    const right: number = w - 42
    const top: number = 10
    const bottom: number = h - 26
    const rowH: number = (bottom - top) / sorted.length
    const barH: number = rowH * 0.55

    let maxV: number = 0
    for (let i = 0; i < sorted.length; i++) {
      maxV = Math.max(maxV, sorted[i].importance)
    }
    const axisLen: number = right - left

    // 底部刻度轴
    ctx.strokeStyle = '#DFE3EA'
    ctx.lineWidth = 1
    ctx.beginPath()
    ctx.moveTo(left, bottom + 4)
    ctx.lineTo(right, bottom + 4)
    ctx.stroke()
    ctx.font = '11px sans-serif'
    ctx.fillStyle = Theme.textSub
    ctx.fillText('SHAP 重要性', left, bottom + 18)

    for (let i = 0; i < sorted.length; i++) {
      const it: ShapItem = sorted[i]
      const y: number = bottom - (i + 0.5) * rowH
      const len: number = axisLen * it.importance / (maxV > 0 ? maxV : 1)

      // 标签
      ctx.font = '12px sans-serif'
      ctx.fillStyle = Theme.textMain
      const label: string = it.feature
      const tw: number = ctx.measureText(label).width
      ctx.fillText(label, left - tw - 8, y + 4)

      // 条形（近似 ECharts 的左右渐变）
      ctx.fillStyle = '#2E86AB'
      ctx.fillRect(left, y - barH / 2, len, barH)
      ctx.fillStyle = 'rgba(131, 191, 246, 0.85)'
      ctx.fillRect(left, y - barH / 2, len * 0.35, barH)

      // 数值
      ctx.font = '11px sans-serif'
      ctx.fillStyle = Theme.textMain
      ctx.fillText('' + it.importance, left + len + 6, y + 4)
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
