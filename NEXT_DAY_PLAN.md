# 📋 Next Day Action Plan: Automated Video & Lesson Synchronization

**Project:** UpSkill Consultancy Mobile App & Wix Online Programs  
**Date Saved:** October 2, 2026  
**Status:** Ready for Execution  

---

## 🔍 1. Current State & Findings Summary

| Area | Status | Details |
| :--- | :---: | :--- |
| **Online Programs** | ✅ Synced | 30 Online Programs seeded into `Programs` CMS collection. |
| **Curriculum Lessons** | ✅ Synced | 2,036 steps synced into `ProgramLessons` collection with correct titles and order. |
| **Hourly Auto-Sync** | ✅ Configured | `backend/jobs.config` runs `autoSyncOnlinePrograms` hourly. |
| **Site Media Storage** | 🎯 Located | **339.6 GB** of media stored in Wix Site Files (`GMT...` Zoom recordings). |
| **Folder Organization** | 🎯 Located | Organized per course (`AI Engineering`, `Cyber Security`, `Business Analyst`) with folders for each class (`Class 1`, `Class 2` ... `Main class`, `Review class`, `PPT`, `PDF`). |
| **Core Requirement** | 🚀 Aligned | **Zero manual double-entry.** Admin only works inside Wix Online Programs / Site Files; videos and metadata must sync automatically. |

---

## 🛠️ 2. Step-by-Step Next Day Execution Plan

### Step 1: Automated Site Media Folder Crawler
- Run an automated Node.js crawler across Wix Site Media (`/site-media/v1/folders/search` & `/files/search`).
- For each course folder (e.g. `AI Engineering`, `Cyber Security`):
  - Traverse subfolders: `Class 1`, `Class 2`, `Class 3`...
  - Extract the **Main class recording** (`GMT...mp4` or video file).
  - Extract the **Review class recording** (`GMT...mp4` or video file).
  - Extract slide decks / notes (`PPT`, `PDF`).

### Step 2: Auto-Populate CMS `ProgramLessons`
- Match folder names (`Class 1`, `Class 2`, etc.) to the corresponding lesson records in `ProgramLessons`.
- Update each lesson with:
  - `videoUrl`: Direct Wix Video stream for the Main Class Lecture.
  - `reviewVideoUrl`: Direct Wix Video stream for the Review / Lab Session.
  - `pdfName` & `pdfUrl`: Lecture slides / presentation deck.
  - Realistic `duration` calculated from the recording metadata.

### Step 3: Mobile App Playback & Experience Testing
- Verify that `ProgramLearningDetailsPage` in the Flutter mobile app displays:
  - Tab 1: **Class Recording** (plays `videoUrl`).
  - Tab 2: **Review Recording** (plays `reviewVideoUrl`).
  - PDF Slide Viewer button (downloads / previews course slides).
- Verify smooth 1080p/720p streaming via Wix CDN on both Android & iOS without any crashes or buffering.

### Step 4: Permanent Single-Source Workflow
- Configure backend sync so whenever an admin uploads a new recording into the course folder in Wix, it automatically attaches to the lesson.
- Admin will **never** need to touch the CMS database manually.

---

## 📌 3. Quick Reference IDs & Credentials

- **Wix Site ID:** `ca329ff8-a99f-49af-a54f-75b668efd454`
- **Root Folders in Site Files:**
  - `AI Engineering`: `3c09af5357a44dbfa02e17e2754b2f44`
  - `Cyber Security`: `56b20b7511e24dc29ee7248628c6bf0a`
  - `Business Analyst`: `512a659300b1484ea277ab4fbd15ec7f`
- **CMS Collections:**
  - `Programs` (Course Catalog)
  - `ProgramLessons` (Curriculum & Video Streams)
  - `ProgramSections` (Course Modules)

---

> [!NOTE]
> Everything is fully documented and preserved. Tomorrow, we can initiate **Step 1** immediately with a single command to sync all your class recordings and review videos!
