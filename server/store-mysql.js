// MySQL 存储：.env 里配置了 DB_HOST 时自动启用（先执行 schema.sql 建表）
// 依赖：npm install mysql2
const mysql = require('mysql2/promise')

let pool = null

module.exports = {
  name: 'mysql',
  async init() {
    pool = mysql.createPool({
      host: process.env.DB_HOST || '127.0.0.1',
      port: Number(process.env.DB_PORT || 3306),
      user: process.env.DB_USER,
      password: process.env.DB_PASSWORD,
      database: process.env.DB_NAME || 'hr_ai',
      waitForConnections: true,
      connectionLimit: 5
    })
    await pool.query('SELECT 1') // 启动自检：连不上直接抛错，服务不启动
  },
  async getUsers() {
    const [rows] = await pool.query(
      'SELECT phone, salt, hash, role, student_no, created_at FROM users'
    )
    return rows.map(r => ({
      phone: r.phone,
      salt: r.salt,
      hash: r.hash,
      role: r.role,
      studentNo: r.student_no || null,
      createdAt: r.created_at ? new Date(r.created_at).toISOString() : null
    }))
  },
  async addUser(u) {
    await pool.query(
      'INSERT INTO users (phone, salt, hash, role, student_no) VALUES (?, ?, ?, ?, ?)',
      [u.phone, u.salt, u.hash, u.role, u.studentNo || null]
    )
  },
  async getRecords() {
    const [rows] = await pool.query(
      'SELECT student_no, action, detail, ts FROM records ORDER BY id ASC'
    )
    return rows.map(r => ({
      studentNo: r.student_no,
      action: r.action,
      detail: r.detail || '',
      ts: r.ts ? new Date(r.ts).toISOString() : null
    }))
  },
  async addRecord(rec) {
    await pool.query(
      'INSERT INTO records (student_no, action, detail, ts) VALUES (?, ?, ?, ?)',
      [rec.studentNo, rec.action, rec.detail, rec.ts]
    )
  }
}
