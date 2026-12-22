<?php
if (PHP_SAPI === 'cli') {
    return;
}

$isLocal = static fn (string $h): bool =>
    $h === '' || str_starts_with($h, 'localhost') || str_starts_with($h, '127.0.0.1');

$candidateHost = '';
foreach (['HTTP_X_FORWARDED_HOST', 'HTTP_X_ORIGINAL_HOST', 'HTTP_HOST'] as $header) {
    if (!empty($_SERVER[$header])) {
        $value = trim(explode(',', $_SERVER[$header])[0]);
        if (!$isLocal($value)) {
            $candidateHost = preg_replace('/:(80|443)$/', '', $value);
            break;
        }
    }
}

$psDomain = trim((string) getenv('PS_DOMAIN'));
if ($candidateHost === '' && $psDomain !== '') {
    $candidateHost = preg_replace('/:(80|443)$/', '', $psDomain);
}

if ($candidateHost !== '') {
    $_SERVER['HTTP_HOST'] = $candidateHost;
    $_SERVER['SERVER_NAME'] = preg_replace('/:\d+$/', '', $candidateHost);
}

$forwardedProto = !empty($_SERVER['HTTP_X_FORWARDED_PROTO'])
    ? strtolower(trim(explode(',', $_SERVER['HTTP_X_FORWARDED_PROTO'])[0]))
    : '';

if ($forwardedProto === 'https' || str_contains($_SERVER['HTTP_HOST'] ?? '', '.app.github.dev')) {
    $_SERVER['HTTPS'] = 'on';
    $_SERVER['REQUEST_SCHEME'] = 'https';
    $_SERVER['SERVER_PORT'] = '443';
    $_SERVER['HTTP_X_FORWARDED_PROTO'] = 'https';
    $_SERVER['HTTP_X_FORWARDED_PORT'] = '443';
    $_SERVER['HTTP_X_FORWARDED_HOST'] = $_SERVER['HTTP_HOST'];
}
