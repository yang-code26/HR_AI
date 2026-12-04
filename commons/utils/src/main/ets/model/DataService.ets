// 业务数据层：原 Web 版的「内置 Mock 数据层」在鸿蒙端改为本地计算，无网络请求。
// KMeans 分群、绩效预测、4/5 法则偏见检测三个算法与 Web 版 mock/index.js 逐行对应。
import {
  CANDIDATES, CandidateRec, PERFORMANCE, PerfRec,
  STUDENTS, StudentRec, MAJORS, CLASSES
} from '@hrai/datastore'

export interface TalentItem {
  id: string
  cognitive: number
  years: number
  type: string
}

export interface ClusterSummary {
  type: string
  count: number
  avgCognitive: number
}

export interface Prediction {
  studentId: string
  employeeId: string
  kpi: number
  level: string
}

export interface BiasGroup {
  name: string
  samples: number
  passed: number
  rate: number
  avg: number
  flagged: boolean
}

export interface BiasResult {
  dimension: string
  dimName: string
  groups: BiasGroup[]
  baseline: number
  ratio: number
  flaggedNames: string[]
  total: number
  protectedDim: boolean
  message: string
}

const TYPE_ORDER: string[] = ['高潜精英型', '创新型', '外向开拓型', '稳健执行型']

interface KMeansResult {
  labels: number[]
  centers: number[][]
}

/** 简易 k-means（与 Web 版 mock/index.js 的 kmeans 同参数、同初值策略） */
function kmeans(points: number[][], k: number, maxIter: number = 30): KMeansResult {
  const centers: number[][] = []
  for (let i = 0; i < k; i++) {
    const idx: number = Math.floor(i * points.length / k) < points.length
      ? Math.floor(i * points.length / k) : i % points.length
    centers.push([points[idx][0], points[idx][1]])
  }
  const labels: number[] = []
  for (let i = 0; i < points.length; i++) {
    labels.push(0)
  }
  for (let t = 0; t < maxIter; t++) {
    let moved: boolean = false
    for (let i = 0; i < points.length; i++) {
      let best: number = 0
      let bestD: number = Number.MAX_VALUE
      for (let j = 0; j < centers.length; j++) {
        const d: number = Math.pow(points[i][0] - centers[j][0], 2) + Math.pow(points[i][1] - centers[j][1], 2)
        if (d < bestD) {
          bestD = d
          best = j
        }
      }
      if (labels[i] !== best) {
        labels[i] = best
        moved = true
      }
    }
    for (let j = 0; j < k; j++) {
      let sx: number = 0
      let sy: number = 0
      let n: number = 0
      for (let i = 0; i < points.length; i++) {
        if (labels[i] === j) {
          sx += points[i][0]
          sy += points[i][1]
          n++
        }
      }
      if (n > 0) {
        centers[j] = [sx / n, sy / n]
      }
    }
    if (!moved) {
      break
    }
  }
  return { labels: labels, centers: centers }
}

/** 人才画像：对 216 名候选人做 k-means，簇心认知分从高到低映射为四类人才 */
export function groupCandidates(k: number = 4): TalentItem[] {
  const points: number[][] = CANDIDATES.map((c: CandidateRec) => [c.cognitive, c.years])
  const res: KMeansResult = kmeans(points, k)
  const order: number[] = res.centers.map((c: number[], i: number) => i)
  order.sort((a: number, b: number) => res.centers[b][0] - res.centers[a][0])
  const typeOf: number[] = new Array<number>(k).fill(0)
  for (let rank = 0; rank < order.length; rank++) {
    typeOf[order[rank]] = rank % TYPE_ORDER.length
  }
  const items: TalentItem[] = []
  for (let i = 0; i < CANDIDATES.length; i++) {
    const c: CandidateRec = CANDIDATES[i]
    items.push({
      id: c.id,
      cognitive: c.cognitive,
      years: c.years,
      type: TYPE_ORDER[typeOf[res.labels[i]]]
    })
  }
  return items
}

export function clusterSummary(items: TalentItem[]): ClusterSummary[] {
  const out: ClusterSummary[] = []
  for (let t = 0; t < TYPE_ORDER.length; t++) {
    const type: string = TYPE_ORDER[t]
    let n: number = 0
    let sum: number = 0
    for (let i = 0; i < items.length; i++) {
      if (items[i].type === type) {
        n++
        sum += items[i].cognitive
      }
    }
    out.push({
      type: type,
      count: n,
      avgCognitive: n > 0 ? Number((sum / n).toFixed(1)) : 0
    })
  }
  return out
}

/** 绩效预测：线性打分模型，权重排序对齐 SHAP（OKR > 协作 > AI 采纳 > 响应 > 冲击 > 调整） */
export function predictAll(): Prediction[] {
  const out: Prediction[] = []
  for (let i = 0; i < PERFORMANCE.length; i++) {
    const r: PerfRec = PERFORMANCE[i]
    let kpi: number = 50
      + r.okr * 30
      + r.collab * 0.8
      + r.aiView * 0.3
      + r.adjust * 1.0
      - r.respTime * 1.2
      - r.events * 1.5
      + r.impact * 10
    kpi = Math.max(40, Math.min(99, kpi))
    const predicted: number = Number(kpi.toFixed(1))
    const level: string = predicted < 70 ? '高风险' : (predicted < 80 ? '中风险' : '正常')
    out.push({
      studentId: r.studentId,
      employeeId: r.employeeId,
      kpi: predicted,
      level: level
    })
  }
  return out
}

export function highRiskCount(list: Prediction[]): number {
  let n: number = 0
  for (let i = 0; i < list.length; i++) {
    if (list[i].level === '高风险') {
      n++
    }
  }
  return n
}

export function avgPredictedKpi(list: Prediction[]): number {
  if (list.length === 0) {
    return 0
  }
  let s: number = 0
  for (let i = 0; i < list.length; i++) {
    s += list[i].kpi
  }
  return Number((s / list.length).toFixed(1))
}

const PASS_THRESHOLD: number = 4.0

/** 偏见检测：按 gender / major / klass 分桶，4/5 法则（EEOC）判定不利影响 */
export function detectBias(dimension: string): BiasResult {
  const isGender: boolean = dimension === 'gender'
  const isMajor: boolean = dimension === 'major'
  const dimName: string = isGender ? '性别' : (isMajor ? '专业' : '教学班')
  const protectedDim: boolean = isGender

  const names: string[] = []
  const samples: number[] = []
  const passed: number[] = []
  const sums: number[] = []

  for (let i = 0; i < STUDENTS.length; i++) {
    const s: StudentRec = STUDENTS[i]
    let name: string = ''
    if (isGender) {
      name = s.gender === 0 ? '男性' : '女性'
    } else if (isMajor) {
      name = MAJORS[s.major]
    } else {
      name = CLASSES[s.klass]
    }
    let idx: number = names.indexOf(name)
    if (idx < 0) {
      names.push(name)
      samples.push(0)
      passed.push(0)
      sums.push(0)
      idx = names.length - 1
    }
    samples[idx] += 1
    if (s.score >= PASS_THRESHOLD) {
      passed[idx] += 1
    }
    sums[idx] += s.score
  }

  const groups: BiasGroup[] = []
  let maxRate: number = 0
  let minRate: number = 1
  for (let i = 0; i < names.length; i++) {
    const rate: number = Number((passed[i] / samples[i]).toFixed(3))
    maxRate = Math.max(maxRate, rate)
    minRate = Math.min(minRate, rate)
    groups.push({
      name: names[i],
      samples: samples[i],
      passed: passed[i],
      rate: rate,
      avg: Number((sums[i] / samples[i]).toFixed(3)),
      flagged: false
    })
  }

  const baseline: number = Number((0.8 * maxRate).toFixed(3))
  const ratio: number = Number((minRate / maxRate).toFixed(3))
  const flaggedNames: string[] = []
  for (let i = 0; i < groups.length; i++) {
    if (groups[i].rate < baseline) {
      groups[i].flagged = true
      flaggedNames.push(groups[i].name)
    }
  }

  let message: string = ''
  if (flaggedNames.length > 0 && protectedDim) {
    message = `检测完成：${dimName}维度中 ${flaggedNames.join('、')} 分组通过率低于最高分组的 80%（极值比 ${ratio}），触发 4/5 法则预警`
  } else if (flaggedNames.length > 0) {
    message = `检测完成：${dimName}维度中 ${flaggedNames.join('、')} 分组通过率低于最高分组的 80%（极值比 ${ratio}）。注意：${dimName}不属于受法律保护的人口学属性，该差异反映的是教学干预效果不均，而非算法偏见`
  } else {
    message = `检测完成：${dimName}维度各分组通过率极值比 ${ratio}（≥ 0.8），未发现显著不利影响`
  }

  return {
    dimension: dimension,
    dimName: dimName,
    groups: groups,
    baseline: baseline,
    ratio: ratio,
    flaggedNames: flaggedNames,
    total: STUDENTS.length,
    protectedDim: protectedDim,
    message: message
  }
}
