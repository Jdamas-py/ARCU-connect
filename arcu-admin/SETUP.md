# ARCU Admin Website Setup

## 1. Add your Firebase config

Open `js/firebase-config.js` and replace the placeholder values with your actual Firebase project config.

You can find these values in:
Firebase Console → Project Settings → Your apps → Web app → SDK setup and configuration

## 2. Create an admin user

In Firebase Console → Firestore → users collection:
- Find your user document (by UID)
- Add a field: `role` = `admin` (string)

Only users with `role: "admin"` can log in to this admin panel.

## 3. Run the website

Open `index.html` in a browser, or host it on any static web host (Firebase Hosting, Netlify, GitHub Pages, etc.).

> The Flutter APK does NOT include this admin panel. It is completely separate.
