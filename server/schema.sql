-- HR_AI 数据库初始化（MySQL 模式：在 .env 配置 DB_* 后重启服务）
-- 执行：mysql -u root -p < schema.sql
CREATE DATABASE IF NOT EXISTS hr_ai DEFAULT CHARSET utf8mb4;
USE hr_ai;

CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  phone VARCHAR(11) NOT NULL UNIQUE,
  salt VARCHAR(64) NOT NULL,
  hash VARCHAR(128) NOT NULL,
  role ENUM('student','teacher') NOT NULL,
  student_no VARCHAR(16) NULL UNIQUE,   -- 学号，直接对应 S2026xxx 档案号；一个学号只绑一个账号
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS records (
  id INT AUTO_INCREMENT PRIMARY KEY,
  student_no VARCHAR(16) NOT NULL,
  action VARCHAR(32) NOT NULL,
  detail VARCHAR(120) NULL,
  ts DATETIME NOT NULL,
  INDEX idx_student (student_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 建议给服务端用专用账号而非 root（把密码改成你自己的）：
-- CREATE USER IF NOT EXISTS 'hr_ai'@'localhost' IDENTIFIED BY '改成你的密码';
-- GRANT SELECT, INSERT ON hr_ai.* TO 'hr_ai'@'localhost';
-- FLUSH PRIVILEGES;
