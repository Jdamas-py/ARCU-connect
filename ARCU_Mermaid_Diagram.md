```mermaid
graph TB
    %% Users and Devices
    Mobile[📱 Mobile]
    Desktop[🖥️ Desktop]
    User[👤 User]
    
    %% Main Flow
    StartEnd((Start/End))
    Database[(Database<br/>MySQL)]
    MotherApp[Mother App<br/>SocieTree]
    Login{Login}
    Dashboard[Dashboard]
    ARCU[ARCU<br/>Main Module]
    
    %% Organization Management Branch
    OrgMgmt[Organization<br/>Management]
    SignIn[Sign In/Out<br/>Attendance]
    ViewEvents[View Events &<br/>Announcements]
    Profile[Profile Section]
    ClubApp[Club Membership<br/>Application]
    
    %% Computer Vision Branch (MAIN FEATURE)
    CVModule[🤖 Computer Vision<br/>AI Screening]:::cvStyle
    PhotoUpload[📷 Photo/Video<br/>Upload]:::cvStyle
    HeightDetect[📏 Height & Weight<br/>Detection]:::cvStyle
    AutoScreen[🔍 Automated<br/>Screening]:::cvStyle
    InstantResult[✅ Instant<br/>Results]:::cvStyle
    
    %% Data Analytics Branch
    Analytics[Data Analytics]
    ApplicantStats[Applicant<br/>Statistics]
    ClubMetrics[Club<br/>Metrics]
    AttendanceReport[Attendance<br/>Reports]
    ScreeningAnalytics[Screening<br/>Analytics]
    
    %% Support
    Support[Support/Chat]
    FAQ[FAQ]
    
    %% Admin Section
    Admin((Admin))
    AdminOrg[Organization<br/>Management]
    AdminAttend[Start/End<br/>Attendance Session]
    AdminAnnounce[Create & Manage<br/>Announcements]
    AdminEvent[Create & Manage<br/>Events]
    AdminClub[Manage Club<br/>Requirements]
    AdminReview[Review<br/>Applicants]
    AdminAnalytics[Analytics<br/>Dashboard]
    
    %% Main User Flow
    Mobile --> StartEnd
    Desktop --> StartEnd
    User --> StartEnd
    StartEnd --> Login
    Database --> Login
    Database --> MotherApp
    MotherApp --> Dashboard
    Login --> Dashboard
    Dashboard --> ARCU
    
    %% ARCU to Main Modules
    ARCU --> OrgMgmt
    ARCU --> CVModule
    ARCU --> Analytics
    
    %% Organization Management Flow
    OrgMgmt --> SignIn
    OrgMgmt --> ViewEvents
    OrgMgmt --> Profile
    OrgMgmt --> ClubApp
    
    %% Computer Vision Flow (HIGHLIGHTED)
    CVModule ==> PhotoUpload
    PhotoUpload ==> HeightDetect
    HeightDetect ==> AutoScreen
    AutoScreen ==> InstantResult
    ClubApp -.-> PhotoUpload
    CVModule ==> Database
    
    %% Analytics Flow
    Analytics --> ApplicantStats
    Analytics --> ClubMetrics
    Analytics --> AttendanceReport
    Analytics --> ScreeningAnalytics
    Analytics --> Database
    
    %% Support Flow
    ScreeningAnalytics --> Support
    Support --> FAQ
    
    %% Admin Flow
    Admin --> AdminOrg
    Admin --> AdminAttend
    Admin --> AdminAnnounce
    AdminOrg --> AdminEvent
    AdminEvent --> AdminClub
    AdminClub --> AdminReview
    AdminEvent --> AdminAnalytics
    Admin --> Database
    
    %% Styling
    classDef cvStyle fill:#00d4ff,stroke:#0099cc,stroke-width:3px,color:#000
    classDef mainStyle fill:#6c5ce7,stroke:#5849c7,stroke-width:2px,color:#fff
    classDef dbStyle fill:#95a5a6,stroke:#7f8c8d,stroke-width:2px,color:#fff
    classDef adminStyle fill:#e74c3c,stroke:#c0392b,stroke-width:2px,color:#fff
    
    class ARCU mainStyle
    class Database dbStyle
    class Admin adminStyle
```
