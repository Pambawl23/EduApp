<?php
declare(strict_types=1);

final class ApiException extends RuntimeException
{
    public function __construct(
        public readonly int $status,
        string $message,
    ) {
        parent::__construct($message);
    }
}

final class Api
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function handle(
        string $method,
        string $path,
        array $headers,
        ?array $input,
    ): array {
        $path = '/' . trim($path, '/');

        if ($method === 'POST' && $path === '/auth/register') {
            return $this->register($input ?? []);
        }
        if ($method === 'POST' && $path === '/auth/login') {
            return $this->login($input ?? []);
        }

        $user = $this->authenticatedUser($headers);

        if ($method === 'POST' && $path === '/auth/logout') {
            $token = $this->bearerToken($headers);
            $statement = $this->db->prepare(
                'DELETE FROM sessions WHERE token_hash = :token_hash',
            );
            $statement->execute(['token_hash' => hash('sha256', $token)]);
            return ['status' => 200, 'body' => ['message' => 'Déconnexion réussie.']];
        }

        if ($path === '/formations' && $method === 'GET') {
            return $this->listFormations($user);
        }
        if ($path === '/formations' && $method === 'POST') {
            $this->requireAdministrator($user);
            return $this->createFormation($input ?? [], (int) $user['id']);
        }
        if ($path === '/courses' && $method === 'GET') {
            return $this->listCourses($user);
        }
        if ($path === '/courses' && $method === 'POST') {
            $this->requireAdministrator($user);
            return $this->createCourse($input ?? [], (int) $user['id']);
        }
        if (preg_match('#^/courses/([1-9][0-9]*)$#', $path, $matches) === 1) {
            $this->requireAdministrator($user);
            $courseId = (int) $matches[1];
            if ($method === 'GET') {
                return ['status' => 200, 'body' => $this->course($courseId)];
            }
            if ($method === 'PUT') {
                return $this->updateCourse($courseId, $input ?? []);
            }
            if ($method === 'DELETE') {
                return $this->deleteCourse($courseId);
            }
        }
        if ($path === '/exams' && $method === 'GET') {
            return $this->listExams($user);
        }
        if ($path === '/exams' && $method === 'POST') {
            $this->requireAdministrator($user);
            return $this->createExam($input ?? [], (int) $user['id']);
        }

        throw new ApiException(404, 'Route introuvable.');
    }

    private function register(array $input): array
    {
        $firstName = $this->requiredString($input, 'first_name', 100);
        $lastName = $this->requiredString($input, 'last_name', 100);
        $email = strtolower($this->requiredString($input, 'email', 254));
        $password = $this->requiredString($input, 'password', 200);

        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            throw new ApiException(422, 'Adresse e-mail invalide.');
        }
        if (strlen($password) < 8) {
            throw new ApiException(422, 'Le mot de passe doit contenir au moins 8 caractères.');
        }

        $statement = $this->db->prepare(
            'INSERT INTO users (first_name, last_name, email, password_hash, role)
             VALUES (:first_name, :last_name, :email, :password_hash, \'apprenant\')',
        );
        try {
            $statement->execute([
                'first_name' => $firstName,
                'last_name' => $lastName,
                'email' => $email,
                'password_hash' => password_hash($password, PASSWORD_DEFAULT),
            ]);
        } catch (PDOException $error) {
            if ($error->getCode() === '23000') {
                throw new ApiException(409, 'Cette adresse e-mail est déjà utilisée.');
            }
            throw $error;
        }

        return $this->issueSession((int) $this->db->lastInsertId(), 201);
    }

    private function login(array $input): array
    {
        $email = strtolower($this->requiredString($input, 'email', 254));
        $password = $this->requiredString($input, 'password', 200);
        $statement = $this->db->prepare(
            'SELECT id, first_name, last_name, email, password_hash, role
             FROM users WHERE email = :email LIMIT 1',
        );
        $statement->execute(['email' => $email]);
        $user = $statement->fetch();

        if ($user === false || !password_verify($password, $user['password_hash'])) {
            throw new ApiException(401, 'E-mail ou mot de passe incorrect.');
        }

        return $this->issueSession((int) $user['id'], 200);
    }

    private function issueSession(int $userId, int $status): array
    {
        $token = bin2hex(random_bytes(32));
        $expiresAt = (new DateTimeImmutable('+30 days', new DateTimeZone('UTC')))
            ->format('Y-m-d H:i:s');
        $statement = $this->db->prepare(
            'INSERT INTO sessions (token_hash, user_id, expires_at)
             VALUES (:token_hash, :user_id, :expires_at)',
        );
        $statement->execute([
            'token_hash' => hash('sha256', $token),
            'user_id' => $userId,
            'expires_at' => $expiresAt,
        ]);

        return [
            'status' => $status,
            'body' => [
                'token' => $token,
                'user' => $this->user($userId),
            ],
        ];
    }

    private function authenticatedUser(array $headers): array
    {
        $token = $this->bearerToken($headers);
        $statement = $this->db->prepare(
            'SELECT u.id, u.first_name, u.last_name, u.email, u.role
             FROM sessions s
             INNER JOIN users u ON u.id = s.user_id
             WHERE s.token_hash = :token_hash
               AND s.expires_at > UTC_TIMESTAMP()
             LIMIT 1',
        );
        $statement->execute(['token_hash' => hash('sha256', $token)]);
        $user = $statement->fetch();

        if ($user === false) {
            throw new ApiException(401, 'Session expirée ou invalide.');
        }
        return $user;
    }

    private function bearerToken(array $headers): string
    {
        foreach ($headers as $name => $value) {
            if (strtolower((string) $name) === 'authorization' &&
                preg_match('/^Bearer ([a-f0-9]{64})$/i', trim((string) $value), $matches) === 1) {
                return $matches[1];
            }
        }
        throw new ApiException(401, 'Authentification requise.');
    }

    private function requireAdministrator(array $user): void
    {
        if ($user['role'] !== 'administrateur') {
            throw new ApiException(403, 'Accès réservé à un administrateur.');
        }
    }

    private function listFormations(array $user): array
    {
        $sql = 'SELECT id, title, description, category, level, duration_hours, status
                FROM formations';
        if ($user['role'] !== 'administrateur') {
            $sql .= " WHERE status = 'publiee'";
        }
        $sql .= ' ORDER BY created_at DESC';
        $statement = $this->db->query($sql);
        return ['status' => 200, 'body' => $statement->fetchAll()];
    }

    private function createFormation(array $input, int $userId): array
    {
        $values = [
            'title' => $this->requiredString($input, 'title', 200),
            'description' => $this->requiredString($input, 'description', 10000),
            'category' => $this->requiredString($input, 'category', 120),
            'level' => $this->requiredString($input, 'level', 40),
            'duration_hours' => $this->positiveNumber($input, 'duration_hours'),
            'status' => $this->enumValue($input, 'status', ['brouillon', 'publiee']),
            'created_by' => $userId,
        ];
        $statement = $this->db->prepare(
            'INSERT INTO formations
             (title, description, category, level, duration_hours, status, created_by)
             VALUES (:title, :description, :category, :level, :duration_hours, :status, :created_by)',
        );
        $statement->execute($values);
        $id = (int) $this->db->lastInsertId();

        return [
            'status' => 201,
            'body' => ['id' => $id, 'message' => 'Formation créée.'],
        ];
    }

    private function listCourses(array $user): array
    {
        $sql = 'SELECT c.id, c.formation_id, f.title AS formation_title, c.title,
                       c.content_type, c.content, c.duration_minutes, c.position, c.status
                FROM courses c
                INNER JOIN formations f ON f.id = c.formation_id';
        if ($user['role'] !== 'administrateur') {
            $sql .= " WHERE c.status = 'publie' AND f.status = 'publiee'";
        }
        $sql .= ' ORDER BY c.formation_id, c.position, c.id';
        $statement = $this->db->query($sql);
        return ['status' => 200, 'body' => $statement->fetchAll()];
    }

    private function course(int $id): array
    {
        $statement = $this->db->prepare(
            'SELECT c.id, c.formation_id, f.title AS formation_title, c.title,
                    c.content_type, c.content, c.duration_minutes, c.position, c.status
             FROM courses c
             INNER JOIN formations f ON f.id = c.formation_id
             WHERE c.id = :id LIMIT 1',
        );
        $statement->execute(['id' => $id]);
        $course = $statement->fetch();
        if ($course === false) {
            throw new ApiException(404, 'Cours introuvable.');
        }
        return $course;
    }

    private function createCourse(array $input, int $userId): array
    {
        $values = $this->courseValues($input);
        $this->requireFormation($values['formation_id']);
        $values['created_by'] = $userId;
        $statement = $this->db->prepare(
            'INSERT INTO courses
             (formation_id, title, content_type, content, duration_minutes, position, status, created_by)
             VALUES (:formation_id, :title, :content_type, :content, :duration_minutes, :position, :status, :created_by)',
        );
        $statement->execute($values);
        $id = (int) $this->db->lastInsertId();

        return [
            'status' => 201,
            'body' => ['id' => $id, 'message' => 'Cours créé.'],
        ];
    }

    private function updateCourse(int $id, array $input): array
    {
        $this->course($id);
        $values = $this->courseValues($input);
        $this->requireFormation($values['formation_id']);
        $values['id'] = $id;
        $statement = $this->db->prepare(
            'UPDATE courses
             SET formation_id = :formation_id,
                 title = :title,
                 content_type = :content_type,
                 content = :content,
                 duration_minutes = :duration_minutes,
                 position = :position,
                 status = :status
             WHERE id = :id',
        );
        $statement->execute($values);

        return ['status' => 200, 'body' => ['message' => 'Cours modifié.']];
    }

    private function deleteCourse(int $id): array
    {
        $this->course($id);
        $statement = $this->db->prepare('DELETE FROM courses WHERE id = :id');
        $statement->execute(['id' => $id]);
        return ['status' => 200, 'body' => ['message' => 'Cours supprimé.']];
    }

    private function courseValues(array $input): array
    {
        $duration = $this->integerValue($input, 'duration_minutes', 0, 100000);
        $position = $this->integerValue($input, 'position', 1, 100000);
        return [
            'formation_id' => $this->integerValue($input, 'formation_id', 1, PHP_INT_MAX),
            'title' => $this->requiredString($input, 'title', 200),
            'content_type' => $this->enumValue(
                $input,
                'content_type',
                ['video', 'pdf', 'article', 'quiz'],
            ),
            'content' => $this->requiredString($input, 'content', 1000000),
            'duration_minutes' => $duration,
            'position' => $position,
            'status' => $this->enumValue($input, 'status', ['brouillon', 'publie', 'archive']),
        ];
    }

    private function listExams(array $user): array
    {
        $sql = 'SELECT e.id, e.formation_id, f.title AS formation_title, e.title,
                       e.passing_score, e.duration_minutes, e.max_attempts,
                       e.questions, e.status
                FROM exams e
                INNER JOIN formations f ON f.id = e.formation_id';
        if ($user['role'] !== 'administrateur') {
            $sql .= " WHERE e.status = 'publie' AND f.status = 'publiee'";
        }
        $sql .= ' ORDER BY e.created_at DESC';
        $statement = $this->db->query($sql);
        $exams = $statement->fetchAll();
        foreach ($exams as &$exam) {
            $exam['questions'] = json_decode($exam['questions'], true, flags: JSON_THROW_ON_ERROR);
        }
        return ['status' => 200, 'body' => $exams];
    }

    private function createExam(array $input, int $userId): array
    {
        $questions = $input['questions'] ?? null;
        if (!is_array($questions) || $questions === []) {
            throw new ApiException(422, 'Ajoutez au moins une question à l’examen.');
        }
        $questionJson = json_encode($questions, JSON_THROW_ON_ERROR);
        $values = [
            'formation_id' => $this->integerValue($input, 'formation_id', 1, PHP_INT_MAX),
            'title' => $this->requiredString($input, 'title', 200),
            'passing_score' => $this->boundedNumber($input, 'passing_score', 0, 100),
            'duration_minutes' => $this->integerValue($input, 'duration_minutes', 1, 100000),
            'max_attempts' => $this->integerValue($input, 'max_attempts', 1, 100000),
            'questions' => $questionJson,
            'status' => $this->enumValue($input, 'status', ['brouillon', 'publie', 'archive']),
            'created_by' => $userId,
        ];
        $this->requireFormation($values['formation_id']);
        $statement = $this->db->prepare(
            'INSERT INTO exams
             (formation_id, title, passing_score, duration_minutes, max_attempts, questions, status, created_by)
             VALUES (:formation_id, :title, :passing_score, :duration_minutes, :max_attempts, :questions, :status, :created_by)',
        );
        $statement->execute($values);
        $id = (int) $this->db->lastInsertId();

        return [
            'status' => 201,
            'body' => ['id' => $id, 'message' => 'Examen créé.'],
        ];
    }

    private function user(int $id): array
    {
        $statement = $this->db->prepare(
            'SELECT id, first_name, last_name, email, role FROM users WHERE id = :id LIMIT 1',
        );
        $statement->execute(['id' => $id]);
        $user = $statement->fetch();
        if ($user === false) {
            throw new RuntimeException('The newly created user could not be loaded.');
        }
        return $user;
    }

    private function requireFormation(int $formationId): void
    {
        $statement = $this->db->prepare(
            'SELECT id FROM formations WHERE id = :id LIMIT 1',
        );
        $statement->execute(['id' => $formationId]);
        if ($statement->fetch() === false) {
            throw new ApiException(422, 'La formation sélectionnée n’existe pas.');
        }
    }

    private function requiredString(array $input, string $key, int $maxLength): string
    {
        $value = $input[$key] ?? null;
        if (!is_string($value)) {
            throw new ApiException(422, "Le champ « $key » est obligatoire.");
        }
        $value = trim($value);
        if ($value === '' || mb_strlen($value) > $maxLength) {
            throw new ApiException(422, "Le champ « $key » est invalide.");
        }
        return $value;
    }

    private function integerValue(array $input, string $key, int $min, int $max): int
    {
        $value = filter_var($input[$key] ?? null, FILTER_VALIDATE_INT);
        if ($value === false || $value < $min || $value > $max) {
            throw new ApiException(422, "Le champ « $key » doit être un nombre valide.");
        }
        return $value;
    }

    private function positiveNumber(array $input, string $key): float
    {
        return $this->boundedNumber($input, $key, 0.01, 100000);
    }

    private function boundedNumber(array $input, string $key, float $min, float $max): float
    {
        $value = filter_var($input[$key] ?? null, FILTER_VALIDATE_FLOAT);
        if ($value === false || $value < $min || $value > $max) {
            throw new ApiException(422, "Le champ « $key » doit être un nombre valide.");
        }
        return $value;
    }

    private function enumValue(array $input, string $key, array $allowed): string
    {
        $value = $this->requiredString($input, $key, 40);
        if (!in_array($value, $allowed, true)) {
            throw new ApiException(422, "La valeur du champ « $key » est invalide.");
        }
        return $value;
    }
}
