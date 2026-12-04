// 一次性迁移：data/*.json → MySQL
// 前提：已执行 schema.sql，.env 已配置 DB_*
// 用法：
//   node migrate-to-mysql.js --dry   预演：只统计要搬什么，不写库
//   node migrate-to-mysql.js         执行迁移（按手机号/元组去重，可重复运行）
const fs = require('fs')
const path = require('path')

// 复用 server.js 的 .env 加载逻辑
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
    console.error('未找到 .env：请先复制 .env.example 为 .env 并填写数据库配置。')
    process.exit(1)
  }
}

function readJson(file) {
  try {
    return JSON.parse(fs.readFileSync(path.join(__dirname, file), 'utf-8'))
  } catch (e) {
    return []
  }
}

async function main() {
  const dry = process.argv.includes('--dry')
  loadEnv()

  if (!process.env.DB_HOST) {
    console.error('.env 里没有 DB_HOST：MySQL 模式未启用，无需迁移。')
    process.exit(1)
  }

  const users = readJson('data/users.json')
  const records = readJson('data/records.json')
  console.log(`JSON 数据：用户 ${users.length} 条，操作记录 ${records.length} 条`)

  const store = require('./store-mysql')
  await store.init()
  console.log(`MySQL 已连接：${process.env.DB_HOST}/${process.env.DB_NAME || 'hr_ai'}`)

  // 用户：按手机号去重
  const existingUsers = await store.getUsers()
  const knownPhones = new Set(existingUsers.map(u => u.phone))
  const newUsers = users.filter(u => !knownPhones.has(u.phone))

  // 记录：按 studentNo+action+ts 元组去重
  const existingRecords = await store.getRecords()
  const knownRec = new Set(existingRecords.map(r => `${r.studentNo}|${r.action}|${r.ts}`))
  const newRecords = records.filter(r => !knownRec.has(`${r.studentNo}|${r.action}|${r.ts}`))

  console.log(`待迁移：用户 ${newUsers.length} 条，记录 ${newRecords.length} 条（其余已存在，跳过）`)

  if (dry) {
    for (const u of newUsers) {
      console.log(`  [用户] ${u.phone} (${u.role}${u.studentNo ? ' ' + u.studentNo : ''})`)
    }
    for (const r of newRecords.slice(0, 10)) {
      console.log(`  [记录] ${r.studentNo} ${r.action} @ ${r.ts}`)
    }
    if (newRecords.length > 10) {
      console.log(`  [记录] ……另有 ${newRecords.length - 10} 条`)
    }
    console.log('预演结束（未写库）。去掉 --dry 重新运行即执行迁移。')
    process.exit(0)
  }

  let okU = 0
  for (const u of newUsers) {
    try {
      await store.addUser(u)
      okU++
    } catch (e) {
      console.error(`  用户 ${u.phone} 写入失败：${e.message}`)
    }
  }
  let okR = 0
  for (const r of newRecords) {
    try {
      await store.addRecord(r)
      okR++
    } catch (e) {
      console.error(`  记录 ${r.studentNo}@${r.ts} 写入失败：${e.message}`)
    }
  }
  console.log(`迁移完成：用户 ${okU}/${newUsers.length}，记录 ${okR}/${newRecords.length}`)
  process.exit(0)
}

main().catch(err => {
  console.error('迁移失败：', err.message)
  process.exit(1)
})
