import { auth, db } from "./firebase-config.js";
import {
  signInWithEmailAndPassword,
  signOut,
  onAuthStateChanged
} from "https://www.gstatic.com/firebasejs/10.7.1/firebase-auth.js";
import { doc, getDoc } from "https://www.gstatic.com/firebasejs/10.7.1/firebase-firestore.js";

// Force a fresh Firestore read (bypasses local cache)
async function getFreshUserDoc(uid) {
  const { getDocFromServer } = await import("https://www.gstatic.com/firebasejs/10.7.1/firebase-firestore.js");
  try {
    return await getDocFromServer(doc(db, "users", uid));
  } catch (e) {
    // Fall back to cached read if server fetch fails (e.g. offline)
    return await getDoc(doc(db, "users", uid));
  }
}

// ── Login ────────────────────────────────────────────────────────────────────
export async function login(email, password) {
  const cred = await signInWithEmailAndPassword(auth, email, password);
  // Always fetch fresh from server so a newly-assigned role is visible immediately
  const userDoc = await getFreshUserDoc(cred.user.uid);
  const data = userDoc.data() || {};
  const role = data?.role;
  if (data?.disabled === true) {
    await signOut(auth);
    throw new Error("This account has been disabled by the Super Admin.");
  }
  const allowed = ["admin", "super_admin", "moderator", "officer"];
  if (!allowed.includes(role)) {
    await signOut(auth);
    throw new Error("Access denied. This account does not have panel access.");
  }
  return { user: cred.user, userData: data };
}

// ── Logout ───────────────────────────────────────────────────────────────────
export async function logout() {
  await signOut(auth);
  window.location.href = "index.html";
}

// ── Super Admin guard ────────────────────────────────────────────────────────
export function requireSuperAdmin(callback) {
  onAuthStateChanged(auth, async (user) => {
    if (!user) { window.location.href = "index.html"; return; }
    try {
      const userDoc = await getFreshUserDoc(user.uid);
      const role = userDoc.data()?.role;
      if (role !== "super_admin") {
        alert("Access denied. Super Admin only.");
        await signOut(auth); window.location.href = "index.html"; return;
      }
      if (callback) callback(user, userDoc.data());
    } catch (e) { window.location.href = "index.html"; }
  });
}

// ── Admin guard (club-scoped) ────────────────────────────────────────────────
// Allows admin AND moderator/officer — both are club-scoped
export function requireAuth(callback) {
  onAuthStateChanged(auth, async (user) => {
    if (!user) { window.location.href = "index.html"; return; }
    try {
      const userDoc = await getFreshUserDoc(user.uid);
      const data = userDoc.data() || {};
      const role = data.role;
      const allowed = ["admin", "moderator", "officer"];
      if (!allowed.includes(role)) {
        alert("Access denied. Your account role (" + (role || "student") + ") does not have panel access. Contact the Super Admin.");
        await signOut(auth); window.location.href = "index.html"; return;
      }
      if (callback) callback(user, data);
    } catch (e) { window.location.href = "index.html"; }
  });
}
