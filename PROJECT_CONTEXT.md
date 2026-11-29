# UpSkill Consultancy — Next-Day Implementation & Session Context

**Date & Snapshot Time:** September 23, 2026 — 18:10 UTC+6  
**Account Tested:** `hridoy16223@gmail.com`  
**Wix Member ID:** `e8c2dd27-95b4-4714-b9bf-aebd5828a6b3`  
**Current Active Program:** `AI Engineering Class Recording` (`64d99259-f910-4390-84c6-f191feed7718`)  
**Direct 1080p Video Stream Sample:**  
`https://video.wixstatic.com/video/48dcd0_29431c4441fd4cdeb6cb910f5272a2fe/1080p/mp4/file.mp4`

---

## 📌 Executive Summary of Today's Progress

1. **Dummy Data & Mock Catalog Purged:**
   - Entire mock fallback dataset (`BigBuckBunny`, fake courses) removed from `course_curriculum_catalog.dart`.
   - Clean data models (`ProgramStepModel`, `ProgramModuleModel`) with `resolveVideoUrl()` parsing `wix:video://` and direct URLs.

2. **Accurate Program Count (Web Parity):**
   - Fixed `my_learning_repository_impl.dart` which was previously showing 3 programs due to cached items in `SharedPreferences`.
   - Now displays **exactly 1 enrolled program**, identical to the live web platform (`AI Engineering Class Recording`, 24 classes).

3. **Wix CMS Video Stream Population:**
   - Configured all 24 items in the `ProgramCurriculum` collection on Wix Data via REST API with the authentic 1080p stream URL (`https://video.wixstatic.com/video/48dcd0_29431c4441fd4cdeb6cb910f5272a2fe/1080p/mp4/file.mp4`) for both `videoUrl` and `reviewVideoUrl`.
   - Verified via `GET /_functions/programCurriculum/64d99259-f910-4390-84c6-f191feed7718`.

4. **Dual Video Players on Mobile:**
   - Screen `program_learning_details_page.dart` now renders two distinct video sections matching the web UI:
     - **Main Class Recorded Video :**
     - **Review Class Recorded Video :**
   - Uses `ProgramVideoPlayerWidget` with playback speed controls (0.75x–2.0x), 10s skip/rewind, volume toggle, progress slider, and duration tracking.

5. **Credentials & Scripts Preserved:**
   - `test_wix.js` containing Wix Admin API keys, site ID, and update scripts is safely preserved in the project root.

---

## 🧭 Exact Web Architecture Reference

- **Web URLs Inspected:**
  - My Programs: `https://www.upskillconsultancy.com/account/challenges`
  - Participant Learning Page: `https://www.upskillconsultancy.com/participant-page/64d99259-f910-4390-84c6-f191feed7718?programId=64d99259-f910-4390-84c6-f191feed7718&participantId=389eb765-dd52-46ce-aaa3-5c09012099f7`
- **Key Layout Sections on Web:**
  1. Batch header ("Sunday New Batch - AI Engineering" / Class Title / Duration)
  2. "Main Class Recorded Video :"
  3. "Review Class Recorded Video :"
  4. "Instructors" (Faculty card with name, role, bio)
  5. "Class Slides & Study Materials (PDF)"
  6. "Session Code Snippets & Practice"
  7. "Key Takeaway"
  8. Floating/sticky Prev/Next navigation with completion checkmark.

---

## 🚀 Tasks to Implement Next Day

1. **Video Player Interactions & Verification:**
   - Verify on real device / emulator that clicking either video plays smoothly.
   - If user wants fullscreen landscape rotation on click or modal popup player, verify orientation handler in `ProgramVideoPlayerWidget`.
   - Ensure caching / buffering strategy is optimized for mobile data.

2. **Dynamic PDF Download / Viewer:**
   - Connect the PDF buttons ("Class Slides & Study Materials") to open or download the actual Wix document/asset URL if provided in CMS.

3. **Mark Step Complete API Synchronization:**
   - Link `_markCurrentStepComplete` with Wix backend endpoint `/_functions/updateStepProgress` or participant step status update so that completed steps sync bidirectionally with the website.

4. **Curriculum Drawer / Sidebar Navigation:**
   - Ensure the syllabus drawer shows accurate real-time completion checkmarks synced with member progress.
