# DiagramGPT Prompt - ARCU System Architecture

Create a professional system architecture diagram for a university club management platform named **CENTRALIZED SOCIETREE / ARCU**.

## Layout
- Left to right layered architecture.
- Use these layers:
  1. **Actors**
  2. **Client Applications**
  3. **Core Cloud Services**
  4. **Backend/API + Database**
  5. **Authorization + Dashboards**
  6. **AI/Analytics**

## Nodes

### Actors
- Students
- Super Admin
- Club Moderators
- Club Officers

### Client Applications
- Flutter Mobile App (ARCU)
- Admin/Moderator Web UI

### Core Cloud Services
- Firebase Authentication (email/password, session, UID)
- Cloud Firestore:
  - users
  - clubs
  - applications
  - announcements
  - events
  - messages
  - feedback
  - user_role_assignments
- Firebase Storage (CV files, videos, profile images)

### Backend/API + Database
- PHP REST API Endpoints
- MySQL Database (legacy modules, election, notifications, optional ARCU mirror tables)

### Authorization + Dashboards
- RBAC Engine with:
  - super_admin (global scope)
  - moderator (club scope)
  - officer (club scope)
  - student (default scope)
- Role-Based Dashboards:
  - Super Admin Dashboard
  - Moderator Dashboard (per club)
  - Officer Dashboard (per club)
  - Student Dashboard

### AI/Analytics
- CV Analysis Service
- Talent Analytics Service
- Role Recommendation Service
- Smart Hub Insights

## Connections (directed arrows)
- Actors -> Flutter Mobile App
- Actors -> Admin/Moderator Web UI
- Flutter Mobile App -> Firebase Authentication
- Flutter Mobile App -> Cloud Firestore
- Flutter Mobile App -> Firebase Storage
- Flutter Mobile App -> PHP REST API (dashed; hybrid support)
- Admin/Moderator Web UI -> PHP REST API
- PHP REST API -> MySQL Database
- Firebase Authentication -> RBAC Engine (role/claims validation)
- Cloud Firestore -> RBAC Engine (role assignment + club context)
- RBAC Engine -> Role-Based Dashboards
- Flutter Mobile App -> AI/Analytics (dashed optional)
- AI/Analytics -> Cloud Firestore (store scores/recommendations)

## Style
- Modern, clean, professional.
- Color groups:
  - Blue for Actors
  - Yellow for Client Apps
  - Green for Firebase services
  - Red for PHP/MySQL
  - Purple for RBAC and dashboards
  - Orange for AI services
- Solid arrows for primary production flows.
- Dashed arrows for optional/future integrations.
- Add title: **CENTRALIZED SOCIETREE / ARCU - System Architecture**.
