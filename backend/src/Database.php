<?php
declare(strict_types=1);

final class Database
{
    public static function connect(): PDO
    {
        $dsn = getenv('DB_DSN');
        if ($dsn === false || $dsn === '') {
            throw new RuntimeException('DB_DSN is not configured.');
        }

        return new PDO(
            $dsn,
            getenv('DB_USER') ?: '',
            getenv('DB_PASSWORD') ?: '',
            [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES => false,
            ],
        );
    }
}
