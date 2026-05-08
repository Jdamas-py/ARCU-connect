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

$data = read_json_body();
if (!$data) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => 'Invalid JSON body']);
    exit();
}

$message_id = isset($data['message_id']) ? (int)$data['message_id'] : 0;
$user_id = isset($data['user_id']) ? trim($data['user_id']) : '';

if (!$message_id || !$user_id) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => 'message_id and user_id are required']);
    exit();
}

$sql = "UPDATE arts_messages SET is_read = 1 WHERE id = ? AND user_id = ?";
$stmt = $mysqli->prepare($sql);
$stmt->bind_param('is', $message_id, $user_id);

if ($stmt->execute()) {
    $stmt->close();
    echo json_encode(['success' => true, 'message' => 'Message marked as read']);
} else {
    $stmt->close();
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Failed to update message']);
}
