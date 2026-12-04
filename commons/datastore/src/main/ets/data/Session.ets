// 当前登录视角：学生只看自己那一份档案，教师看全班 216 人
// 三张表（候选人 / 绩效 / 学员）按序号一一对应：C001 ↔ S2026001 ↔ E001
import {
  CANDIDATES, CandidateRec, PERFORMANCE, PerfRec,
  STUDENTS, StudentRec, MAJORS, CLASSES
} from './DataSet'

export type ViewerRole = 'student' | 'teacher'

export interface Viewer {
  role: ViewerRole
  index: number // 学生：0..215；教师：-1
}

export interface ClassStat {
  cls: string
  size: number
  avg: number
  myScore: number
  rank: number
}

const TOTAL: number = CANDIDATES.length

// 默认按教师视角（全班），登录后由入口页写入实际身份
let viewer: Viewer = { role: 'teacher', index: -1 }

/**
 * 手机号 → 学员档案的稳定映射：同一账号每次登录都落在同一份档案。
 * 演示版用账号自动绑定；正式版应由学号直接对应档案号。
 */
export function bindIndex(phone: string): number {
  let h: number = 7
  for (let i = 0; i < phone.length; i++) {
    h = (h * 131 + phone.charCodeAt(i)) % 1000003
  }
  return h % TOTAL
}

/** 登录成功后写入当前视角 */
export function setViewer(role: ViewerRole, phone: string, studentNo?: string): void {
  let idx: number = -1
  if (role === 'student') {
    // 学号直接对应档案号：S2026xxx → 第 xxx 号档案；无学号时退回手机号散列映射
    idx = studentNo !== undefined && studentNo.length === 8
      ? Number(studentNo.substring(5)) - 1
      : bindIndex(phone)
    if (idx < 0 || idx >= TOTAL) {
      idx = bindIndex(phone)
    }
  }
  viewer = { role: role, index: idx }
}

export function getViewer(): Viewer {
  return viewer
}

export function isStudentView(): boolean {
  return viewer.role === 'student'
}

export function myIndex(): number {
  return viewer.index
}

function clamp(i: number): number {
  if (i < 0) {
    return 0
  }
  if (i >= TOTAL) {
    return TOTAL - 1
  }
  return i
}

export function candidateAt(i: number): CandidateRec {
  return CANDIDATES[clamp(i)]
}

export function studentAt(i: number): StudentRec {
  return STUDENTS[clamp(i)]
}

export function perfAt(i: number): PerfRec {
  return PERFORMANCE[clamp(i)]
}

export function classIndexOf(i: number): number {
  return studentAt(i).klass
}

export function classNameOf(i: number): string {
  return CLASSES[classIndexOf(i)]
}

export function majorNameOf(i: number): string {
  return MAJORS[studentAt(i).major]
}

export function genderNameOf(i: number): string {
  return studentAt(i).gender === 0 ? '男性' : '女性'
}

/** 班内排名、班级均分（综合得分，5 点量表） */
export function classStatOf(i: number): ClassStat {
  const me: StudentRec = STUDENTS[clamp(i)]
  let size: number = 0
  let sum: number = 0
  let rank: number = 1
  for (let k = 0; k < STUDENTS.length; k++) {
    const s: StudentRec = STUDENTS[k]
    if (s.klass !== me.klass) {
      continue
    }
    size++
    sum += s.score
    if (s.score > me.score) {
      rank++
    }
  }
  return {
    cls: CLASSES[me.klass],
    size: size,
    avg: Number((sum / size).toFixed(2)),
    myScore: me.score,
    rank: rank
  }
}

/** 某教学班的人数与平均预测 KPI（用于学生的班级对照） */
export function classKpiAvgOf(i: number, kpis: number[]): number {
  const klass: number = classIndexOf(i)
  let sum: number = 0
  let n: number = 0
  for (let k = 0; k < STUDENTS.length; k++) {
    if (STUDENTS[k].klass !== klass) {
      continue
    }
    if (k < kpis.length) {
      sum += kpis[k]
      n++
    }
  }
  return n > 0 ? Number((sum / n).toFixed(1)) : 0
}

export interface ClassOverview {
  cls: string
  size: number
  avgKpi: number
}

/** 全部教学班的人数与平均预测 KPI（教师驾驶舱班级概览） */
export function classOverview(kpis: number[]): ClassOverview[] {
  const out: ClassOverview[] = []
  for (let k = 0; k < CLASSES.length; k++) {
    let size: number = 0
    let sum: number = 0
    for (let i = 0; i < STUDENTS.length; i++) {
      if (STUDENTS[i].klass !== k) {
        continue
      }
      size++
      if (i < kpis.length) {
        sum += kpis[i]
      }
    }
    out.push({
      cls: CLASSES[k],
      size: size,
      avgKpi: size > 0 ? Number((sum / size).toFixed(1)) : 0
    })
  }
  return out
}
