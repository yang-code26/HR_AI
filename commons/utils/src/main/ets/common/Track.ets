// 学生操作上报（阶段三）
// 登录、页签切换等动作异步上报云端，供教师端在「实验报告」页查看全班进度。
// 设计原则：fire-and-forget——网络不通/超时一律静默跳过，绝不阻塞界面。
import { preferences } from '@kit.ArkData'
import { common } from '@kit.AbilityKit'
import { http } from '@kit.NetworkKit'

/** 云端服务地址：按顺序探测，与 AuthService 保持一致 */
export const API_BASE_URLS: string[] = ['http://10.0.2.2:3000', 'http://172.16.29.54:3000']

interface SessionInfo {
  phone: string
  role: string
  studentNo?: string
}

interface RecordResp {
  ok: boolean
}

const STORE_NAME: string = 'hr_ai_auth'
const KEY_SESSION: string = 'session'

export interface ProgressItem {
  studentNo: string
  count: number
  lastAction: string
  lastTs: string
}

class Tracker {
  private context: common.Context | null = null
  private cache: SessionInfo | null | undefined = undefined // undefined = 尚未读取

  /** 由 EntryAbility.onCreate 调用一次 */
  init(context: common.Context): void {
    this.context = context
  }

  /** 退出登录后清缓存 */
  reset(): void {
    this.cache = undefined
  }

  private async readSession(): Promise<SessionInfo | null> {
    if (this.cache !== undefined) {
      return this.cache
    }
    if (this.context === null) {
      return null
    }
    try {
      const options: preferences.Options = { name: STORE_NAME }
      const store = await preferences.getPreferences(this.context, options)
      const raw: string = await store.get(KEY_SESSION, '') as string
      this.cache = raw.length > 0 ? JSON.parse(raw) as SessionInfo : null
    } catch (e) {
      this.cache = null
    }
    return this.cache
  }

  private async postRecord(studentNo: string, action: string, detail: string): Promise<void> {
    const body: RecordBody = { studentNo: studentNo, action: action, detail: detail }
    for (let i = 0; i < API_BASE_URLS.length; i++) {
      const req = http.createHttp()
      try {
        const resp = await req.request(API_BASE_URLS[i] + '/api/records', {
          method: http.RequestMethod.POST,
          header: { 'Content-Type': 'application/json' },
          extraData: JSON.stringify(body),
          connectTimeout: 3000,
          readTimeout: 4000
        })
        if (resp.responseCode === 200) {
          const r = JSON.parse(resp.result as string) as RecordResp
          if (r.ok) {
            return
          }
        }
      } catch (e) {
        // 换下一个地址
      } finally {
        req.destroy()
      }
    }
    // 全部失败：静默丢弃
  }

  /** 上报一条学生操作；非学生身份直接跳过 */
  async track(action: string, detail: string): Promise<void> {
    try {
      const s = await this.readSession()
      if (s === null || s.role !== 'student' || s.studentNo === undefined || s.studentNo.length === 0) {
        return
      }
      await this.postRecord(s.studentNo, action, detail)
    } catch (e) {
      // 静默
    }
  }
}

interface RecordBody {
  studentNo: string
  action: string
  detail: string
}

/** 全局单例：EntryAbility.init 后使用 */
export const trackSvc: Tracker = new Tracker()
