// 主题与配色：沿用 Web 版（Element Plus 默认色板 + 论文图表配色）
export class Theme {
  static readonly primary: string = '#5470C6'
  static readonly success: string = '#91CC75'
  static readonly warning: string = '#FAC858'
  static readonly danger: string = '#EE6666'
  static readonly accent: string = '#2E86AB'
  static readonly textMain: string = '#303133'
  static readonly textSub: string = '#909399'
  static readonly border: string = '#EBEEF5'
  static readonly bgPage: string = '#F0F2F5'
  static readonly bgCard: string = '#FFFFFF'
  static readonly bgNote: string = '#F4F4F5'
  static readonly sidebar: string = '#001529'
}

// 四类人才配色（与 Web 版 ClusterChart colorMap 一致）
export const TYPE_LIST: string[] = ['高潜精英型', '创新型', '外向开拓型', '稳健执行型']
export const TYPE_COLOR_LIST: string[] = ['#5470C6', '#91CC75', '#FAC858', '#EE6666']

export function typeColor(type: string): string {
  const idx: number = TYPE_LIST.indexOf(type)
  return idx >= 0 ? TYPE_COLOR_LIST[idx] : '#909399'
}
