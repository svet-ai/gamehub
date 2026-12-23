-- ELANPLAIR-UP shared database, version 1.
-- All times are UTC. Passwords are stored only as password_hash() values (Argon2id or bcrypt);
-- legacy_hash holds a PBKDF2 record imported from an offline device until the first online login.

CREATE TABLE IF NOT EXISTS users (
  id CHAR(36) NOT NULL PRIMARY KEY,
  username VARCHAR(32) NOT NULL,
  username_key VARCHAR(32) NOT NULL,
  full_name VARCHAR(120) NULL,
  school VARCHAR(160) NULL,
  grade VARCHAR(40) NULL,
  role ENUM('student','admin') NOT NULL DEFAULT 'student',
  status ENUM('active','blocked') NOT NULL DEFAULT 'active',
  must_change_password TINYINT(1) NOT NULL DEFAULT 0,
  permissions JSON NULL,
  preferred_lang CHAR(2) NOT NULL DEFAULT 'kk',
  unt_level VARCHAR(20) NULL,
  target_score SMALLINT NULL,
  request_id CHAR(36) NULL,
  password_hash VARCHAR(255) NULL,
  legacy_hash JSON NULL,
  login_count INT NOT NULL DEFAULT 0,
  total_seconds BIGINT NOT NULL DEFAULT 0,
  created_at DATETIME(3) NOT NULL,
  created_by CHAR(36) NULL,
  last_login_at DATETIME(3) NULL,
  last_seen_at DATETIME(3) NULL,
  updated_at DATETIME(3) NOT NULL,
  UNIQUE KEY uq_users_username (username_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS sessions (
  id CHAR(36) NOT NULL PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  token_hash CHAR(64) NOT NULL,
  started_at DATETIME(3) NOT NULL,
  last_heartbeat_at DATETIME(3) NOT NULL,
  expires_at DATETIME(3) NOT NULL,
  ended_at DATETIME(3) NULL,
  end_reason VARCHAR(20) NULL,
  duration_seconds INT NOT NULL DEFAULT 0,
  device VARCHAR(160) NULL,
  platform VARCHAR(20) NULL,
  app_version VARCHAR(30) NULL,
  UNIQUE KEY uq_sessions_token (token_hash),
  KEY ix_sessions_user (user_id, ended_at),
  CONSTRAINT fk_sessions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS auth_events (
  id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  event VARCHAR(40) NOT NULL,
  at DATETIME(3) NOT NULL,
  device VARCHAR(160) NULL,
  platform VARCHAR(20) NULL,
  KEY ix_auth_events_user (user_id, at),
  KEY ix_auth_events_at (at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS audit_log (
  id CHAR(36) NOT NULL PRIMARY KEY,
  at DATETIME(3) NOT NULL,
  admin_id CHAR(36) NULL,
  admin_username VARCHAR(32) NULL,
  action VARCHAR(40) NOT NULL,
  target_user_id CHAR(36) NULL,
  target_username VARCHAR(32) NULL,
  details JSON NULL,
  KEY ix_audit_at (at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS failed_logins (
  login_key VARCHAR(80) NOT NULL PRIMARY KEY,
  count INT NOT NULL DEFAULT 0,
  locked_until DATETIME(3) NULL,
  updated_at DATETIME(3) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS account_requests (
  id CHAR(36) NOT NULL PRIMARY KEY,
  username VARCHAR(32) NOT NULL,
  username_key VARCHAR(32) NOT NULL,
  full_name VARCHAR(120) NOT NULL,
  school VARCHAR(160) NULL,
  grade VARCHAR(40) NULL,
  contact VARCHAR(160) NULL,
  message VARCHAR(1000) NULL,
  status ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  password_hash VARCHAR(255) NULL,
  created_at DATETIME(3) NOT NULL,
  decided_at DATETIME(3) NULL,
  decided_by VARCHAR(32) NULL,
  reason VARCHAR(500) NULL,
  account_id CHAR(36) NULL,
  KEY ix_requests_user (username_key, created_at),
  KEY ix_requests_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS notifications (
  id CHAR(36) NOT NULL PRIMARY KEY,
  target_user_id CHAR(36) NULL,
  title JSON NOT NULL,
  body JSON NOT NULL,
  kind VARCHAR(20) NOT NULL DEFAULT 'admin',
  created_at DATETIME(3) NOT NULL,
  created_by CHAR(36) NULL,
  KEY ix_notifications_target (target_user_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS notification_reads (
  user_id CHAR(36) NOT NULL,
  notification_id CHAR(36) NOT NULL,
  read_at DATETIME(3) NOT NULL,
  PRIMARY KEY (user_id, notification_id),
  CONSTRAINT fk_reads_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_reads_notification FOREIGN KEY (notification_id) REFERENCES notifications(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Learning data, one JSON document per user and kind: attempts, bookmarks, mistakes,
-- question_history, study. revision grows by one on every change (optimistic concurrency).
CREATE TABLE IF NOT EXISTS user_documents (
  user_id CHAR(36) NOT NULL,
  doc_key VARCHAR(40) NOT NULL,
  data LONGTEXT NOT NULL,
  revision INT NOT NULL DEFAULT 1,
  updated_at DATETIME(3) NOT NULL,
  PRIMARY KEY (user_id, doc_key),
  CONSTRAINT fk_docs_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- One row per finished test (from the attempts document); the primary key makes a repeated
-- upload of the same attempt a no-op.
CREATE TABLE IF NOT EXISTS test_results (
  user_id CHAR(36) NOT NULL,
  attempt_id VARCHAR(64) NOT NULL,
  mode VARCHAR(20) NOT NULL,
  score INT NOT NULL,
  max_score INT NOT NULL,
  correct_count INT NOT NULL,
  total_questions INT NOT NULL,
  duration_seconds INT NOT NULL,
  finished_at DATETIME(3) NOT NULL,
  PRIMARY KEY (user_id, attempt_id),
  KEY ix_results_mode (mode, score),
  CONSTRAINT fk_results_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS subjects (
  id VARCHAR(40) NOT NULL PRIMARY KEY,
  data JSON NOT NULL,
  sort_order INT NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS questions (
  id CHAR(36) NOT NULL PRIMARY KEY,
  subject_id VARCHAR(40) NOT NULL,
  topic_id VARCHAR(60) NULL,
  lang CHAR(2) NOT NULL,
  difficulty ENUM('easy','medium','advanced') NOT NULL,
  kind ENUM('single','multiple') NOT NULL,
  text TEXT NOT NULL,
  options JSON NOT NULL,
  correct JSON NOT NULL,
  explanation TEXT NOT NULL,
  points TINYINT NOT NULL DEFAULT 1,
  translation_group CHAR(36) NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  source ENUM('bundled','admin') NOT NULL DEFAULT 'bundled',
  dup_key CHAR(64) NOT NULL,
  revision BIGINT NOT NULL,
  updated_at DATETIME(3) NOT NULL,
  UNIQUE KEY uq_questions_dup (dup_key),
  KEY ix_questions_subject (subject_id, lang, is_active),
  KEY ix_questions_revision (revision)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Deleted question ids, so devices remove them on their next sync.
CREATE TABLE IF NOT EXISTS question_deletions (
  id CHAR(36) NOT NULL PRIMARY KEY,
  revision BIGINT NOT NULL,
  deleted_at DATETIME(3) NOT NULL,
  KEY ix_qdel_revision (revision)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS app_meta (
  meta_key VARCHAR(40) NOT NULL PRIMARY KEY,
  meta_value VARCHAR(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
