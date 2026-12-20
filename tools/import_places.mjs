// One-time Overpass API -> Firestore importer for Islamabad & Rawalpindi POIs.
// Free, no API keys, chunked with resume support and Spark daily write cap (15,000/day).
//
// Usage:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccountKey.json node tools/import_places.mjs
//
// Optional env vars:
//   DAILY_LIMIT=15000  (max docs written per run)

import fs from 'node:fs';
import path from 'node:path';
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const DAILY_LIMIT = Number(process.env.DAILY_LIMIT || 15000);
const STATE_FILE = path.resolve('tools/.import_places_state.json');
const OVERPASS_URL = 'https://overpass-api.de/api/interpreter';

// Islamabad + Rawalpindi grid (divided into 3x3 chunks to respect Overpass limits)
const MIN_LAT = 33.50;
const MAX_LAT = 33.76;
const MIN_LNG = 72.85;
const MAX_LNG = 73.20;
const GRID = 3;

const BASE32 = '0123456789bcdefghjkmnpqrstuvwxyz';
function encodeGeohash(lat, lng, precision = 7) {
  let latMin = -90, latMax = 90, lngMin = -180, lngMax = 180;
  let isEven = true, bit = 0, ch = 0, out = '';
  while (out.length < precision) {
    if (isEven) {
      const mid = (lngMin + lngMax) / 2;
      if (lng >= mid) { ch |= 1 << (4 - bit); lngMin = mid; } else { lngMax = mid; }
    } else {
      const mid = (latMin + latMax) / 2;
      if (lat >= mid) { ch |= 1 << (4 - bit); latMin = mid; } else { latMax = mid; }
    }
    isEven = !isEven;
    if (bit < 4) bit++; else { out += BASE32[ch]; bit = 0; ch = 0; }
  }
  return out;
}

function loadState() {
  try {
    return JSON.parse(fs.readFileSync(STATE_FILE, 'utf8'));
  } catch {
    return { nextChunk: 0, totalWritten: 0 };
  }
}

function saveState(state) {
  fs.writeFileSync(STATE_FILE, JSON.stringify(state, null, 2));
}

async function fetchChunk(south, west, north, east) {
  const query = `
    [out:json][timeout:25];
    (
      node["shop"]["name"](${south},${west},${north},${east});
      node["amenity"]["name"](${south},${west},${north},${east});
      node["tourism"~"hostel|hotel|guest_house"]["name"](${south},${west},${north},${east});
      node["office"]["name"](${south},${west},${north},${east});
      node["building"]["name"](${south},${west},${north},${east});
    );
    out body 1200;
  `;
  const resp = await fetch(OVERPASS_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: `data=${encodeURIComponent(query)}`,
  });
  if (!resp.ok) throw new Error(`Overpass HTTP ${resp.status}`);
  const data = await resp.json();
  return data.elements || [];
}

async function main() {
  initializeApp({
    credential: applicationDefault(),
    projectId: 'mobile-computing-b047c',
  });
  const db = getFirestore();
  const state = loadState();
  const chunks = [];
  const latStep = (MAX_LAT - MIN_LAT) / GRID;
  const lngStep = (MAX_LNG - MIN_LNG) / GRID;

  for (let i = 0; i < GRID; i++) {
    for (let j = 0; j < GRID; j++) {
      chunks.push([
        +(MIN_LAT + i * latStep).toFixed(4),
        +(MIN_LNG + j * lngStep).toFixed(4),
        +(MIN_LAT + (i + 1) * latStep).toFixed(4),
        +(MIN_LNG + (j + 1) * lngStep).toFixed(4),
      ]);
    }
  }

  let writtenToday = 0;
  for (let idx = state.nextChunk; idx < chunks.length; idx++) {
    if (writtenToday >= DAILY_LIMIT) {
      console.log(`Reached DAILY_LIMIT=${DAILY_LIMIT}. Resume later from chunk ${idx}.`);
      break;
    }
    const [s, w, n, e] = chunks[idx];
    console.log(`Chunk ${idx + 1}/${chunks.length}: [${s},${w},${n},${e}]`);
    const elements = await fetchChunk(s, w, n, e);
    console.log(`  Fetched ${elements.length} OSM POIs`);

    const batchSize = 400;
    for (let k = 0; k < elements.length && writtenToday < DAILY_LIMIT; k += batchSize) {
      const slice = elements.slice(k, k + batchSize);
      const batch = db.batch();
      let ops = 0;
      for (const el of slice) {
        if (writtenToday >= DAILY_LIMIT) break;
        const name = (el.tags?.name || '').trim();
        if (!name || el.lat == null || el.lon == null) continue;
        const docId = `osm_${el.type}_${el.id}`;
        const ref = db.collection('places').doc(docId);
        const category =
          el.tags.shop || el.tags.amenity || el.tags.tourism || el.tags.office || 'building';
        const addrParts = [
          el.tags['addr:street'],
          el.tags['addr:suburb'],
          el.tags['addr:city'] || 'Islamabad',
        ].filter(Boolean);
        batch.set(ref, {
          name,
          nameLower: name.toLowerCase(),
          category,
          lat: el.lat,
          lng: el.lon,
          geohash: encodeGeohash(el.lat, el.lon),
          address: addrParts.join(', '),
          source: 'osm',
          status: 'approved',
          createdBy: 'importer',
          createdAt: FieldValue.serverTimestamp(),
        }, { merge: false });
        ops++;
        writtenToday++;
      }
      if (ops > 0) {
        try {
          await batch.commit();
        } catch (err) {
          console.warn(`  Skipped batch error (likely existing): ${err.message}`);
        }
      }
    }

    state.nextChunk = idx + 1;
    state.totalWritten += writtenToday;
    saveState(state);
    await new Promise((r) => setTimeout(r, 2500)); // respect Overpass rate limit
  }
  console.log(`Done. Written this run: ${writtenToday}. State saved to ${STATE_FILE}.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
