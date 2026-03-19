-- NextHome IoT – Cloudflare D1 Schema
-- Run: wrangler d1 execute nexthome-db --local --file=schema.sql
-- Run: wrangler d1 execute nexthome-db --file=schema.sql  (production)

-- ──────────────────────────────────────────────────────────
-- AUTH: Admin users
-- ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS admin_users (
  id       INTEGER PRIMARY KEY AUTOINCREMENT,
  email    TEXT    NOT NULL UNIQUE,
  password TEXT    NOT NULL,           -- bcrypt hash
  name     TEXT    NOT NULL,
  role     TEXT    NOT NULL DEFAULT 'viewer', -- super_admin | content_manager | support_agent | viewer
  created_at TEXT  DEFAULT (datetime('now'))
);

-- Demo admin (password: admin123)
INSERT OR IGNORE INTO admin_users (email, password, name, role)
VALUES ('admin@nexthome.io', '$2a$10$demo.hashed.password.placeholder', 'Super Admin', 'super_admin');

-- ──────────────────────────────────────────────────────────
-- BOARDS
-- ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS contacts (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  name       TEXT    NOT NULL,
  email      TEXT    NOT NULL,
  message    TEXT    NOT NULL,
  status     TEXT    NOT NULL DEFAULT 'unread',  -- unread | read | replied
  created_at TEXT    DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS questions (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  title      TEXT    NOT NULL,
  content    TEXT    NOT NULL,
  author     TEXT    NOT NULL,
  status     TEXT    NOT NULL DEFAULT 'unanswered', -- unanswered | answered
  answer     TEXT,
  pinned     INTEGER NOT NULL DEFAULT 0,
  created_at TEXT    DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS partnerships (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  company    TEXT    NOT NULL,
  contact    TEXT    NOT NULL,
  email      TEXT    NOT NULL,
  message    TEXT    NOT NULL,
  status     TEXT    NOT NULL DEFAULT 'new',  -- new | negotiating | closed
  created_at TEXT    DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS tickets (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  name          TEXT    NOT NULL,
  email         TEXT    NOT NULL,
  model         TEXT    NOT NULL,
  purchase_date TEXT    NOT NULL,
  description   TEXT    NOT NULL,
  status        TEXT    NOT NULL DEFAULT 'received', -- received | processing | complete
  technician    TEXT,
  created_at    TEXT    DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS announcements (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  tag        TEXT    NOT NULL DEFAULT '안내',
  title      TEXT    NOT NULL,
  created_at TEXT    DEFAULT (datetime('now'))
);

-- ──────────────────────────────────────────────────────────
-- CHATBOT CONFIG
-- ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS chatbot_config (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

INSERT OR IGNORE INTO chatbot_config (key, value) VALUES
  ('system_prompt', '당신은 NextHome의 친절한 AI 어시스턴트입니다. 사용자의 스마트홈 기기 설치, 장애 대응, 제품 추천에 대해 답변하세요. 항상 정중하고 전문적인 어조를 유지하세요.'),
  ('model', '@cf/meta/llama-3.1-8b-instruct'),
  ('privacy_filter', 'true'),
  ('auto_store_link', 'true'),
  ('auto_ticket_suggest', 'false');

-- ──────────────────────────────────────────────────────────
-- ANALYTICS (simple daily counters)
-- ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS analytics (
  date          TEXT    PRIMARY KEY,  -- YYYY-MM-DD
  visitors      INTEGER NOT NULL DEFAULT 0,
  ai_queries    INTEGER NOT NULL DEFAULT 0
);

-- ──────────────────────────────────────────────────────────
-- SEED DATA
-- ──────────────────────────────────────────────────────────
INSERT OR IGNORE INTO contacts (name, email, message, status) VALUES
  ('홍길동', 'hong@example.com', '스마트홈 허브 설치 비용이 궁금합니다.', 'unread'),
  ('박철수', 'park@example.com', 'Wi-Fi 연결이 계속 끊어집니다.', 'read'),
  ('이영희', 'lee@example.com', '여러 대 구매 시 할인이 되나요?', 'replied');

INSERT OR IGNORE INTO questions (title, content, author, status, answer, pinned) VALUES
  ('기기 Wi-Fi 연결이 계속 끊어집니다.', '공유기와 허브 사이 거리가 멀면 발생합니다.', '박철수', 'answered', '공유기와 허브 사이 거리를 줄이거나 메시 네트워크를 사용해보세요.', 1),
  ('제품 초기화는 어떻게 하나요?', '뒤쪽 리셋 버튼을 5초간 누르세요.', '이영희', 'answered', '본체 후면의 RESET 버튼을 5초 이상 누르면 초기화됩니다.', 0),
  ('해외에서도 원격 제어가 가능한가요?', '인터넷이 연결된다면 어디서든 가능합니다.', '최하나', 'unanswered', NULL, 0);

INSERT OR IGNORE INTO partnerships (company, contact, email, message, status) VALUES
  ('(주)스마트건설', '김대표', 'kim@smartcon.co.kr', '신축 아파트 200세대 제휴 희망합니다.', 'negotiating');

INSERT OR IGNORE INTO tickets (name, email, model, purchase_date, description, status, technician) VALUES
  ('최하나', 'choi@example.com', 'CH-P100', '2025-12', '전원이 켜지지 않습니다.', 'received', NULL),
  ('정두리', 'jung@example.com', 'NH-CAM2', '2025-10', '앱에서 카메라 연결이 안됩니다.', 'processing', '김기사');

INSERT OR IGNORE INTO announcements (tag, title) VALUES
  ('안내', 'NextHome Hub 펌웨어 3.2.1 업데이트 안내'),
  ('이벤트', '봄맞이 스마트홈 인테리어 기획전'),
  ('점검', '클라우드 서버 정기 점검 안내 (3/5 새벽 2시)');

INSERT OR IGNORE INTO analytics (date, visitors, ai_queries) VALUES
  (date('now'), 1284, 456),
  (date('now', '-1 day'), 1102, 388),
  (date('now', '-2 day'), 987, 312);
