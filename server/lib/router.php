<?php
declare(strict_types=1);

require_once __DIR__ . '/core.php';
require_once __DIR__ . '/auth.php';
require_once __DIR__ . '/sync.php';
require_once __DIR__ . '/community.php';
require_once __DIR__ . '/questions.php';
require_once __DIR__ . '/admin.php';
require_once __DIR__ . '/system.php';

/** Route table: name => [handler, allowed methods]. Every write is a POST with a JSON body. */
function api_routes(): array
{
    return [
        'system/health' => [fn($in) => System::health(), ['GET', 'POST']],
        'system/install' => [fn($in) => System::install($in), ['POST']],
        'auth/login' => [fn($in) => Auth::login($in), ['POST']],
        'auth/me' => [fn($in) => Auth::me(), ['GET', 'POST']],
        'auth/heartbeat' => [fn($in) => Auth::heartbeat($in), ['POST']],
        'auth/logout' => [fn($in) => Auth::logout(), ['POST']],
        'auth/change_password' => [fn($in) => Auth::changePassword($in), ['POST']],
        'auth/set_language' => [fn($in) => Auth::setLanguage($in), ['POST']],
        'requests/submit' => [fn($in) => Requests::submit($in), ['POST']],
        'requests/status' => [fn($in) => Requests::status($in), ['POST']],
        'sync/pull' => [fn($in) => Sync::pull($in), ['POST']],
        'sync/push' => [fn($in) => Sync::push($in), ['POST']],
        'leaderboard' => [fn($in) => Sync::leaderboard(), ['GET', 'POST']],
        'notifications/list' => [fn($in) => Notifications::list(), ['GET', 'POST']],
        'notifications/read' => [fn($in) => Notifications::markRead($in), ['POST']],
        'questions/changes' => [fn($in) => Questions::changes($in), ['POST']],
        'admin/snapshot' => [fn($in) => Admin::snapshot($in), ['POST']],
        'admin/user_create' => [fn($in) => Admin::createUser($in), ['POST']],
        'admin/user_update' => [fn($in) => Admin::updateUser($in), ['POST']],
        'admin/password_reset' => [fn($in) => Admin::resetPassword($in), ['POST']],
        'admin/user_block' => [fn($in) => Admin::setBlocked($in), ['POST']],
        'admin/user_delete' => [fn($in) => Admin::deleteUser($in), ['POST']],
        'admin/permissions' => [fn($in) => Admin::setPermissions($in), ['POST']],
        'admin/role' => [fn($in) => Admin::setRole($in), ['POST']],
        'admin/unt_level' => [fn($in) => Admin::setUntLevel($in), ['POST']],
        'admin/request_approve' => [fn($in) => Admin::approveRequest($in), ['POST']],
        'admin/request_reject' => [fn($in) => Admin::rejectRequest($in), ['POST']],
        'admin/notify' => [fn($in) => Admin::notify($in), ['POST']],
        'admin/import_backup' => [fn($in) => Admin::importBackup($in), ['POST']],
        'admin/bank_report' => [fn($in) => Admin::bankReport(), ['GET', 'POST']],
        'admin/question_save' => [fn($in) => Admin::questionSave($in), ['POST']],
        'admin/question_delete' => [fn($in) => Admin::questionDelete($in), ['POST']],
        'admin/questions_import' => [fn($in) => Admin::questionsImport($in), ['POST']],
    ];
}

function api_send(int $status, array $body): void
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    header('X-Content-Type-Options: nosniff');
    header('Referrer-Policy: no-referrer');
    echo json_enc($body);
}

function api_main(): void
{
    $origin = $_SERVER['HTTP_ORIGIN'] ?? '';
    $allowed = (array)Config::get('allowed_origins', []);
    if ($origin !== '' && in_array($origin, $allowed, true)) {
        header('Access-Control-Allow-Origin: ' . $origin);
        header('Vary: Origin');
        header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Auth-Token');
        header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
        header('Access-Control-Max-Age: 600');
    }
    $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
    if ($method === 'OPTIONS') {
        http_response_code(204);
        return;
    }
    if (empty($_SERVER['HTTPS']) && ($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') !== 'https' && Config::get('require_https', true)) {
        api_send(403, ['error' => 'err_https_required']);
        return;
    }
    $route = (string)($_GET['r'] ?? '');
    if ($route === '') {
        $path = parse_url((string)($_SERVER['REQUEST_URI'] ?? ''), PHP_URL_PATH) ?: '';
        $route = preg_replace('#^.*?/api/(index\.php/)?#', '', $path);
    }
    $route = trim($route, '/');
    $routes = api_routes();
    if (!isset($routes[$route])) {
        api_send(404, ['error' => 'err_not_found']);
        return;
    }
    [$handler, $methods] = $routes[$route];
    if (!in_array($method, $methods, true)) {
        api_send(405, ['error' => 'err_method']);
        return;
    }
    try {
        $in = [];
        if ($method === 'POST') {
            $raw = file_get_contents('php://input', false, null, 0, 40_000_000);
            if ($raw !== '' && $raw !== false) {
                $in = json_decode($raw, true, 64);
                if (!is_array($in)) {
                    throw new ApiError('err_VALIDATION', 400, 'invalid JSON');
                }
            }
        }
        api_send(200, $handler($in));
    } catch (ApiError $e) {
        api_send($e->status, array_filter(['error' => $e->key, 'detail' => $e->detail], fn($v) => $v !== null));
    } catch (Throwable $e) {
        error_log('ELANPLAIR-UP API error: ' . $e->getMessage() . ' @ ' . $e->getFile() . ':' . $e->getLine());
        api_send(500, ['error' => 'err_server']);
    }
}
