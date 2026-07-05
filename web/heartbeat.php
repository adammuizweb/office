<?php
$idleFile = '/dev/shm/office-idle';
file_put_contents($idleFile, time());
header('Content-Type: application/json');
echo '{"status":"ok"}';
