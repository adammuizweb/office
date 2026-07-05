<?php
$idleFile = '/tmp/vnc-idle-office-session.service';
file_put_contents($idleFile, time());
header('Content-Type: application/json');
echo '{"status":"ok"}';
