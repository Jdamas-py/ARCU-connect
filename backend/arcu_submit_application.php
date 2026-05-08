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

$user_id = isset($data['user_id']) ? trim($data['user_id']) : '';
$club_id = isset($data['club_id']) ? (int)$data['club_id'] : 0;
$full_name = isset($data['full_name']) ? trim($data['full_name']) : '';
$email = isset($data['email']) ? trim($data['email']) : '';
$phone = isset($data['phone']) ? trim($data['phone']) : null;
$reason = isset($data['reason']) ? trim($data['reason']) : null;
$video_url = isset($data['video_url']) ? trim($data['video_url']) : null;

if (!$user_id || !$club_id || !$full_name || !$email) {
    http_response_code(400);
    echo json_encode(['success' => false, 'message' => 'Missing required fields']);
    exit();
}

// Check if user already applied to this club
$checkSql = "SELECT id, status FROM arts_club_applications WHERE user_id = ? AND club_id = ?";
$checkStmt = $mysqli->prepare($checkSql);
$checkStmt->bind_param('si', $user_id, $club_id);
$checkStmt->execute();
$checkResult = $checkStmt->get_result();

if ($checkResult->num_rows > 0) {
    $existing = $checkResult->fetch_assoc();
    $checkStmt->close();
    echo json_encode([
        'success' => false, 
        'message' => 'You have already applied to this club',
        'existing_status' => $existing['status']
    ]);
    exit();
}
$checkStmt->close();

// Insert application
$sql = "INSERT INTO arts_club_applications (user_id, club_id, full_name, email, phone, reason, video_url, status) VALUES (?, ?, ?, ?, ?, ?, ?, 'pending')";
$stmt = $mysqli->prepare($sql);
$stmt->bind_param('sisssss', $user_id, $club_id, $full_name, $email, $phone, $reason, $video_url);

if ($stmt->execute()) {
    $applicationId = $mysqli->insert_id;
    $stmt->close();
    echo json_encode([
        'success' => true, 
        'message' => 'Application submitted successfully',
        'application_id' => $applicationId
    ]);
} else {
    $stmt->close();
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Failed to submit application']);
}
