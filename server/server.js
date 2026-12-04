// HR_AI 服务端：账号 + 学生操作记录
// 存储层双模式：.env 里配置了 DB_HOST 则走 MySQL（先执行 schema.sql），否则用 JSON 文件。
// 两个存储模块接口完全一致，切换对接口层透明。
const express = require('express')
const crypto = require('crypto')
const fs = require('fs')
const path = require('path')

const PORT = 3000

// ---------- .env 加载（无第三方依赖的极简实现） ----------
function loadEnv() {
  try {
    const raw = fs.readFileSync(path.join(__dirname, '.env'), 'utf-8')
    for (const line of raw.split('\n')) {
      const m = /^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$/.exec(line)
      if (m && process.env[m[1]] === undefined) {
        process.env[m[1]] = m[2].replace(/^["']|["']$/g, '')
      }
    }
  } catch (e) {
    // 没有 .env：JSON 模式
  }
}

// ---------- 密码散列：scrypt + 随机盐（服务端负责，客户端不存密码） ----------
function hashPassword(password, salt) {
  return crypto.scryptSync(password, salt, 32).toString('hex')
}

function makeUser(phone, password, role) {
  const salt = crypto.randomBytes(16).toString('hex')
  return {
    phone: phone,
    salt: salt,
    hash: hashPassword(password, salt),
    role: role,
    studentNo: null,
    createdAt: new Date().toISOString()
  }
}

function verifyPassword(user, password) {
  const h = Buffer.from(hashPassword(password, user.salt), 'hex')
  const r = Buffer.from(user.hash, 'hex')
  return h.length === r.length && crypto.timingSafeEqual(h, r)
}

function publicUser(user) {
  return { phone: user.phone, role: user.role, studentNo: user.studentNo || null }
}

// 学号校验：S2026 + 三位数字，001~216 对应数据集档案
function parseStudentNo(raw) {
  const m = /^S2026(\d{3})$/.exec(String(raw || '').toUpperCase())
  if (!m) {
    return null
  }
  const n = parseInt(m[1], 10)
  if (n < 1 || n > 216) {
    return null
  }
  return 'S2026' + m[1]
}

async function main() {
  loadEnv()

  // ---------- 存储层选择 ----------
  const useMysql = Boolean(process.env.DB_HOST)
  const store = useMysql ? require('./store-mysql') : require('./store-json')
  await store.init()
  console.log(`[store] 存储模式：${store.name}${useMysql ? '（' + (process.env.DB_HOST || '') + '）' : '（data/*.json）'}`)

  const app = express()
  app.use(express.json())

  // 注册
  app.post('/api/register', async (req, res) => {
    const { phone, password, role, studentNo } = req.body || {}
    if (!/^1[3-9]\d{9}$/.test(String(phone || ''))) {
      return res.json({ ok: false, message: '请输入 11 位有效手机号' })
    }
    if (!password || String(password).length < 6) {
      return res.json({ ok: false, message: '密码至少 6 位' })
    }
    if (role !== 'student' && role !== 'teacher') {
      return res.json({ ok: false, message: '身份不合法' })
    }
    const users = await store.getUsers()
    let sn = null
    if (role === 'student') {
      sn = parseStudentNo(studentNo)
      if (!sn) {
        return res.json({ ok: false, message: '学号格式：S2026 + 三位数字（001~216），如 S2026108' })
      }
      if (users.some(u => u.studentNo === sn)) {
        return res.json({ ok: false, message: '该学号已被绑定，请核对后重试' })
      }
    }
    if (users.some(u => u.phone === phone)) {
      return res.json({ ok: false, message: '该手机号已注册，请直接登录' })
    }
    const user = makeUser(phone, String(password), role)
    user.studentNo = sn
    await store.addUser(user)
    console.log(`[register] ${phone} (${role}${sn ? ' ' + sn : ''}) 注册成功，当前用户数 ${users.length + 1}`)
    res.json({ ok: true, message: '注册成功', user: publicUser(user) })
  })

  // 登录
  app.post('/api/login', async (req, res) => {
    const { phone, password, role } = req.body || {}
    const users = await store.getUsers()
    const user = users.find(u => u.phone === phone)
    if (!user) {
      return res.json({ ok: false, message: '该手机号尚未注册' })
    }
    if (!verifyPassword(user, String(password || ''))) {
      return res.json({ ok: false, message: '密码不正确' })
    }
    if (role && user.role !== role) {
      const label = user.role === 'teacher' ? '教师' : '学生'
      return res.json({ ok: false, message: `该手机号注册的身份是${label}，请切换身份后登录` })
    }
    console.log(`[login] ${phone} (${user.role}) 登录成功`)
    res.json({ ok: true, message: '登录成功', user: publicUser(user) })
  })

  // 查询用户是否存在（演示用；正式版应换成 token 校验）
  app.get('/api/me', async (req, res) => {
    const users = await store.getUsers()
    const user = users.find(u => u.phone === req.query.phone)
    if (!user) {
      return res.json({ ok: false, message: '用户不存在' })
    }
    res.json({ ok: true, user: publicUser(user) })
  })

  // 健康检查
  app.get('/api/health', async (req, res) => {
    const users = await store.getUsers()
    res.json({ ok: true, store: store.name, users: users.length })
  })

  // ---------- 阶段三：学生操作记录 ----------

  // 学生端上报：{studentNo, action, detail}
  app.post('/api/records', async (req, res) => {
    const { studentNo, action, detail } = req.body || {}
    const sn = parseStudentNo(studentNo)
    if (!sn) {
      return res.json({ ok: false, message: '学号不合法' })
    }
    await store.addRecord({
      studentNo: sn,
      action: String(action || '').slice(0, 32),
      detail: String(detail || '').slice(0, 120),
      ts: new Date().toISOString()
    })
    res.json({ ok: true })
  })

  // 明细查询（可选按学号过滤），最近 200 条，新的在前
  app.get('/api/records', async (req, res) => {
    const list = await store.getRecords()
    const sn = parseStudentNo(req.query.studentNo)
    const filtered = sn ? list.filter(r => r.studentNo === sn) : list
    res.json({ ok: true, records: filtered.slice(-200).reverse() })
  })

  // 进度聚合：每个学号的操作次数 + 最近动作
  app.get('/api/progress', async (req, res) => {
    const list = await store.getRecords()
    const map = {}
    for (const r of list) {
      const m = map[r.studentNo]
      if (!m) {
        map[r.studentNo] = { studentNo: r.studentNo, count: 1, lastAction: r.action, lastTs: r.ts }
      } else {
        m.count++
        m.lastAction = r.action
        m.lastTs = r.ts
      }
    }
    const progress = Object.values(map).sort((a, b) => b.count - a.count)
    res.json({ ok: true, progress: progress })
  })

  app.listen(PORT, () => {
    console.log(`HR_AI 服务已启动：http://0.0.0.0:${PORT}（局域网 IP 172.16.29.54）`)
  })
}

main().catch(err => {
  console.error('服务启动失败：', err.message)
  process.exit(1)
})
