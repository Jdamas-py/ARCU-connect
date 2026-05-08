# Manual Fixes to Apply to ARCU App

## Fix 1: Remove Demo Mode from Login Screen

**File**: `lib/screens/arcu_login_screen.dart`

**Find and DELETE these lines** (around line 280-295):
```dart
// Demo mode button
TextButton.icon(
  onPressed: _demoMode,
  icon: const Icon(Icons.developer_mode, size: 20),
  label: const Text('Demo Mode (No Login)'),
  style: TextButton.styleFrom(
    foregroundColor: Colors.orange,
  ),
),
```

**Also DELETE the _demoMode method** (around line 90-100):
```dart
// DEMO MODE - Remove in production
void _demoMode() {
  Navigator.of(context).pushReplacement(
    MaterialPageRoute(
      builder: (_) => const StudentDashboard(),
    ),
  );
}
```

---

## Fix 2: Add Background Image to Dashboard

**File**: `lib/modules/arcu/modern_homepage.dart`

**Find** (around line 43):
```dart
background: Container(
  decoration: BoxDecoration(
    gradient: LinearGradient(
```

**Replace the entire `background: Container(...)` section with**:
```dart
background: Stack(
  fit: StackFit.expand,
  children: [
    // Background Image
    Image.asset(
      'assets/images/arts_back.jpg',
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF1E3A5F),
                const Color(0xFF2E7D32),
              ],
            ),
          ),
        );
      },
    ),
    // Gradient Overlay
    Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.black.withOpacity(0.3),
            const Color(0xFF1E3A5F).withOpacity(0.7),
            const Color(0xFF2E7D32).withOpacity(0.8),
          ],
        ),
      ),
    ),
    // Logo and Welcome Message
    Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Row(
          children: [
            // ARCU Logo
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Image.asset(
                    'assets/images/ARCU.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.groups,
                        color: Color(0xFF1E3A5F),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Welcome Message
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                  ),
                ),
                child: const Text(
                  'Welcome back to the Arts & Culture App!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ],
),
```

---

## Fix 3: Fix Profile Navigation

**File**: `lib/modules/arcu/modern_homepage.dart`

**Find** (around line 180):
```dart
_buildProfileMenuItem(
  icon: Icons.person_outline,
  title: 'My Profile',
  onTap: () {
    Navigator.pop(context);
    // Navigate to profile - temporarily using a simple page
    showDialog(
```

**Replace with**:
```dart
_buildProfileMenuItem(
  icon: Icons.person_outline,
  title: 'My Profile',
  onTap: () async {
    Navigator.pop(context);
    // Import at top: import 'package:firebase_auth/firebase_auth.dart';
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Navigate using named route or direct import
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) {
            // Inline profile page to avoid import issues
            return Scaffold(
              appBar: AppBar(
                title: const Text('My Profile'),
                backgroundColor: const Color(0xFF1E3A5F),
              ),
              body: Center(
                child: Text('Profile for ${user.email}'),
              ),
            );
          },
        ),
      );
    }
  },
),
```

---

## Fix 4: Add Club Images

**Option A: Use Icons** (Quick Fix)

**File**: `lib/modules/arcu/modern_homepage.dart`

**Find** the `_buildClubCard` method and update the icon section:
```dart
Container(
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: Colors.white.withOpacity(0.2),
    borderRadius: BorderRadius.circular(12),
  ),
  child: Icon(
    _getClubIcon(clubType),  // Add this helper method
    color: Colors.white,
    size: 28,
  ),
),
```

**Add this helper method** at the bottom of the class:
```dart
IconData _getClubIcon(String clubType) {
  switch (clubType) {
    case 'fashion':
      return Icons.checkroom;
    case 'dance':
      return Icons.music_note;
    case 'vocal':
      return Icons.mic;
    case 'music':
      return Icons.piano;
    default:
      return Icons.groups;
  }
}
```

**Option B: Use Firebase Storage URLs** (Better but requires setup)

1. Upload club images to Firebase Storage
2. Add imageUrl field to each club document in Firestore
3. Use `Image.network(data['imageUrl'])` in the club card

---

## Fix 5: Change Red Colors to Blue-Green

**File**: `lib/modules/arcu/modern_homepage.dart`

**Find and Replace ALL instances of**:
- `Color(0xFF8B1538)` → `Color(0xFF1E3A5F)` (Navy Blue)
- `Color(0xFFB71C1C)` → `Color(0xFF2E7D32)` (Forest Green)

---

## Summary of Changes

1. ✅ Remove Demo Mode button
2. ✅ Add background image with logo and welcome message
3. ✅ Fix profile navigation (inline solution)
4. ✅ Add club icons
5. ✅ Change colors from red to blue-green

## After Making Changes

Run:
```bash
flutter clean
flutter pub get
flutter run -d chrome
```

This should fix all the issues you mentioned!
