<?php
$action = $_GET['action'] ?? '';

if ($action === 'start') {
    exec('sudo systemctl start office-session.service 2>&1', $out, $rc);
    header('Content-Type: application/json');
    echo json_encode(['status' => $rc === 0 ? 'starting' : 'error', 'output' => $out]);
    exit;
}

if ($action === 'stop') {
    exec('sudo systemctl stop office-session.service 2>&1', $out, $rc);
    $idleFile = '/tmp/vnc-idle-office-session.service';
    if (file_exists($idleFile)) unlink($idleFile);
    header('Content-Type: application/json');
    echo json_encode(['status' => $rc === 0 ? 'stopped' : 'error', 'output' => $out]);
    exit;
}

http_response_code(400);
echo 'Unknown action';
