<?php
exec('systemctl is-active office-session.service 2>/dev/null', $out, $rc);
$active = trim($out[0] ?? '');
$isRunning = $active === 'active';

$idleFile = '/tmp/vnc-idle-office-session.service';
$idleSeconds = 0;
if ($isRunning && file_exists($idleFile)) {
    $idleSeconds = time() - (int)file_get_contents($idleFile);
}

header('Content-Type: application/json');
echo json_encode([
    'status' => $isRunning ? 'running' : 'stopped',
    'idle_seconds' => $idleSeconds,
]);
