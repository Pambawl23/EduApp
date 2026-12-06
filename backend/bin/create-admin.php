<?php
declare(strict_types=1);

require_once __DIR__ . '/../src/Database.php';

if ($argc !== 4) {
    fwrite(STDERR, "Usage: php backend/bin/create-admin.php <email> <first-name> <last-name>\n");
    exit(2);
}

[$script, $email, $firstName, $lastName] = $argv;
$email = strtolower(trim($email));
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    fwrite(STDERR, "Adresse e-mail invalide.\n");
    exit(2);
}

fwrite(STDERR, 'Mot de passe administrateur (8 caractères minimum) : ');
if (function_exists('shell_exec') && function_exists('posix_isatty') && posix_isatty(STDIN)) {
    shell_exec('stty -echo');
}
$password = trim((string) fgets(STDIN));
if (function_exists('shell_exec') && function_exists('posix_isatty') && posix_isatty(STDIN)) {
    shell_exec('stty echo');
    fwrite(STDERR, "\n");
}
if (strlen($password) < 8) {
    fwrite(STDERR, "Le mot de passe doit contenir au moins 8 caractères.\n");
    exit(2);
}

$statement = Database::connect()->prepare(
    "INSERT INTO users (first_name, last_name, email, password_hash, role)
     VALUES (:first_name, :last_name, :email, :password_hash, 'administrateur')",
);
$statement->execute([
    'first_name' => $firstName,
    'last_name' => $lastName,
    'email' => $email,
    'password_hash' => password_hash($password, PASSWORD_DEFAULT),
]);

fwrite(STDOUT, "Compte administrateur créé pour $email.\n");
