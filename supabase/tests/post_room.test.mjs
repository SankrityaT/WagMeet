// Runs the real migration in a real Postgres (PGlite) and tries to misuse it.
import { PGlite } from '@electric-sql/pglite';
import { readFileSync, readdirSync } from 'node:fs';
import { randomBytes } from 'node:crypto';
import test from 'node:test';
import assert from 'node:assert/strict';

const dir = new URL('../migrations/', import.meta.url);
async function room() {
  const db = new PGlite();
  await db.exec('create role anon nologin; create role authenticated nologin; grant usage on schema public to anon, authenticated;');
  for (const f of readdirSync(dir).sort()) await db.exec(readFileSync(new URL(f, dir), 'utf8'));
  return db;
}
const box = () => randomBytes(32).toString('hex');
const envelope = () => randomBytes(284).toString('base64');
const as = async (db, role, sql, args = [], ip = '203.0.113.7') => {
  await db.query("select set_config('request.headers', $1, false)", [JSON.stringify({ 'x-forwarded-for': ip })]);
  await db.exec(`set role ${role}`);
  try { return (await db.query(sql, args)).rows; } finally { await db.exec('reset role'); }
};
const put = (db, b, e = envelope(), s = 3600, ip) => as(db, 'anon', 'select public.drop_put($1,$2,$3)', [b, e, s], ip);
const get = (db, bs) => as(db, 'anon', 'select * from public.drop_get($1)', [bs]);

test('an envelope comes back to someone who knows the address, unchanged', async () => {
  const db = await room(), b = box(), e = envelope();
  await put(db, b, e);
  assert.deepEqual(await get(db, [b, box()]), [{ box: b, body: e }]);
});
test('nobody can read or change the tables directly', async () => {
  const db = await room(); await put(db, box());
  for (const role of ['anon', 'authenticated'])
    for (const sql of ['select * from private.drops', 'delete from private.drops', 'select * from private.callers', 'select * from private.salt', 'select private.sweep()', "select private.count_call(1)"])
      await assert.rejects(as(db, role, sql), /permission denied/, `${role}: ${sql}`);
});
test('there is no way to list boxes', async () => {
  const db = await room(); await put(db, box());
  for (const guess of [[], ['%'], [''], ['*'], ["' or 1=1 --"], [null]]) assert.deepEqual(await get(db, guess), []);
});
test('a new envelope replaces the old one, so there is no history', async () => {
  const db = await room(), b = box(), e = envelope();
  await put(db, b); await put(db, b, e);
  assert.equal((await db.query('select count(*)::int n from private.drops')).rows[0].n, 1);
  assert.equal((await get(db, [b]))[0].body, e);
});
test('envelopes cannot stay longer than 16 hours, whatever is asked', async () => {
  const db = await room(); await put(db, box(), envelope(), 2_000_000_000);
  const { rows } = await db.query("select expires_at <= now() + interval '16 hours' ok from private.drops");
  assert.equal(rows[0].ok, true);
});
test('expired envelopes are invisible at once and then deleted', async () => {
  const db = await room(), b = box(); await put(db, b);
  await db.exec("update private.drops set expires_at = now() - interval '1 second'");
  assert.deepEqual(await get(db, [b]), []);
  await db.exec('select private.sweep()');
  assert.equal((await db.query('select count(*)::int n from private.drops')).rows[0].n, 0);
});
test('envelopes can be taken back', async () => {
  const db = await room(), a = box(), b = box(); await put(db, a); await put(db, b);
  await as(db, 'anon', 'select public.drop_empty($1)', [[a]]);
  assert.deepEqual((await get(db, [a, b])).map(r => r.box), [b]);
});
test('odd shapes are refused', async () => {
  const db = await room();
  await assert.rejects(put(db, 'abc'), /bad envelope/);
  await assert.rejects(put(db, box(), randomBytes(100).toString('base64')), /check constraint/);
  await assert.rejects(put(db, box(), 'A'.repeat(5000)), /bad envelope/);
  await assert.rejects(get(db, Array.from({ length: 201 }, box)), /too many/);
});
test('one caller cannot flood the room, others carry on, and no address is kept', async () => {
  const db = await room(); await put(db, box());
  await db.exec('update private.callers set calls = 2999');
  await assert.rejects(put(db, box()), /slow down/);
  await put(db, box(), envelope(), 60, '198.51.100.9');
  const dump = JSON.stringify((await db.query("select encode(who,'escape') w, encode(who,'hex') h from private.callers")).rows);
  assert.ok(!dump.includes('203.0.113') && !dump.includes('198.51'));
  await db.exec("update private.callers set bucket = now() - interval '2 hours'; select private.sweep()");
  assert.equal((await db.query('select count(*)::int n from private.callers')).rows[0].n, 0);
});
test('the server stores exactly three things about an envelope', async () => {
  const db = await room();
  const { rows } = await db.query("select column_name c from information_schema.columns where table_schema='private' and table_name='drops' order by 1");
  assert.deepEqual(rows.map(r => r.c), ['body', 'box', 'expires_at']);
});
