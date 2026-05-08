import { initializeApp } from "https://www.gstatic.com/firebasejs/10.7.1/firebase-app.js";
import { getFirestore } from "https://www.gstatic.com/firebasejs/10.7.1/firebase-firestore.js";
import { getAuth } from "https://www.gstatic.com/firebasejs/10.7.1/firebase-auth.js";

const firebaseConfig = {
  apiKey: "AIzaSyDpGVIJIq0Hkxw5RnsqBTbceyZ9GE0TbII",
  authDomain: "arcu-connect.firebaseapp.com",
  projectId: "arcu-connect",
  storageBucket: "arcu-connect.firebasestorage.app",
  messagingSenderId: "108225566664",
  appId: "1:108225566664:web:bda8212b7aeca761ae52fd",
  measurementId: "G-EMT2XCZ2ZB"
};

const app = initializeApp(firebaseConfig);
export const db = getFirestore(app);
export const auth = getAuth(app);
