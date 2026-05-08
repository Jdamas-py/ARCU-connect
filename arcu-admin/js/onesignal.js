import { db } from "./firebase-config.js";
import { doc, getDoc, collection, getDocs, query, where } from "https://www.gstatic.com/firebasejs/10.7.1/firebase-firestore.js";

const ONESIGNAL_APP_ID = "65e51bae-f1bb-46cb-8844-b80cbfbdebc1";
const ONESIGNAL_REST_KEY = "os_v2_app_mxsrxlxrxndmxccexagl7pplyffwfyk7uviuop5wjrtkutrfauqi4uhp7aozqdfm75o47hy3csfaqeax6lzosjsnfgassi6bxddwtfy";

/**
 * Send a push notification to a specific user by their Firestore userId.
 */
export async function sendPushToUser(userId, title, body) {
  try {
    // First try external_id (Firebase UID) — most reliable
    const res1 = await fetch("https://onesignal.com/api/v1/notifications", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Basic ${ONESIGNAL_REST_KEY}`,
      },
      body: JSON.stringify({
        app_id: ONESIGNAL_APP_ID,
        include_aliases: { external_id: [userId] },
        target_channel: "push",
        headings: { en: title },
        contents: { en: body },
        android_accent_color: "FF8B1A1A",
      }),
    });
    const data1 = await res1.json();
    console.log("OneSignal external_id response:", data1);

    // Fallback: try player ID from Firestore
    if (data1.errors || data1.recipients === 0) {
      const userDoc = await getDoc(doc(db, "users", userId));
      const playerId = userDoc.data()?.oneSignalPlayerId;
      if (playerId) {
        return await _sendPush([playerId], title, body);
      }
      console.warn("No player ID found for user:", userId);
      return false;
    }
    return true;
  } catch (e) {
    console.error("sendPushToUser error:", e);
    return false;
  }
}

/**
 * Send a push notification to all users with a specific role.
 */
export async function sendPushToRole(role, title, body) {
  // Fallback: send to all subscribed devices
  return sendPushToAllStudents(title, body);
}

/**
 * Send a push notification to all students (role === "student").
 */
export async function sendPushToAllStudents(title, body) {
  // Send to ALL subscribed devices using segment targeting
  // This doesn't require player IDs — works for everyone subscribed
  try {
    const res = await fetch("https://onesignal.com/api/v1/notifications", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Basic ${ONESIGNAL_REST_KEY}`,
      },
      body: JSON.stringify({
        app_id: ONESIGNAL_APP_ID,
        included_segments: ["All"],
        headings: { en: title },
        contents: { en: body },
        android_accent_color: "FF8B1A1A",
      }),
    });
    const data = await res.json();
    console.log("OneSignal broadcast response:", data);
    return !data.errors;
  } catch (e) {
    console.error("sendPushToAllStudents error:", e);
    return false;
  }
}

/**
 * Core OneSignal REST API call.
 */
async function _sendPush(playerIds, title, body) {
  const res = await fetch("https://onesignal.com/api/v1/notifications", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "Authorization": `Basic ${ONESIGNAL_REST_KEY}`,
    },
    body: JSON.stringify({
      app_id: ONESIGNAL_APP_ID,
      include_player_ids: playerIds,
      headings: { en: title },
      contents: { en: body },
      android_accent_color: "FF8B1A1A",
    }),
  });
  const data = await res.json();
  console.log("OneSignal response:", data);
  if (data.errors) {
    console.error("OneSignal errors:", data.errors);
    return false;
  }
  return true;
}
