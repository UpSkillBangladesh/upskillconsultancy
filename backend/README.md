# UpSkill Consultancy — Wix Velo Backend API

Production-ready backend API documentation for **UpSkill Consultancy** (`https://www.upskillconsultancy.com`).

---

## 1. How to Deploy to Wix Velo

1. Open your **Wix Studio Editor** or **Wix Editor**.
2. Turn on **Dev Mode (Velo)** in the top menu bar.
3. In the left sidebar, navigate to **Code Files** > **Backend**.
4. Create or open the file named `http-functions.js`.
5. Copy the entire contents of [`backend/http-functions.js`](http-functions.js) and paste it into Wix.
6. Click **Publish** (top right corner of Wix Editor).

---

## 2. Live API Endpoints & Test URLs

All endpoints are hosted under `https://www.upskillconsultancy.com/_functions/`.

### A. Authentication & Member Profile Management
| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `POST` | `/_functions/register` | Creates a new student member account in Wix |
| `POST` | `/_functions/login` | Authenticates member credentials with Wix |
| `POST` | `/_functions/googleLogin` | Google sign-in & Wix member account sync |
| `GET` | `/_functions/profile?email=<EMAIL>` | Retrieves member profile details |
| `GET` | `/_functions/profile/<MEMBER_ID>` | Retrieves member profile by ID |
| `POST` | `/_functions/updateProfile` | Updates member details (name, phone, photo) |

---

### B. Programs & Courses (Academia)
| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/_functions/programs` | Retrieves all training courses and bootcamps |
| `GET` | `/_functions/program/<PROGRAM_ID>` | Retrieves single program details by ID |

**Live Test URLs:**
- `https://www.upskillconsultancy.com/_functions/programs`
- `https://www.upskillconsultancy.com/_functions/program/19e43e7a-1c3e-440b-8ad4-4504d852f53d`

---

### B. Consultancy Services & ITES Products
| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/_functions/appointmentServices` | Retrieves all ITES SaaS products and enterprise services |
| `GET` | `/_functions/appointmentService/<SERVICE_ID>` | Retrieves single service details by ID |
| `GET` | `/_functions/services` | Alias for `appointmentServices` |
| `GET` | `/_functions/service/<SERVICE_ID>` | Alias for `appointmentService/:id` |
| `POST` | `/_functions/requestConsultation` | Submits free consultation / appointment booking directly into Wix CRM & CMS |
| `POST` | `/_functions/requestDemo` | Submits live product demo request directly into Wix CRM & CMS |

**Live Test URLs:**
- `https://www.upskillconsultancy.com/_functions/appointmentServices`
- `https://www.upskillconsultancy.com/_functions/appointmentService/02ddebda-05b5-45b3-be04-7150ff3e538b`

---

### C. Program Tuition & Payment Plans (3-Way Options)
Every training program in Academia can be paid in 3 flexible ways:
1. **Academic Unlimited (Paid in Full)**: $3,000 one-time
2. **Crash Course (Pay over 3 months)**: $1,000 / month
3. **Academic Pro (Pay over 6 months)**: $500 / month

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/_functions/plans` | Retrieves all 3 active tuition and payment plans |
| `POST` | `/_functions/createCheckoutSession` | Generates secure Wix Hosted Checkout session URL |
| `POST` | `/_functions/purchaseProgram` | Enrolls/purchases a program with selected plan (`ONE_TIME`, `THREE_MONTHS`, `SIX_MONTHS`) |
| `POST` | `/_functions/joinProgram` | Alias for `purchaseProgram` |
| `GET` | `/_functions/myPrograms` | Retrieves member's enrolled programs with plan details |
| `GET` | `/_functions/dashboardSummary` | Retrieves summary metrics for member dashboard |

**Live Test URLs:**
- `https://www.upskillconsultancy.com/_functions/plans`
- `https://www.upskillconsultancy.com/_functions/myPrograms?email=test@example.com`
- `https://www.upskillconsultancy.com/_functions/dashboardSummary?memberId=xxx`

---

## 3. Response Format Standard

All endpoints return a standardized JSON wrapper with CORS headers enabled:

```json
{
  "success": true,
  "data": {
    "items": [ ... ],
    "totalCount": 25
  },
  "message": "Data retrieved successfully"
}
```

---

---

## 5. Production Security & Authorization Standards

### Authentication Headers
For private member operations (`/myPrograms`, `/mySubscriptions`, `/profile`, `/completeStep`):
- Pass the member's session token via standard Authorization header:
  `Authorization: Bearer <SESSION_TOKEN>` or `X-Session-Token: <SESSION_TOKEN>`
- The mobile app automatically injects this via Dio's interceptor.

### Administrative Operations
Privileged endpoints (e.g. creating/deleting curriculum steps via `/programCurriculum`) require the secret header configured in Wix Secrets Manager (`UC_ADMIN_SECRET`):
- `X-Admin-Secret: <YOUR_UC_ADMIN_SECRET>`

Required Wix Secrets Manager keys for `backend/http-functions.js`:
- `UC_ADMIN_SECRET`
- `WIX_API_KEY`
- `STRIPE_SECRET_KEY`
- `STRIPE_PUBLISHABLE_KEY`

### Dynamic CORS Policy
Wildcard `*` origin has been eliminated. Cross-origin browser requests are strictly limited to `https://www.upskillconsultancy.com`, `https://upskillconsultancy.com`, and approved local development domains with `Access-Control-Allow-Credentials: true`.

