# 🔥 Complete Firebase Setup Guide for ARCU-Connect App

## Prerequisites
- Flutter installed
- Android Studio installed
- Google account
- Node.js installed (for Firebase CLI)

---

## PART 1: Create Firebase Project (10 minutes)

### Step 1: Go to Firebase Console
1. Open browser and go to: https://console.firebase.google.com/
2. Click **"Add project"** or **"Create a project"**

### Step 2: Create Project
1. **Project name**: Enter `arcu-connect` (or any name you want)
2. Click **"Continue"**
3. **Google Analytics**: Toggle OFF (you don't need it for now)
4. Click **"Create project"**
5. Wait 30-60 seconds for project creation
6. Click **"Continue"** when done

---

## PART 2: Set Up Firebase for Android (15 minutes)

### Step 3: Register Your Android App

1. In Firebase Console, click the **Android icon** (robot icon)
2. **Android package name**: 
   - Open your project in VS Code
   - Go to `android/app/build.gradle`
   - Find line with `applicationId` (around line 50)
   - Copy the value (example: `com.example.centralized_societree`)
   - Paste it in Firebase
3. **App nickname**: `ARCU Connect` (optional)
4. **Debug signing certificate**: Leave blank for now
5. Click **"Register app"**

### Step 4: Download google-services.json

1. Click **"Download google-services.json"**
2. Save the file
3. **IMPORTANT**: Move this file to:
   ```
   your_project/android/app/google-services.json
   ```
4. Click **"Next"**

### Step 5: Add Firebase SDK

1. Open `android/build.gradle` (the one in android folder, NOT android/app)
2. Find `dependencies` section (around line 8)
3. Add this line:
   ```gradle
   classpath 'com.google.gms:google-services:4.4.0'
   ```
   
   Should look like:
   ```gradle
   dependencies {
       classpath 'com.android.tools.build:gradle:7.3.0'
       classpath "org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlin_version"
       classpath 'com.google.gms:google-services:4.4.0'  // ADD THIS LINE
   }
   ```

4. Open `android/app/build.gradle`
5. At the **VERY BOTTOM** of the file, add:
   ```gradle
   apply plugin: 'com.google.gms.google-services'
   ```

6. In Firebase Console, click **"Next"** then **"Continue to console"**

---

## PART 3: Enable Firebase Services (5 minutes)

### Step 6: Enable Authentication

1. In Firebase Console sidebar, click **"Authentication"**
2. Click **"Get started"**
3. Click **"Email/Password"** tab
4. Toggle **"Enable"** ON
5. Click **"Save"**

### Step 7: Create Firestore Database

1. In Firebase Console sidebar, click **"Firestore Database"**
2. Click **"Create database"**
3. **Secure rules**: Select **"Start in test mode"** (for development)
4. Click **"Next"**
5. **Location**: Choose closest to you (e.g., `asia-southeast1` for Philippines)
6. Click **"Enable"**
7. Wait 1-2 minutes for database creation

### Step 8: Enable Storage (for photos/videos)

1. In Firebase Console sidebar, click **"Storage"**
2. Click **"Get started"**
3. **Security rules**: Click **"Next"** (use default test mode)
4. **Location**: Same as Firestore
5. Click **"Done"**

---

## PART 4: Install Firebase in Flutter (10 minutes)

### Step 9: Install Firebase CLI

Open **Command Prompt** or **PowerShell** as Administrator:

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login to Firebase
firebase login
```

A browser will open - login with your Google account.

### Step 10: Install FlutterFire CLI

```bash
# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Add to PATH if needed (Windows)
# The command will show you the path to add
```

### Step 11: Configure Firebase in Your Project

1. Open terminal in your project root folder
2. Run:
   ```bash
   flutterfire configure
   ```
3. Select your Firebase project: `arcu-connect`
4. Select platforms: **Android** (use spacebar to select, enter to confirm)
5. Wait for configuration to complete

This creates `lib/firebase_options.dart` automatically!

### Step 12: Add Firebase Dependencies

1. Open `pubspec.yaml`
2. Find `dependencies:` section
3. Add these lines:
   ```yaml
   dependencies:
     flutter:
       sdk: flutter
     
     # Firebase
     firebase_core: ^2.24.2
     firebase_auth: ^4.16.0
     cloud_firestore: ^4.14.0
     firebase_storage: ^11.6.0
   ```

4. Save the file
5. Run in terminal:
   ```bash
   flutter pub get
   ```

---

## PART 5: Initialize Firebase in Your App (5 minutes)

### Step 13: Update main.dart

Open `lib/main.dart` and replace with:

```dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';

void main() async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ARCU Connect',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
```

---

## PART 6: Create Database Structure (10 minutes)

### Step 14: Set Up Firestore Collections

1. Go to Firebase Console → **Firestore Database**
2. Click **"Start collection"**

**Create these collections:**

#### Collection 1: `users`
1. Collection ID: `users`
2. Click "Next"
3. Add first document:
   - Document ID: `auto-ID`
   - Fields:
     ```
     studentId: "2021001" (string)
     name: "Demo Student" (string)
     email: "demo@student.com" (string)
     role: "student" (string)
     createdAt: [Click "timestamp" and select current time]
     ```
4. Click "Save"

#### Collection 2: `clubs`
1. Click "+ Start collection"
2. Collection ID: `clubs`
3. Add documents for each club:

**Document 1: Fashion Icon**
```
name: "Fashion Icon" (string)
clubType: "fashion" (string)
description: "University modeling club" (string)
requirements: {
  minHeight: 165 (number)
  maxHeight: 185 (number)
} (map)
imageUrl: "" (string)
memberCount: 0 (number)
```

**Document 2: LGDC**
```
name: "LGDC" (string)
clubType: "dance" (string)
description: "The Dance Company" (string)
requirements: {
  minHeight: 160 (number)
  syncScore: 0.7 (number)
} (map)
imageUrl: "" (string)
memberCount: 0 (number)
```

**Document 3: G-Cleff**
```
name: "G-Cleff" (string)
clubType: "vocal" (string)
description: "Vocal group" (string)
requirements: {
  vocalRange: "any" (string)
} (map)
imageUrl: "" (string)
memberCount: 0 (number)
```

**Document 4: Himig Malaya**
```
name: "Himig Malaya" (string)
clubType: "music" (string)
description: "Cultural music group" (string)
requirements: {
  instrument: "any" (string)
} (map)
imageUrl: "" (string)
memberCount: 0 (number)
```

#### Collection 3: `applications`
1. Click "+ Start collection"
2. Collection ID: `applications`
3. Click "Save" (leave empty for now, will be filled by app)

#### Collection 4: `announcements`
1. Click "+ Start collection"
2. Collection ID: `announcements`
3. Add sample announcement:
```
clubId: [copy one of the club document IDs] (string)
title: "Welcome to ARCU!" (string)
content: "Join our amazing clubs!" (string)
createdAt: [timestamp - now]
priority: "high" (string)
```

---

## PART 7: Test Your Setup (5 minutes)

### Step 15: Run Your App

1. Connect your Android phone or start emulator
2. In terminal, run:
   ```bash
   flutter run
   ```

3. If you see the login screen without errors, **Firebase is working!** ✅

### Step 16: Verify Firebase Connection

Add this test code to check connection:

```dart
// In main.dart, after Firebase.initializeApp()
print('✅ Firebase initialized successfully!');

// Test Firestore connection
FirebaseFirestore.instance.collection('clubs').get().then((snapshot) {
  print('✅ Found ${snapshot.docs.length} clubs in database');
});
```

---

## PART 8: Update Security Rules (IMPORTANT!)

### Step 17: Set Proper Security Rules

**For Firestore:**
1. Go to Firebase Console → Firestore Database → Rules
2. Replace with:
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read their own data
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Anyone can read clubs
    match /clubs/{clubId} {
      allow read: if true;
      allow write: if false; // Only admins via backend
    }
    
    // Users can read/write their own applications
    match /applications/{applicationId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update, delete: if false; // Only via backend
    }
    
    // Anyone can read announcements
    match /announcements/{announcementId} {
      allow read: if true;
      allow write: if false;
    }
  }
}
```
3. Click "Publish"

**For Storage:**
1. Go to Firebase Console → Storage → Rules
2. Replace with:
```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /applications/{userId}/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```
3. Click "Publish"

---

## ✅ CHECKLIST - Make Sure You Did Everything:

- [ ] Created Firebase project
- [ ] Downloaded google-services.json to `android/app/`
- [ ] Added Firebase SDK to `android/build.gradle`
- [ ] Added google-services plugin to `android/app/build.gradle`
- [ ] Enabled Authentication (Email/Password)
- [ ] Created Firestore Database
- [ ] Enabled Storage
- [ ] Installed Firebase CLI (`firebase login` worked)
- [ ] Installed FlutterFire CLI
- [ ] Ran `flutterfire configure`
- [ ] Added Firebase dependencies to `pubspec.yaml`
- [ ] Ran `flutter pub get`
- [ ] Updated `main.dart` with Firebase initialization
- [ ] Created Firestore collections (users, clubs, applications, announcements)
- [ ] Added sample data to collections
- [ ] Updated security rules
- [ ] Tested app runs without errors

---

## 🎉 You're Done!

Your ARCU app now has a working Firebase backend!

## Next Steps:
1. I'll create Firebase service files for you
2. Connect login to Firebase Auth
3. Load clubs from Firestore
4. Handle applications with Firebase

---

## Troubleshooting

**Error: "No Firebase App '[DEFAULT]' has been created"**
- Make sure `Firebase.initializeApp()` is called in `main()` before `runApp()`

**Error: "google-services.json not found"**
- Check file is in `android/app/google-services.json` (not in android/ root)

**Error: "FlutterFire command not found"**
- Add Dart pub global bin to PATH
- Windows: `C:\Users\YourName\AppData\Local\Pub\Cache\bin`

**App crashes on startup**
- Check `flutter doctor` - make sure everything is ✓
- Try `flutter clean` then `flutter pub get`

---

Need help? Let me know which step you're stuck on! 🚀
