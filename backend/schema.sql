CREATE DATABASE IF NOT EXISTS eduapp
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE eduapp;

CREATE TABLE IF NOT EXISTS users (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(254) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('apprenant', 'administrateur') NOT NULL DEFAULT 'apprenant',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS sessions (
  token_hash CHAR(64) NOT NULL PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  expires_at DATETIME NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_sessions_user FOREIGN KEY (user_id)
    REFERENCES users (id) ON DELETE CASCADE,
  INDEX idx_sessions_expiration (expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS formations (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(200) NOT NULL,
  description TEXT NOT NULL,
  category VARCHAR(120) NOT NULL,
  level VARCHAR(40) NOT NULL,
  duration_hours DECIMAL(7,2) NOT NULL,
  status ENUM('brouillon', 'publiee') NOT NULL DEFAULT 'brouillon',
  created_by BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_formations_user FOREIGN KEY (created_by)
    REFERENCES users (id),
  INDEX idx_formations_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS courses (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  formation_id BIGINT UNSIGNED NOT NULL,
  title VARCHAR(200) NOT NULL,
  content_type ENUM('video', 'pdf', 'article', 'quiz') NOT NULL DEFAULT 'article',
  content MEDIUMTEXT NOT NULL,
  duration_minutes INT UNSIGNED NOT NULL DEFAULT 0,
  position INT UNSIGNED NOT NULL DEFAULT 1,
  status ENUM('brouillon', 'publie', 'archive') NOT NULL DEFAULT 'brouillon',
  created_by BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_courses_formation FOREIGN KEY (formation_id)
    REFERENCES formations (id) ON DELETE CASCADE,
  CONSTRAINT fk_courses_user FOREIGN KEY (created_by)
    REFERENCES users (id),
  INDEX idx_courses_formation_position (formation_id, position)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS exams (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  formation_id BIGINT UNSIGNED NOT NULL,
  title VARCHAR(200) NOT NULL,
  passing_score DECIMAL(5,2) NOT NULL,
  duration_minutes INT UNSIGNED NOT NULL,
  max_attempts INT UNSIGNED NOT NULL DEFAULT 1,
  questions JSON NOT NULL,
  status ENUM('brouillon', 'publie', 'archive') NOT NULL DEFAULT 'brouillon',
  created_by BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_exams_formation FOREIGN KEY (formation_id)
    REFERENCES formations (id) ON DELETE CASCADE,
  CONSTRAINT fk_exams_user FOREIGN KEY (created_by)
    REFERENCES users (id),
  INDEX idx_exams_formation (formation_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
