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

// Optional filters
$status = isset($_GET['status']) ? trim($_GET['status']) : null;
$club = isset($_GET['club']) ? trim($_GET['club']) : null;

$sql = "SELECT * FROM arts_events WHERE 1=1";
$params = [];
$types = '';

if ($status && $status !== 'all') {
    $sql .= " AND status = ?";
    $params[] = $status;
    $types .= 's';
}

if ($club && $club !== 'all') {
    $sql .= " AND (club = ? OR club IS NULL OR club = '')";
    $params[] = $club;
    $types .= 's';
}

$sql .= " ORDER BY date ASC, time ASC";

$stmt = $mysqli->prepare($sql);
if ($types && count($params) > 0) {
    $stmt->bind_param($types, ...$params);
}
$stmt->execute();
$result = $stmt->get_result();

$events = [];
while ($row = $result->fetch_assoc()) {
    $events[] = [
        'id' => (int)$row['id'],
        'title' => $row['title'],
        'description' => $row['description'],
        'date' => $row['date'],
        'time' => $row['time'],
        'location' => $row['location'],
        'club' => $row['club'],
        'image_url' => $row['image_url'] ?? null,
        'created_at' => $row['created_at'] ?? null,
        'status' => $row['status']
    ];
}

$stmt->close();
echo json_encode(['success' => true, 'events' => $events]);
