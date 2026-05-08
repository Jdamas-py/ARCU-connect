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

$user_id = isset($_GET['user_id']) ? trim($_GET['user_id']) : null;

if (!$user_id) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => 'user_id is required']);
    exit();
}

$sql = "SELECT a.id, a.user_id, a.club_id, a.full_name, a.email, a.phone, a.reason, a.status, a.created_at, a.updated_at, c.name as club_name 
        FROM arts_club_applications a 
        LEFT JOIN arts_clubs c ON a.club_id = c.id 
        WHERE a.user_id = ? 
        ORDER BY a.created_at DESC";

$stmt = $mysqli->prepare($sql);
$stmt->bind_param('s', $user_id);
$stmt->execute();
$result = $stmt->get_result();

$applications = [];
while ($row = $result->fetch_assoc()) {
    $applications[] = [
        'id' => (int)$row['id'],
        'user_id' => $row['user_id'],
        'club_id' => (int)$row['club_id'],
        'club_name' => $row['club_name'],
        'full_name' => $row['full_name'],
        'email' => $row['email'],
        'phone' => $row['phone'],
        'reason' => $row['reason'],
        'status' => $row['status'],
        'created_at' => $row['created_at'],
        'updated_at' => $row['updated_at']
    ];
}

$stmt->close();
echo json_encode(['success' => true, 'applications' => $applications]);
