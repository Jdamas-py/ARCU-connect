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

// Optional filter by club
$club = isset($_GET['club']) ? trim($_GET['club']) : null;

$sql = "SELECT id, title, body, club, created_at, status FROM arts_announcements WHERE status = 'active'";
$params = [];
$types = '';

if ($club && $club !== 'all') {
    $sql .= " AND (club = ? OR club IS NULL)";
    $params[] = $club;
    $types .= 's';
}

$sql .= " ORDER BY created_at DESC";

$stmt = $mysqli->prepare($sql);
if ($types && count($params) > 0) {
    $stmt->bind_param($types, ...$params);
}
$stmt->execute();
$result = $stmt->get_result();

$announcements = [];
while ($row = $result->fetch_assoc()) {
    $announcements[] = [
        'id' => (int)$row['id'],
        'title' => $row['title'],
        'body' => $row['body'],
        'club' => $row['club'],
        'created_at' => $row['created_at'],
        'status' => $row['status']
    ];
}

$stmt->close();
echo json_encode(['success' => true, 'announcements' => $announcements]);
