const admin = require('firebase-admin');
const { GoogleGenerativeAI } = require('@google/generative-ai');
const { defineSecret } = require('firebase-functions/params');
const { HttpsError, onCall } = require('firebase-functions/v2/https');
const { logger, setGlobalOptions } = require('firebase-functions/v2');

admin.initializeApp();

setGlobalOptions({ region: 'asia-south1', maxInstances: 30, invoker: 'public' });

const GEMINI_API_KEY = defineSecret('GEMINI_API_KEY');

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;

function getRtdb() {
  return admin.database();
}

const ALERT_TYPES = new Set(['Fire', 'Medical', 'Security', 'Maintenance', 'Other']);
const ALERT_LABELS = new Set(['Critical', 'High', 'Medium', 'Low', 'Minimal']);

function parseNumber(value, fieldName) {
  const num = Number(value);
  if (!Number.isFinite(num)) {
    throw new HttpsError('invalid-argument', `Invalid ${fieldName}.`);
  }
  return num;
}

function sanitizeType(type) {
  if (typeof type !== 'string') return 'Other';
  const normalized = type.trim();
  if (ALERT_TYPES.has(normalized)) return normalized;
  return 'Other';
}

function scoreToLabel(score) {
  if (score >= 9) return 'Critical';
  if (score >= 7) return 'High';
  if (score >= 5) return 'Medium';
  if (score >= 3) return 'Low';
  return 'Minimal';
}

function clampThreatScore(score) {
  const rounded = Math.round(Number(score));
  if (!Number.isFinite(rounded)) return 1;
  return Math.min(10, Math.max(1, rounded));
}

function haversineDistanceMeters(lat1, lng1, lat2, lng2) {
  const toRad = (v) => (v * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);

  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) *
      Math.cos(toRad(lat2)) *
      Math.sin(dLng / 2) *
      Math.sin(dLng / 2);

  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  const earthRadiusMeters = 6371000;
  return earthRadiusMeters * c;
}

function buildGeminiPrompt(voiceText) {
  return `You are an emergency response AI for a hospitality venue.
Analyze the guest emergency report and extract:
1. room: room number or area (eg: 303, Lobby, Pool)
2. floor: floor number (eg: 3, Ground, Rooftop)
3. type: exactly one of Fire/Medical/Security/Maintenance/Other
4. threatScore: integer 1-10
   9-10: immediate life threat (fire, cardiac arrest, armed person)
   7-8: serious (fight, gas smell, unconscious person)
   5-6: moderate (fall, feeling unwell, locked out)
   3-4: low risk (noise complaint, minor issue)
   1-2: no risk (lost item, general request)
5. threatLabel: exactly one of Critical/High/Medium/Low/Minimal
6. suggestedAction: what staff should do immediately
7. guestSpeech: original text as-is
Important:
- If the guest explicitly mentions a room number, always extract it exactly.
- If the guest explicitly mentions a floor, always extract it exactly.
- Prefer concrete values from the text over guesses.
Respond ONLY in JSON. No explanation. No extra text.

Guest speech: ${voiceText}`;
}

function extractRoomFromText(voiceText) {
  const text = String(voiceText || '');
  const explicitRoomMatch = text.match(
    /\broom\s*(?:no\.?|number|#)?\s*([A-Za-z]?\d{1,5}[A-Za-z]?)\b/i
  );
  if (explicitRoomMatch) return explicitRoomMatch[1].trim();

  const suiteMatch = text.match(
    /\b(?:suite|villa|apt|apartment)\s*(?:no\.?|number|#)?\s*([A-Za-z]?\d{1,5}[A-Za-z]?)\b/i
  );
  if (suiteMatch) return suiteMatch[1].trim();

  const trailingRoomNumberMatch = text.match(/\b(?:in|at|from)\s+room\s+([A-Za-z]?\d{1,5}[A-Za-z]?)\b/i);
  if (trailingRoomNumberMatch) return trailingRoomNumberMatch[1].trim();

  const stayInNumberMatch = text.match(/\b(?:stay|staying|live|living)\s+(?:in|at)\s+([A-Za-z]?\d{1,5}[A-Za-z]?)\b/i);
  if (stayInNumberMatch) return stayInNumberMatch[1].trim();

  return 'Unknown';
}

function inferFloorFromRoom(room) {
  const match = String(room || '').trim().match(/^\d{3,5}$/);
  if (!match) return 'Unknown';

  const raw = match[0];
  // 302 -> 3, 1205 -> 12
  const floorDigits = raw.slice(0, raw.length - 2);
  if (!floorDigits) return 'Unknown';

  const parsed = Number(floorDigits);
  if (!Number.isFinite(parsed) || parsed <= 0) return 'Unknown';
  return String(parsed);
}

function extractFloorFromText(voiceText, roomHint = 'Unknown') {
  const text = String(voiceText || '');
  const floorMatch = text.match(/\b(?:floor|fl)\s*([A-Za-z0-9-]+)/i);
  if (floorMatch) return floorMatch[1].trim();

  if (/ground floor|g\s*floor/i.test(text)) return 'Ground';
  if (/first floor|1st floor/i.test(text)) return '1';
  if (/second floor|2nd floor/i.test(text)) return '2';
  if (/third floor|3rd floor/i.test(text)) return '3';

  const inferredFloor = inferFloorFromRoom(roomHint);
  if (inferredFloor !== 'Unknown') return inferredFloor;

  return 'Unknown';
}

function parseGeminiJson(rawText) {
  const text = (rawText || '').trim();
  const cleanedText = text
    .replace(/^```json\s*/i, '')
    .replace(/^```\s*/i, '')
    .replace(/\s*```$/i, '');
  const jsonMatch = cleanedText.match(/\{[\s\S]*\}/);
  if (!jsonMatch) {
    throw new Error('Gemini response did not include JSON.');
  }
  return JSON.parse(jsonMatch[0]);
}

function fallbackEmergencyAnalysis(voiceText) {
  const normalized = voiceText.toLowerCase();
  const room = extractRoomFromText(voiceText);
  const floor = extractFloorFromText(voiceText, room);
  let type = 'Other';
  let threatScore = 5;
  let threatLabel = 'Medium';
  let suggestedAction = 'Dispatch nearest available staff immediately and assess scene safety.';

  if (/fire|smoke|burn|flame/.test(normalized)) {
    type = 'Fire';
    threatScore = 10;
    threatLabel = 'Critical';
    suggestedAction = 'Evacuate the area, call emergency services, and dispatch fire response immediately.';
  } else if (/blood|injury|hurt|unconscious|breath|chest pain|cardiac|medical|sick/.test(normalized)) {
    type = 'Medical';
    threatScore = 8;
    threatLabel = 'High';
    suggestedAction = 'Send medical staff immediately and assess the guest condition.';
  } else if (/fight|attack|threat|weapon|knife|gun|security|theft|intruder/.test(normalized)) {
    type = 'Security';
    threatScore = 9;
    threatLabel = 'Critical';
    suggestedAction = 'Send security immediately and secure the area.';
  }

  return {
    room,
    floor,
    type,
    threatScore,
    threatLabel,
    suggestedAction,
    guestSpeech: voiceText,
  };
}

async function analyzeVoiceWithGemini(voiceText, apiKey) {
  const genAI = new GoogleGenerativeAI(apiKey);
  const model = genAI.getGenerativeModel({ model: 'gemini-1.5-flash' });

  const response = await model.generateContent(buildGeminiPrompt(voiceText));
  const modelText = response.response.text();
  let data;

  try {
    data = parseGeminiJson(modelText);
  } catch (error) {
    logger.warn('Gemini response was not valid JSON, using fallback analysis.', {
      error: error?.message || String(error),
      modelText,
    });
    return fallbackEmergencyAnalysis(voiceText);
  }

  const threatScore = clampThreatScore(data.threatScore);
  const normalizedType = sanitizeType(data.type);
  const parsedRoom = extractRoomFromText(voiceText);
  const modelRoom = typeof data.room === 'string' ? data.room.trim() : '';
  const resolvedRoom = parsedRoom !== 'Unknown'
    ? parsedRoom
    : modelRoom && modelRoom.toLowerCase() !== 'unknown'
      ? modelRoom
      : 'Unknown';

  const parsedFloor = extractFloorFromText(voiceText, resolvedRoom);
  const modelFloor = typeof data.floor === 'string' ? data.floor.trim() : '';
  const resolvedFloor = parsedFloor !== 'Unknown'
    ? parsedFloor
    : modelFloor && modelFloor.toLowerCase() !== 'unknown'
      ? modelFloor
      : 'Unknown';

  return {
    room: resolvedRoom,
    floor: resolvedFloor,
    type: normalizedType,
    threatScore,
    threatLabel:
      typeof data.threatLabel === 'string' && ALERT_LABELS.has(data.threatLabel.trim())
        ? data.threatLabel.trim()
        : scoreToLabel(threatScore),
    suggestedAction:
      typeof data.suggestedAction === 'string' && data.suggestedAction.trim()
        ? data.suggestedAction.trim()
        : 'Dispatch nearest available staff immediately and assess scene safety.',
    guestSpeech:
      typeof data.guestSpeech === 'string' && data.guestSpeech.trim()
        ? data.guestSpeech.trim()
        : voiceText,
  };
}

async function getOnDutyApprovedTokensForVenue(venueId) {
  const snap = await getRtdb().ref('staff').get();
  if (!snap.exists()) return [];

  const staffMap = snap.val() || {};
  const tokens = [];

  Object.values(staffMap).forEach((staff) => {
    if (!staff || typeof staff !== 'object') return;
    if (staff.venueId !== venueId) return;
    if (!staff.isOnDuty || !staff.isApproved) return;
    if (typeof staff.fcmToken === 'string' && staff.fcmToken.trim()) {
      tokens.push(staff.fcmToken.trim());
    }
  });

  return [...new Set(tokens)];
}

function requireAuth(request) {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Authentication required.');
  }
}

function toResponseTime(ms) {
  const totalSeconds = Math.max(0, Math.floor(ms / 1000));
  const minutes = Math.floor(totalSeconds / 60);
  const seconds = totalSeconds % 60;
  return `${minutes}m ${seconds}s`;
}

// 1) findNearbyVenues
exports.findNearbyVenues = onCall({ invoker: 'public' }, async (request) => {
  try {
    const lat = Number(request.data?.lat);
    const lng = Number(request.data?.lng);

    if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
      logger.warn('findNearbyVenues: invalid coordinates', request.data);
      return {
        success: false,
        count: 0,
        venues: [],
        error: 'invalid-coordinates',
      };
    }

    logger.info(`findNearbyVenues: searching from (${lat}, ${lng})`);

    const snapshot = await db.collection('venues').get();
    logger.info(`findNearbyVenues: found ${snapshot.size} total venues`);

    const nearby = [];

    snapshot.forEach((doc) => {
      try {
        const venue = doc.data();
        const venueLat = Number(venue.lat);
        const venueLng = Number(venue.lng);
        const radiusMeters = Number(venue.radiusMeters || 200);

        // Skip venues without valid coordinates or at origin (0,0)
        if (!Number.isFinite(venueLat) || !Number.isFinite(venueLng)) {
          logger.debug(`Venue ${doc.id}: skipped - invalid coordinates`);
          return;
        }
        if (venueLat === 0 && venueLng === 0) {
          logger.debug(`Venue ${doc.id}: skipped - at origin (0,0)`);
          return;
        }

        const distanceMeters = haversineDistanceMeters(lat, lng, venueLat, venueLng);
        logger.debug(`Venue ${doc.id} (${venue.name}): distance ${distanceMeters}m, radius ${radiusMeters}m`);

        if (distanceMeters <= radiusMeters) {
          nearby.push({
            venueId: doc.id,
            venueCode: venue.venueCode || '',
            name: venue.name || 'Unnamed Venue',
            address: venue.address || '',
            phoneNumber: venue.phoneNumber || venue.phone || '',
            type: venue.type || 'hotel',
            lat: venueLat,
            lng: venueLng,
            radiusMeters,
            distanceMeters: Number(distanceMeters.toFixed(2)),
          });
        }
      } catch (docError) {
        logger.error(`Error processing venue ${doc.id}:`, docError);
      }
    });

    nearby.sort((a, b) => a.distanceMeters - b.distanceMeters);

    logger.info(`findNearbyVenues: found ${nearby.length} nearby venues`);

    return {
      success: true,
      count: nearby.length,
      venues: nearby,
    };
  } catch (error) {
    logger.error('findNearbyVenues error:', error);
    return {
      success: false,
      count: 0,
      venues: [],
      error: 'internal-failed',
      message: error?.message || 'findNearbyVenues failed',
    };
  }
});

// 2) createAlert (Firestore first -> RTDB -> FCM)
exports.createAlert = onCall({ secrets: [GEMINI_API_KEY] }, async (request) => {
  requireAuth(request);

  const voiceText = String(request.data?.voiceText || '').trim();
  const lat = parseNumber(request.data?.lat, 'lat');
  const lng = parseNumber(request.data?.lng, 'lng');
  const venueId = String(request.data?.venueId || '').trim();

  if (!voiceText) {
    throw new HttpsError('invalid-argument', 'voiceText is required.');
  }
  if (!venueId) {
    throw new HttpsError('invalid-argument', 'venueId is required.');
  }

  const venueDoc = await db.collection('venues').doc(venueId).get();
  if (!venueDoc.exists) {
    throw new HttpsError('not-found', 'Venue not found.');
  }

  let ai;
  try {
    ai = await analyzeVoiceWithGemini(voiceText, GEMINI_API_KEY.value());
  } catch (error) {
    logger.error('Gemini processing failed.', error);
    ai = fallbackEmergencyAnalysis(voiceText);
  }

  const nowMs = Date.now();
  const incidentPayload = {
    alertId: null,
    venueId,
    room: ai.room,
    floor: ai.floor,
    type: ai.type,
    threatScore: ai.threatScore,
    threatLabel: ai.threatLabel,
    suggestedAction: ai.suggestedAction,
    guestSpeech: ai.guestSpeech,
    lat,
    lng,
    entryType: String(request.data?.entryType || 'direct'),
    venueConfidence: String(request.data?.venueConfidence || 'gps'),
    channel: String(request.data?.channel || 'app'),
    status: 'active',
    assignedTo: null,
    createdAt: FieldValue.serverTimestamp(),
    acknowledgedAt: null,
    resolvedAt: null,
    responseTime: null,
    resolutionNotes: null,
  };

  // Firestore write first (required)
  const incidentRef = await db.collection('incidents').add(incidentPayload);

  const alertRef = getRtdb().ref('alerts').push();
  const alertId = alertRef.key;

  if (!alertId) {
    throw new HttpsError('internal', 'Unable to generate alertId.');
  }

  const alertPayload = {
    firestoreId: incidentRef.id,
    venueId,
    room: ai.room,
    floor: ai.floor,
    type: ai.type,
    threatScore: ai.threatScore,
    threatLabel: ai.threatLabel,
    suggestedAction: ai.suggestedAction,
    guestSpeech: ai.guestSpeech,
    lat,
    lng,
    entryType: String(request.data?.entryType || 'direct'),
    venueConfidence: String(request.data?.venueConfidence || 'gps'),
    status: 'active',
    assignedTo: null,
    createdAt: nowMs,
  };

  // Then Realtime DB write (required)
  await alertRef.set(alertPayload);
  await incidentRef.update({ alertId });

  // Then FCM fan-out (required ordering)
  const tokens = await getOnDutyApprovedTokensForVenue(venueId);
  let notificationCount = 0;

  if (tokens.length > 0) {
    const multicast = await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: `${ai.threatLabel} - ${ai.type}`,
        body: `Room ${ai.room} | Score ${ai.threatScore}/10`,
      },
      data: {
        alertId,
        firestoreId: incidentRef.id,
        venueId,
        type: ai.type,
        threatScore: String(ai.threatScore),
        threatLabel: ai.threatLabel,
      },
    });

    notificationCount = multicast.successCount;
  }

  return {
    success: true,
    alertId,
    firestoreId: incidentRef.id,
    notificationCount,
  };
});

// 3) acknowledgeAlert
exports.acknowledgeAlert = onCall(async (request) => {
  requireAuth(request);

  const alertId = String(request.data?.alertId || '').trim();
  const staffUid = String(request.data?.staffUid || '').trim();
  const staffName = String(request.data?.staffName || '').trim();

  if (!alertId || !staffUid || !staffName) {
    throw new HttpsError('invalid-argument', 'alertId, staffUid and staffName are required.');
  }
  if (request.auth.uid !== staffUid) {
    throw new HttpsError('permission-denied', 'staffUid must match authenticated user.');
  }

  const alertSnap = await getRtdb().ref(`alerts/${alertId}`).get();
  if (!alertSnap.exists()) {
    throw new HttpsError('not-found', 'Alert not found in Realtime DB.');
  }

  const alert = alertSnap.val() || {};
  const firestoreId = String(alert.firestoreId || '').trim();
  if (!firestoreId) {
    throw new HttpsError('failed-precondition', 'Alert missing firestoreId.');
  }

  await db.collection('incidents').doc(firestoreId).update({
    status: 'acknowledged',
    acknowledgedAt: FieldValue.serverTimestamp(),
    assignedTo: staffName,
  });

  await getRtdb().ref(`alerts/${alertId}`).update({
    status: 'acknowledged',
    assignedTo: staffName,
  });

  return { success: true };
});

// 4) resolveAlert (update Firestore, then delete from Realtime DB)
exports.resolveAlert = onCall(async (request) => {
  requireAuth(request);

  const alertId = String(request.data?.alertId || '').trim();
  const staffUid = String(request.data?.staffUid || '').trim();
  const resolutionNotes = String(request.data?.resolutionNotes || '').trim();

  if (!alertId || !staffUid) {
    throw new HttpsError('invalid-argument', 'alertId and staffUid are required.');
  }
  if (request.auth.uid !== staffUid) {
    throw new HttpsError('permission-denied', 'staffUid must match authenticated user.');
  }

  const alertRef = getRtdb().ref(`alerts/${alertId}`);
  const alertSnap = await alertRef.get();
  let firestoreId = '';
  let createdAtMs = Date.now();
  let incidentRef = null;
  let incidentData = null;

  if (alertSnap.exists()) {
    const alert = alertSnap.val() || {};
    firestoreId = String(alert.firestoreId || '').trim();
    const alertCreatedAt = Number(alert.createdAt);
    if (Number.isFinite(alertCreatedAt) && alertCreatedAt > 0) {
      createdAtMs = alertCreatedAt;
    }
  }

  if (firestoreId) {
    incidentRef = db.collection('incidents').doc(firestoreId);
    const incidentSnap = await incidentRef.get();
    if (!incidentSnap.exists) {
      throw new HttpsError('not-found', 'Incident not found for the given alert.');
    }
    incidentData = incidentSnap.data() || {};
  } else {
    const incidentQuery = await db
      .collection('incidents')
      .where('alertId', '==', alertId)
      .limit(1)
      .get();

    if (incidentQuery.empty) {
      throw new HttpsError('not-found', 'Alert not found in Realtime DB or Firestore.');
    }

    const incidentDoc = incidentQuery.docs[0];
    firestoreId = incidentDoc.id;
    incidentRef = incidentDoc.ref;
    incidentData = incidentDoc.data() || {};
  }

  const incidentStatus = String(incidentData?.status || '').trim().toLowerCase();
  if (incidentStatus === 'resolved') {
    return {
      success: true,
      responseTime: incidentData?.responseTime || null,
      alreadyResolved: true,
    };
  }

  const incidentCreatedAt = incidentData?.createdAt;
  if (incidentCreatedAt && typeof incidentCreatedAt.toDate === 'function') {
    createdAtMs = incidentCreatedAt.toDate().getTime();
  } else {
    const numericCreatedAt = Number(incidentCreatedAt);
    if (Number.isFinite(numericCreatedAt) && numericCreatedAt > 0) {
      createdAtMs = numericCreatedAt;
    }
  }

  const responseTime = toResponseTime(Date.now() - createdAtMs);

  await incidentRef.update({
    status: 'resolved',
    resolvedAt: FieldValue.serverTimestamp(),
    responseTime,
    resolutionNotes,
  });

  if (alertSnap.exists()) {
    await alertRef.remove();
  }

  return { success: true, responseTime };
});

// 5) joinVenue
exports.joinVenue = onCall(async (request) => {
  requireAuth(request);

  const venueCode = String(request.data?.venueCode || '').trim().toUpperCase();
  const staffUid = String(request.data?.staffUid || '').trim();
  const name = String(request.data?.name || '').trim();
  const email = String(request.data?.email || '').trim();
  const role = String(request.data?.role || 'security').trim().toLowerCase();
  const allowedRoles = new Set(['security', 'medical', 'manager']);

  if (!venueCode || !staffUid) {
    throw new HttpsError('invalid-argument', 'venueCode and staffUid are required.');
  }
  if (!name || !email) {
    throw new HttpsError('invalid-argument', 'name and email are required.');
  }
  if (!allowedRoles.has(role)) {
    throw new HttpsError('invalid-argument', 'role must be one of security/medical/manager.');
  }
  if (request.auth.uid !== staffUid) {
    throw new HttpsError('permission-denied', 'staffUid must match authenticated user.');
  }

  const venueQuery = await db
    .collection('venues')
    .where('venueCode', '==', venueCode)
    .limit(1)
    .get();

  if (venueQuery.empty) {
    throw new HttpsError('not-found', 'Venue not found for given code.');
  }

  const venueDoc = venueQuery.docs[0];
  const venueData = venueDoc.data();

  await db.collection('venues').doc(venueDoc.id).update({
    pendingStaff: FieldValue.arrayUnion(staffUid),
  });

  await db.collection('staff').doc(staffUid).set(
    {
      uid: staffUid,
      name,
      email,
      role,
      venueId: venueDoc.id,
      venueCode,
      isApproved: false,
      isOnDuty: false,
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  return {
    success: true,
    venueId: venueDoc.id,
    venueName: venueData.name || 'Unnamed Venue',
  };
});

// 6) approveStaff
exports.approveStaff = onCall(async (request) => {
  requireAuth(request);

  const staffUid = String(request.data?.staffUid || '').trim();
  const adminUid = String(request.data?.adminUid || '').trim();

  if (!staffUid || !adminUid) {
    throw new HttpsError('invalid-argument', 'staffUid and adminUid are required.');
  }
  if (request.auth.uid !== adminUid) {
    throw new HttpsError('permission-denied', 'adminUid must match authenticated user.');
  }

  const adminDoc = await db.collection('staff').doc(adminUid).get();
  if (!adminDoc.exists) {
    throw new HttpsError('permission-denied', 'Admin profile not found.');
  }

  const adminData = adminDoc.data() || {};
  if (adminData.role !== 'admin') {
    throw new HttpsError('permission-denied', 'Only admin can approve staff.');
  }

  const venueId = String(adminData.venueId || '').trim();
  if (!venueId) {
    throw new HttpsError('failed-precondition', 'Admin has no venue assigned.');
  }

  const venueRef = db.collection('venues').doc(venueId);
  const staffRef = db.collection('staff').doc(staffUid);

  await db.runTransaction(async (tx) => {
    const staffDoc = await tx.get(staffRef);
    if (!staffDoc.exists) {
      throw new HttpsError('not-found', 'Staff profile not found.');
    }

    const staffData = staffDoc.data() || {};
    if (String(staffData.venueId || '') !== venueId) {
      throw new HttpsError('permission-denied', 'Staff does not belong to admin venue.');
    }

    tx.update(venueRef, {
      pendingStaff: FieldValue.arrayRemove(staffUid),
      approvedStaff: FieldValue.arrayUnion(staffUid),
    });

    tx.update(staffRef, {
      isApproved: true,
      approvedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
  });

  const staffDoc = await db.collection('staff').doc(staffUid).get();
  const staffData = staffDoc.data() || {};

  await getRtdb().ref(`staff/${staffUid}`).update({
    name: String(staffData.name || ''),
    venueId,
    role: String(staffData.role || 'security'),
    isOnDuty: Boolean(staffData.isOnDuty),
    fcmToken: String(staffData.fcmToken || ''),
    isApproved: true,
  });

  const token = String(staffData.fcmToken || '').trim();
  if (token) {
    try {
      await admin.messaging().send({
        token,
        notification: {
          title: 'CrisisLink Approval',
          body: 'You have been approved! You can now access venue alerts.',
        },
        data: {
          type: 'staff_approved',
          venueId,
        },
      });
    } catch (error) {
      logger.warn('Failed to send approval FCM.', error);
    }
  }

  return { success: true };
});
