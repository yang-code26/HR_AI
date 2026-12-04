# HR_AI 服务端

Express + Node.js，为 HR_AI 智能人才实验平台提供账号与学生操作记录服务。

## 启动

```bash
cd D:\HarmonyOS\HR_AI\server
npm install   # 首次
npm start     # 端口 3000，监听 0.0.0.0
```

## 存储（双模式）

| 模式 | 触发条件 | 数据位置 |
|------|----------|----------|
| JSON 文件（默认） | 没有 `.env` | `data/users.json`、`data/records.json` |
| MySQL | `.env` 配置了 `DB_HOST` | 执行过 `schema.sql` 的 `hr_ai` 库 |

切 MySQL 四步：

1. Navicat 或命令行执行 `schema.sql`（建库建表，含专用账号 GRANT 示例）
2. 复制 `.env.example` 为 `.env`，填真实密码
3. 把 JSON 里的历史数据搬过去：`npm run migrate`（先 `npm run migrate -- --dry` 可预演；按手机号/元组去重，可重复运行）
4. 重启服务，启动日志显示 `[store] 存储模式：mysql` 即成功

密码均为服务端 scrypt 加盐散列，任何模式下都不存明文。

## 接口

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/api/register` | `{phone, password, role, studentNo?}`，学生需学号 S2026xxx 且唯一 |
| POST | `/api/login` | `{phone, password, role}`，身份不符会提示 |
| GET | `/api/me?phone=` | 查用户（演示用） |
| GET | `/api/health` | 健康检查，返回存储模式与用户数 |
| POST | `/api/records` | 学生操作上报 `{studentNo, action, detail}` |
| GET | `/api/records?studentNo=` | 明细，最近 200 条，新的在前 |
| GET | `/api/progress` | 按学号聚合：次数 + 最近动作 + 最近时间 |

## 模拟器/真机连通

- 模拟器访问宿主机：端上自动探测 `http://10.0.2.2:3000` 与 `http://172.16.29.54:3000`
- 真机（同一 WiFi）：走局域网 IP `172.16.29.54:3000`
