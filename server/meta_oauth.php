<?php
/**
 * Proxy PHP per lo scambio del codice OAuth Meta (Unified Login).
 *
 * NON contiene e NON deve contenere il Meta App Secret: il segreto va letto
 * solo da variabile d'ambiente del server o da un file di configurazione
 * esterno alla webroot.
 *
 * Esempio di deploy:
 *   export META_APP_SECRET="..."   (nel virtual host / sistema di deploy)
 *
 * Richiesta:  POST /meta_oauth.php  (application/x-www-form-urlencoded)
 *   code=<authorization_code>&redirect_uri=<redirect_uri>
 * Risposta:   JSON { "access_token": "...", ... } oppure { "error": "..." }
 */

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    http_response_code(405);
    echo json_encode(['error' => 'method_not_allowed']);
    exit;
}

$clientId = getenv('META_APP_ID') ?: '1059230896429348';
$clientSecret = getenv('META_APP_SECRET') ?: '';
$allowedRedirectUri = 'https://www.sofiaprints.com/oauth/meta/callback';
$graphVersion = 'v21.0';

if ($clientSecret === '') {
    $configFile = __DIR__ . '/meta_config.php';
    if (is_file($configFile)) {
        $config = require $configFile;
        if (is_array($config) && isset($config['app_secret'])) {
            $clientSecret = trim((string) $config['app_secret']);
        }
    }
}

if ($clientSecret === '') {
    http_response_code(500);
    echo json_encode(['error' => 'meta_app_secret_not_configured']);
    exit;
}

$code = isset($_POST['code']) ? trim((string) $_POST['code']) : '';
$redirectUri = isset($_POST['redirect_uri']) ? trim((string) $_POST['redirect_uri']) : $allowedRedirectUri;

if ($code === '') {
    http_response_code(400);
    echo json_encode(['error' => 'missing_code']);
    exit;
}
if ($redirectUri !== $allowedRedirectUri) {
    http_response_code(400);
    echo json_encode(['error' => 'invalid_redirect_uri']);
    exit;
}

$query = http_build_query([
    'client_id' => $clientId,
    'client_secret' => $clientSecret,
    'redirect_uri' => $redirectUri,
    'code' => $code,
]);
$url = 'https://graph.facebook.com/' . rawurlencode($graphVersion) . '/oauth/access_token?' . $query;

$ch = curl_init($url);
curl_setopt_array($ch, [
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_TIMEOUT => 20,
    CURLOPT_SSL_VERIFYPEER => true,
]);
$response = curl_exec($ch);
$status = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
$curlError = curl_error($ch);
curl_close($ch);

if ($response === false) {
    http_response_code(502);
    echo json_encode(['error' => 'upstream_unreachable']);
    exit;
}

http_response_code($status >= 200 && $status < 500 ? $status : 502);
echo $response;
