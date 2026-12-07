// Yerel Supabase'e item şablonlarını yükler: assets/solo/items.json -> public.items
// Kullanım (repo kökünden):
//   SUPABASE_URL=http://127.0.0.1:54321 SUPABASE_SECRET=<supabase start çıktısındaki Secret> node scripts/seed-items.mjs
// --dry-run: veritabanına yazmadan ilk kaydı ve sayıları gösterir.

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const dryRun = process.argv.includes('--dry-run');
const BATCH = 500;

const solo = readFileSync(join(root, 'js/solo-sb.js'), 'utf8');
const m = solo.match(/const ITEM_DEFAULTS = (\{[\s\S]*?\n  \});/);
if (!m) throw new Error('ITEM_DEFAULTS js/solo-sb.js içinde bulunamadı');
const DEFAULTS = eval(`(${m[1]})`);
delete DEFAULTS.num;

const items = JSON.parse(readFileSync(join(root, 'assets/solo/items.json'), 'utf8'));
const rows = Object.values(items).map((raw) => {
  const row = { num: Number(raw.num) };
  for (const [k, def] of Object.entries(DEFAULTS)) {
    const v = raw[k];
    row[k] = v === undefined || v === null ? (v === null && def === null ? null : def) : v;
  }
  if (!row.org_num) row.org_num = row.num;
  if (!row.name) row.name = `Item #${row.num}`;
  return row;
});

console.log(`items.json: ${rows.length} kayıt, ${Object.keys(DEFAULTS).length + 1} kolon`);
if (dryRun) {
  console.log(JSON.stringify(rows[0]).slice(0, 400));
  process.exit(0);
}

const url = process.env.SUPABASE_URL || 'http://127.0.0.1:54321';
const key = process.env.SUPABASE_SECRET;
if (!key) throw new Error('SUPABASE_SECRET ortam değişkeni gerekli');

let done = 0;
for (let i = 0; i < rows.length; i += BATCH) {
  const chunk = rows.slice(i, i + BATCH);
  const res = await fetch(`${url}/rest/v1/items?on_conflict=num`, {
    method: 'POST',
    headers: {
      apikey: key,
      Authorization: `Bearer ${key}`,
      'Content-Type': 'application/json',
      Prefer: 'resolution=merge-duplicates,return=minimal',
    },
    body: JSON.stringify(chunk),
  });
  if (!res.ok) throw new Error(`Batch ${i}: HTTP ${res.status} ${await res.text()}`);
  done += chunk.length;
  process.stdout.write(`\r${done}/${rows.length}`);
}
console.log('\nTamam.');
