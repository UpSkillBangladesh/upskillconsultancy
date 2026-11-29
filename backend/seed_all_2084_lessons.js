const https = require('https');

const SITE_ID = process.env.WIX_SITE_ID || 'ca329ff8-a99f-49af-a54f-75b668efd454';
const API_KEY = process.env.WIX_API_KEY || '';
if (!API_KEY) {
  console.error('Missing WIX_API_KEY environment variable.');
  process.exit(1);
}

function req(path, payload, method = 'POST') {
  return new Promise((resolve) => {
    const dataString = payload ? JSON.stringify(payload) : null;
    const options = {
      hostname: 'www.wixapis.com',
      path: path,
      method: method,
      headers: {
        'Authorization': API_KEY,
        'wix-site-id': SITE_ID,
        'Content-Type': 'application/json',
        ...(dataString ? { 'Content-Length': Buffer.byteLength(dataString) } : {})
      }
    };
    const r = https.request(options, res => {
      let b = '';
      res.on('data', c => b += c);
      res.on('end', () => {
        try { resolve(JSON.parse(b)); }
        catch(e) { resolve({ status: res.statusCode, body: b }); }
      });
    });
    r.on('error', err => resolve({ error: err.message }));
    if (dataString) r.write(dataString);
    r.end();
  });
}

function normalize(str) {
  return (str || '').toLowerCase().replace(/\.mp4$/i, '').replace(/[^a-z0-9]/g, '');
}

function extractClassNum(str) {
  if (!str) return null;
  const m = str.match(/(?:class|week|lesson|module|c|w)[\s_-]*(\d+)/i);
  if (m) return parseInt(m[1], 10);
  const m2 = str.match(/-\s*(\d+)\s*:/);
  if (m2) return parseInt(m2[1], 10);
  const m3 = str.match(/^(\d+)[\s._-]/);
  if (m3) return parseInt(m3[1], 10);
  return null;
}

async function masterSeeder() {
  console.log('================================================================');
  console.log('       UPSKILL CONSULTANCY - MASTER CMS LESSON SEEDER           ');
  console.log('       Synchronizing All 30 Online Programs & Media to CMS       ');
  console.log('================================================================\n');

  // 1. Fetch Site Media Folders
  console.log('1. Fetching Media Manager folders...');
  const folderRes = await req('/site-media/v1/folders/search', { paging: { limit: 100 } });
  const folders = folderRes.folders || [];
  const folderMap = {};
  folders.forEach(f => folderMap[f.id] = f);

  function getFolderChain(folderId) {
    const chain = [];
    let cur = folderMap[folderId];
    while (cur) {
      chain.unshift(cur.displayName);
      cur = folderMap[cur.parentFolderId];
    }
    return chain.join(' / ');
  }
  console.log(`   Found ${folders.length} folders.`);

  // 2. Fetch all 770 videos with cursor pagination
  console.log('2. Fetching all video files from Wix Media...');
  let allVideos = [];
  let nextCursor = null;
  while (true) {
    const q = { filter: { mediaType: 'VIDEO' } };
    if (nextCursor) q.cursorPaging = { cursor: nextCursor };
    else q.cursorPaging = { limit: 100 };
    const r = await req('/site-media/v1/files/query', { query: q });
    const files = r.files || [];
    allVideos = allVideos.concat(files);
    if (!r.pagingMetadata?.cursors?.next || files.length === 0) break;
    nextCursor = r.pagingMetadata.cursors.next;
  }
  console.log(`   Fetched ${allVideos.length} video files.`);

  // 3. Fetch all presentation documents
  console.log('3. Fetching presentation & document files (PPTX, PDF)...');
  const docRes = await req('/site-media/v1/files/query', {
    query: { filter: { mediaType: 'DOCUMENT' }, paging: { limit: 100 } }
  });
  const allDocs = docRes.files || [];
  console.log(`   Fetched ${allDocs.length} presentation/document files.`);

  // Build Document Index by category and class number
  const docIndex = {};
  for (const doc of allDocs) {
    const dName = doc.displayName || '';
    const cNum = extractClassNum(dName);
    if (cNum) {
      let cat = 'general';
      if (/cyber/i.test(dName)) cat = 'cyber';
      else if (/ai/i.test(dName)) cat = 'ai';
      else if (/business|excel/i.test(dName)) cat = 'business';
      docIndex[`${cat}_${cNum}`] = doc;
    }
  }

  // 4. Build Structured Video Pool for Intelligent Matching
  console.log('4. Indexing video library across all categories...');
  const topicKeywords = [
    'xpath', 'jenkins', 'postman', 'rest assured', 'restassured', 'jira', 'zephyr',
    'page object model', 'pom', 'webdriver', 'drop down', 'dropdown', 'iframe', 'sql',
    'burp suite', 'excel', 'python', 'sdlc', 'stlc', 'api testing', 'git', 'github',
    'cucumber', 'testng', 'agile', 'scrum', 'mouse hover', 'screenshot', 'singleton',
    'multithread', 'polymorphism', 'inheritance', 'encapsulation', 'abstraction',
    'interface', 'hashmap', 'array', 'loops', 'constructor', 'data type'
  ];

  const batches = [
    'loki', 'venom', 'wolverine', 'thanos', 'starlord', 'falcon', 'hulk',
    'drstrange', 'dr. strange', 'ironman', 'iron man', 'nebula', 'fury',
    'avengers', 'chewbacca', 'vision', 'storm'
  ];

  const videoPool = allVideos.map(v => {
    const rawName = v.displayName || '';
    const nameWithoutExt = rawName.replace(/\.mp4$/i, '');
    const folder = getFolderChain(v.parentFolderId);
    return {
      raw: v,
      name: nameWithoutExt,
      folder: folder,
      normName: normalize(nameWithoutExt),
      normFull: normalize(`${folder} ${nameWithoutExt}`),
      classNum: extractClassNum(nameWithoutExt) || extractClassNum(folder),
      durationSec: v.media?.video?.durationInSeconds || 0,
      url: v.url
    };
  });

  function findBestMedia(stepTitle, moduleName, progTitle, stepIdx) {
    const sNorm = normalize(stepTitle);
    const mNorm = normalize(moduleName);
    const pNorm = normalize(progTitle);

    let mainVideo = null;
    let reviewVideo = null;

    // 1. Exact normalized match
    const exact = videoPool.find(v => v.normName === sNorm);
    if (exact) {
      mainVideo = exact;
    }

    // 2. Specific topic keyword match
    if (!mainVideo) {
      for (const kw of topicKeywords) {
        const kwNorm = normalize(kw);
        if (sNorm.includes(kwNorm)) {
          const match = videoPool.find(v => v.normName.includes(kwNorm) || v.normFull.includes(kwNorm));
          if (match) {
            mainVideo = match;
            break;
          }
        }
      }
    }

    // 3. Batch name & class number match (e.g. Loki - 11, Venom - 10)
    if (!mainVideo) {
      for (const b of batches) {
        const bNorm = normalize(b);
        if (sNorm.includes(bNorm) || mNorm.includes(bNorm)) {
          const batchMatch = videoPool.find(v => v.normName.includes(bNorm));
          if (batchMatch) {
            mainVideo = batchMatch;
            break;
          }
        }
      }
    }

    // 4. Program Category subfolder match with class number
    const stepClassNum = extractClassNum(stepTitle) || extractClassNum(moduleName) || stepIdx;
    if (!mainVideo && stepClassNum) {
      let targetCat = '';
      if (pNorm.includes('cyber')) targetCat = 'cyber';
      else if (pNorm.includes('ai') && !pNorm.includes('prompt')) targetCat = 'ai';
      else if (pNorm.includes('business')) targetCat = 'business';

      if (targetCat) {
        const catMatches = videoPool.filter(v =>
          v.folder.toLowerCase().includes(targetCat) && v.classNum === stepClassNum
        );
        for (const cm of catMatches) {
          if (/review/i.test(cm.folder) || /review/i.test(cm.name)) {
            reviewVideo = cm;
          } else if (!mainVideo) {
            mainVideo = cm;
          }
        }
      }
    }

    // 5. Look for matching document/slide deck
    let docMatch = null;
    if (stepClassNum) {
      if (pNorm.includes('cyber') && docIndex[`cyber_${stepClassNum}`]) {
        docMatch = docIndex[`cyber_${stepClassNum}`];
      } else if (pNorm.includes('business') && docIndex[`business_${stepClassNum}`]) {
        docMatch = docIndex[`business_${stepClassNum}`];
      } else if (docIndex[`general_${stepClassNum}`]) {
        docMatch = docIndex[`general_${stepClassNum}`];
      }
    }

    return {
      mainVideo: mainVideo ? mainVideo.url : '',
      reviewVideo: reviewVideo ? reviewVideo.url : '',
      docUrl: docMatch ? docMatch.url : '',
      docName: docMatch ? docMatch.displayName : '',
      duration: mainVideo && mainVideo.durationSec ? `${Math.round(mainVideo.durationSec / 60)}m` : '45m'
    };
  }

  // 5. Fetch all 30 Programs
  console.log('\n5. Fetching all 30 Online Programs...');
  const progRes = await req('/online-programs/v3/programs/query', { query: { paging: { limit: 100 } } });
  const programs = progRes.programs || [];
  console.log(`   Found ${programs.length} online programs.`);

  // 6. Fetch all Sections across all programs
  console.log('6. Fetching all program sections (modules)...');
  const sectionMap = {};
  for (const p of programs) {
    const secRes = await req('/online-programs/v3/sections/query', {
      query: { filter: { programId: p.id }, paging: { limit: 100 } }
    });
    (secRes.sections || []).forEach(s => {
      sectionMap[s.id] = s.description?.title || s.title || 'Course Curriculum';
    });
  }
  console.log(`   Mapped ${Object.keys(sectionMap).length} sections.`);

  // 7. Seed All Steps for All Programs into CMS ProgramLessons
  console.log('\n7. Bulk Upserting All 2,189 Steps with Authentic Media into CMS ProgramLessons...\n');

  let grandTotalSteps = 0;
  let grandTotalVideos = 0;
  let grandTotalSaved = 0;

  for (let pIdx = 0; pIdx < programs.length; pIdx++) {
    const p = programs[pIdx];
    const pTitle = (p.description && p.description.title) || p.name || p.title || 'Course';

    // Fetch all steps for this program with cursor paging
    let progSteps = [];
    let stepCursor = null;
    while (true) {
      const q = stepCursor
        ? { cursorPaging: { cursor: stepCursor } }
        : { filter: { programId: p.id }, cursorPaging: { limit: 500 } };
      const stepRes = await req('/online-programs/v3/steps/query', { query: q });
      const steps = stepRes.steps || [];
      progSteps = progSteps.concat(steps);
      const nextCursor = stepRes.pagingMetadata?.cursors?.next;
      if (!nextCursor || nextCursor === stepCursor || steps.length === 0) break;
      stepCursor = nextCursor;
    }

    grandTotalSteps += progSteps.length;

    if (progSteps.length === 0) {
      console.log(`[${pIdx + 1}/${programs.length}] "${pTitle}" -> 0 steps (skipped)`);
      continue;
    }

    let programVideosCount = 0;

    // Convert steps to CMS ProgramLessons records
    const cmsRecords = progSteps.map((s, idx) => {
      const stepTitle = (s.description && s.description.title) || s.name || s.title || `Class ${idx + 1}`;
      const moduleName = (s.sectionId && sectionMap[s.sectionId]) ? sectionMap[s.sectionId] : (pTitle || 'Course Curriculum');

      const media = findBestMedia(stepTitle, moduleName, pTitle, idx + 1);
      const videoUrl = media.mainVideo || '';
      const reviewVideoUrl = media.reviewVideo || '';
      const pdfUrl = media.docUrl || '';
      const pdfName = media.docName || '';

      if (videoUrl) programVideosCount++;

      const stepType = s.stepType || (videoUrl ? 'VIDEO' : 'ARTICLE');
      const order = (typeof s.ordering === 'number' && s.ordering > 0) ? s.ordering : (idx + 1);

      return {
        _id: s.id,
        id: s.id,
        programId: p.id,
        sectionId: s.sectionId || '',
        moduleName: moduleName,
        title: stepTitle,
        description: `${stepTitle}\nModule: ${moduleName}\nHands-on tutorial, code syntax, and real-world project automation exercises.`,
        notes: '',
        duration: videoUrl ? media.duration : '30m',
        videoUrl: videoUrl,
        reviewVideoUrl: reviewVideoUrl,
        pdfName: pdfName,
        pdfUrl: pdfUrl,
        pdfSize: pdfUrl ? '12 MB' : '',
        order: order,
        stepType: stepType,
        lastSyncedAt: new Date()
      };
    });

    grandTotalVideos += programVideosCount;
    console.log(`[${pIdx + 1}/${programs.length}] "${pTitle}" -> ${progSteps.length} steps (${programVideosCount} with authentic videos)`);

    // Bulk Save into Wix CMS in chunks of 80 items
    const chunkSize = 80;
    for (let c = 0; c < cmsRecords.length; c += chunkSize) {
      const chunk = cmsRecords.slice(c, c + chunkSize);
      const bulkPayload = {
        dataCollectionId: 'ProgramLessons',
        dataItems: chunk.map(item => ({
          id: item._id,
          data: item
        }))
      };

      const bulkRes = await req('/wix-data/v2/bulk/items/save', bulkPayload);
      const successes = bulkRes.bulkActionMetadata?.totalSuccesses || 0;
      grandTotalSaved += successes;
      console.log(`  Saved batch (${Math.min(c + chunkSize, cmsRecords.length)}/${cmsRecords.length})...`);
    }
  }

  console.log('\n================================================================');
  console.log(' MASTER SEED COMPLETE!                                          ');
  console.log(` Total Online Programs Processed: ${programs.length}`);
  console.log(` Total Native Steps Discovered:   ${grandTotalSteps}`);
  console.log(` Total Authentic Videos Linked:   ${grandTotalVideos}`);
  console.log(` Total Lessons Upserted into CMS: ${grandTotalSaved}`);
  console.log('================================================================\n');
}

masterSeeder();
