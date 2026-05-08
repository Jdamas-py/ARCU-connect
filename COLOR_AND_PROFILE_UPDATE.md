# ARCU App - Color Change & Profile Feature Update

## Summary of Changes Needed:

### 1. Change All Colors to Dark Red/Maroon Theme
Replace these colors throughout the app:
- `0xFF1E3A5F` → `0xFF8B1538` (Dark burgundy)
- `0xFF2E7D32` → `0xFFB71C1C` (Dark red)
- `0xFF3F51B5` → `0xFFC62828` (Red)
- `0xFF66BB6A` → `0xFFD32F2F` (Bright red)
- `0xFF0288D1` → `0xFFE53935` (Light red)
- `0xFF4FC3F7` → `0xFFEF5350` (Lighter red)

### 2. Enhanced Registration Form
The registration form should collect:
- Full Name
- Student ID
- Email
- Password
- Phone Number
- Course/Program
- Year Level
- Profile Photo (optional)

### 3. Profile Page
Display all user information from registration

---

## Files to Update:

1. `lib/modules/arcu/modern_homepage.dart` - Change all colors
2. `lib/screens/arcu_login_screen.dart` - Add enhanced registration
3. Create `lib/modules/arcu/profile_page.dart` - New profile page

---

## Quick Color Change Command:

Run this in PowerShell (close VS Code first):

```powershell
$file = "lib/modules/arcu/modern_homepage.dart"
$content = Get-Content $file -Raw
$content = $content -replace '0xFF1E3A5F', '0xFF8B1538'
$content = $content -replace '0xFF2E7D32', '0xFFB71C1C'
$content = $content -replace '0xFF3F51B5', '0xFFC62828'
$content = $content -replace '0xFF66BB6A', '0xFFD32F2F'
$content = $content -replace '0xFF0288D1', '0xFFE53935'
$content = $content -replace '0xFF4FC3F7', '0xFFEF5350'
$content = $content -replace '0xFF00796B', '0xFFC62828'
$content = $content -replace '0xFF4DB6AC', '0xFFE57373'
$content | Set-Content $file
```

---

I'll now create the enhanced registration and profile pages for you.
