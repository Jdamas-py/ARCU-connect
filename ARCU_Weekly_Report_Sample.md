# CAPSTONE PROJECT WEEKLY ACCOMPLISHMENT REPORT

**Team Name:** ARCU Development Team  
**Section:** BSIT 4-A  
**Date:** February 10, 2026  
**Project Title:** ARCU: Arts and Culture Union Mobile Application with Computer Vision-Based Automated Applicant Screening System

---

## Accomplishment for the Week

| Task / Activity | Description of Work Done | Output / Evidence |
|----------------|-------------------------|-------------------|
| System Architecture Design | Created comprehensive system architecture diagrams using Mermaid and PlantUML. Documented the flow from user login to CV screening process. | - ARCU_Mermaid_Final.txt<br>- ARCU_PlantUML_Final.txt<br>- Architecture diagrams uploaded to mermaid.live |
| Concept Paper Development | Finalized the Computer Vision concept paper with detailed ML implementation strategy, technology stack, and expected outcomes. | - ARCU_CV_Concept_Paper.tex<br>- ARCU_Final_Concept_Paper.tex<br>- Complete documentation of CV screening methodology |
| Flutter UI Development | Implemented club details page with event listings, member profiles, and application button integration. | - lib/modules/arcu/club_details_page.dart<br>- Screenshots of UI components |
| Database Schema Design | Designed MySQL database tables for clubs, applications, user profiles, and CV screening results. | - Database ER diagram<br>- SQL schema file |
| Research on CV Libraries | Investigated MediaPipe, OpenCV, and TensorFlow for pose estimation and body measurement detection. | - Research notes<br>- Comparison table of ML frameworks |

---

## Individual Contribution

| Team Member | Contribution |
|------------|--------------|
| [Member 1 Name] | Led system architecture design, created Mermaid diagrams, documented data flow between modules |
| [Member 2 Name] | Developed Flutter UI for club details page, implemented event card widgets, integrated navigation |
| [Member 3 Name] | Wrote CV concept paper sections on pose estimation and height/weight detection algorithms |
| [Member 4 Name] | Designed database schema, created ER diagrams, defined table relationships and constraints |
| [Member 5 Name] | Researched ML libraries, tested MediaPipe pose detection samples, documented accuracy benchmarks |

---

## Issues Encountered and Actions Taken

| Issue/Concern | Action Taken / Resolution |
|--------------|--------------------------|
| Uncertainty about CV accuracy requirements for height/weight estimation | Researched academic papers on anthropometric estimation. Decided on ±3-5cm for height and ±5-8kg for weight as acceptable margins based on industry standards. |
| Flutter camera plugin compatibility issues on older Android devices | Tested multiple camera packages (camera, image_picker). Selected image_picker for broader compatibility with fallback to gallery upload. |
| Confusion about system architecture complexity | Simplified architecture diagram to focus on three main modules: Organization Management, CV Screening, and Data Analytics. Created both detailed and simplified versions. |
| Database design for storing CV analysis results | Added separate table for screening_results with JSON field for detailed measurements and confidence scores. Allows flexibility for future ML model updates. |
| Team coordination on documentation format | Established LaTeX as standard for formal papers, Markdown for technical docs. Created shared Google Drive folder for collaboration. |

---

## Plan for the Next Week

| Planned Task | Expected Output |
|-------------|----------------|
| Backend API Development | PHP REST API endpoints for club listing, application submission, and user authentication. Postman collection for testing. |
| CV Model Integration Research | Python Flask service setup with MediaPipe integration. Test script that accepts image input and returns pose landmarks. |
| Database Implementation | MySQL database creation with all tables, relationships, and sample data. Connection testing from PHP backend. |
| UI Development - Application Form | Flutter form page with photo upload, personal info fields, and club selection. Form validation and error handling. |
| Admin Dashboard Mockup | Web-based admin interface design (Figma/HTML) for reviewing applications and setting club requirements. |
| Project Timeline Finalization | Detailed Gantt chart with milestones, dependencies, and deliverable dates for remaining weeks. |

---

## Adviser's Remarks

_[To be filled by adviser]_

---

**Reviewed by:**  
_____________________________  
Capstone Project Adviser  

**Date Signed:** _______________

---

### Supporting Evidence Attached:
- [ ] Screenshots of Flutter UI implementation
- [ ] System architecture diagrams (PDF exports)
- [ ] Database ER diagram
- [ ] Research notes on CV libraries
- [ ] Git commit history showing individual contributions
- [ ] Concept paper drafts (LaTeX source files)

---

**Note:**
- This report shall be submitted weekly to the Capstone Adviser.
- All members must actively contribute and be reflected in the report.
- Supporting evidence (screenshots, documents, commitments, etc.) may be attached.
- Submission of this report forms part of the progress monitoring and individual assessment of the Capstone Project.
