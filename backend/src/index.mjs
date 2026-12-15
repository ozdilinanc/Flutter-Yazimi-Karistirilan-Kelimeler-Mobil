// Friend quiz API for Yazım Ustası (Cloudflare Worker + D1).
//
//   GET  /health
//   PUT  /v1/rooms/:code            create a room (idempotent, says if new); X-Player becomes host
//   GET  /v1/rooms/:code            lobby + results so far; header X-Player marks "mine"
//   POST /v1/rooms/:code/join       enter the lobby with a name
//   POST /v1/rooms/:code/start      host only: fixes the start time a few seconds ahead
//   POST /v1/rooms/:code/rematch    offer a rematch room (first offer wins)
//   POST /v1/rooms/:code/results    submit one result per player (first wins)
//
// No accounts. A player is a random id the app makes once; it is never
// returned to other players.

const CODE = /^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}$/;
const PLAYER = /^[A-Za-z0-9-]{8,64}$/;
const ROOM_TTL_MS = 14 * 24 * 60 * 60 * 1000;
const MAX_PLAYERS = 8;
const MAX_BODY = 2048;
const MAX_POINTS_PER_QUESTION = 200;
const QUESTION_MS = 10_000;
const START_DELAY_MS = 4000;

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, PUT, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, X-Player',
};

const json = (status, value) =>
  new Response(JSON.stringify(value), {
    status,
    headers: {'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store', ...CORS},
  });

const fail = (status, error) => json(status, {error});

/** Trim, drop control characters and collapse spaces. */
export function cleanName(value) {
  if (typeof value !== 'string') return '';
  return value.replace(/[\u0000-\u001f\u007f]/g, '').replace(/\s+/g, ' ').trim().slice(0, 16);
}

// Nicknames are shown to everyone in the room. Short roots must be a whole
// word ("Işık" folds to "isik" and must stay allowed); long roots may hide
// inside a longer word. Keep in step with lib/core/utils/name_filter.dart.
const BLOCKED_WORDS = new Set([
  'amk', 'aq', 'amq', 'oc', 'sik', 'sikik', 'got', 'ibne', 'pic', 'yarak', 'mal',
]);
const BLOCKED_ROOTS = [
  'orospu', 'yarrak', 'amcik', 'amina', 'sikerim', 'siktir', 'sikis', 'pezevenk',
  'kahpe', 'yavsak', 'gavat', 'kaltak', 'serefsiz', 'gotveren', 'ananiskim',
];

/** Lowercase the Turkish way, drop accents and turn look-alike digits into letters. */
function fold(value) {
  return value
    .replace(/İ/g, 'i')
    .replace(/I/g, 'ı')
    .toLowerCase()
    .replace(/[ıİ]/g, 'i')
    .replace(/ş/g, 's')
    .replace(/ğ/g, 'g')
    .replace(/ü/g, 'u')
    .replace(/ö/g, 'o')
    .replace(/ç/g, 'c')
    .replace(/[âà]/g, 'a')
    .replace(/[îì]/g, 'i')
    .replace(/[ûù]/g, 'u')
    .replace(/0/g, 'o')
    .replace(/1/g, 'i')
    .replace(/3/g, 'e')
    .replace(/4/g, 'a')
    .replace(/5/g, 's')
    .replace(/7/g, 't');
}

/** True if a nickname contains a swear word. */
export function isOffensive(name) {
  const folded = fold(String(name ?? ''));
  const words = folded.split(/[^a-z]+/).filter(Boolean);
  if (words.some((w) => BLOCKED_WORDS.has(w))) return true;
  const joined = words.join('');
  return BLOCKED_ROOTS.some((root) => joined.includes(root));
}

/** One answer per question: [choice, ms]. choice -1 means time ran out. */
function validAnswers(answers, total) {
  if (!Array.isArray(answers) || answers.length !== total) return null;
  const out = [];
  for (const a of answers) {
    if (!Array.isArray(a) || a.length !== 2) return null;
    const [choice, ms] = a;
    if (!Number.isInteger(choice) || choice < -1 || choice > 1) return null;
    if (!Number.isInteger(ms) || ms < 0 || ms > QUESTION_MS) return null;
    out.push([choice, ms]);
  }
  return out;
}

export function validResult(body) {
  if (!body || typeof body !== 'object') return null;
  const name = cleanName(body.name);
  const {player, correct, total, millis, points} = body;
  if (!PLAYER.test(player ?? '')) return null;
  if (!name || isOffensive(name)) return null;
  if (![correct, total, millis, points].every(Number.isInteger)) return null;
  if (total < 1 || total > 50 || correct < 0 || correct > total) return null;
  if (millis < 1000 || millis > 3_600_000) return null;
  if (points < 0 || points > total * MAX_POINTS_PER_QUESTION) return null;
  const answers = validAnswers(body.answers, total);
  if (!answers) return null;
  return {player, name, correct, total, millis, points, answers};
}

async function readJson(request) {
  const text = await request.text();
  if (text.length > MAX_BODY) return null;
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

async function roomResults(db, code, viewer) {
  const {results} = await db
    .prepare(
      'SELECT player, name, correct, total, millis, points, answers FROM results WHERE code = ? ORDER BY created_at',
    )
    .bind(code)
    .all();
  return results.map((r) => ({
    name: r.name,
    correct: r.correct,
    total: r.total,
    millis: r.millis,
    points: r.points,
    answers: JSON.parse(r.answers),
    mine: viewer !== null && r.player === viewer,
  }));
}

async function roomState(db, code, viewer, now) {
  const room = await db.prepare('SELECT host, start_at, next_code FROM rooms WHERE code = ?').bind(code).first();
  const {results: members} = await db
    .prepare('SELECT name FROM members WHERE code = ? ORDER BY joined_at')
    .bind(code)
    .all();
  return {
    code,
    players: members.map((m) => m.name),
    host: viewer !== null && room.host === viewer,
    start_in: room.start_at === null ? null : room.start_at - now,
    next: room.next_code,
    results: await roomResults(db, code, viewer),
  };
}

export default {
  async fetch(request, env, ctx, now = Date.now()) {
    const url = new URL(request.url);
    if (request.method === 'OPTIONS') return new Response(null, {status: 204, headers: CORS});
    if (url.pathname === '/health') return json(200, {ok: true});

    const match = /^\/v1\/rooms\/([^/]+)(?:\/(results|join|start|rematch))?$/.exec(url.pathname);
    if (!match) return fail(404, 'not_found');
    const code = match[1].toUpperCase();
    if (!CODE.test(code)) return fail(400, 'bad_code');
    const db = env.DB;

    // Optional per-IP limit on writes (wrangler.jsonc "ratelimits"); polling GETs stay free.
    if (request.method !== 'GET' && env.WRITE_LIMIT) {
      const ip = request.headers.get('CF-Connecting-IP') ?? 'unknown';
      const {success} = await env.WRITE_LIMIT.limit({key: ip});
      if (!success) return fail(429, 'slow_down');
    }

    const header = request.headers.get('X-Player');
    const viewer = PLAYER.test(header ?? '') ? header : null;

    if (!match[2] && request.method === 'PUT') {
      await db.prepare('DELETE FROM rooms WHERE created_at < ?').bind(now - ROOM_TTL_MS).run();
      const made = await db
        .prepare('INSERT OR IGNORE INTO rooms (code, created_at, host) VALUES (?, ?, ?)')
        .bind(code, now, viewer)
        .run();
      return json(200, {code, created: made.meta.changes === 1});
    }

    const room = await db.prepare('SELECT code FROM rooms WHERE code = ?').bind(code).first();
    if (!room) return fail(404, 'no_room');

    if (!match[2] && request.method === 'GET') {
      return json(200, await roomState(db, code, viewer, now));
    }

    if (match[2] === 'join' && request.method === 'POST') {
      const body = await readJson(request);
      const name = cleanName(body?.name);
      if (!PLAYER.test(body?.player ?? '') || !name) return fail(400, 'bad_join');
      if (isOffensive(name)) return fail(400, 'bad_name');
      const known = await db
        .prepare('SELECT 1 AS x FROM members WHERE code = ? AND player = ?')
        .bind(code, body.player)
        .first();
      if (!known) {
        const count = await db.prepare('SELECT COUNT(*) AS n FROM members WHERE code = ?').bind(code).first();
        if (count.n >= MAX_PLAYERS) return fail(409, 'room_full');
      }
      await db
        .prepare(
          'INSERT INTO members (code, player, name, joined_at) VALUES (?, ?, ?, ?) ON CONFLICT(code, player) DO UPDATE SET name = excluded.name',
        )
        .bind(code, body.player, name, now)
        .run();
      return json(200, await roomState(db, code, body.player, now));
    }

    if (match[2] === 'start' && request.method === 'POST') {
      const room = await db.prepare('SELECT host FROM rooms WHERE code = ?').bind(code).first();
      if (viewer === null || room.host !== viewer) return fail(403, 'not_host');
      const count = await db.prepare('SELECT COUNT(*) AS n FROM members WHERE code = ?').bind(code).first();
      if (count.n < 2) return fail(409, 'need_players');
      await db
        .prepare('UPDATE rooms SET start_at = ? WHERE code = ? AND start_at IS NULL')
        .bind(now + START_DELAY_MS, code)
        .run();
      return json(200, await roomState(db, code, viewer, now));
    }

    if (match[2] === 'rematch' && request.method === 'POST') {
      const body = await readJson(request);
      const next = typeof body?.next === 'string' ? body.next.toUpperCase() : '';
      if (!PLAYER.test(body?.player ?? '') || !CODE.test(next) || next === code) return fail(400, 'bad_rematch');
      const known = await db
        .prepare('SELECT 1 AS x FROM members WHERE code = ? AND player = ?')
        .bind(code, body.player)
        .first();
      if (!known) return fail(403, 'not_member');
      await db.prepare('UPDATE rooms SET next_code = ? WHERE code = ? AND next_code IS NULL').bind(next, code).run();
      return json(200, await roomState(db, code, body.player, now));
    }

    if (match[2] === 'results' && request.method === 'POST') {
      const result = validResult(await readJson(request));
      if (!result) return fail(400, 'bad_result');
      const existing = await db
        .prepare('SELECT 1 AS x FROM results WHERE code = ? AND player = ?')
        .bind(code, result.player)
        .first();
      if (!existing) {
        const count = await db.prepare('SELECT COUNT(*) AS n FROM results WHERE code = ?').bind(code).first();
        if (count.n >= MAX_PLAYERS) return fail(409, 'room_full');
        await db
          .prepare(
            'INSERT INTO results (code, player, name, correct, total, millis, points, answers, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          )
          .bind(
            code,
            result.player,
            result.name,
            result.correct,
            result.total,
            result.millis,
            result.points,
            JSON.stringify(result.answers),
            now,
          )
          .run();
      }
      return json(200, {code, results: await roomResults(db, code, result.player)});
    }

    return fail(405, 'method_not_allowed');
  },
};
