const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore } = require("firebase-admin/firestore");

initializeApp();

/**
 * deleteUserAccount — callable Cloud Function.
 * Only super_admin can call this.
 * Deletes the Firebase Auth account AND the Firestore user document.
 */
exports.deleteUserAccount = onCall(async (request) => {
  // Verify the caller is authenticated
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Must be logged in.");
  }

  const callerUid = request.auth.uid;
  const targetUid = request.data.uid;

  if (!targetUid) {
    throw new HttpsError("invalid-argument", "Missing uid.");
  }

  // Verify caller is super_admin
  const db = getFirestore();
  const callerDoc = await db.collection("users").doc(callerUid).get();
  if (callerDoc.data()?.role !== "super_admin") {
    throw new HttpsError("permission-denied", "Only super admins can delete accounts.");
  }

  // Prevent self-deletion
  if (callerUid === targetUid) {
    throw new HttpsError("failed-precondition", "Cannot delete your own account.");
  }

  try {
    // 1. Delete Firebase Auth account (frees up the email)
    await getAuth().deleteUser(targetUid);

    // 2. Delete Firestore user document
    await db.collection("users").doc(targetUid).delete();

    // 3. Log to audit
    await db.collection("audit_logs").add({
      action: "account_deleted",
      targetUserId: targetUid,
      timestamp: new Date(),
      changedBy: callerUid,
    });

    return { success: true };
  } catch (error) {
    throw new HttpsError("internal", error.message);
  }
});
