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

$name = isset($data['name']) ? trim($data['name']) : '';
$email = isset($data['email']) ? trim($data['email']) : null;
$message = isset($data['message']) ? trim($data['message']) : '';

if (!$name || !$message) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => 'Name and message are required']);
    exit();
}

$sql = "INSERT INTO arts_feedback (name, email, message, status) VALUES (?, ?, ?, 'new')";
$stmt = $mysqli->prepare($sql);
$stmt->bind_param('sss', $name, $email, $message);

if ($stmt->execute()) {
    $feedbackId = $mysqli->insert_id;
    $stmt->close();
    echo json_encode([
        'success' => true, 
        'message' => 'Feedback submitted successfully',
        'feedback_id' => $feedbackId
    ]);
} else {
    $stmt->close();
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Failed to submit feedback']);
}
