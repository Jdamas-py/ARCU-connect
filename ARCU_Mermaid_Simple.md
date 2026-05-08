```mermaid
flowchart TB
    %% Define styles first
    classDef cvHighlight fill:#00d4ff,stroke:#0099cc,stroke-width:4px,color:#000,font-weight:bold
    classDef mainModule fill:#6c5ce7,stroke:#5849c7,stroke-width:3px,color:#fff,font-weight:bold
    classDef subModule fill:#74b9ff,stroke:#0984e3,stroke-width:2px
    classDef database fill:#95a5a6,stroke:#7f8c8d,stroke-width:2px
    classDef admin fill:#e74c3c,stroke:#c0392b,stroke-width:2px,color:#fff
    
    %% Users
    subgraph Users
        Mobile[📱 Mobile]
        Desktop[🖥️ Desktop]
    end
    
    %% Entry Point
    Start((Start/End))
    
    %% Database and Mother App
    DB[(Database<br/>MySQL)]:::database
    Mother[Mother App<br/>SocieTree]
    
    %% Login
    Login{Login}
    
    %% Dashboard
    Dashboard[Dashboard]
    
    %% Main ARCU Module
    ARCU[ARCU]:::mainModule
    
    %% ARCU Submodules
    subgraph ARCU_System[ARCU SYSTEM]
        direction TB
        
        %% Organization Management
        subgraph OrgManagement[Organization Management]
            SignIn[Sign In/Out<br/>Attendance]:::subModule
            Events[View Events &<br/>Announcements]:::subModule
            Profile[Profile Section]:::subModule
            ClubApp[Club Application]:::subModule
        end
        
        %% Computer Vision Module (MAIN FEATURE)
        subgraph CVSystem[🤖 Computer Vision AI Screening]
            Upload[📷 Photo/Video Upload]:::cvHighlight
            Detect[📏 Height & Weight<br/>Detection]:::cvHighlight
            Screen[🔍 Automated Screening]:::cvHighlight
            Result[✅ Instant Results]:::cvHighlight
        end
        
        %% Data Analytics
        subgraph DataAnalytics[Data Analytics]
            Stats[Applicant Statistics]:::subModule
            Metrics[Club Metrics]:::subModule
            Reports[Attendance Reports]:::subModule
            Analytics[Screening Analytics]:::subModule
        end
        
        %% Support
        Support[Support/Chat]:::subModule
        FAQ[FAQ]:::subModule
    end
    
    %% Admin Section
    Admin((Admin)):::admin
    subgraph AdminPanel[Admin Panel]
        AdminOrg[Organization<br/>Management]
        AdminEvents[Manage Events]
        AdminClubs[Set Club<br/>Requirements]
        AdminReview[Review Applicants]
        AdminDash[Analytics Dashboard]
    end
    
    %% Main Flow Connections
    Users --> Start
    Start --> Login
    DB --> Login
    DB --> Mother
    Mother --> Dashboard
    Login --> Dashboard
    Dashboard --> ARCU
    
    %% ARCU Connections
    ARCU --> OrgManagement
    ARCU --> CVSystem
    ARCU --> DataAnalytics
    
    %% Organization Flow
    SignIn --> Events
    Events --> Profile
    Profile --> ClubApp
    
    %% Computer Vision Flow (THICK ARROWS)
    ClubApp ==> Upload
    Upload ==> Detect
    Detect ==> Screen
    Screen ==> Result
    
    %% Analytics Flow
    Stats --> Metrics
    Metrics --> Reports
    Reports --> Analytics
    Analytics --> Support
    Support --> FAQ
    
    %% Database Connections
    CVSystem ==> DB
    DataAnalytics --> DB
    
    %% Admin Connections
    Admin --> AdminPanel
    Admin --> DB
    AdminOrg --> AdminEvents
    AdminEvents --> AdminClubs
    AdminClubs --> AdminReview
    AdminEvents --> AdminDash
```
