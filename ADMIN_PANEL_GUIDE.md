# ARCU Admin Panel Guide

## How to Access Admin Panel

### Method 1: Direct URL
1. Run your app: `flutter run -d chrome`
2. In the browser, add `/admin` to the URL
   - Example: `http://localhost:xxxxx/#/admin`
3. You'll see the Admin Login page

### Method 2: Create Admin Account First

Since you need an admin account, here's how to create one:

#### Step 1: Register a Normal Account
1. Go to the regular login page
2. Click "Register"
3. Fill in your details
4. Complete registration

#### Step 2: Make Your Account Admin in Firebase
1. Go to Firebase Console: https://console.firebase.google.com
2. Select your project: `arcu-connect`
3. Go to "Firestore Database"
4. Find the `users` collection
5. Find your user document (by email)
6. Click on it to edit
7. Find the `role` field
8. Change value from `student` to `admin`
9. Save

#### Step 3: Login to Admin Panel
1. Go to `http://localhost:xxxxx/#/admin`
2. Login with your email and password
3. You'll be redirected to the Admin Dashboard

## Admin Panel Features

### 1. Dashboard Overview
- Total Applications count
- Pending Applications count
- Total Clubs count
- Total Users count
- Recent pending applications list

### 2. Applications Management
**Features**:
- View all applications
- Filter by status (All, Pending, Approved, Rejected)
- Expandable cards showing full details:
  - Full Name
  - Email
  - Phone
  - Student Number
  - Skills/Talents
  - Video URL (if provided)
- Approve/Reject buttons for pending applications
- Auto-increments club member count when approving

**Actions**:
- Click "Approve" → Application status changes to "approved" + club member count +1
- Click "Reject" → Application status changes to "rejected"

### 3. Clubs Management
- View all clubs
- See club names, descriptions
- See member counts
- Real-time updates

### 4. Users Management
- View all registered users
- See user details:
  - Full Name
  - Email
  - Student Number
  - Role (student/admin)
- Role badges (color-coded)

## Quick Setup Commands

### Create Admin Account via Firebase Console:
```
1. Firebase Console → Firestore Database
2. users collection → Find your user
3. Edit: role = "admin"
4. Save
```

### Access Admin Panel:
```
URL: http://localhost:PORT/#/admin
Email: your-email@example.com
Password: your-password
```

## Admin Panel Structure

```
lib/modules/arcu/admin/
├── admin_login_page.dart          # Admin login screen
├── admin_dashboard.dart           # Main dashboard with sidebar
├── applications_management_page.dart  # Approve/reject applications
├── clubs_management_page.dart     # View clubs
└── users_management_page.dart     # View users
```

## Security Features

1. **Role-Based Access**: Only users with `role: "admin"` can access
2. **Login Required**: Must authenticate with Firebase
3. **Auto-Logout**: Logout button in app bar
4. **Access Denied**: Non-admin users are logged out and shown error

## Testing the Admin Panel

### Test Workflow:
1. **Create test application** (as student):
   - Login as student
   - Apply to a club
   - Logout

2. **Review application** (as admin):
   - Go to `/admin`
   - Login with admin account
   - Go to "Applications" tab
   - See the pending application
   - Click to expand details
   - Click "Approve" or "Reject"

3. **Verify changes** (as student):
   - Login as student again
   - Go to "My Applications"
   - See status changed to "Approved" or "Rejected"

4. **Check member count**:
   - Go to Dashboard
   - See "Members" count increased (if approved)

## Troubleshooting

### "Access denied. Admin only."
- Your account role is not "admin"
- Go to Firebase Console and change role to "admin"

### Can't access /admin route
- Make sure you're using the correct URL format: `http://localhost:PORT/#/admin`
- Restart the app if needed

### Applications not showing
- Check Firebase Firestore rules
- Make sure applications collection exists
- Check browser console for errors

## Firebase Collections Used

### applications
```javascript
{
  userId: string,
  clubName: string,
  clubId: number,
  fullName: string,
  email: string,
  studentNumber: string,
  phone: string,
  skills: string,
  videoUrl: string | null,
  status: "pending" | "approved" | "rejected",
  createdAt: Timestamp
}
```

### users
```javascript
{
  fullName: string,
  email: string,
  studentNumber: string,
  role: "student" | "admin",  // ← Important for admin access
  ...
}
```

### clubs
```javascript
{
  name: string,
  memberCount: number,  // ← Auto-incremented when approving
  ...
}
```

## Next Steps

1. Create your admin account
2. Access `/admin` URL
3. Start managing applications
4. Approve/reject as needed
5. Monitor dashboard stats

Enjoy your admin panel! 🎉
