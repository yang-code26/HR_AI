// 账号服务层
// 页面只依赖 AuthApi 接口；当前 authSvc 是 RemoteAuthApi：优先请求云端服务（Express），
// 网络不通时自动降级为本机 preferences 实现，演示断网也能跑。
// 会话（当前登录人）始终存本机：登录一次后重启免请求。
import { preferences } from '@kit.ArkData'
import { common } from '@kit.AbilityKit'
import { http } from '@kit.NetworkKit'

export type UserRole = 'student' | 'teacher'

export interface AuthUser {
  phone: string
  role: UserRole
  studentNo?: string // 学生：S2026xxx，直接对应数据集档案
}

export interface AuthResult {
  ok: boolean
  message: string
  user?: AuthUser
}

/** 账号能力接口 */
export interface AuthApi {
  register(phone: string, password: string, role: UserRole, studentNo?: string): Promise<AuthResult>

  login(phone: string, password: string, role: UserRole): Promise<AuthResult>

  currentUser(): Promise<AuthUser | null>

  logout(): Promise<void>
}

interface StoredUser {
  phone: string
  pwd: string
  role: UserRole
  studentNo?: string
}

const STORE_NAME: string = 'hr_ai_auth'
const KEY_USERS: string = 'users'
const KEY_SESSION: string = 'session'

export function roleLabel(role: UserRole): string {
  return role === 'teacher' ? '教师' : '学生'
}

export function roleBadge(role: UserRole): string {
  return role === 'teacher' ? '师' : '生'
}

export function maskPhone(phone: string): string {
  if (phone.length !== 11) {
    return phone
  }
  return phone.substring(0, 3) + '****' + phone.substring(7)
}

export function isValidPhone(phone: string): boolean {
  return new RegExp('^1[3-9]\\d{9}$').test(phone)
}

// 简单散列，避免密码明文落盘。
// 注意：这只是端上演示做法，正式环境应由服务端加盐哈希，客户端不保存密码。
function hashPwd(pwd: string): string {
  let h: number = 5381
  for (let i = 0; i < pwd.length; i++) {
    h = (h * 33 + pwd.charCodeAt(i)) % 2147483647
  }
  return 'h' + h.toString()
}

class LocalAuthApi implements AuthApi {
  private context: common.Context | null = null
  private store: preferences.Preferences | null = null

  /** 由 EntryAbility.onCreate 调用一次 */
  init(context: common.Context): void {
    this.context = context
  }

  private async getStore(): Promise<preferences.Preferences> {
    if (this.store !== null) {
      return this.store
    }
    if (this.context === null) {
      throw new Error('账号服务未初始化：需在 EntryAbility.onCreate 中调用 authSvc.init(this.context)')
    }
    const options: preferences.Options = { name: STORE_NAME }
    this.store = await preferences.getPreferences(this.context, options)
    return this.store
  }

  private async readUsers(): Promise<StoredUser[]> {
    const store: preferences.Preferences = await this.getStore()
    const raw: string = await store.get(KEY_USERS, '[]') as string
    try {
      const list: StoredUser[] = JSON.parse(raw) as StoredUser[]
      return list
    } catch (e) {
      return []
    }
  }

  private async writeUsers(users: StoredUser[]): Promise<void> {
    const store: preferences.Preferences = await this.getStore()
    await store.put(KEY_USERS, JSON.stringify(users))
    await store.flush()
  }

  async register(phone: string, password: string, role: UserRole, studentNo?: string): Promise<AuthResult> {
    const p: string = phone.trim()
    if (!isValidPhone(p)) {
      return { ok: false, message: '请输入 11 位有效手机号' }
    }
    if (password.length < 6) {
      return { ok: false, message: '密码至少 6 位' }
    }
    const users: StoredUser[] = await this.readUsers()
    for (let i = 0; i < users.length; i++) {
      if (users[i].phone === p) {
        return { ok: false, message: '该手机号已注册，请直接登录' }
      }
    }
    const user: StoredUser = { phone: p, pwd: hashPwd(password), role: role }
    if (role === 'student' && studentNo !== undefined && studentNo.length > 0) {
      user.studentNo = studentNo
    }
    users.push(user)
    await this.writeUsers(users)
    await this.saveSession(p, role, user.studentNo)
    return { ok: true, message: '注册成功', user: { phone: p, role: role, studentNo: user.studentNo } }
  }

  async login(phone: string, password: string, role: UserRole): Promise<AuthResult> {
    const p: string = phone.trim()
    if (!isValidPhone(p)) {
      return { ok: false, message: '请输入 11 位有效手机号' }
    }
    if (password.length === 0) {
      return { ok: false, message: '请输入密码' }
    }
    const users: StoredUser[] = await this.readUsers()
    for (let i = 0; i < users.length; i++) {
      const u: StoredUser = users[i]
      if (u.phone !== p) {
        continue
      }
      if (u.pwd !== hashPwd(password)) {
        return { ok: false, message: '密码不正确' }
      }
      if (u.role !== role) {
        return { ok: false, message: `该手机号注册的身份是${roleLabel(u.role)}，请切换身份后登录` }
      }
      await this.saveSession(p, u.role)
      return { ok: true, message: '登录成功', user: { phone: p, role: u.role } }
    }
    return { ok: false, message: '该手机号尚未注册' }
  }

  async currentUser(): Promise<AuthUser | null> {
    const store: preferences.Preferences = await this.getStore()
    const raw: string = await store.get(KEY_SESSION, '') as string
    if (raw.length === 0) {
      return null
    }
    try {
      return JSON.parse(raw) as AuthUser
    } catch (e) {
      return null
    }
  }

  async logout(): Promise<void> {
    const store: preferences.Preferences = await this.getStore()
    await store.delete(KEY_SESSION)
    await store.flush()
  }

  /** 保存本机会话（RemoteAuthApi 登录成功后也写这里，重启免登录不走网络） */
  async saveSession(phone: string, role: UserRole, studentNo?: string): Promise<void> {
    const store: preferences.Preferences = await this.getStore()
    const user: AuthUser = { phone: phone, role: role }
    if (studentNo !== undefined && studentNo.length > 0) {
      user.studentNo = studentNo
    }
    await store.put(KEY_SESSION, JSON.stringify(user))
    await store.flush()
  }
}

/** 云端服务地址：按顺序探测，第一个通的生效 */
const BASE_URLS: string[] = ['http://10.0.2.2:3000', 'http://172.16.29.54:3000']

interface ServerResp {
  ok: boolean
  message: string
  user?: AuthUser
}

/** 注册/登录请求体 */
interface AuthBody {
  phone: string
  password: string
  role: UserRole
  studentNo?: string
}

/**
 * 云端实现：账号存 Express 服务端（密码由服务端 scrypt 加盐散列）。
 * 请求失败（服务没启动/断网）时自动降级为本地实现，保证演示不中断。
 */
class RemoteAuthApi implements AuthApi {
  private local: LocalAuthApi = new LocalAuthApi()

  /** 由 EntryAbility.onCreate 调用一次 */
  init(context: common.Context): void {
    this.local.init(context)
  }

  private async post(path: string, bodyObj: AuthBody): Promise<ServerResp> {
    let lastErr: string = ''
    for (let i = 0; i < BASE_URLS.length; i++) {
      const req = http.createHttp()
      try {
        const resp = await req.request(BASE_URLS[i] + path, {
          method: http.RequestMethod.POST,
          header: { 'Content-Type': 'application/json' },
          extraData: JSON.stringify(bodyObj),
          connectTimeout: 4000,
          readTimeout: 6000
        })
        if (resp.responseCode === 200) {
          return JSON.parse(resp.result as string) as ServerResp
        }
        lastErr = `HTTP ${resp.responseCode}`
      } catch (e) {
        lastErr = String(e)
      } finally {
        req.destroy()
      }
    }
    throw new Error(`云端不可达（${lastErr}）`)
  }

  async register(phone: string, password: string, role: UserRole, studentNo?: string): Promise<AuthResult> {
    const body: AuthBody = { phone: phone, password: password, role: role }
    if (role === 'student' && studentNo !== undefined && studentNo.length > 0) {
      body.studentNo = studentNo
    }
    try {
      const r: ServerResp = await this.post('/api/register', body)
      if (r.ok) {
        const sn: string | undefined = r.user !== undefined ? r.user.studentNo : undefined
        await this.local.saveSession(phone, role, sn)
      }
      return { ok: r.ok, message: r.message, user: r.user }
    } catch (e) {
      // 云端不可达：降级本地注册
      return this.local.register(phone, password, role, studentNo)
    }
  }

  async login(phone: string, password: string, role: UserRole): Promise<AuthResult> {
    const body: AuthBody = { phone: phone, password: password, role: role }
    try {
      const r: ServerResp = await this.post('/api/login', body)
      if (r.ok) {
        const sn: string | undefined = r.user !== undefined ? r.user.studentNo : undefined
        await this.local.saveSession(phone, role, sn)
      }
      return { ok: r.ok, message: r.message, user: r.user }
    } catch (e) {
      // 云端不可达：降级本地登录
      return this.local.login(phone, password, role)
    }
  }

  async currentUser(): Promise<AuthUser | null> {
    return this.local.currentUser()
  }

  async logout(): Promise<void> {
    return this.local.logout()
  }
}

/** 全局单例：云端优先，本地兜底 */
export const authSvc: RemoteAuthApi = new RemoteAuthApi()
