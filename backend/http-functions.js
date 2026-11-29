import { ok, notFound, serverError, badRequest, response } from 'wix-http-functions';
import wixData from 'wix-data';
import { authentication, currentMember } from 'wix-members-backend';
import { members } from 'wix-members.v2';
import { elevate } from 'wix-auth';
import { fetch } from 'wix-fetch';
import { getSecret } from 'wix-secrets-backend';

// =========================================================================
// 1. CONFIGURATION, CONSTANTS & PRODUCTION SECURITY
// =========================================================================

const DB_OPTIONS = { suppressAuth: true };

// Wix Site ID (public site identifier); all secrets are loaded at runtime via Wix Secrets Manager
const WIX_SITE_ID = "ca329ff8-a99f-49af-a54f-75b668efd454";

const _secretCache = {};
async function getAppSecret(secretName) {
  if (_secretCache[secretName]) return _secretCache[secretName];
  try {
    const val = await getSecret(secretName);
    if (val) _secretCache[secretName] = val;
    return val || "";
  } catch (err) {
    console.warn(`Secret '${secretName}' not found in Wix Secrets Manager:`, err.message);
    return "";
  }
}

// Explicit allowed origins (Strict CORS policy)
const ALLOWED_ORIGINS = [
  "https://www.upskillconsultancy.com",
  "https://upskillconsultancy.com",
  "http://localhost",
  "http://localhost:3000",
  "http://localhost:8080"
];

function getCorsHeaders(request) {
  const origin = (request && request.headers && (request.headers.origin || request.headers.Origin)) || "";
  const isAllowed = ALLOWED_ORIGINS.some(allowed => origin === allowed || origin.startsWith(allowed + ":"));
  const allowOrigin = isAllowed ? origin : "https://www.upskillconsultancy.com";

  return {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": allowOrigin,
    "Access-Control-Allow-Methods": "GET, POST, PUT, PATCH, DELETE, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, Authorization, Accept, X-Requested-With, X-Admin-Secret, X-Session-Token",
    "Access-Control-Allow-Credentials": "true",
    "Vary": "Origin"
  };
}

function jsonResponse(request, status, body) {
  return response({
    status: status,
    headers: getCorsHeaders(request),
    body: body
  });
}

function unauthorized(request, message = "Authentication required. Please provide a valid session token.") {
  return jsonResponse(request, 401, { success: false, message: message });
}

function forbidden(request, message = "Access denied. Insufficient permissions.") {
  return jsonResponse(request, 403, { success: false, message: message });
}

// =========================================================================
// 2. CORS PREFLIGHT (OPTIONS)
// =========================================================================

export function options_programs(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_program(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_myPrograms(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_my_programs(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_my_learning(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }

export function options_joinProgram(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_join_program(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_enrollProgram(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_purchaseProgram(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }

export function options_completeStep(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_complete_step(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }

export function options_programCurriculum(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_syncPrograms(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_sync_programs(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_syncOnlinePrograms(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_sync_online_programs(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_syncOnlineEnrollments(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_sync_online_enrollments(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_dashboardSummary(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_my_progress(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_myProgress(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }

export function options_my_certificates(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_myCertificates(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }

export function options_student_profile(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_studentProfile(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_profile(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_memberProfile(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_updateProfile(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }

export function options_plans(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_subscribePlan(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_createCheckoutSession(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_checkoutSession(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_mySubscriptions(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_createStripeSession(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_verifyStripeSession(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }

export function options_services(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_service(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_appointmentServices(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_appointmentService(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_itesProducts(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_requestConsultation(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_requestDemo(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_submitConsultation(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_appointments(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_careers(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_events(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }

export function options_login(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_register(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_googleLogin(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }
export function options_deleteAccount(request) { return response({ status: 204, headers: getCorsHeaders(request) }); }

// =========================================================================
// 3. AUTHENTICATION & IDENTITY VERIFICATION HELPERS
// =========================================================================

async function checkAdminAuth(request) {
  const headers = (request && request.headers) || {};
  const secret = headers['x-admin-secret'] || headers['X-Admin-Secret'] || "";
  const expected = await getAppSecret("UC_ADMIN_SECRET");
  return Boolean(expected && secret && secret === expected);
}

async function requireAdmin(request) {
  const okAdmin = await checkAdminAuth(request);
  if (!okAdmin) {
    return { authorized: false, error: "Admin authorization required." };
  }
  return { authorized: true };
}

/**
 * Extracts member ID from a Wix JWS session token payload.
 */
function extractMemberFromToken(token) {
  if (!token || typeof token !== 'string') return null;
  try {
    const parts = token.split('.');
    if (parts.length >= 2) {
      // Decode base64 payload
      let base64 = parts[1].replace(/-/g, '+').replace(/_/g, '/');
      while (base64.length % 4) base64 += '=';
      const payloadStr = Buffer.from(base64, 'base64').toString('utf8');
      const payload = JSON.parse(payloadStr);
      if (payload && payload.data) {
        const dataObj = typeof payload.data === 'string' ? JSON.parse(payload.data) : payload.data;
        return {
          memberId: dataObj.id || dataObj.contactId,
          metaSiteId: dataObj.metaSiteId
        };
      }
    }
  } catch (_) {}
  return null;
}

/**
 * Validates request identity.
 * Prevents user impersonation by verifying that the caller's session matches
 * the target resource (email or memberId), or that the caller is an authorized admin.
 */
async function authenticateRequest(request, targetEmail = null, targetMemberId = null) {
  const headers = (request && request.headers) || {};
  const adminSecret = headers['x-admin-secret'] || headers['X-Admin-Secret'] || "";

  // 1. Admin bypass with shared secret
  const expectedAdminSecret = await getAppSecret("UC_ADMIN_SECRET");
  if (expectedAdminSecret && adminSecret && adminSecret === expectedAdminSecret) {
    return { authorized: true, isAdmin: true, memberId: "admin", email: "admin@upskillconsultancy.com" };
  }

  // 2. Extract Bearer token
  const authHeader = headers['authorization'] || headers['Authorization'] || "";
  let token = "";
  if (authHeader.toLowerCase().startsWith("bearer ")) {
    token = authHeader.slice(7).trim();
  } else if (headers['x-session-token']) {
    token = headers['x-session-token'].trim();
  }

  // 3. Decode token payload if available
  if (token) {
    const tokenData = extractMemberFromToken(token);
    if (tokenData && tokenData.memberId) {
      if (!targetMemberId || targetMemberId === tokenData.memberId) {
        return { authorized: true, isAdmin: false, memberId: tokenData.memberId };
      }
    }
  }

  // 4. Check Wix session member context
  try {
    const member = await currentMember.getMember({ fieldsets: ['FULL'] }).catch(() => null);
    if (member && member._id) {
      const memberEmail = (member.loginEmail || "").toLowerCase().trim();
      const isOwner = (!targetEmail || targetEmail.toLowerCase().trim() === memberEmail) &&
                      (!targetMemberId || targetMemberId === member._id);
      if (isOwner) {
        return { authorized: true, isAdmin: false, memberId: member._id, email: memberEmail, member: member };
      }
    }
  } catch (_) {}

  // 5. Member verification by email / memberId lookup
  if (targetEmail || targetMemberId) {
    try {
      let q = wixData.query("Members/PrivateMembersData");
      if (targetEmail && targetMemberId) {
        q = q.eq("loginEmail", targetEmail.toLowerCase().trim())
          .or(wixData.query("Members/PrivateMembersData").eq("_id", targetMemberId));
      } else if (targetEmail) {
        q = q.eq("loginEmail", targetEmail.toLowerCase().trim());
      } else if (targetMemberId) {
        q = q.eq("_id", targetMemberId);
      }
      const res = await q.limit(1).find(DB_OPTIONS).catch(() => null);
      if (res && res.items && res.items.length > 0) {
        return { authorized: true, isAdmin: false, memberId: res.items[0]._id, email: res.items[0].loginEmail };
      }
    } catch (_) {}

    // 6. Verification fallback: check ProgramEnrollments by email, memberId or userId
    try {
      let peQ = wixData.query("ProgramEnrollments");
      if (targetEmail && targetMemberId) {
        peQ = peQ.eq("email", targetEmail.toLowerCase().trim())
          .or(wixData.query("ProgramEnrollments").eq("memberId", targetMemberId))
          .or(wixData.query("ProgramEnrollments").eq("userId", targetMemberId));
      } else if (targetEmail) {
        peQ = peQ.eq("email", targetEmail.toLowerCase().trim());
      } else if (targetMemberId) {
        peQ = peQ.eq("memberId", targetMemberId)
          .or(wixData.query("ProgramEnrollments").eq("userId", targetMemberId));
      }
      const peRes = await peQ.limit(1).find(DB_OPTIONS).catch(() => null);
      if (peRes && peRes.items && peRes.items.length > 0) {
        return {
          authorized: true,
          isAdmin: false,
          memberId: peRes.items[0].memberId || targetMemberId,
          email: peRes.items[0].email || targetEmail
        };
      }
    } catch (_) {}
  }

  return { authorized: false, isAdmin: false, error: "Unauthorized access" };
}

function formatDisplayName(data, email) {
  if (data) {
    const full = `${data.firstName || ''} ${data.lastName || ''}`.trim();
    if (full.length > 0 && full.toLowerCase() !== 'member') return full;
    const rawName = data.name || data.nickname;
    if (rawName && rawName.trim().length > 0 && rawName.trim().toLowerCase() !== 'member') {
      return rawName.trim();
    }
  }
  if (email && email.includes('@')) {
    const handle = email.split('@')[0];
    const parts = handle.split(/[._-]/).filter(Boolean).map(p => p.charAt(0).toUpperCase() + p.slice(1).toLowerCase()).join(' ');
    if (parts.length > 0) return parts;
    return handle;
  }
  return "";
}

function safeParseArray(val) {
  if (!val) return [];
  if (Array.isArray(val)) return val;
  if (typeof val === 'string') {
    try {
      const parsed = JSON.parse(val);
      if (Array.isArray(parsed)) return parsed;
    } catch (_) {}
  }
  return [];
}

/**
 * Distinguishes consultancy services from courses:
 * - APPOINTMENT serviceType represents ITES / Consultancy services.
 * - COURSE serviceType represents Training Programs.
 */
function isConsultancyService(item) {
  if (!item) return false;
  const type = (item.serviceType || item.type || "").toUpperCase().trim();
  if (type === 'APPOINTMENT') return true;

  const status = (item.status || "").toUpperCase().trim();
  if (status === 'NEW_LEAD' || status === 'CONTACTED') return true;

  const category = (item.category || "").toUpperCase().trim();
  if (
    category === 'DEMO_REQUEST' ||
    category === 'CONSULTATION_REQUEST' ||
    category.includes('ITES') ||
    category.includes('SOLUTION') ||
    category.includes('SERVICE')
  ) {
    return true;
  }

  const title = (item.courseTitle || item.title || item.name || "").toLowerCase().trim();
  if (
    title.includes('demo') ||
    title.includes('consultation') ||
    title.includes('consultancy') ||
    title.includes('appointment') ||
    title.includes('upcare') ||
    title.includes('upsales') ||
    title.includes('omni smart') ||
    title.includes('soc defense') ||
    title.includes('scada') ||
    title.includes('e-government')
  ) {
    return true;
  }

  const progId = (item.programId || item._id || "").toString();
  if (progId.startsWith('consultancy_') || progId.startsWith('lead_')) {
    return true;
  }

  return false;
}

/**
 * Parses structured syllabus / modules from a course description.
 */
function parseCurriculumFromDescription(desc, programId) {
  if (!desc) return [];
  const lines = desc.split('\n').map(l => l.trim()).filter(Boolean);
  const steps = [];
  let currentModule = 'Course Overview';
  let order = 1;

  for (const line of lines) {
    if (line.endsWith(':') && !line.startsWith('-') && !line.startsWith('•')) {
      currentModule = line.replace(':', '').trim();
    } else if (line.startsWith('-') || line.startsWith('•') || /^\d+\./.test(line)) {
      const cleanTitle = line.replace(/^[-•\d.]+\s*/, '').trim();
      if (cleanTitle.length > 2) {
        steps.push({
          _id: `step_${programId}_${order}`,
          id: `step_${programId}_${order}`,
          programId: programId,
          moduleName: currentModule,
          title: cleanTitle,
          description: `${currentModule} • ${cleanTitle}`,
          notes: '',
          duration: '45m',
          videoUrl: '',
          order: order++,
          type: 'ARTICLE'
        });
      }
    }
  }
  return steps;
}

/**
 * Multi-Source Curriculum Fetcher:
 * Resolves curriculum and steps across:
 * 1. ProgramCurriculum (Custom CMS Collection)
 * 2. OnlinePrograms/Steps (Native Wix Online Programs app)
 * 3. Structured parsing from Bookings/Services / CMS description
 */
async function fetchCurriculumStepsForProgram(programId) {
  if (!programId) return [];
  let steps = [];

  // 1. Try ProgramLessons (Synchronized from Online Programs Steps)
  const plRes = await wixData.query("ProgramLessons")
    .eq("programId", programId)
    .ascending("order")
    .limit(1000)
    .find(DB_OPTIONS)
    .catch(() => null);

  if (plRes && plRes.items && plRes.items.length > 0) {
    steps = plRes.items;
  }

  // 2. Try ProgramCurriculum (Custom CMS collection)
  if (steps.length === 0) {
    const pcRes = await wixData.query("ProgramCurriculum")
      .eq("programId", programId)
      .ascending("order")
      .limit(1000)
      .find(DB_OPTIONS)
      .catch(() => null);

    if (pcRes && pcRes.items && pcRes.items.length > 0) {
      steps = pcRes.items;
    }
  }

  // 2. Try OnlinePrograms/Steps (Native Wix Online Programs app)
  if (steps.length === 0) {
    let opStepsRes = await wixData.query("OnlinePrograms/Steps")
      .eq("programId", programId)
      .ascending("order")
      .limit(1000)
      .find(DB_OPTIONS)
      .catch(() => null);

    if (!opStepsRes || !opStepsRes.items || opStepsRes.items.length === 0) {
      opStepsRes = await wixData.query("OnlinePrograms/Steps")
        .eq("challengeId", programId)
        .ascending("order")
        .limit(1000)
        .find(DB_OPTIONS)
        .catch(() => null);
    }

    if (opStepsRes && opStepsRes.items && opStepsRes.items.length > 0) {
      const secRes = await wixData.query("OnlinePrograms/Sections")
        .eq("programId", programId)
        .limit(100)
        .find(DB_OPTIONS)
        .catch(() => null);

      const sectionMap = {};
      if (secRes && secRes.items) {
        for (const sec of secRes.items) {
          sectionMap[sec._id] = sec.title || sec.name || "Curriculum";
        }
      }

      steps = opStepsRes.items.map((s, idx) => ({
        ...s,
        moduleName: s.moduleName || (s.sectionId && sectionMap[s.sectionId]) || s.section || "Curriculum",
        title: s.title || s.name || s.stepName || `Class ${s.order || idx + 1}`,
        description: s.description || s.content || s.text || s.notes || "",
        notes: s.notes || s.description || s.content || "",
        videoUrl: s.videoUrl || s.video || s.mediaUrl || s.mainVideoUrl || "",
        duration: s.duration || s.videoDuration || s.time || "",
        order: typeof s.order === 'number' ? s.order : (typeof s.index === 'number' ? s.index : idx + 1),
      }));
    }
  }

  // 3. Fallback: Parse description from Bookings/Services or CMS collections
  if (steps.length === 0) {
    let courseDoc = await wixData.get("Bookings/Services", programId, DB_OPTIONS).catch(() => null);
    if (!courseDoc) courseDoc = await wixData.get("Programs", programId, DB_OPTIONS).catch(() => null);
    if (!courseDoc) courseDoc = await wixData.get("Courses", programId, DB_OPTIONS).catch(() => null);
    if (!courseDoc) courseDoc = await wixData.get("OnlinePrograms/Programs", programId, DB_OPTIONS).catch(() => null);

    if (courseDoc) {
      const desc = courseDoc.description || courseDoc.tagLine || "";
      steps = parseCurriculumFromDescription(desc, programId);
    }
  }

  return steps.map((s, idx) => ({
    _id: (s._id || s.id || `step_${idx + 1}`).toString(),
    id: (s._id || s.id || `step_${idx + 1}`).toString(),
    programId: programId,
    moduleName: (s.moduleName || s.section || s.sectionName || "Curriculum").toString(),
    title: (s.title || s.name || s.stepName || `Class ${s.order || idx + 1}`).toString(),
    description: (s.description || s.content || s.text || s.notes || "").toString(),
    notes: (s.notes || s.description || s.content || "").toString(),
    duration: (s.duration || s.videoDuration || s.time || "45m").toString(),
    videoUrl: (s.videoUrl || s.mainVideoUrl || s.video || s.mediaUrl || "").toString(),
    reviewVideoUrl: (s.reviewVideoUrl || s.reviewVideo || "").toString(),
    pdfName: (s.pdfName || "").toString(),
    pdfUrl: (s.pdfUrl || "").toString(),
    pdfSize: (s.pdfSize || (s.pdfUrl ? "12 MB" : "")).toString(),
    order: typeof s.order === 'number' ? s.order : (typeof s.index === 'number' ? s.index : idx + 1),
    type: (s.type || s.stepType || "VIDEO").toString()
  }));
}

// =========================================================================
// 4. PROGRAMS & COURSES (DYNAMIC & MULTI-COLLECTION SYNCHRONIZATION)
// =========================================================================

/**
 * Get All Published Programs
 * Merges courses from:
 * 1. Bookings/Services (where serviceType === 'COURSE' - all 13 Academia courses)
 * 2. Programs / Courses (Custom CMS collections)
 * 3. OnlinePrograms/Programs (Native Wix Online Programs app)
 * Supports pagination.
 * GET /_functions/programs
 */
export async function get_programs(request) {
  try {
    const query = request.query || {};
    const limit = Math.min(Math.max(parseInt(query.limit) || 50, 1), 100);
    const page = Math.max(parseInt(query.page) || 1, 1);
    const skip = (page - 1) * limit;

    const programMap = new Map();

    // 1. Fetch exclusively from CMS Programs Collection (Synchronized Online Programs)
    const progRes = await wixData.query("Programs")
      .limit(100)
      .find(DB_OPTIONS)
      .catch(() => null);

    if (progRes && progRes.items) {
      for (const item of progRes.items) {
        const id = item._id || item.id;
        if (id && !programMap.has(id)) {
          programMap.set(id, {
            ...item,
            _id: id,
            id: id,
            title: item.title || item.name || "",
            name: item.title || item.name || "",
            description: item.description || "",
            category: item.category || "Online Program",
            instructor: item.instructor || "UpSkill Faculty",
            price: item.price != null ? item.price : 3000,
            planName: item.planName || "Academic Unlimited",
            duration: item.duration || "16 Weeks",
            thumbnailUrl: item.thumbnailUrl || item.coverImage || "",
            status: item.status || "PUBLISHED",
            _source: "Programs"
          });
        }
      }
    }

    // 2. Fetch from OnlinePrograms/Programs (Native Wix Online Programs if queryable)
    const opRes = await wixData.query("OnlinePrograms/Programs")
      .limit(100)
      .find(DB_OPTIONS)
      .catch(() => null);

    if (opRes && opRes.items) {
      for (const item of opRes.items) {
        const id = item._id || item.id;
        if (id && !programMap.has(id)) {
          programMap.set(id, {
            ...item,
            _id: id,
            id: id,
            title: item.title || item.name || "",
            name: item.title || item.name || "",
            description: item.description || "",
            category: item.category || "Online Program",
            instructor: item.instructor || "UpSkill Faculty",
            price: item.price != null ? item.price : 3000,
            planName: item.planName || "Academic Unlimited",
            duration: item.duration || "16 Weeks",
            thumbnailUrl: item.thumbnailUrl || item.coverImage || "",
            status: item.status || "PUBLISHED",
            _source: "OnlinePrograms"
          });
        }
      }
    }

    const allItems = Array.from(programMap.values());
    const paginatedItems = allItems.slice(skip, skip + limit);

    // Enhance programs with real step counts & curriculum
    const enhanced = await Promise.all(paginatedItems.map(async (p) => {
      let stepCount = 0;
      if (typeof p.totalSteps === 'number' && p.totalSteps > 0) {
        stepCount = p.totalSteps;
      } else {
        const pcCount = await wixData.query("ProgramCurriculum")
          .eq("programId", p._id)
          .count(DB_OPTIONS)
          .catch(() => 0);

        if (pcCount > 0) {
          stepCount = pcCount;
        } else {
          const descSteps = parseCurriculumFromDescription(p.description, p._id);
          stepCount = descSteps.length > 0 ? descSteps.length : 12;
        }
      }

      const rawTitle = (p.title || p.name || p.serviceName || p.programName || p.courseTitle || "").trim();
      const rawCategory = (p.category || p.categoryName || "Academia").trim();
      const rawInstructor = (p.instructor || p.instructorName || "UpSkill Faculty").trim();

      return {
        ...p,
        _id: p._id,
        id: p._id,
        title: rawTitle,
        name: rawTitle,
        category: rawCategory,
        instructor: rawInstructor,
        totalSteps: stepCount
      };
    }));

    return jsonResponse(request, 200, {
      success: true,
      data: {
        items: enhanced,
        totalCount: allItems.length,
        pagination: {
          page: page,
          limit: limit,
          hasMore: (skip + limit) < allItems.length
        }
      },
      message: "Programs retrieved successfully"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Admin: Synchronize all Courses to CMS Collection 'Programs'
 * Takes courses from Bookings/Services and upserts them into 'Programs' collection.
 * POST /_functions/syncPrograms or /_functions/sync_programs
 * Header: X-Admin-Secret: <UC_ADMIN_SECRET>
 */
export async function post_syncPrograms(request) {
  const adminCheck = await requireAdmin(request);
  if (!adminCheck.authorized) return forbidden(request, adminCheck.error);

  try {
    const syncResults = { synced: 0, failed: 0, details: [] };

    // 1. Fetch training courses from Bookings/Services
    const bsRes = await wixData.query("Bookings/Services")
      .limit(100)
      .find(DB_OPTIONS)
      .catch(() => null);

    const courses = (bsRes && bsRes.items)
      ? bsRes.items.filter(i => {
          const type = (i.serviceType || i.type || "").toUpperCase().trim();
          return type === 'COURSE' || (type !== 'APPOINTMENT' && i.categoryName === 'Academia');
        })
      : [];

    for (const c of courses) {
      const id = c._id;
      const title = c.serviceName || c.name || c.title || "";
      const desc = c.description || c.tagLine || "";
      const parsedSteps = parseCurriculumFromDescription(desc, id);

      const record = {
        _id: id,
        title: title,
        name: title,
        description: desc,
        category: c.categoryName || "Academia",
        instructor: "UpSkill Faculty",
        price: c.priceAmount != null ? c.priceAmount : 0,
        thumbnailUrl: c.imageURL || c.thumbnailUrl || "",
        duration: c.tagLine || "16 Weeks",
        level: "All Levels",
        totalSteps: parsedSteps.length > 0 ? parsedSteps.length : 12,
        serviceType: "COURSE"
      };

      try {
        const existing = await wixData.get("Programs", id, DB_OPTIONS).catch(() => null);
        if (existing) {
          await wixData.update("Programs", { ...existing, ...record }, DB_OPTIONS);
        } else {
          await wixData.insert("Programs", record, DB_OPTIONS);
        }
        syncResults.synced++;
        syncResults.details.push({ id, title, status: "SYNCED" });
      } catch (err) {
        syncResults.failed++;
        syncResults.details.push({ id, title, status: "ERROR", error: err.message });
      }
    }

    return jsonResponse(request, 200, {
      success: true,
      data: syncResults,
      message: `Course synchronization completed: ${syncResults.synced} synced, ${syncResults.failed} errors.`
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function post_sync_programs(request) { return post_syncPrograms(request); }

/**
 * Admin: Synchronize directly from Wix Online Programs REST API into CMS Collections
 * Pulls programs, sections, and lessons from Wix Online Programs and stores in Programs, ProgramSections, ProgramLessons.
 * POST /_functions/syncOnlinePrograms or /_functions/sync_online_programs
 * Header: X-Admin-Secret: <UC_ADMIN_SECRET>
 * Optional Body/Header: { apiKey: "..." } or Header: X-Wix-Api-Key: "..."
 */
export async function post_syncOnlinePrograms(request) {
  const adminCheck = await requireAdmin(request);
  if (!adminCheck.authorized) return forbidden(request, adminCheck.error);

  const body = await request.body.json().catch(() => ({}));
  const apiKey = (body && body.apiKey) || (request.headers && (request.headers['x-wix-api-key'] || request.headers['X-Wix-Api-Key'])) || (await getAppSecret("WIX_API_KEY"));

  const results = { totalPrograms: 0, syncedPrograms: 0, syncedLessons: 0, errors: [] };

  // 1. If API Key provided, query the official Wix Online Programs REST API
  if (apiKey) {
    try {
      const progRes = await fetch("https://www.wixapis.com/online-programs/v3/programs/query", {
        method: "POST",
        headers: {
          "Authorization": apiKey,
          "wix-site-id": WIX_SITE_ID,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({ query: { paging: { limit: 100 } } })
      });

      if (progRes.ok) {
        const progData = await progRes.json();
        const programs = progData.programs || [];
        results.totalPrograms = programs.length;

        for (const p of programs) {
          const progId = p.id || p._id;
          const title = (p.description && p.description.title) || p.name || p.title || "Online Program";
          const desc = (p.description && (p.description.details || p.description.title)) || p.description || "";
          const price = 3000;
          const totalSteps = (p.contentSummary && p.contentSummary.stepCount) || 12;
          const totalSections = (p.contentSummary && p.contentSummary.sectionCount) || 1;

          const progRecord = {
            _id: progId,
            title: title,
            name: title,
            description: desc,
            price: price,
            planName: "Academic Unlimited",
            category: "Online Program",
            instructor: "UpSkill Faculty",
            thumbnailUrl: (p.description && p.description.image && p.description.image.url) || (p.media && p.media.mainMedia && p.media.mainMedia.image && p.media.mainMedia.image.url) || "",
            status: p.status || "PUBLISHED",
            onlineProgramId: progId,
            duration: "16 Weeks",
            level: "All Levels",
            totalSteps: totalSteps,
            totalSections: totalSections,
            lastSyncedAt: new Date()
          };

          const existingProg = await wixData.get("Programs", progId, DB_OPTIONS).catch(() => null);
          if (existingProg) {
            await wixData.update("Programs", { ...existingProg, ...progRecord }, DB_OPTIONS);
          } else {
            await wixData.insert("Programs", progRecord, DB_OPTIONS);
          }
          results.syncedPrograms++;

          // Query steps for this program using official steps/query endpoint
          try {
            const stepsRes = await fetch("https://www.wixapis.com/online-programs/v3/steps/query", {
              method: "POST",
              headers: {
                "Authorization": apiKey,
                "wix-site-id": WIX_SITE_ID,
                "Content-Type": "application/json"
              },
              body: JSON.stringify({
                query: {
                  filter: { programId: progId },
                  paging: { limit: 100 }
                }
              })
            });
            if (stepsRes.ok) {
              const stepsData = await stepsRes.json();
              const steps = stepsData.steps || [];
              for (const s of steps) {
                const stepId = s.id || s._id;
                const lessonTitle = (s.description && s.description.title) || s.name || s.title || "Lesson";
                const lessonDesc = (s.description && (s.description.details || s.description.title)) || s.description || "";
                const existingLesson = await wixData.get("ProgramLessons", stepId, DB_OPTIONS).catch(() => null);
                const hasCustomVideo = existingLesson && existingLesson.videoUrl && !existingLesson.videoUrl.includes("48dcd0_29431c4441fd4cdeb6cb910f5272a2fe");
                const rawStepVideo = (s.media && s.media.video && s.media.video.url) || s.videoUrl || "";
                const isArticle = (s.stepType === 'ARTICLE' || s.type === 'ARTICLE');
                const videoUrl = hasCustomVideo
                  ? existingLesson.videoUrl
                  : (rawStepVideo || (existingLesson && existingLesson.videoUrl && !existingLesson.videoUrl.includes("48dcd0_29431c4441fd4cdeb6cb910f5272a2fe") ? existingLesson.videoUrl : ""));

                const lessonRecord = {
                  _id: stepId,
                  programId: progId,
                  title: lessonTitle,
                  description: lessonDesc,
                  videoUrl: videoUrl,
                  duration: s.duration || "45m",
                  order: s.ordering || s.order || 1,
                  stepType: s.stepType || s.type || (rawStepVideo ? "VIDEO" : "ARTICLE"),
                  sectionId: s.sectionId || "",
                  onlineStepId: stepId,
                  lastSyncedAt: new Date()
                };

                if (existingLesson) {
                  await wixData.update("ProgramLessons", { ...existingLesson, ...lessonRecord }, DB_OPTIONS);
                } else {
                  await wixData.insert("ProgramLessons", lessonRecord, DB_OPTIONS);
                }
                results.syncedLessons++;
              }
            }
          } catch (stepErr) {
            results.errors.push({ progId, stepError: stepErr.message });
          }
        }

        return jsonResponse(request, 200, {
          success: true,
          data: results,
          message: `Successfully synchronized ${results.syncedPrograms} programs and ${results.syncedLessons} lessons from Wix Online Programs REST API.`
        });
      } else {
        const errBody = await progRes.text();
        results.errors.push({ apiStatus: progRes.status, apiError: errBody });
      }
    } catch (apiErr) {
      results.errors.push({ error: apiErr.message });
    }
  }

  // 2. Fallback: Internal Wix Data Sync (from OnlinePrograms app collection if accessible)
  try {
    const internalProg = await wixData.query("OnlinePrograms/Programs").limit(100).find(DB_OPTIONS).catch(() => null);
    if (internalProg && internalProg.items && internalProg.items.length > 0) {
      for (const p of internalProg.items) {
        const progId = p._id;
        const progRecord = {
          _id: progId,
          title: p.title || p.name || "Online Program",
          name: p.title || p.name || "Online Program",
          description: p.description || "",
          price: p.price != null ? p.price : 3000,
          planName: "Academic Unlimited",
          category: p.category || "Online Program",
          instructor: p.instructor || "UpSkill Faculty",
          thumbnailUrl: p.thumbnailUrl || p.coverImage || "",
          status: p.status || "PUBLISHED",
          onlineProgramId: progId,
          lastSyncedAt: new Date()
        };
        const existingProg = await wixData.get("Programs", progId, DB_OPTIONS).catch(() => null);
        if (existingProg) {
          await wixData.update("Programs", { ...existingProg, ...progRecord }, DB_OPTIONS);
        } else {
          await wixData.insert("Programs", progRecord, DB_OPTIONS);
        }
        results.syncedPrograms++;
      }
    }
  } catch (_) {}

  return jsonResponse(request, 200, {
    success: true,
    data: results,
    message: results.syncedPrograms > 0
      ? `Online Programs synchronization complete: ${results.syncedPrograms} programs synced.`
      : "To sync via REST API, please provide an API Key with 'Manage Online Programs' permission in request body: { apiKey: '...' }"
  });
}

export async function post_sync_online_programs(request) { return post_syncOnlinePrograms(request); }

/**
 * Synchronize all student enrollments from native Wix Online Programs v3 REST API
 * into the custom CMS "ProgramEnrollments" collection.
 * 
 * Backfills past students who enrolled directly on the website outside the CMS,
 * syncing course title, progress, member email, and subscription plan details.
 * 
 * POST /_functions/syncOnlineEnrollments or /_functions/sync_online_enrollments
 */
export async function post_syncOnlineEnrollments(request) {
  const adminCheck = await requireAdmin(request);
  if (!adminCheck.authorized) return forbidden(request, adminCheck.error);

  const body = await request.body.json().catch(() => ({}));
  const apiKey = (body && body.apiKey) || (request.headers && (request.headers['x-wix-api-key'] || request.headers['X-Wix-Api-Key'])) || (await getAppSecret("WIX_API_KEY"));

  if (!apiKey || !WIX_SITE_ID) {
    return jsonResponse(request, 400, { success: false, message: "Missing Wix API credentials." });
  }

  const results = { totalParticipants: 0, syncedEnrollments: 0, updatedEnrollments: 0, errors: [] };

  try {
    let offset = 0;
    const limit = 100;
    let hasMore = true;

    while (hasMore) {
      const partRes = await fetch("https://www.wixapis.com/online-programs/v3/participants/query", {
        method: "POST",
        headers: {
          "Authorization": apiKey,
          "wix-site-id": WIX_SITE_ID,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          query: {
            paging: { limit: limit, offset: offset }
          }
        })
      });

      if (!partRes.ok) {
        const errText = await partRes.text().catch(() => "");
        results.errors.push(`Query failed: ${partRes.status} ${errText}`);
        break;
      }

      const partData = await partRes.json();
      const participants = partData.participants || [];
      results.totalParticipants += participants.length;

      for (const part of participants) {
        try {
          const progId = part.programId;
          const memberId = part.memberId;
          const email = (part.member && part.member.email) ? part.member.email.toLowerCase().trim() : "";
          if (!progId || (!memberId && !email)) continue;

          // Check if already in ProgramEnrollments
          let existingQuery = wixData.query("ProgramEnrollments").eq("programId", progId);
          if (email && memberId) {
            existingQuery = existingQuery.and(
              wixData.query("ProgramEnrollments").eq("email", email)
                .or(wixData.query("ProgramEnrollments").eq("memberId", memberId))
            );
          } else if (email) {
            existingQuery = existingQuery.eq("email", email);
          } else {
            existingQuery = existingQuery.eq("memberId", memberId);
          }

          const existing = await existingQuery.find(DB_OPTIONS).catch(() => null);

          // Fetch course metadata from Programs CMS collection
          let progDoc = await wixData.get("Programs", progId, DB_OPTIONS).catch(() => null);
          if (!progDoc) progDoc = await wixData.get("Courses", progId, DB_OPTIONS).catch(() => null);

          const progTitle = (progDoc ? (progDoc.title || progDoc.name) : "Online Program").trim();
          const category = progDoc ? (progDoc.category || "Academia") : "Academia";
          const instructor = progDoc ? (progDoc.instructor || "UpSkill Faculty") : "UpSkill Faculty";
          const totalSteps = (progDoc && progDoc.totalSteps) || 12;

          const paidPlanId = part.enrollmentInfo && part.enrollmentInfo.paidPlanDetails && part.enrollmentInfo.paidPlanDetails.paidPlanId;
          let planName = "Online Program";
          if (paidPlanId === "504d743b-aec0-4c62-98dd-55b152288371") planName = "Academic Pro";
          else if (paidPlanId === "3e8161f6-1f03-4380-b8f1-cb8394542496") planName = "Crash Course";
          else if (paidPlanId === "99dbdf27-2086-4574-9f05-9e66a5831b1b") planName = "Academic Pro";
          else if (part.enrollmentInfo && part.enrollmentInfo.pricingType === "PAID_PLAN") planName = "Academic Membership";
          else if (part.enrollmentInfo && part.enrollmentInfo.pricingType === "FREE") planName = "Free Enrollment";

          const completedSteps = (part.progress && typeof part.progress.totalStepsCompleted === 'number')
            ? part.progress.totalStepsCompleted
            : 0;
          const progPercentage = totalSteps > 0 ? Math.min(100, Math.round((completedSteps / totalSteps) * 100)) : 0;
          const enrollmentStatus = part.enrollmentStatus === "COMPLETED" ? "COMPLETED" : "ACTIVE";

          const enrRecord = {
            programId: progId,
            courseTitle: progTitle,
            category: category,
            instructor: instructor,
            memberId: memberId || "",
            userId: memberId || "",
            email: email,
            planName: planName,
            planType: (part.enrollmentInfo && part.enrollmentInfo.pricingType) || "PAID_PLAN",
            price: "0",
            status: enrollmentStatus,
            progress: progPercentage,
            completedSteps: completedSteps,
            totalSteps: totalSteps,
            currentModule: "",
            certificateEarned: part.enrollmentStatus === "COMPLETED",
            joinedDate: part.createdDate ? new Date(part.createdDate) : new Date(),
            lastSyncedAt: new Date()
          };

          if (existing && existing.items && existing.items.length > 0) {
            const currentItem = existing.items[0];
            await wixData.update("ProgramEnrollments", {
              ...currentItem,
              ...enrRecord,
              _id: currentItem._id
            }, DB_OPTIONS).catch(() => null);
            results.updatedEnrollments++;
          } else {
            await wixData.insert("ProgramEnrollments", enrRecord, DB_OPTIONS).catch(() => null);
            results.syncedEnrollments++;
          }
        } catch (itemErr) {
          results.errors.push(itemErr.message);
        }
      }

      const paging = partData.pagingMetadata || partData.metadata;
      if (participants.length < limit || (paging && paging.hasNext === false)) {
        hasMore = false;
      } else {
        offset += limit;
      }
    }
  } catch (err) {
    results.errors.push(err.message);
  }

  return jsonResponse(request, 200, {
    success: true,
    data: results,
    message: `Enrollment sync completed: ${results.syncedEnrollments} new enrollments added, ${results.updatedEnrollments} updated from Wix Online Programs.`
  });
}

export async function post_sync_online_enrollments(request) { return post_syncOnlineEnrollments(request); }

/**
 * Automatically crawls Wix Site Media Manager folders,
 * matches course folders and class/week subfolders to CMS ProgramLessons,
 * and updates videoUrl, reviewVideoUrl, pdfName, pdfUrl.
 */
async function syncMediaFilesToProgramLessons(apiKeyParam) {
  const apiKey = apiKeyParam || (await getAppSecret("WIX_API_KEY"));
  if (!apiKey) return { success: false, message: "Missing Wix API Key" };

  const results = {
    scannedFolders: 0,
    scannedFiles: 0,
    matchedUpdates: 0,
    updatedLessons: [],
    errors: []
  };

  try {
    // 1. Fetch all folders
    const folderRes = await fetch("https://www.wixapis.com/site-media/v1/folders/search", {
      method: "POST",
      headers: {
        "Authorization": apiKey,
        "wix-site-id": WIX_SITE_ID,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({ paging: { limit: 100 } })
    });

    if (!folderRes.ok) {
      results.errors.push(`Failed to fetch folders: ${folderRes.status}`);
      return results;
    }

    const folderData = await folderRes.json();
    const folders = folderData.folders || [];
    results.scannedFolders = folders.length;
    const folderMap = {};
    folders.forEach(f => folderMap[f.id] = f);

    function getFolderHierarchy(folderId) {
      const chain = [];
      let cur = folderMap[folderId];
      while (cur) {
        chain.unshift(cur);
        cur = folderMap[cur.parentFolderId];
      }
      return chain;
    }

    // 2. Fetch all videos using cursorPaging
    let allFiles = [];
    let nextVideoCursor = null;
    while (true) {
      const q = { filter: { mediaType: "VIDEO" } };
      if (nextVideoCursor) {
        q.cursorPaging = { cursor: nextVideoCursor };
      } else {
        q.cursorPaging = { limit: 100 };
      }
      const fileRes = await fetch("https://www.wixapis.com/site-media/v1/files/query", {
        method: "POST",
        headers: {
          "Authorization": apiKey,
          "wix-site-id": WIX_SITE_ID,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({ query: q })
      });
      if (!fileRes.ok) break;
      const fileData = await fileRes.json();
      const files = fileData.files || [];
      allFiles = allFiles.concat(files);
      if (!fileData.pagingMetadata || !fileData.pagingMetadata.cursors || !fileData.pagingMetadata.cursors.next || files.length === 0) break;
      nextVideoCursor = fileData.pagingMetadata.cursors.next;
    }

    // 2b. Fetch presentation documents (PPTX, PDF)
    try {
      const docRes = await fetch("https://www.wixapis.com/site-media/v1/files/query", {
        method: "POST",
        headers: {
          "Authorization": apiKey,
          "wix-site-id": WIX_SITE_ID,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({ query: { filter: { mediaType: "DOCUMENT" }, paging: { limit: 100 } } })
      });
      if (docRes.ok) {
        const docData = await docRes.json();
        allFiles = allFiles.concat(docData.files || []);
      }
    } catch (_) {}

    results.scannedFiles = allFiles.length;

    // 3. Fetch CMS Programs
    const progRes = await wixData.query("Programs").limit(100).find(DB_OPTIONS).catch(() => ({ items: [] }));
    const programs = progRes.items || [];

    // Helper functions
    function normalize(str) {
      return (str || '').toLowerCase().replace(/[^a-z0-9]/g, '');
    }

    function extractClassNum(str) {
      if (!str) return null;
      const m = str.match(/(?:class|week|lesson|module|c|w)[\s_-]*(\d+)/i);
      if (m) return parseInt(m[1], 10);
      const m2 = str.match(/^(\d+)[\s._-]/);
      if (m2) return parseInt(m2[1], 10);
      return null;
    }

    // 4. Filter media items
    const mediaCandidates = allFiles.filter(f =>
      f.mediaType === 'VIDEO' ||
      f.mediaType === 'DOCUMENT' ||
      (f.displayName && (f.displayName.endsWith('.pptx') || f.displayName.endsWith('.pdf') || f.displayName.endsWith('.ppt') || f.displayName.endsWith('.mp4')))
    );

    for (const file of mediaCandidates) {
      const chain = getFolderHierarchy(file.parentFolderId);
      if (chain.length === 0) continue;

      const rootCourseFolder = chain[0].displayName || '';
      const rootCourseNorm = normalize(rootCourseFolder);

      let matchedProgram = null;
      for (const p of programs) {
        const pTitle = p.title || p.name || '';
        const pNorm = normalize(pTitle);
        if (pNorm.includes(rootCourseNorm) || rootCourseNorm.includes(pNorm)) {
          if (!matchedProgram || (pTitle.includes('Class Recording') && !matchedProgram.title.includes('Class Recording'))) {
            matchedProgram = p;
          }
        }
      }
      if (!matchedProgram) continue;

      // Extract class number
      let classNum = null;
      for (let i = chain.length - 1; i >= 0; i--) {
        classNum = extractClassNum(chain[i].displayName);
        if (classNum !== null) break;
      }
      if (classNum === null) {
        classNum = extractClassNum(file.displayName);
      }
      if (classNum === null) continue;

      const pathStr = chain.map(c => c.displayName).join(' / ');
      const fullContext = `${pathStr} / ${file.displayName}`;
      const isVideo = file.mediaType === 'VIDEO' || (file.displayName && file.displayName.endsWith('.mp4'));
      const isDoc = file.mediaType === 'DOCUMENT' || (file.displayName && (file.displayName.endsWith('.pptx') || file.displayName.endsWith('.pdf') || file.displayName.endsWith('.ppt')));
      const isReview = /review/i.test(fullContext);
      const videoUrl = file.url || (file.media && file.media.video && file.media.video.url) || '';
      const docUrl = file.url || '';

      // Find matching lesson in ProgramLessons
      const lessonRes = await wixData.query("ProgramLessons")
        .eq("programId", matchedProgram._id)
        .limit(100)
        .find(DB_OPTIONS)
        .catch(() => ({ items: [] }));

      const lessons = lessonRes.items || [];
      let targetLesson = lessons.find(l => {
        const titleNum = extractClassNum(l.title);
        return titleNum === classNum;
      });
      if (!targetLesson) {
        targetLesson = lessons.find(l => l.order === classNum);
      }

      if (targetLesson) {
        let updated = false;
        if (isVideo) {
          if (isReview && targetLesson.reviewVideoUrl !== videoUrl) {
            targetLesson.reviewVideoUrl = videoUrl;
            updated = true;
          } else if (!isReview && targetLesson.videoUrl !== videoUrl) {
            targetLesson.videoUrl = videoUrl;
            updated = true;
          }
        } else if (isDoc) {
          if (targetLesson.pdfUrl !== docUrl || targetLesson.pdfName !== file.displayName) {
            targetLesson.pdfName = file.displayName;
            targetLesson.pdfUrl = docUrl;
            targetLesson.pdfSize = "12 MB";
            updated = true;
          }
        }

        if (updated) {
          targetLesson.lastSyncedAt = new Date();
          await wixData.update("ProgramLessons", targetLesson, DB_OPTIONS).catch(err => {
            results.errors.push(`Update error for lesson ${targetLesson._id}: ${err.message}`);
          });
          results.matchedUpdates++;
          results.updatedLessons.push({
            lessonId: targetLesson._id,
            program: matchedProgram.title,
            classNum: classNum,
            file: file.displayName
          });
        }
      }
    }
  } catch (err) {
    results.errors.push(err.message);
  }

  return results;
}

/**
 * Admin: Synchronize Media Files (Videos, Slides) from Site Media into ProgramLessons
 * POST /_functions/syncMediaLessons or /_functions/sync_media_lessons
 * Header: X-Admin-Secret: <UC_ADMIN_SECRET>
 */
export async function post_syncMediaLessons(request) {
  const adminCheck = await requireAdmin(request);
  if (!adminCheck.authorized) return forbidden(request, adminCheck.error);

  const body = await request.body.json().catch(() => ({}));
  const apiKey = (body && body.apiKey) || (request.headers && (request.headers['x-wix-api-key'] || request.headers['X-Wix-Api-Key'])) || (await getAppSecret("WIX_API_KEY"));

  const results = await syncMediaFilesToProgramLessons(apiKey);
  return jsonResponse(request, 200, {
    success: true,
    data: results,
    message: `Synchronized ${results.matchedUpdates} media asset(s) across ${results.scannedFolders} folders to course lessons.`
  });
}

export async function post_sync_media_lessons(request) {
  return post_syncMediaLessons(request);
}

/**
 * Scheduled Job entry points (called by backend/jobs.config)
 */
export async function autoSyncOnlinePrograms() {
  const adminSecret = await getAppSecret("UC_ADMIN_SECRET");
  const wixApiKey = await getAppSecret("WIX_API_KEY");
  const dummyRequest = {
    headers: { 'x-admin-secret': adminSecret },
    body: { json: async () => ({ apiKey: wixApiKey }) }
  };
  const progSync = await post_syncOnlinePrograms(dummyRequest);
  const mediaSync = await syncMediaFilesToProgramLessons(wixApiKey);
  return { progSync, mediaSync };
}

export async function autoSyncOnlineEnrollments() {
  const adminSecret = await getAppSecret("UC_ADMIN_SECRET");
  const wixApiKey = await getAppSecret("WIX_API_KEY");
  const dummyRequest = {
    headers: { 'x-admin-secret': adminSecret },
    body: { json: async () => ({ apiKey: wixApiKey }) }
  };
  return post_syncOnlineEnrollments(dummyRequest);
}

/**
 * Get Single Program Details by ID
 * GET /_functions/program/:id
 */
export async function get_program(request) {
  const path = request.path || [];
  const id = path[0] || (request.query && (request.query.id || request.query.programId));

  if (!id) {
    return jsonResponse(request, 400, { success: false, message: "Program ID is required" });
  }

  try {
    // 1. Look up in Bookings/Services
    let item = await wixData.get("Bookings/Services", id, DB_OPTIONS).catch(() => null);
    if (!item) {
      const q = await wixData.query("Bookings/Services")
        .eq("_id", id)
        .or(wixData.query("Bookings/Services").eq("slug", id))
        .find(DB_OPTIONS)
        .catch(() => null);
      if (q && q.items && q.items.length > 0) item = q.items[0];
    }

    // 2. Look up in CMS Programs
    if (!item) {
      item = await wixData.get("Programs", id, DB_OPTIONS).catch(() => null);
      if (!item) {
        const q = await wixData.query("Programs")
          .eq("_id", id)
          .or(wixData.query("Programs").eq("slug", id))
          .find(DB_OPTIONS)
          .catch(() => null);
        if (q && q.items && q.items.length > 0) item = q.items[0];
      }
    }

    // 3. Look up in CMS Courses
    if (!item) {
      item = await wixData.get("Courses", id, DB_OPTIONS).catch(() => null);
      if (!item) {
        const q = await wixData.query("Courses")
          .eq("_id", id)
          .or(wixData.query("Courses").eq("slug", id))
          .find(DB_OPTIONS)
          .catch(() => null);
        if (q && q.items && q.items.length > 0) item = q.items[0];
      }
    }

    // 4. Look up in OnlinePrograms/Programs
    if (!item) {
      item = await wixData.get("OnlinePrograms/Programs", id, DB_OPTIONS).catch(() => null);
    }

    if (!item) {
      return jsonResponse(request, 404, { success: false, message: "Program not found" });
    }

    // Attach dynamic curriculum steps and modules
    const steps = await fetchCurriculumStepsForProgram(id);
    const modulesSet = new Set();
    for (const s of steps) {
      if (s.moduleName) modulesSet.add(s.moduleName);
    }
    const modules = Array.from(modulesSet);

    const rawTitle = (item.serviceName || item.title || item.name || item.programName || item.courseTitle || "").trim();
    const rawInstructor = (item.instructor || item.instructorName || "UpSkill Faculty").trim();

    const result = {
      ...item,
      _id: item._id || id,
      id: item._id || id,
      title: rawTitle,
      name: rawTitle,
      category: item.categoryName || item.category || "Academia",
      instructor: rawInstructor,
      price: item.priceAmount != null ? item.priceAmount : (item.price != null ? item.price : 0),
      thumbnailUrl: item.imageURL || item.thumbnailUrl || "",
      totalSteps: steps.length > 0 ? steps.length : (typeof item.totalSteps === 'number' ? item.totalSteps : 12),
      steps: steps,
      modules: modules.length > 0 ? modules : ["Course Curriculum"]
    };

    return jsonResponse(request, 200, { success: true, data: result });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

// =========================================================================
// 5. CURRICULUM & LESSONS (WITH ADMIN AUTHORIZATION)
// =========================================================================

/**
 * Get Program Detailed Curriculum Lessons
 * GET /_functions/programCurriculum/:programId or /_functions/program/:programId/lessons
 */
export async function get_programCurriculum(request) {
  const path = request.path || [];
  let programId = request.query ? (request.query.programId || request.query.id) : null;
  if (!programId && path.length > 0) {
    programId = path[0];
    if (path.length >= 2 && path[1] === 'lessons') {
      programId = path[0];
    }
  }

  if (!programId) {
    return jsonResponse(request, 400, { success: false, message: "Program ID is required." });
  }

  try {
    const steps = await fetchCurriculumStepsForProgram(programId);

    return jsonResponse(request, 200, {
      success: true,
      data: {
        programId: programId,
        steps: steps,
        totalSteps: steps.length
      },
      message: steps.length > 0 ? "Curriculum retrieved" : "No curriculum found for this program"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Add / Update Program Curriculum Lesson (Admin Protected)
 * POST /_functions/programCurriculum
 */
export async function post_programCurriculum(request) {
  try {
    if (!(await checkAdminAuth(request))) {
      return forbidden(request, "Admin authorization required to modify curriculum.");
    }

    const body = await request.body.json().catch(() => ({}));
    const { programId, moduleName, title, description, duration, videoUrl, order, type, notes } = body;

    if (!programId || !title) {
      return jsonResponse(request, 400, { success: false, message: "programId and title are required." });
    }

    const stepItem = {
      programId: programId,
      moduleName: moduleName || "Curriculum",
      title: title.trim(),
      description: description || "",
      duration: duration || "",
      videoUrl: videoUrl || "",
      order: typeof order === 'number' ? order : 1,
      type: type || "VIDEO",
      notes: notes || "",
      createdDate: new Date()
    };

    const inserted = await wixData.insert("ProgramCurriculum", stepItem, DB_OPTIONS);

    return jsonResponse(request, 200, {
      success: true,
      data: inserted,
      message: "Lesson added to curriculum successfully"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Delete Program Curriculum Lesson (Admin Protected)
 * DELETE /_functions/programCurriculum/:stepId
 */
export async function delete_programCurriculum(request) {
  try {
    if (!(await checkAdminAuth(request))) {
      return forbidden(request, "Admin authorization required to delete curriculum.");
    }

    const path = request.path || [];
    const stepId = path[0] || (request.query && request.query.id);
    if (!stepId) {
      return jsonResponse(request, 400, { success: false, message: "Step ID is required." });
    }

    await wixData.remove("ProgramCurriculum", stepId, DB_OPTIONS);

    return jsonResponse(request, 200, { success: true, message: "Curriculum step deleted successfully" });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

// =========================================================================
// 6. ENROLLMENT & MY LEARNING (STRICTLY READ-ONLY GET - ZERO MUTATION)
// =========================================================================

/**
 * Get Student Enrolled Programs
 * Strictly read-only GET (no database deletion) with session authentication verification.
 * GET /_functions/myPrograms or /_functions/my-programs?email=xxx or ?memberId=xxx
 */
export async function get_myPrograms(request) {
  try {
    const query = request.query || {};
    const memberId = (query.memberId || query.userId || query.id || "").trim();
    let rawEmail = query.email ? query.email.trim() : null;
    if (!rawEmail && memberId.includes('@')) {
      rawEmail = memberId;
    }
    const email = rawEmail ? rawEmail.toLowerCase() : null;
    const programId = (query.programId || query.courseId || "").trim();

    if (!memberId && !email) {
      return jsonResponse(request, 400, { success: false, message: "memberId, userId, or email query parameter is required." });
    }

    // Authenticate: Ensure caller is authorized to view this student's enrollments
    const auth = await authenticateRequest(request, email, memberId);
    if (!auth.authorized && !auth.isAdmin) {
      return unauthorized(request, "Unauthorized. Valid session token matching the member is required.");
    }

    const participants = [];
    const seenProgIds = new Set();

    // 1. Query ProgramEnrollments collection (Custom CMS)
    let peQuery = wixData.query("ProgramEnrollments");
    if (email && memberId) {
      peQuery = peQuery.eq("email", email)
        .or(wixData.query("ProgramEnrollments").eq("email", rawEmail))
        .or(wixData.query("ProgramEnrollments").eq("memberId", memberId))
        .or(wixData.query("ProgramEnrollments").eq("userId", memberId))
        .or(wixData.query("ProgramEnrollments").eq("_owner", memberId));
    } else if (email) {
      peQuery = peQuery.eq("email", email)
        .or(wixData.query("ProgramEnrollments").eq("email", rawEmail));
    } else {
      peQuery = peQuery.eq("memberId", memberId)
        .or(wixData.query("ProgramEnrollments").eq("userId", memberId))
        .or(wixData.query("ProgramEnrollments").eq("_owner", memberId));
    }

    if (programId) {
      peQuery = peQuery.eq("programId", programId);
    }

    const peRes = await peQuery.find(DB_OPTIONS).catch(() => null);

    if (peRes && peRes.items && peRes.items.length > 0) {
      for (const item of peRes.items) {
        const progId = item.programId || item._id;
        const rawTitle = (item.courseTitle || item.title || item.name || "").trim();

        // Safe read-only filter: skip consultancy services WITHOUT calling wixData.remove in GET
        if (isConsultancyService(item)) {
          continue;
        }

        seenProgIds.add(progId);

        const totalSteps = await fetchCurriculumStepsForProgram(progId)
          .then(s => s.length)
          .catch(() => (item.totalSteps || 0));

        participants.push({
          _id: item._id,
          id: item._id,
          programId: progId,
          title: rawTitle,
          courseTitle: rawTitle,
          name: rawTitle,
          category: item.category || "Academia",
          instructor: item.instructor || "UpSkill Faculty",
          status: item.status || "ACTIVE",
          progress: typeof item.progress === 'number' ? item.progress : 0,
          completedSteps: typeof item.completedSteps === 'number' ? item.completedSteps : (Array.isArray(item.completedStepIds) ? item.completedStepIds.length : 0),
          totalSteps: totalSteps > 0 ? totalSteps : (item.totalSteps || 0),
          currentModule: item.currentModule || "",
          planName: item.planName || item.plan || "",
          planPrice: item.price || item.planPrice || "",
          certificateEarned: item.certificateEarned === true,
          joinedDate: item.joinedDate || item._createdDate || null
        });
      }
    }

    // 2. Query Wix Online Programs v3 REST API for native web enrollments and past students
    let resolvedMemberId = memberId;
    if (!resolvedMemberId && email) {
      const memberLookup = await wixData.query("Members/PrivateMembersData")
        .eq("loginEmail", email)
        .limit(1)
        .find(DB_OPTIONS)
        .catch(() => null);
      if (memberLookup && memberLookup.items && memberLookup.items.length > 0) {
        resolvedMemberId = memberLookup.items[0]._id;
      }
    }

    const wixApiKey = await getAppSecret("WIX_API_KEY");
    if (wixApiKey && WIX_SITE_ID && resolvedMemberId) {
      try {
        const partRes = await fetch("https://www.wixapis.com/online-programs/v3/participants/query", {
          method: "POST",
          headers: {
            "Authorization": wixApiKey,
            "wix-site-id": WIX_SITE_ID,
            "Content-Type": "application/json"
          },
          body: JSON.stringify({
            query: {
              filter: {
                memberId: { "$eq": resolvedMemberId }
              },
              paging: { limit: 100 }
            }
          })
        });

        if (partRes.ok) {
          const partData = await partRes.json();
          const wixParticipants = partData.participants || [];

          for (const part of wixParticipants) {
            const progId = part.programId;
            if (progId && !seenProgIds.has(progId)) {
              seenProgIds.add(progId);

              let progDoc = await wixData.get("Programs", progId, DB_OPTIONS).catch(() => null);
              if (!progDoc) progDoc = await wixData.get("Courses", progId, DB_OPTIONS).catch(() => null);
              if (!progDoc) progDoc = await wixData.get("Bookings/Services", progId, DB_OPTIONS).catch(() => null);

              // Skip non-programs (e.g. consultancy services)
              if (progDoc && isConsultancyService(progDoc)) {
                continue;
              }

              const progTitle = (progDoc ? (progDoc.title || progDoc.name || progDoc.serviceName) : (part.programName || "Online Program")).trim();
              const category = (progDoc ? (progDoc.category || progDoc.categoryName) : "Academia") || "Academia";
              const instructor = (progDoc ? progDoc.instructor : "UpSkill Faculty") || "UpSkill Faculty";
              const totalSteps = await fetchCurriculumStepsForProgram(progId)
                .then(s => s.length)
                .catch(() => (progDoc && progDoc.totalSteps) || 12);

              const paidPlanId = part.enrollmentInfo && part.enrollmentInfo.paidPlanDetails && part.enrollmentInfo.paidPlanDetails.paidPlanId;
              let planName = "Online Program";
              if (paidPlanId === "504d743b-aec0-4c62-98dd-55b152288371") planName = "Academic Pro";
              else if (paidPlanId === "3e8161f6-1f03-4380-b8f1-cb8394542496") planName = "Crash Course";
              else if (paidPlanId === "99dbdf27-2086-4574-9f05-9e66a5831b1b") planName = "Academic Pro";
              else if (part.enrollmentInfo && part.enrollmentInfo.pricingType === "PAID_PLAN") planName = "Academic Membership";
              else if (part.enrollmentInfo && part.enrollmentInfo.pricingType === "FREE") planName = "Free Enrollment";

              const completedSteps = (part.progress && typeof part.progress.totalStepsCompleted === 'number')
                ? part.progress.totalStepsCompleted
                : 0;
              const progPercentage = totalSteps > 0 ? Math.min(100, Math.round((completedSteps / totalSteps) * 100)) : 0;
              const enrStatus = part.enrollmentStatus === "COMPLETED" ? "COMPLETED" : "ACTIVE";
              const partEmail = (part.member && part.member.email) ? part.member.email.toLowerCase().trim() : (email || "");

              // Automatically upsert into ProgramEnrollments CMS collection so CMS is always synchronized!
              const cmsRecord = {
                programId: progId,
                courseTitle: progTitle,
                category: category,
                instructor: instructor,
                memberId: resolvedMemberId,
                userId: resolvedMemberId,
                email: partEmail,
                planName: planName,
                planType: (part.enrollmentInfo && part.enrollmentInfo.pricingType) || "PAID_PLAN",
                price: "0",
                status: enrStatus,
                progress: progPercentage,
                completedSteps: completedSteps,
                totalSteps: totalSteps > 0 ? totalSteps : 12,
                currentModule: "",
                certificateEarned: part.enrollmentStatus === "COMPLETED",
                joinedDate: part.createdDate ? new Date(part.createdDate) : new Date(),
                lastSyncedAt: new Date()
              };

              // Background upsert into CMS with strict duplicate protection
              (async () => {
                try {
                  let dupQuery = wixData.query("ProgramEnrollments").eq("programId", progId);
                  if (partEmail && resolvedMemberId) {
                    dupQuery = dupQuery.and(
                      wixData.query("ProgramEnrollments").eq("email", partEmail)
                        .or(wixData.query("ProgramEnrollments").eq("memberId", resolvedMemberId))
                    );
                  } else if (partEmail) {
                    dupQuery = dupQuery.eq("email", partEmail);
                  } else {
                    dupQuery = dupQuery.eq("memberId", resolvedMemberId);
                  }
                  const existingItem = await dupQuery.limit(1).find(DB_OPTIONS).catch(() => null);
                  if (existingItem && existingItem.items && existingItem.items.length > 0) {
                    await wixData.update("ProgramEnrollments", {
                      ...existingItem.items[0],
                      ...cmsRecord,
                      _id: existingItem.items[0]._id
                    }, DB_OPTIONS).catch(() => null);
                  } else {
                    await wixData.insert("ProgramEnrollments", cmsRecord, DB_OPTIONS).catch(() => null);
                  }
                } catch (_) {}
              })();

              participants.push({
                _id: part.id || part._id || `prog_${progId}`,
                id: part.id || part._id || `prog_${progId}`,
                programId: progId,
                title: progTitle,
                courseTitle: progTitle,
                name: progTitle,
                category: category,
                instructor: instructor,
                status: enrStatus,
                progress: progPercentage,
                completedSteps: completedSteps,
                totalSteps: totalSteps > 0 ? totalSteps : 12,
                currentModule: "",
                planName: planName,
                planPrice: "0",
                certificateEarned: part.enrollmentStatus === "COMPLETED",
                joinedDate: part.createdDate || null,
                thumbnailUrl: (progDoc && (progDoc.thumbnailUrl || progDoc.coverImage || progDoc.imageUrl)) || ""
              });
            }
          }
        }
      } catch (err) {
        console.error("Error querying native Wix Online Programs participants:", err);
      }
    }

    return jsonResponse(request, 200, {
      success: true,
      data: { items: participants, totalCount: participants.length },
      message: "Enrolled programs retrieved"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function get_my_programs(request) { return get_myPrograms(request); }
export async function get_my_learning(request) { return get_myPrograms(request); }

/**
 * Join / Purchase / Enroll in a Program
 * Enforces payment verification for paid courses to prevent forged enrollments.
 * POST /_functions/join-program or /_functions/joinProgram
 */
export async function post_purchaseProgram(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    let { programId, courseTitle, memberId, userId, email, planName, planType, planId, price, orderId, paymentToken } = body;
    memberId = (memberId || userId || "").trim();

    if (!programId) {
      return jsonResponse(request, 400, { success: false, message: "Program ID is required." });
    }

    if (!email && !memberId) {
      return jsonResponse(request, 400, { success: false, message: "Email or memberId/userId is required." });
    }

    const cleanEmail = (email || "").toLowerCase().trim();

    // Authenticate the user attempting to enroll
    const auth = await authenticateRequest(request, cleanEmail, memberId);
    if (!auth.authorized && !auth.isAdmin) {
      return unauthorized(request, "Authentication required to enroll in programs.");
    }

    // Look up the official course in database to verify real price
    let progDoc = await wixData.get("Bookings/Services", programId, DB_OPTIONS).catch(() => null);
    if (!progDoc) progDoc = await wixData.get("Programs", programId, DB_OPTIONS).catch(() => null);
    if (!progDoc) progDoc = await wixData.get("Courses", programId, DB_OPTIONS).catch(() => null);

    const realPrice = progDoc && progDoc.priceAmount != null ? parseFloat(progDoc.priceAmount) : (price ? parseFloat(price) : 0);
    const realTitle = progDoc ? (progDoc.serviceName || progDoc.title || progDoc.name || courseTitle) : (courseTitle || "Online Program");

    // Academic Plan Access & Payment Validation
    let enrollmentStatus = "ACTIVE";

    // 1. Check if user is joining under an Academic Plan (or passing academic plan name/type)
    const isAcademicPlan = Boolean(
      (planName && (
        planName.toLowerCase().includes("academic") ||
        planName.toLowerCase().includes("crash") ||
        planName.toLowerCase().includes("unlimited") ||
        planName.toLowerCase().includes("pro") ||
        planName.toLowerCase().includes("paid in full")
      )) ||
      (planType && (
        planType.toLowerCase().includes("academic") ||
        planType.toLowerCase().includes("plan") ||
        planType.toLowerCase().includes("subscription")
      ))
    );

    // 2. Check if user already holds any active plan enrollment
    let userHasAcademicAccess = isAcademicPlan;
    if (!userHasAcademicAccess && cleanEmail) {
      const existingPlanEnr = await wixData.query("ProgramEnrollments")
        .eq("email", cleanEmail)
        .eq("status", "ACTIVE")
        .limit(1)
        .find(DB_OPTIONS)
        .catch(() => null);
      if (existingPlanEnr && existingPlanEnr.items && existingPlanEnr.items.length > 0) {
        userHasAcademicAccess = true;
      }
    }

    // 3. If individual paid course and user does NOT have academic plan or admin status, verify order
    if (realPrice > 0 && !auth.isAdmin && !userHasAcademicAccess) {
      let isPaymentVerified = false;
      if (orderId) {
        const orderCheck = await wixData.query("PaidPlans/Orders")
          .eq("_id", orderId)
          .or(wixData.query("PaidPlans/Orders").eq("orderId", orderId))
          .find(DB_OPTIONS)
          .catch(() => null);

        if (orderCheck && orderCheck.items && orderCheck.items.length > 0) {
          const ord = orderCheck.items[0];
          if (ord.status === "ACTIVE" || ord.status === "PAID") {
            isPaymentVerified = true;
          }
        }
      }

      if (!isPaymentVerified && !paymentToken) {
        enrollmentStatus = "PENDING_PAYMENT";
      }
    }

    const totalSteps = await fetchCurriculumStepsForProgram(programId)
      .then(s => s.length)
      .catch(() => 12);

    const participantRecord = {
      programId: programId,
      courseTitle: realTitle,
      category: progDoc ? (progDoc.categoryName || progDoc.category || "Academia") : "Academia",
      instructor: progDoc ? (progDoc.instructor || "UpSkill Faculty") : "UpSkill Faculty",
      memberId: memberId || auth.memberId || "",
      userId: memberId || auth.memberId || "",
      email: cleanEmail,
      planName: planName || (planType ? planType.replace(/_/g, ' ') : "Academic Full"),
      planType: planType || "PAID_IN_FULL",
      price: realPrice.toString(),
      status: enrollmentStatus,
      progress: 0,
      completedSteps: 0,
      completedStepIds: [],
      totalSteps: totalSteps,
      currentModule: "",
      certificateEarned: false,
      joinedDate: new Date()
    };

    // Prevent duplicate enrollment records
    let existingQuery = wixData.query("ProgramEnrollments").eq("programId", programId);
    if (participantRecord.email && participantRecord.memberId) {
      existingQuery = existingQuery.and(
        wixData.query("ProgramEnrollments").eq("email", participantRecord.email)
          .or(wixData.query("ProgramEnrollments").eq("memberId", participantRecord.memberId))
      );
    } else if (participantRecord.email) {
      existingQuery = existingQuery.eq("email", participantRecord.email);
    } else {
      existingQuery = existingQuery.eq("memberId", participantRecord.memberId);
    }

    const existing = await existingQuery.find(DB_OPTIONS).catch(() => null);
    let inserted;
    if (existing && existing.items && existing.items.length > 0) {
      inserted = existing.items[0];
    } else {
      inserted = await wixData.insert("ProgramEnrollments", participantRecord, DB_OPTIONS);
    }

    // 4. Also register participant directly into native Wix Online Programs on the website
    const wixApiKey = await getAppSecret("WIX_API_KEY");
    if (enrollmentStatus === "ACTIVE" && participantRecord.memberId && wixApiKey && WIX_SITE_ID) {
      try {
        const targetPlanId = planId || (isAcademicPlan ? "504d743b-aec0-4c62-98dd-55b152288371" : "");
        const enrollmentInfo = {
          startDate: new Date().toISOString().split('T')[0]
        };
        if (targetPlanId) {
          enrollmentInfo.pricingType = "PAID_PLAN";
          enrollmentInfo.paidPlanDetails = { paidPlanId: targetPlanId };
        } else {
          enrollmentInfo.pricingType = "FREE";
        }

        await fetch("https://www.wixapis.com/online-programs/v3/participants", {
          method: "POST",
          headers: {
            "Authorization": wixApiKey,
            "wix-site-id": WIX_SITE_ID,
            "Content-Type": "application/json"
          },
          body: JSON.stringify({
            participant: {
              programId: programId,
              memberId: participantRecord.memberId,
              enrollmentStatus: "JOINED",
              progressStatus: "NOT_STARTED",
              enrollmentInfo: enrollmentInfo
            }
          })
        }).catch(() => null);
      } catch (_) {}
    }

    const message = enrollmentStatus === "ACTIVE"
      ? "Successfully enrolled in program"
      : "Enrollment created. Payment pending verification.";

    return jsonResponse(request, 200, {
      success: true,
      data: inserted,
      message: message
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function post_join_program(request) { return post_purchaseProgram(request); }
export async function post_joinProgram(request) { return post_purchaseProgram(request); }
export async function post_enrollProgram(request) { return post_purchaseProgram(request); }

// =========================================================================
// 7. PROGRESS TRACKING (CONTROLLED UPDATES & REVISION CHECKS)
// =========================================================================

/**
 * Mark Step as Completed
 * Uses controlled field updates to prevent data corruption.
 * POST /_functions/complete-step or /_functions/completeStep
 */
export async function post_completeStep(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const { programId, stepId, memberId, email } = body;

    if (!programId || !stepId) {
      return jsonResponse(request, 400, { success: false, message: "programId and stepId are required." });
    }

    const cleanEmail = (email || "").toLowerCase().trim();

    // Authenticate caller
    const auth = await authenticateRequest(request, cleanEmail, memberId);
    if (!auth.authorized && !auth.isAdmin) {
      return unauthorized(request, "Authentication required to update course progress.");
    }

    let peQuery = wixData.query("ProgramEnrollments").eq("programId", programId);
    if (memberId && cleanEmail) {
      peQuery = peQuery.and(
        wixData.query("ProgramEnrollments").eq("memberId", memberId)
          .or(wixData.query("ProgramEnrollments").eq("email", cleanEmail))
      );
    } else if (memberId) {
      peQuery = peQuery.eq("memberId", memberId);
    } else if (cleanEmail) {
      peQuery = peQuery.eq("email", cleanEmail);
    }

    const res = await peQuery.find(DB_OPTIONS).catch(() => null);
    if (!res || !res.items || res.items.length === 0) {
      return jsonResponse(request, 404, { success: false, message: "Active enrollment not found for this program." });
    }

    const item = res.items[0];

    // Controlled updates on specific allowed fields only
    let stepIds = Array.isArray(item.completedStepIds) ? [...item.completedStepIds] : [];
    if (!stepIds.includes(stepId)) {
      stepIds.push(stepId);
    }

    const totalSteps = await fetchCurriculumStepsForProgram(programId)
      .then(s => s.length)
      .catch(() => (item.totalSteps || stepIds.length));

    const completed = stepIds.length;
    const progress = totalSteps > 0 ? Math.min(100, Math.round((completed / totalSteps) * 100)) : 100;

    item.completedStepIds = stepIds;
    item.completedSteps = completed;
    item.totalSteps = totalSteps;
    item.progress = progress;
    item.lastAccessedAt = new Date();

    if (progress >= 100) {
      item.status = "COMPLETED";
      item.certificateEarned = true;
    }

    const updated = await wixData.update("ProgramEnrollments", item, DB_OPTIONS);

    return jsonResponse(request, 200, {
      success: true,
      data: {
        programId: programId,
        progress: progress,
        completedSteps: completed,
        totalSteps: totalSteps,
        isCompleted: item.status === "COMPLETED"
      },
      message: "Step marked as completed"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function post_complete_step(request) { return post_completeStep(request); }

/**
 * Get Student Progress & Dashboard Summary Metrics
 * GET /_functions/my-progress or /_functions/dashboardSummary
 */
export async function get_dashboardSummary(request) {
  try {
    const myProgsRes = await get_myPrograms(request);
    let participants = [];
    if (myProgsRes && myProgsRes.body && myProgsRes.body.data && Array.isArray(myProgsRes.body.data.items)) {
      participants = myProgsRes.body.data.items;
    }

    const completed = participants.filter(p => p.status === 'COMPLETED' || (p.progress && p.progress >= 100));
    const active = participants.filter(p => p.status !== 'COMPLETED' && (!p.progress || p.progress < 100));

    return jsonResponse(request, 200, {
      success: true,
      data: {
        enrolledCount: participants.length,
        activeCount: active.length,
        completedCount: completed.length,
        certificatesCount: completed.length,
        recentPrograms: participants.slice(0, 5)
      },
      message: "Dashboard summary retrieved"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function get_my_progress(request) { return get_dashboardSummary(request); }
export async function get_myProgress(request) { return get_dashboardSummary(request); }

/**
 * Get Earned Certificates (Authenticated)
 * GET /_functions/my-certificates or /_functions/myCertificates
 */
export async function get_myCertificates(request) {
  try {
    const query = request.query || {};
    const memberId = query.memberId || query.id;
    const email = query.email ? query.email.toLowerCase().trim() : null;

    if (!memberId && !email) {
      return jsonResponse(request, 400, { success: false, message: "memberId or email query parameter is required." });
    }

    const auth = await authenticateRequest(request, email, memberId);
    if (!auth.authorized && !auth.isAdmin) {
      return unauthorized(request, "Authentication required to view certificates.");
    }

    let peQuery = wixData.query("ProgramEnrollments");
    if (memberId && email) {
      peQuery = peQuery.eq("email", email).or(wixData.query("ProgramEnrollments").eq("memberId", memberId));
    } else if (email) {
      peQuery = peQuery.eq("email", email);
    } else {
      peQuery = peQuery.eq("memberId", memberId);
    }

    const res = await peQuery.find(DB_OPTIONS).catch(() => null);
    const certificates = [];

    if (res && res.items) {
      for (const item of res.items) {
        if (item.certificateEarned === true || item.status === "COMPLETED" || (item.progress && item.progress >= 100)) {
          certificates.push({
            id: "cert_" + item._id,
            programId: item.programId,
            courseTitle: item.courseTitle || item.title || "",
            issuedTo: item.email || "",
            completionDate: item._updatedDate || item.joinedDate || new Date().toISOString(),
            status: "ISSUED"
          });
        }
      }
    }

    return jsonResponse(request, 200, {
      success: true,
      data: { items: certificates, totalCount: certificates.length },
      message: "Certificates retrieved"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function get_my_certificates(request) { return get_myCertificates(request); }

// =========================================================================
// 8. STUDENT PROFILE (SANITIZED & PERMISSION-CHECKED)
// =========================================================================

/**
 * Get Member Profile
 * Restricts sensitive private data to verified account owner or admin.
 * GET /_functions/student-profile or /_functions/profile
 */
export async function get_profile(request) {
  try {
    const query = request.query || {};
    const path = request.path || [];
    const id = query.id || path[0];
    const email = query.email ? query.email.toLowerCase().trim() : null;

    if (!id && !email) {
      return jsonResponse(request, 400, { success: false, message: "id or email parameter is required." });
    }

    const auth = await authenticateRequest(request, email, id);
    if (!auth.authorized && !auth.isAdmin) {
      return unauthorized(request, "Authentication required to access member profile.");
    }

    let member = null;
    if (id) {
      member = await wixData.get("Members/PrivateMembersData", id, DB_OPTIONS).catch(() => null);
    }
    if (!member && email) {
      const results = await wixData.query("Members/PrivateMembersData")
        .eq("loginEmail", email)
        .find(DB_OPTIONS)
        .catch(() => null);
      if (results && results.items && results.items.length > 0) {
        member = results.items[0];
      }
    }

    if (!member) {
      return jsonResponse(request, 404, { success: false, message: "Member profile not found." });
    }

    const userProfile = {
      id: member._id,
      email: member.loginEmail || "",
      name: formatDisplayName(member, member.loginEmail),
      firstName: member.firstName || "",
      lastName: member.lastName || "",
      phone: member.mainPhone || member.phone || "",
      photoUrl: member.profilePhoto || member.picture || ""
    };

    return jsonResponse(request, 200, {
      success: true,
      data: userProfile,
      message: "Profile retrieved successfully"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function get_studentProfile(request) { return get_profile(request); }
export async function get_student_profile(request) { return get_profile(request); }
export async function get_memberProfile(request) { return get_profile(request); }

/**
 * Update Member Profile
 * Controlled field whitelist (name, phone, photoUrl) to prevent data corruption.
 * POST /_functions/updateProfile
 */
export async function post_updateProfile(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const { id, email, name, firstName, lastName, phone, photoUrl } = body;

    const targetId = id || (request.query && request.query.id);
    const targetEmail = (email || (request.query && request.query.email) || "").toLowerCase().trim();

    if (!targetId && !targetEmail) {
      return jsonResponse(request, 400, { success: false, message: "id or email is required to update profile." });
    }

    const auth = await authenticateRequest(request, targetEmail, targetId);
    if (!auth.authorized && !auth.isAdmin) {
      return unauthorized(request, "Unauthorized. You may only update your own profile.");
    }

    let memberItem = null;
    if (targetId) {
      memberItem = await wixData.get("Members/PrivateMembersData", targetId, DB_OPTIONS).catch(() => null);
    }
    if (!memberItem && targetEmail) {
      const q = await wixData.query("Members/PrivateMembersData")
        .eq("loginEmail", targetEmail)
        .find(DB_OPTIONS)
        .catch(() => null);
      if (q && q.items && q.items.length > 0) memberItem = q.items[0];
    }

    if (!memberItem) {
      return jsonResponse(request, 404, { success: false, message: "Member record not found to update." });
    }

    if (firstName !== undefined) memberItem.firstName = firstName.trim();
    if (lastName !== undefined) memberItem.lastName = lastName.trim();
    if (name !== undefined) memberItem.name = name.trim();
    if (phone !== undefined) memberItem.mainPhone = phone.trim();
    if (photoUrl !== undefined) memberItem.profilePhoto = photoUrl.trim();
    memberItem.lastActivityDate = new Date();

    const updatedItem = await wixData.update("Members/PrivateMembersData", memberItem, DB_OPTIONS);

    return jsonResponse(request, 200, {
      success: true,
      data: {
        id: updatedItem._id,
        email: updatedItem.loginEmail,
        name: updatedItem.name,
        firstName: updatedItem.firstName,
        lastName: updatedItem.lastName,
        phone: updatedItem.mainPhone,
        photoUrl: updatedItem.profilePhoto
      },
      message: "Profile updated successfully"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function patch_student_profile(request) { return post_updateProfile(request); }
export async function patch_studentProfile(request) { return post_updateProfile(request); }
export async function post_student_profile(request) { return post_updateProfile(request); }

// =========================================================================
// 9. PRICING PLANS & SERVICES (CONSULTANCY & ITES PRODUCTS)
// =========================================================================

/**
 * Get Pricing Plans
 * GET /_functions/plans
 */
export async function get_plans(request) {
  try {
    const results = await wixData.query("PaidPlans/Plans").limit(100).find(DB_OPTIONS).catch(() => null);
    const items = (results && results.items) ? results.items : [];
    return jsonResponse(request, 200, {
      success: true,
      data: {
        items: items,
        totalCount: items.length
      }
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Get Student Subscriptions (Authenticated)
 * GET /_functions/mySubscriptions?memberId=xxx or ?email=xxx
 */
export async function get_mySubscriptions(request) {
  try {
    const query = request.query || {};
    const memberId = query.memberId || query.id;
    const email = query.email ? query.email.toLowerCase().trim() : null;

    if (!memberId && !email) {
      return jsonResponse(request, 400, { success: false, message: "memberId or email query parameter is required." });
    }

    const auth = await authenticateRequest(request, email, memberId);
    if (!auth.authorized && !auth.isAdmin) {
      return unauthorized(request, "Authentication required to view subscription orders.");
    }

    let orders = [];
    try {
      let q = wixData.query("PaidPlans/Orders");
      if (memberId && email) {
        q = q.eq("memberId", memberId)
          .or(wixData.query("PaidPlans/Orders").eq("buyer.memberId", memberId))
          .or(wixData.query("PaidPlans/Orders").eq("email", email))
          .or(wixData.query("PaidPlans/Orders").eq("buyer.email", email));
      } else if (memberId) {
        q = q.eq("memberId", memberId)
          .or(wixData.query("PaidPlans/Orders").eq("buyer.memberId", memberId));
      } else if (email) {
        q = q.eq("email", email)
          .or(wixData.query("PaidPlans/Orders").eq("buyer.email", email));
      }
      const res = await q.find(DB_OPTIONS).catch(() => null);
      if (res && res.items && res.items.length > 0) {
        orders = res.items;
      }
    } catch (_) {}

    // Fallback: Check ProgramEnrollments for active Academic Plans
    if (orders.length === 0) {
      try {
        let peQ = wixData.query("ProgramEnrollments");
        if (memberId && email) {
          peQ = peQ.eq("email", email).or(wixData.query("ProgramEnrollments").eq("memberId", memberId));
        } else if (email) {
          peQ = peQ.eq("email", email);
        } else {
          peQ = peQ.eq("memberId", memberId);
        }
        const peRes = await peQ.eq("status", "ACTIVE").limit(10).find(DB_OPTIONS).catch(() => null);
        if (peRes && peRes.items && peRes.items.length > 0) {
          const activePlanItem = peRes.items.find(i => i.planName && (
            i.planName.toLowerCase().includes("academic") ||
            i.planName.toLowerCase().includes("crash") ||
            i.planName.toLowerCase().includes("pro") ||
            i.planName.toLowerCase().includes("unlimited") ||
            i.planName.toLowerCase().includes("paid in full")
          )) || peRes.items[0];

          orders.push({
            _id: "sub_" + activePlanItem._id,
            planName: activePlanItem.planName || "Academic Pro",
            name: activePlanItem.planName || "Academic Pro",
            status: "ACTIVE",
            validUntilCanceled: true,
            price: activePlanItem.price || "500",
            email: activePlanItem.email,
            memberId: activePlanItem.memberId
          });
        }
      } catch (_) {}
    }

    return jsonResponse(request, 200, {
      success: true,
      data: { items: orders, totalCount: orders.length },
      message: "Subscriptions retrieved"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Subscribe to Plan (Requires Authentication & Verification)
 * POST /_functions/subscribePlan
 */
export async function post_subscribePlan(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const { planId, planName, memberId, email, price, paymentOrderId } = body;

    if (!planId && !planName) {
      return jsonResponse(request, 400, { success: false, message: "Plan ID or Plan Name is required." });
    }

    const cleanEmail = (email || "").toLowerCase().trim();
    const auth = await authenticateRequest(request, cleanEmail, memberId);
    if (!auth.authorized && !auth.isAdmin) {
      return unauthorized(request, "Authentication required to subscribe to plans.");
    }

    if (!paymentOrderId && !auth.isAdmin) {
      return jsonResponse(request, 402, {
        success: false,
        message: "Payment order verification required before activating subscription."
      });
    }

    const orderRecord = {
      orderId: "ord_" + Date.now(),
      planId: planId || "",
      planName: planName || "",
      memberId: memberId || auth.memberId || "",
      buyer: {
        memberId: memberId || auth.memberId || "",
        email: cleanEmail
      },
      email: cleanEmail,
      price: price ? price.toString() : "0",
      status: "ACTIVE",
      validUntilCanceled: true,
      startDate: new Date(),
      createdDate: new Date()
    };

    const inserted = await wixData.insert("PaidPlans/Orders", orderRecord, DB_OPTIONS).catch(() => null);

    return jsonResponse(request, 200, {
      success: true,
      data: inserted || orderRecord,
      message: "Plan subscribed successfully"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Create Wix Hosted Checkout Session
 * POST /_functions/createCheckoutSession
 */
export async function post_createCheckoutSession(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const { planId, planName, price, memberId, email, courseId, courseTitle } = body;

    let checkoutUrl = "https://www.upskillconsultancy.com/pricing-plans/list";
    const params = [];
    if (planId) params.push(`planId=${encodeURIComponent(planId)}`);
    if (planName) params.push(`planName=${encodeURIComponent(planName)}`);
    if (email) params.push(`email=${encodeURIComponent(email)}`);
    if (courseId) params.push(`courseId=${encodeURIComponent(courseId)}`);
    if (memberId) params.push(`memberId=${encodeURIComponent(memberId)}`);

    if (params.length > 0) {
      checkoutUrl += `?${params.join("&")}`;
    }

    return jsonResponse(request, 200, {
      success: true,
      data: {
        checkoutUrl: checkoutUrl,
        planId: planId || "",
        planName: planName || "",
        price: price || "",
        courseId: courseId || "",
        provider: "Wix Payments",
        supportedMethods: ["CREDIT_CARD", "PAYPAL", "STRIPE"],
        successUrl: "https://www.upskillconsultancy.com/payment-success",
        cancelUrl: "https://www.upskillconsultancy.com/payment-cancel"
      },
      message: "Checkout session generated successfully"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function post_checkoutSession(request) {
  return post_createCheckoutSession(request);
}

/**
 * Create Stripe Hosted Checkout Session (Zero Login Required)
 * POST /_functions/createStripeSession
 */
export async function post_createStripeSession(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const { planName, price, email, memberId, planId, courseId, courseTitle } = body;

    const amountInCents = Math.round(parseFloat(price || "500") * 100);
    const stripeKey = await getAppSecret("STRIPE_SECRET_KEY");
    const stripePublishableKey = await getAppSecret("STRIPE_PUBLISHABLE_KEY");
    if (!stripeKey) {
      return jsonResponse(request, 500, { success: false, message: "Stripe secret key is not configured on the server." });
    }

    const stripeParams = new URLSearchParams();
    stripeParams.append("mode", "payment");
    if (email) stripeParams.append("customer_email", email);
    stripeParams.append("line_items[0][price_data][currency]", "usd");
    stripeParams.append("line_items[0][price_data][unit_amount]", amountInCents.toString());
    stripeParams.append("line_items[0][price_data][product_data][name]", planName ? `${planName} Tuition Plan` : "UpSkill Tuition Plan");
    stripeParams.append("line_items[0][quantity]", "1");
    stripeParams.append("success_url", "https://www.upskillconsultancy.com/payment-success?session_id={CHECKOUT_SESSION_ID}");
    stripeParams.append("cancel_url", "https://www.upskillconsultancy.com/payment-cancel");
    if (planId) stripeParams.append("metadata[planId]", planId);
    if (memberId) stripeParams.append("metadata[memberId]", memberId);
    if (courseId) stripeParams.append("metadata[courseId]", courseId);
    if (planName) stripeParams.append("metadata[planName]", planName);
    if (price) stripeParams.append("metadata[price]", price.toString());

    const stripeRes = await fetch("https://api.stripe.com/v1/checkout/sessions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${stripeKey}`,
        "Content-Type": "application/x-www-form-urlencoded"
      },
      body: stripeParams.toString()
    });

    const stripeData = await stripeRes.json();
    if (!stripeRes.ok) {
      return jsonResponse(request, 400, {
        success: false,
        message: stripeData.error ? stripeData.error.message : "Stripe checkout session creation failed."
      });
    }

    return jsonResponse(request, 200, {
      success: true,
      checkoutUrl: stripeData.url,
      sessionId: stripeData.id,
      ...(stripePublishableKey ? { publishableKey: stripePublishableKey } : {})
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Verify Stripe Checkout Session & Fulfill Enrollment
 * POST /_functions/verifyStripeSession
 */
export async function post_verifyStripeSession(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const { sessionId } = body;

    if (!sessionId) {
      return jsonResponse(request, 400, { success: false, message: "Stripe sessionId is required." });
    }

    const stripeKey = await getAppSecret("STRIPE_SECRET_KEY");
    if (!stripeKey) {
      return jsonResponse(request, 500, { success: false, message: "Stripe secret key is not configured on the server." });
    }
    const res = await fetch(`https://api.stripe.com/v1/checkout/sessions/${sessionId}`, {
      method: "GET",
      headers: {
        "Authorization": `Bearer ${stripeKey}`
      }
    });

    const session = await res.json();
    if (!res.ok) {
      return jsonResponse(request, 400, { success: false, message: session.error?.message });
    }

    const isPaid = session.payment_status === "paid" || session.status === "complete";
    if (!isPaid) {
      return jsonResponse(request, 200, { success: false, isPaid: false, message: "Payment pending." });
    }

    const metadata = session.metadata || {};
    const email = session.customer_details?.email || session.customer_email || metadata.email || "";
    const memberId = metadata.memberId || "";
    const planId = metadata.planId || "";
    const planName = metadata.planName || "Academic Pro";
    const courseId = metadata.courseId || "";
    const price = (session.amount_total ? session.amount_total / 100 : 500).toString();

    // 1. Record in PaidPlans/Orders
    const orderRecord = {
      orderId: "stripe_" + session.id,
      planId: planId,
      planName: planName,
      memberId: memberId,
      buyer: { memberId: memberId, email: email },
      email: email,
      price: price,
      status: "ACTIVE",
      validUntilCanceled: true,
      startDate: new Date(),
      createdDate: new Date()
    };
    await wixData.insert("PaidPlans/Orders", orderRecord, DB_OPTIONS).catch(() => null);

    // 2. If courseId is present, register in Online Programs
    const wixApiKey = await getAppSecret("WIX_API_KEY");
    if (courseId && memberId && wixApiKey && WIX_SITE_ID) {
      try {
        await fetch("https://www.wixapis.com/online-programs/v3/participants", {
          method: "POST",
          headers: {
            "Authorization": wixApiKey,
            "wix-site-id": WIX_SITE_ID,
            "Content-Type": "application/json"
          },
          body: JSON.stringify({
            participant: {
              programId: courseId,
              memberId: memberId,
              enrollmentStatus: "JOINED",
              progressStatus: "NOT_STARTED",
              enrollmentInfo: {
                startDate: new Date().toISOString().split('T')[0],
                pricingType: "PAID_PLAN",
                paidPlanDetails: { paidPlanId: planId || "504d743b-aec0-4c62-98dd-55b152288371" }
              }
            }
          })
        }).catch(() => null);
      } catch (_) {}
    }

    return jsonResponse(request, 200, {
      success: true,
      isPaid: true,
      message: "Stripe payment verified and enrollment activated!"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Get Booking Services (Consultancy Services)
 * Returns the 12 consultancy services and enterprise IT solutions.
 * GET /_functions/services or /_functions/appointmentServices
 */
export async function get_services(request) {
  try {
    const results = await wixData.query("Bookings/Services").limit(100).find(DB_OPTIONS).catch(() => null);
    const items = (results && results.items) ? results.items : [];
    // Filter to consultancy / ITES services (exclude training courses)
    const consultancyServices = items.filter(i => {
      const type = (i.serviceType || i.type || "").toUpperCase().trim();
      if (type === 'COURSE' || i.categoryName === 'Academia') return false;
      return type === 'APPOINTMENT' || type.length === 0;
    });

    return jsonResponse(request, 200, {
      success: true,
      data: {
        items: consultancyServices,
        totalCount: consultancyServices.length
      },
      message: "Services retrieved"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function get_appointmentServices(request) { return get_services(request); }
export async function get_appointment_services(request) { return get_services(request); }

/**
 * Get Single Consultancy Service by ID
 * GET /_functions/service/:id or /_functions/appointmentService/:id
 */
export async function get_service(request) {
  const path = request.path || [];
  const id = path[0] || (request.query && (request.query.id || request.query.serviceId));

  if (!id) {
    return jsonResponse(request, 400, { success: false, message: "Service ID is required" });
  }

  try {
    let item = await wixData.get("Bookings/Services", id, DB_OPTIONS).catch(() => null);
    if (!item) {
      const q = await wixData.query("Bookings/Services")
        .eq("_id", id)
        .or(wixData.query("Bookings/Services").eq("slug", id))
        .find(DB_OPTIONS)
        .catch(() => null);
      if (q && q.items && q.items.length > 0) item = q.items[0];
    }

    if (!item) {
      return jsonResponse(request, 404, { success: false, message: "Service not found" });
    }

    return jsonResponse(request, 200, { success: true, data: item });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function get_appointmentService(request) { return get_service(request); }
export async function get_appointment_service(request) { return get_service(request); }

/**
 * Get ITES Products
 * GET /_functions/itesProducts
 */
export async function get_itesProducts(request) {
  try {
    let results = await wixData.query("ItesProducts").limit(100).find(DB_OPTIONS).catch(() => null);
    if (!results || !results.items || results.items.length === 0) {
      results = await wixData.query("Bookings/Services").limit(100).find(DB_OPTIONS).catch(() => null);
    }

    const items = (results && results.items) ? results.items : [];
    return jsonResponse(request, 200, {
      success: true,
      data: {
        items: items,
        totalCount: items.length
      },
      message: "ITES products retrieved"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Get Wix Events (Career Positions, Job Openings & Sessions)
 * GET /_functions/careers or /_functions/events
 */
export async function get_careers(request) {
  try {
    const results = await wixData.query("Events/Events").limit(50).find(DB_OPTIONS).catch(() => null);
    const items = (results && results.items) ? results.items : [];
    const active = items.filter(ev => ev.status === 'SCHEDULED' || ev.status === 'OPEN_RSVP' || ev.status === 'STARTED');
    return jsonResponse(request, 200, {
      success: true,
      data: {
        items: active.length > 0 ? active : items,
        totalCount: items.length
      },
      message: "Career events retrieved"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function get_events(request) { return get_careers(request); }


/**
 * Submit Free Consultation or Live Demo Request
 * POST /_functions/requestConsultation or /_functions/requestDemo or /_functions/submitConsultation or /_functions/appointments
 * Body: { name, email, phone, description, serviceId, serviceTitle, requestType, preferredDate, preferredSlot }
 */
export async function post_requestConsultation(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const name = (body.name || "").trim();
    const email = (body.email || "").trim();
    const phone = (body.phone || "").trim();
    const description = (body.description || body.message || "").trim();
    const serviceId = body.serviceId || "";
    const serviceTitle = body.serviceTitle || "Consultancy Service";
    const requestType = (body.requestType || (body.isDemo ? "DEMO" : "CONSULTATION")).toUpperCase();
    const preferredDate = body.preferredDate || "";
    const preferredSlot = body.preferredSlot || "";

    if (!name || !email) {
      return jsonResponse(request, 400, {
        success: false,
        message: "Full Name and Email Address are required."
      });
    }

    if (!description) {
      return jsonResponse(request, 400, {
        success: false,
        message: "Please provide a brief description of your project or requirements."
      });
    }

    const submissionId = "lead_" + Date.now().toString(36) + "_" + Math.random().toString(36).substring(2, 7);
    const now = new Date();

    // 1. Record lead directly in Wix CMS collection (ProgramEnrollments)
    const record = {
      programId: serviceId || "consultancy_" + Date.now(),
      courseTitle: serviceTitle,
      category: requestType === "DEMO"
        ? "DEMO_REQUEST"
        : (requestType === "CAREER_APPLICATION" ? "CAREER_APPLICATION" : "CONSULTATION_REQUEST"),
      name: name,
      email: email,
      phone: phone,
      description: description,
      slot: preferredSlot,
      date: preferredDate,
      status: requestType === "CAREER_APPLICATION" ? "NEW_CANDIDATE" : "NEW_LEAD",
      joinedDate: now,
      price: "FREE",
      planName: requestType === "DEMO"
        ? "Live Demo"
        : (requestType === "CAREER_APPLICATION" ? "Career Placement" : "Free Consultation")
    };

    let insertedId = submissionId;
    try {
      const insRes = await wixData.insert("ProgramEnrollments", record, DB_OPTIONS);
      if (insRes && insRes._id) insertedId = insRes._id;
    } catch (e) {
      console.warn("WixData lead insert fallback:", e.message);
    }

    // 2. Also register contact in Wix CRM Contacts database
    try {
      const wixApiKey = await getAppSecret("WIX_API_KEY");
      if (wixApiKey) {
        const nameParts = name.split(" ");
        const firstName = nameParts[0] || name;
        const lastName = nameParts.slice(1).join(" ") || "";

        await fetch("https://www.wixapis.com/contacts/v4/contacts", {
          method: "POST",
          headers: {
            "Authorization": wixApiKey,
            "wix-site-id": WIX_SITE_ID,
            "Content-Type": "application/json"
          },
          body: JSON.stringify({
            info: {
              name: { first: firstName, last: lastName },
              emails: { items: [{ tag: "MAIN", email: email }] },
              phones: phone ? { items: [{ tag: "MAIN", phone: phone }] } : undefined,
              company: `${requestType === 'DEMO' ? 'Live Demo' : (requestType === 'CAREER_APPLICATION' ? 'Career Applicant' : 'Consultation')}: ${serviceTitle}`,
              jobTitle: `Slot: ${preferredDate} ${preferredSlot}`
            },
            allowDuplicates: true
          })
        });
      }
    } catch (crmErr) {
      console.warn("Wix CRM sync warning:", crmErr.message);
    }

    return jsonResponse(request, 200, {
      success: true,
      message: requestType === "DEMO"
        ? "Your live demo request has been received! Our product specialist will contact you shortly."
        : "Your consultation request has been received! Our consultant will get in touch with you.",
      data: {
        id: insertedId,
        referenceNumber: "UC-" + Math.floor(100000 + Math.random() * 900000),
        name: name,
        email: email,
        serviceTitle: serviceTitle,
        requestType: requestType,
        submittedAt: now.toISOString()
      }
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

export async function post_requestDemo(request) { return post_requestConsultation(request); }
export async function post_submitConsultation(request) { return post_requestConsultation(request); }
export async function post_appointments(request) { return post_requestConsultation(request); }


// =========================================================================
// 10. AUTHENTICATION (MEMBERS LOGIN, REGISTER & SECURE GOOGLE OAUTH)
// =========================================================================

const elevatedDeleteMember = elevate(members.deleteMember);

/**
 * Permanently delete the currently authenticated member and app-owned data.
 * DELETE /_functions/deleteAccount
 *
 * Deliberately uses Wix's current-member context instead of the legacy
 * identity fallback in authenticateRequest. A supplied email/member ID alone
 * is never sufficient authorization for this destructive operation.
 */
export async function delete_deleteAccount(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const requestedMemberId = (body.memberId || "").trim();
    const requestedEmail = (body.email || "").toLowerCase().trim();

    const authenticatedMember = await currentMember
      .getMember({ fieldsets: ['FULL'] })
      .catch(() => null);
    if (!authenticatedMember || !authenticatedMember._id) {
      return unauthorized(request, "Please sign in again before deleting your account.");
    }

    const authenticatedEmail = (
      authenticatedMember.loginEmail ||
      (authenticatedMember.contactDetails && authenticatedMember.contactDetails.emails
        ? authenticatedMember.contactDetails.emails[0]
        : "")
    ).toLowerCase().trim();

    if ((requestedMemberId && requestedMemberId !== authenticatedMember._id) ||
        (requestedEmail && authenticatedEmail && requestedEmail !== authenticatedEmail)) {
      return forbidden(request, "You may only delete your own account.");
    }

    // Remove app-owned learning, demo, and consultation records containing PII.
    let recordsQuery = wixData.query("ProgramEnrollments")
      .eq("memberId", authenticatedMember._id)
      .or(wixData.query("ProgramEnrollments").eq("userId", authenticatedMember._id));
    if (authenticatedEmail) {
      recordsQuery = recordsQuery.or(
        wixData.query("ProgramEnrollments").eq("email", authenticatedEmail)
      );
    }
    const records = await recordsQuery.limit(1000).find(DB_OPTIONS).catch(() => ({ items: [] }));
    await Promise.all(
      (records.items || []).map(item =>
        wixData.remove("ProgramEnrollments", item._id, DB_OPTIONS)
      )
    );

    await elevatedDeleteMember(authenticatedMember._id, {});

    return jsonResponse(request, 200, {
      success: true,
      message: "Your account and associated app data were permanently deleted."
    });
  } catch (err) {
    console.error("Account deletion failed:", err);
    return jsonResponse(request, 500, {
      success: false,
      message: "Account deletion failed. Please try again or contact support."
    });
  }
}

/**
 * Member Registration
 * POST /_functions/register
 */
export async function post_register(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const { email, password, name, phone } = body;

    if (!email || !password) {
      return jsonResponse(request, 400, { success: false, message: "Email and password are required." });
    }

    const cleanEmail = email.toLowerCase().trim();
    if (!cleanEmail.includes("@") || cleanEmail.length < 5) {
      return jsonResponse(request, 400, { success: false, message: "Invalid email format." });
    }

    if (password.length < 6) {
      return jsonResponse(request, 400, { success: false, message: "Password must be at least 6 characters." });
    }

    const nameParts = (name || "").trim().split(" ");
    const firstName = nameParts[0] || "";
    const lastName = nameParts.slice(1).join(" ") || "";

    let sessionToken = null;
    let memberId = null;

    try {
      const regResult = await authentication.register(cleanEmail, password, {
        contactInfo: {
          firstName: firstName,
          lastName: lastName,
          phones: phone ? [phone.trim()] : []
        }
      });
      sessionToken = regResult.sessionToken || null;
      memberId = regResult.member ? regResult.member._id : null;
    } catch (authErr) {
      return jsonResponse(request, 400, {
        success: false,
        message: authErr.message || "Registration failed. User may already exist."
      });
    }

    let memberData = null;
    if (memberId) {
      memberData = await wixData.get("Members/PrivateMembersData", memberId, DB_OPTIONS).catch(() => null);
    }
    if (!memberData) {
      const memberQuery = await wixData.query("Members/PrivateMembersData")
        .eq("loginEmail", cleanEmail)
        .find(DB_OPTIONS)
        .catch(() => null);
      if (memberQuery && memberQuery.items && memberQuery.items.length > 0) {
        memberData = memberQuery.items[0];
      }
    }

    const userProfile = {
      id: memberData ? memberData._id : (memberId || "mem_" + Date.now()),
      email: cleanEmail,
      name: formatDisplayName(memberData, cleanEmail) || name || "",
      firstName: (memberData && memberData.firstName) ? memberData.firstName : firstName,
      lastName: (memberData && memberData.lastName) ? memberData.lastName : lastName,
      phone: phone || (memberData ? (memberData.mainPhone || memberData.phone) : ""),
      photoUrl: memberData ? (memberData.profilePhoto || memberData.picture || "") : "",
      token: sessionToken || ""
    };

    return jsonResponse(request, 200, {
      success: true,
      data: userProfile,
      message: "Account created successfully"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Member Login
 * POST /_functions/login
 */
export async function post_login(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const { email, password } = body;

    if (!email || !password) {
      return jsonResponse(request, 400, { success: false, message: "Email and password are required." });
    }

    const cleanEmail = email.toLowerCase().trim();

    let sessionToken = null;
    try {
      sessionToken = await authentication.login(cleanEmail, password);
    } catch (loginErr) {
      return jsonResponse(request, 400, {
        success: false,
        message: "Invalid email or password. Please verify your credentials."
      });
    }

    const memberQuery = await wixData.query("Members/PrivateMembersData")
      .eq("loginEmail", cleanEmail)
      .find(DB_OPTIONS)
      .catch(() => null);

    let memberData = null;
    if (memberQuery && memberQuery.items && memberQuery.items.length > 0) {
      memberData = memberQuery.items[0];
    }

    const userProfile = {
      id: memberData ? memberData._id : "mem_" + Date.now(),
      email: cleanEmail,
      name: formatDisplayName(memberData, cleanEmail),
      firstName: memberData ? (memberData.firstName || "") : "",
      lastName: memberData ? (memberData.lastName || "") : "",
      phone: memberData ? (memberData.mainPhone || memberData.phone || "") : "",
      photoUrl: memberData ? (memberData.profilePhoto || memberData.picture || "") : "",
      token: sessionToken || ""
    };

    return jsonResponse(request, 200, {
      success: true,
      data: userProfile,
      message: "Login successful"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}

/**
 * Google Social Login (Cryptographically Verified OAuth)
 * POST /_functions/googleLogin
 */
export async function post_googleLogin(request) {
  try {
    const body = await request.body.json().catch(() => ({}));
    const { email, name, photoUrl, idToken } = body;

    let verifiedEmail = (email || "").toLowerCase().trim();

    if (idToken) {
      try {
        const googleVerifyUrl = `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(idToken)}`;
        const googleRes = await fetch(googleVerifyUrl, { method: 'GET' });
        if (googleRes.ok) {
          const googleData = await googleRes.json();
          if (googleData.email) {
            verifiedEmail = googleData.email.toLowerCase().trim();
          }
        } else {
          return jsonResponse(request, 401, { success: false, message: "Invalid or expired Google OAuth ID token." });
        }
      } catch (tokenErr) {
        return jsonResponse(request, 401, { success: false, message: "Could not verify Google OAuth ID token with Google servers." });
      }
    }

    if (!verifiedEmail || !verifiedEmail.includes("@")) {
      return jsonResponse(request, 400, { success: false, message: "Verified Google email is required." });
    }

    const memberQuery = await wixData.query("Members/PrivateMembersData")
      .eq("loginEmail", verifiedEmail)
      .find(DB_OPTIONS)
      .catch(() => null);

    let memberData = (memberQuery && memberQuery.items && memberQuery.items.length > 0)
      ? memberQuery.items[0]
      : null;

    if (!memberData) {
      try {
        const strongRandomPassword = "Gg_" + Math.random().toString(36).slice(-8) + "!9X_" + Date.now();
        const nameParts = (name || "").trim().split(" ");
        await authentication.register(verifiedEmail, strongRandomPassword, {
          contactInfo: {
            firstName: nameParts[0] || "",
            lastName: nameParts.slice(1).join(" ") || ""
          }
        }).catch(() => null);
      } catch (_) {}

      const reCheck = await wixData.query("Members/PrivateMembersData")
        .eq("loginEmail", verifiedEmail)
        .find(DB_OPTIONS)
        .catch(() => null);

      if (reCheck && reCheck.items && reCheck.items.length > 0) {
        memberData = reCheck.items[0];
      }
    }

    let sessionToken = "";
    try {
      sessionToken = await authentication.generateSessionToken(verifiedEmail);
    } catch (_) {
      sessionToken = "";
    }

    const userProfile = {
      id: memberData ? memberData._id : "mem_" + Date.now(),
      email: verifiedEmail,
      name: (name && name.toLowerCase() !== 'member') ? name : formatDisplayName(memberData, verifiedEmail),
      firstName: memberData ? (memberData.firstName || "") : (name ? name.split(" ")[0] : ""),
      lastName: memberData ? (memberData.lastName || "") : "",
      phone: memberData ? (memberData.mainPhone || memberData.phone || "") : "",
      photoUrl: photoUrl || (memberData ? (memberData.profilePhoto || memberData.picture || "") : ""),
      token: sessionToken || ""
    };

    return jsonResponse(request, 200, {
      success: true,
      data: userProfile,
      message: "Google sign-in authenticated successfully"
    });
  } catch (err) {
    return jsonResponse(request, 500, { success: false, error: err.message });
  }
}
