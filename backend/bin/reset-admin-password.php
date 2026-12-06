<?php
declare(strict_types=1);

require_once __DIR__ . '/../src/Database.php';

if ($argc !== 2) {
    fwrite(STDERR, "Usage: php backend/bin/reset-admin-password.php <email>\n");
    exit(2);
}

$email = strtolower(trim($argv[1]));
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    fwrite(STDERR, "Adresse e-mail invalide.\n");
    exit(2);
}

$db = Database::connect();
$statement = $db->prepare(
    "SELECT id FROM users WHERE email = :email AND role = 'administrateur' LIMIT 1",
);
$statement->execute(['email' => $email]);
if ($statement->fetch() === false) {
    fwrite(STDERR, "Compte administrateur introuvable.\n");
    exit(1);
}

fwrite(STDERR, 'Nouveau mot de passe administrateur (8 caractères minimum) : ');
$hideInput = function_exists('shell_exec')
    && function_exists('posix_isatty')
    && posix_isatty(STDIN);
if ($hideInput) {
    shell_exec('stty -echo');
}
$password = fgets(STDIN);
if ($hideInput) {
    shell_exec('stty echo');
    fwrite(STDERR, "\n");
}
if ($password === false) {
    fwrite(STDERR, "Lecture du mot de passe impossible.\n");
    exit(1);
}

$password = trim($password);
if (strlen($password) < 8) {
    fwrite(STDERR, "Le mot de passe doit contenir au moins 8 caractères.\n");
    exit(2);
}

$statement = $db->prepare(
    "UPDATE users SET password_hash = :password_hash
     WHERE email = :email AND role = 'administrateur'",
);
$statement->execute([
    'password_hash' => password_hash($password, PASSWORD_DEFAULT),
    'email' => $email,
]);
if ($statement->rowCount() !== 1) {
    fwrite(STDERR, "Mise à jour du compte administrateur impossible.\n");
    exit(1);
}

fwrite(STDOUT, "Mot de passe administrateur mis à jour pour $email.\n");
