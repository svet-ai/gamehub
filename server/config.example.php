<?php
// ELANPLAIR-UP API configuration. The deploy workflow writes the real file from GitHub secrets
// to api/_private/lib/config.php (or elanplair-private/config.php outside the web root).
// Never commit a real copy of this file.
return [
    'db_host' => 'localhost',
    'db_port' => 3306,
    'db_name' => 'elanplair',
    'db_user' => 'elanplair',
    'db_password' => 'change-me',
    // POST system/install needs this token (at least 24 characters).
    'install_token' => 'change-me-to-a-long-random-value',
    // First administrator, created once if there is none. Must change the password at first login.
    'admin_username' => '',
    'admin_initial_password' => '',
    'bank_dir' => __DIR__ . '/../bank',
    'migrations_dir' => __DIR__ . '/../migrations',
    'backup_dir' => __DIR__ . '/../backups',
    'allowed_origins' => [],
    'require_https' => true,
];
