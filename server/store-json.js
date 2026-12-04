// JSON 文件存储（默认模式）：data/users.json + data/records.json
// 接口与 store-mysql.js 完全一致，切换存储不改接口层。
const fs = require('fs')
const path = require('path')

const DATA_DIR = path.join(__dirname, 'data')
const USERS_FILE = path.join(DATA_DIR, 'users.json')
const RECORDS_FILE = path.join(DATA_DIR, 'records.json')

function readList(file) {
  try {
    return JSON.parse(fs.readFileSync(file, 'utf-8'))
  } catch (e) {
    return []
  }
}

function writeList(file, list) {
  fs.mkdirSync(DATA_DIR, { recursive: true })
  fs.writeFileSync(file, JSON.stringify(list, null, 2), 'utf-8')
}

module.exports = {
  name: 'json',
  async init() {
    // 无需初始化
  },
  async getUsers() {
    return readList(USERS_FILE)
  },
  async addUser(user) {
    const list = readList(USERS_FILE)
    list.push(user)
    writeList(USERS_FILE, list)
  },
  async getRecords() {
    return readList(RECORDS_FILE)
  },
  async addRecord(rec) {
    const list = readList(RECORDS_FILE)
    list.push(rec)
    writeList(RECORDS_FILE, list)
  }
}
