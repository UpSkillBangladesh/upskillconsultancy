# UpSkill Consultancy — Mobile Application

Official cross-platform mobile application for **UpSkill Consultancy & Training** built with Flutter, Material 3, BLoC, and connected to the Wix Headless backend.

---

## 📱 Home Screen Architecture

The Home Screen is organized into the following sections:

1. **Home App Bar (`HomeAppBar`)**
   - Official UC brand logo & dual-color typography
   - Active announcement modal sheet trigger with unread badge

2. **Gradient Announcement Banner (`HomeAnnouncementCard`)**
   - High-priority banner ("New Course Available")
   - Dismiss cross button & direct "Join Us" membership routing

3. **Top Promotional Carousel (`HomeBannerCarousel`)**
   - 4 Interactive Hero Cards: Career Roadmap, Courses, Membership, and ITES Services

4. **What We Provide (`HomeWeProvideSection`)**
   - 2x2 Services Grid:
     - 🚀 ITES Products
     - 💻 Digital Services
     - 🏛️ Public & Enterprise Solutions
     - 🎓 UpSkill Academia

5. **Top Training Courses (`HomeTopCoursesSection`)**
   - Horizontal course cards with ratings, duration, instructor, and "Join Course" action

6. **Top ITES Products (`HomeItesProductsSection`)**
   - UpCare MediConnect (HealthTech & AI)
   - UpLearn EduTech (EdTech & SaaS)
   - UpSales BizHub (Cloud CRM & ERP)
   - Omni Smart SCADA (IoT & Telemetry)

7. **Top Public & Enterprise Solutions (`HomeEnterpriseSolutionsSection`)**
   - AI CRM & Agentic Automation
   - Cyber Security & SOC Defense
   - Supply Chain SCADA Telemetry
   - E-Government Citizen Portals

---

## 🌐 Wix Headless API Endpoints

The backend is connected via Wix Headless (`_functions/`):

### Base URL
```text
https://www.upskillconsultancy.com/_functions
```

### Endpoints Reference

| Module | Method | Endpoint | Description | Auth Required |
| :--- | :--- | :--- | :--- | :--- |
| **Auth** | `POST` | `/_functions/auth/register` | Register new Wix member | Public |
| **Auth** | `POST` | `/_functions/auth/login` | Login and obtain session token | Public |
| **Auth** | `POST` | `/_functions/auth/logout` | Invalidate session | Protected |
| **Auth** | `GET` | `/_functions/auth/me` | Fetch authenticated member profile | Protected |
| **Auth** | `DELETE` | `/_functions/deleteAccount` | Permanently delete the authenticated member and associated app data | Protected |
| **Programs** | `GET` | `/_functions/programs` | List training programs & courses | Public |
| **Programs** | `GET` | `/_functions/program/{id}` | Get course details & syllabus | Public |
| **Programs** | `GET` | `/_functions/program/{id}/plans` | Check required membership plans | Public |
| **Programs** | `POST` | `/_functions/program/{id}/subscribe` | Subscription eligibility info | Protected |
| **Programs** | `POST` | `/_functions/program/{id}/join` | Enroll member into course | Protected |
| **Programs** | `POST` | `/_functions/syncOnlineEnrollments` | Sync Wix Online Programs enrollments to CMS | Admin |
| **My Learning** | `GET` | `/_functions/my-learning` | Enrolled programs list (auto-synced with Wix) | Protected |
| **My Learning** | `GET` | `/_functions/my-learning/summary` | Home screen learning summary count | Protected |
| **My Learning** | `GET` | `/_functions/my-learning/{id}/progress` | Lesson progress tracking | Protected |
| **Subscriptions** | `GET` | `/_functions/my-subscriptions` | Active Pricing Plan memberships | Protected |
| **Bookings** | `GET` | `/_functions/appointment-services` | Online consultancy services | Public |
| **Bookings** | `GET` | `/_functions/appointment-service/{id}` | Service info & form structure | Public |
| **Bookings** | `GET` | `/_functions/appointment-service/{id}/availability` | Real-time available booking slots | Public |
| **Bookings** | `POST` | `/_functions/appointments` | Book consultancy appointment | Protected |
| **Bookings** | `GET` | `/_functions/my-appointments` | Member's booked appointments | Protected |
| **Bookings** | `GET` | `/_functions/appointment/{id}` | Specific booking details | Protected |
| **Bookings** | `POST` | `/_functions/appointment/{id}/cancel` | Cancel booking | Protected |

---

## 🛠️ Wix Backend Implementation (`backend/http-functions.js`)

The production code is located in [`backend/http-functions.js`](file:///c:/All%20Project/upskillconsultancy/backend/http-functions.js).

### Automated Hourly Sync Jobs (`backend/jobs.config`)
Wix Velo runs background cron jobs configured in [`backend/jobs.config`](file:///c:/All%20Project/upskillconsultancy/backend/jobs.config):
* `autoSyncOnlinePrograms` (`0 * * * *`): Syncs courses & syllabus every hour at :00.
* `autoSyncOnlineEnrollments` (`30 * * * *`): Syncs website student enrollments into CMS `ProgramEnrollments` every hour at :30.

---

## 🚀 Getting Started

### 1. Environment Setup
Create or update `.env` in the project root:
```env
API_BASE_URL=https://www.upskillconsultancy.com/_functions
WIX_CLIENT_ID=2e62b190-f509-41e8-b19e-5c8315605b09
```

### 2. Install Dependencies & Run
```bash
flutter pub get
flutter run
```
