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

$sql = "SELECT * FROM arts_messages WHERE user_id = ? ORDER BY id DESC";

$stmt = $mysqli->prepare($sql);
$stmt->bind_param('s', $user_id);
$stmt->execute();
$result = $stmt->get_result();

$messages = [];
while ($row = $result->fetch_assoc()) {
    $messages[] = [
        'id' => (int)$row['id'],
        'user_id' => $row['user_id'],
        'title' => $row['title'] ?? '',
        'message' => $row['message'] ?? '',
        'type' => $row['type'] ?? 'notification',
        'is_read' => isset($row['is_read']) ? (bool)$row['is_read'] : false,
        'created_at' => $row['created_at'] ?? date('Y-m-d H:i:s')
    ];
}

$stmt->close();
echo json_encode(['success' => true, 'messages' => $messages]);
