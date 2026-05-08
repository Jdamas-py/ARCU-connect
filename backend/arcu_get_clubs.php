<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

require_once __DIR__ . '/config.php';
$mysqli = db_connect();

$sql = "SELECT id, name, description, members_count, logo_url, created_at, status FROM arts_clubs WHERE status = 'active' ORDER BY name ASC";

$result = $mysqli->query($sql);
if (!$result) {
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Query failed']);
    exit();
}

$clubs = [];
while ($row = $result->fetch_assoc()) {
    $clubs[] = [
        'id' => (int)$row['id'],
        'name' => $row['name'],
        'description' => $row['description'],
        'members_count' => (int)$row['members_count'],
        'logo_url' => $row['logo_url'],
        'created_at' => $row['created_at'],
        'status' => $row['status']
    ];
}

$result->free();
echo json_encode(['success' => true, 'clubs' => $clubs]);
