// Yerel Supabase'e dünya verisini yükler: assets/solo/db.json -> bölgeler, mob'lar, NPC'ler, spawner'lar, mağazalar, düşümler.
// Kullanım (repo kökünden):
//   SUPABASE_SECRET=<supabase start çıktısındaki Secret> node scripts/seed-world.mjs
// --dry-run: veritabanına yazmadan tablo başına satır sayısını gösterir.

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const dryRun = process.argv.includes('--dry-run');
const BATCH = 500;

const db = JSON.parse(readFileSync(join(root, 'assets/solo/db.json'), 'utf8'));

// Serial tablolarda id, satır sırasından üretilir: tekrar yüklemek aynı satırları üzerine yazar.
const withSerialId = (rows) => rows.map((r, i) => ({ id: i + 1, ...r }));

const TABLES = [
  { name: 'zones', rows: db.zones, upsert: 'id' },
  { name: 'level_up', rows: db.level_up, upsert: 'level' },
  { name: 'race_bases', rows: db.race_bases, upsert: 'race' },
  { name: 'monsters', rows: Object.values(db.monsters), upsert: 'sid' },
  { name: 'npc_placements', rows: db.npc_placements, upsert: 'id' },
  { name: 'spawners', rows: db.spawners, upsert: 'id' },
  { name: 'monster_drops', rows: withSerialId(db.monster_drops), upsert: 'id' },
  { name: 'npc_shop', rows: withSerialId(db.npc_shop), upsert: 'id' },
  { name: 'kapi_nokta', rows: db.kapi_nokta, upsert: 'id' },
  { name: 'kapi_warp', rows: db.kapi_warp, upsert: 'id' },
];

for (const t of TABLES) console.log(`${t.name}: ${t.rows.length} satır`);
if (dryRun) process.exit(0);

const url = process.env.SUPABASE_URL || 'http://127.0.0.1:54321';
const key = process.env.SUPABASE_SECRET;
if (!key) throw new Error('SUPABASE_SECRET ortam değişkeni gerekli');

// PostgREST toplu eklemede tüm satırların aynı anahtarlara sahip olmasını ister: eksik alanlar null olur.
const unify = (rows) => {
  const keys = new Set();
  for (const r of rows) for (const k of Object.keys(r)) keys.add(k);
  return rows.map((r) => Object.fromEntries([...keys].map((k) => [k, r[k] ?? null])));
};

for (const t of TABLES) {
  let done = 0;
  const rows = unify(t.rows);
  for (let i = 0; i < rows.length; i += BATCH) {
    const chunk = rows.slice(i, i + BATCH);
    const res = await fetch(`${url}/rest/v1/${t.name}?on_conflict=${t.upsert}`, {
      method: 'POST',
      headers: {
        apikey: key,
        Authorization: `Bearer ${key}`,
        'Content-Type': 'application/json',
        Prefer: 'resolution=merge-duplicates,return=minimal',
      },
      body: JSON.stringify(chunk),
    });
    if (!res.ok) throw new Error(`${t.name} batch ${i}: HTTP ${res.status} ${await res.text()}`);
    done += chunk.length;
    process.stdout.write(`\r${t.name} ${done}/${rows.length}`);
  }
  console.log();
}
// Mob'ları spawner'lara göre doldur (mob_doldur_hepsi, idempotent).
{
  const res = await fetch(`${url}/rest/v1/rpc/mob_doldur_hepsi`, {
    method: 'POST',
    headers: { apikey: key, Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' },
    body: '{}',
  });
  if (!res.ok) throw new Error(`mob_doldur_hepsi: HTTP ${res.status} ${await res.text()}`);
  console.log(`mob_instances doldurildu: ${await res.text()} yeni mob`);
}
console.log('Tamam.');
