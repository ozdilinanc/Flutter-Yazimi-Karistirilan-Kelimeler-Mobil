import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {DatabaseSync} from 'node:sqlite';
import {test} from 'node:test';
import worker, {cleanName, isOffensive, validResult} from '../src/index.mjs';

function fixture(extraEnv = {}) {
  const sqlite = new DatabaseSync(':memory:');
  sqlite.exec('PRAGMA foreign_keys = ON');
  for (const f of ['0001_rooms.sql', '0002_answers.sql', '0003_lobby.sql']) {
    sqlite.exec(readFileSync(new URL('../migrations/' + f, import.meta.url), 'utf8'));
  }
  const DB = {
    prepare(sql) {
      return {
        bind(...args) {
          return {
            async first() {
              return sqlite.prepare(sql).get(...args) ?? null;
            },
            async all() {
              return {results: sqlite.prepare(sql).all(...args)};
            },
            async run() {
              return {meta: {changes: Number(sqlite.prepare(sql).run(...args).changes)}};
            },
          };
        },
      };
    },
  };
  let clock = 1_700_000_000_000;
  const call = async (method, path, body, headers = {}) => {
    const response = await worker.fetch(
      new Request('https://yarisma.test' + path, {
        method,
        headers: {'Content-Type': 'application/json', ...headers},
        body: body === undefined ? undefined : JSON.stringify(body),
      }),
      {DB, ...extraEnv},
      {},
      clock,
    );
    return {status: response.status, value: await response.json().catch(() => null)};
  };
  return {sqlite, call, advance: (ms) => (clock += ms)};
}

const P1 = 'player-one-0001';
const P2 = 'player-two-0002';
// Ten answers: the first `correct` of them chosen 0, 4 s each.
const answersFor = (correct) => Array.from({length: 10}, (_, i) => [i < correct ? 0 : 1, 4000]);
const result = (player, name, correct = 7, millis = 50000) => ({
  player,
  name,
  correct,
  total: 10,
  millis,
  points: correct * 160,
  answers: answersFor(correct),
});

test('a room is created once and can be fetched', async () => {
  const {call} = fixture();
  assert.deepEqual((await call('PUT', '/v1/rooms/JR65MZ')).value, {code: 'JR65MZ', created: true});
  assert.deepEqual((await call('PUT', '/v1/rooms/JR65MZ')).value, {code: 'JR65MZ', created: false});
  assert.deepEqual((await call('GET', '/v1/rooms/jr65mz')).value, {
    code: 'JR65MZ',
    players: [],
    host: false,
    start_in: null,
    next: null,
    results: [],
  });
});

test('unknown rooms and bad codes are rejected', async () => {
  const {call} = fixture();
  assert.equal((await call('GET', '/v1/rooms/JR65MZ')).status, 404);
  assert.equal((await call('POST', '/v1/rooms/JR65MZ/results', result(P1, 'Deniz'))).status, 404);
  assert.equal((await call('PUT', '/v1/rooms/ABC')).status, 400);
  assert.equal((await call('PUT', '/v1/rooms/JR65MO')).status, 400); // O is not in the alphabet
  assert.equal((await call('GET', '/nothing')).status, 404);
});

test('two players see each other, and "mine" marks only the viewer', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  await call('POST', '/v1/rooms/JR65MZ/results', result(P1, 'Deniz', 8, 41000));
  const second = await call('POST', '/v1/rooms/JR65MZ/results', result(P2, 'Ece', 6, 62000));
  assert.equal(second.status, 200);
  assert.deepEqual(
    second.value.results.map((r) => [r.name, r.correct, r.mine]),
    [['Deniz', 8, false], ['Ece', 6, true]],
  );
  const asFirst = await call('GET', '/v1/rooms/JR65MZ', undefined, {'X-Player': P1});
  assert.deepEqual(asFirst.value.results.map((r) => r.mine), [true, false]);
  const anonymous = await call('GET', '/v1/rooms/JR65MZ');
  assert.ok(anonymous.value.results.every((r) => r.mine === false));
});

test('player ids are never returned', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  const res = await call('POST', '/v1/rooms/JR65MZ/results', result(P1, 'Deniz'));
  assert.ok(!JSON.stringify(res.value).includes(P1));
});

test('the first submission wins; resubmitting cannot improve the score', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  await call('POST', '/v1/rooms/JR65MZ/results', result(P1, 'Deniz', 4, 90000));
  const again = await call('POST', '/v1/rooms/JR65MZ/results', result(P1, 'Deniz', 10, 5000));
  assert.equal(again.value.results.length, 1);
  assert.equal(again.value.results[0].correct, 4);
});

test('a room holds at most eight players', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  for (let i = 0; i < 8; i++) {
    const r = await call('POST', '/v1/rooms/JR65MZ/results', result(`player-number-${i}0`, `Oyuncu${i}`));
    assert.equal(r.status, 200);
  }
  const ninth = await call('POST', '/v1/rooms/JR65MZ/results', result('player-number-90', 'Dokuzuncu'));
  assert.equal(ninth.status, 409);
});

test('invalid results are refused', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  const bad = [
    result(P1, 'Deniz', 11), // more correct than total
    result(P1, 'Deniz', -1),
    result(P1, 'Deniz', 5, 10), // too fast to be real
    result('x', 'Deniz'), // short player id
    result(P1, '   '), // empty name
    {...result(P1, 'Deniz'), total: 0},
    {...result(P1, 'Deniz'), points: 2001}, // more than 200 a question
    {...result(P1, 'Deniz'), points: -5},
    {...result(P1, 'Deniz'), answers: answersFor(7).slice(1)}, // 9 answers for 10 questions
    {...result(P1, 'Deniz'), answers: undefined},
    {...result(P1, 'Deniz'), answers: Array.from({length: 10}, () => [0, 99999])}, // over the 10 s limit
    {...result(P1, 'Deniz'), answers: Array.from({length: 10}, () => [3, 100])}, // not a valid choice
    {...result(P1, 'Deniz'), correct: 'dokuz'},
  ];
  for (const body of bad) {
    assert.equal((await call('POST', '/v1/rooms/JR65MZ/results', body)).status, 400, JSON.stringify(body));
  }
  assert.equal((await call('POST', '/v1/rooms/JR65MZ/results', 'garbage')).status, 400);
});

test('answers and points come back so a later player can race the first', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  const body = {...result(P1, 'Deniz', 6, 41000), answers: [[0, 2500], [1, 9000], [-1, 10000], ...answersFor(7).slice(3)]};
  await call('POST', '/v1/rooms/JR65MZ/results', body);
  const seen = await call('GET', '/v1/rooms/JR65MZ', undefined, {'X-Player': P2});
  assert.equal(seen.value.results[0].points, 960);
  assert.deepEqual(seen.value.results[0].answers.slice(0, 3), [[0, 2500], [1, 9000], [-1, 10000]]);
  assert.equal(seen.value.results[0].mine, false);
});

test('old rooms and their results are removed', async () => {
  const {call, advance, sqlite} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  await call('POST', '/v1/rooms/JR65MZ/results', result(P1, 'Deniz'));
  advance(15 * 24 * 60 * 60 * 1000);
  await call('PUT', '/v1/rooms/K7MQ2X');
  assert.equal((await call('GET', '/v1/rooms/JR65MZ')).status, 404);
  assert.equal(sqlite.prepare('SELECT COUNT(*) AS n FROM results').get().n, 0);
});

test('names are cleaned', () => {
  assert.equal(cleanName('  Deniz\u0000   Can  '), 'Deniz Can');
  assert.equal(cleanName('x'.repeat(40)).length, 16);
  assert.equal(cleanName(42), '');
  assert.equal(validResult(result(P1, 'Ece\n', 3, 20000)).name, 'Ece');
});

test('health and CORS preflight', async () => {
  const {call} = fixture();
  assert.deepEqual((await call('GET', '/health')).value, {ok: true});
  const pre = await worker.fetch(new Request('https://yarisma.test/v1/rooms/JR65MZ', {method: 'OPTIONS'}), {}, {});
  assert.equal(pre.status, 204);
});

const join = (call, code, player, name) => call('POST', `/v1/rooms/${code}/join`, {player, name});

test('players join the lobby and the host sees them', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ', undefined, {'X-Player': P1});
  await join(call, 'JR65MZ', P1, 'Deniz');
  const second = await join(call, 'JR65MZ', P2, 'Ece');
  assert.deepEqual(second.value.players, ['Deniz', 'Ece']);
  assert.equal(second.value.host, false);
  const asHost = await call('GET', '/v1/rooms/JR65MZ', undefined, {'X-Player': P1});
  assert.equal(asHost.value.host, true);
  assert.ok(!JSON.stringify(asHost.value).includes(P2));
  // Joining twice only renames.
  const again = await join(call, 'JR65MZ', P2, 'Ece K');
  assert.deepEqual(again.value.players, ['Deniz', 'Ece K']);
});

test('only the host can start, and only with someone else in the room', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ', undefined, {'X-Player': P1});
  await join(call, 'JR65MZ', P1, 'Deniz');
  assert.equal((await call('POST', '/v1/rooms/JR65MZ/start', undefined, {'X-Player': P1})).status, 409);
  await join(call, 'JR65MZ', P2, 'Ece');
  assert.equal((await call('POST', '/v1/rooms/JR65MZ/start', undefined, {'X-Player': P2})).status, 403);
  assert.equal((await call('POST', '/v1/rooms/JR65MZ/start')).status, 403);
  const started = await call('POST', '/v1/rooms/JR65MZ/start', undefined, {'X-Player': P1});
  assert.equal(started.status, 200);
  assert.equal(started.value.start_in, 4000);
});

test('the start time is fixed once and counts down for everyone', async () => {
  const {call, advance} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ', undefined, {'X-Player': P1});
  await join(call, 'JR65MZ', P1, 'Deniz');
  await join(call, 'JR65MZ', P2, 'Ece');
  assert.equal((await call('GET', '/v1/rooms/JR65MZ')).value.start_in, null);
  await call('POST', '/v1/rooms/JR65MZ/start', undefined, {'X-Player': P1});
  advance(1500);
  const again = await call('POST', '/v1/rooms/JR65MZ/start', undefined, {'X-Player': P1});
  assert.equal(again.value.start_in, 2500); // not pushed back
  advance(3000);
  assert.ok((await call('GET', '/v1/rooms/JR65MZ', undefined, {'X-Player': P2})).value.start_in < 0);
});

test('a lobby holds at most eight players', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  for (let i = 0; i < 8; i++) assert.equal((await join(call, 'JR65MZ', `player-number-${i}0`, `O${i}`)).status, 200);
  assert.equal((await join(call, 'JR65MZ', 'player-number-90', 'Dokuz')).status, 409);
  assert.equal((await join(call, 'JR65MZ', 'player-number-00', 'O0')).status, 200); // already in
});

test('bad joins are refused', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  assert.equal((await join(call, 'JR65MZ', 'x', 'Deniz')).status, 400);
  assert.equal((await join(call, 'JR65MZ', P1, '  ')).status, 400);
  assert.equal((await join(call, 'K7MQ2X', P1, 'Deniz')).status, 404);
});

test('a member can offer a rematch room; the first offer stays', async () => {
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ', undefined, {'X-Player': P1});
  await join(call, 'JR65MZ', P1, 'Deniz');
  await join(call, 'JR65MZ', P2, 'Ece');
  const offer = (player, next) => call('POST', '/v1/rooms/JR65MZ/rematch', {player, next});
  assert.equal((await offer('stranger-id-0003', 'K7MQ2X')).status, 403);
  assert.equal((await offer(P1, 'bad')).status, 400);
  assert.equal((await offer(P1, 'JR65MZ')).status, 400); // not the same room
  assert.equal((await offer(P1, 'K7MQ2X')).value.next, 'K7MQ2X');
  assert.equal((await offer(P2, 'WWWWWW')).value.next, 'K7MQ2X');
  assert.equal((await call('GET', '/v1/rooms/JR65MZ')).value.next, 'K7MQ2X');
});

test('members are removed with their room', async () => {
  const {call, advance, sqlite} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  await join(call, 'JR65MZ', P1, 'Deniz');
  advance(15 * 24 * 60 * 60 * 1000);
  await call('PUT', '/v1/rooms/K7MQ2X');
  assert.equal(sqlite.prepare('SELECT COUNT(*) AS n FROM members').get().n, 0);
});

test('swear words are refused as nicknames, ordinary names pass', async () => {
  for (const bad of ['amk', 'Orospu çocuğu', 'S1KT1R', 'ya rrak', 'mal oğlu', 'PİÇ']) {
    assert.equal(isOffensive(bad), true, bad);
  }
  for (const ok of ['Işık', 'Deniz', 'Gökay', 'Maltepeli', 'Pıçak', 'Sıkı Kerem', 'Ayşe 2']) {
    assert.equal(isOffensive(ok), false, ok);
  }
  const {call} = fixture();
  await call('PUT', '/v1/rooms/JR65MZ');
  const refused = await join(call, 'JR65MZ', P1, 'siktir git');
  assert.equal(refused.status, 400);
  assert.equal(refused.value.error, 'bad_name');
  assert.equal((await call('POST', '/v1/rooms/JR65MZ/results', result(P1, 'amk'))).status, 400);
});

test('writes over the per-IP limit get 429, reads are never limited', async () => {
  let left = 2;
  const WRITE_LIMIT = {limit: async () => ({success: left-- > 0})};
  const {call} = fixture({WRITE_LIMIT});
  assert.equal((await call('PUT', '/v1/rooms/JR65MZ')).status, 200);
  assert.equal((await join(call, 'JR65MZ', P1, 'Deniz')).status, 200);
  const third = await join(call, 'JR65MZ', P2, 'Ece');
  assert.equal(third.status, 429);
  assert.equal(third.value.error, 'slow_down');
  assert.equal((await call('GET', '/v1/rooms/JR65MZ')).status, 200);
});
