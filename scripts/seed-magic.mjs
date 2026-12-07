// Yetenek tablolarını (KO MAGIC* JSON export'ları) yerel Supabase'e yükler.
// Kullanım (repo kökünden):
//   SUPABASE_URL=http://127.0.0.1:54321 SUPABASE_SECRET=<secret> node scripts/seed-magic.mjs <json yolu> [--table=magic] [--pk=magic_num]
// --table: hedef tablo (varsayılan magic). Ör: magic_type1 için --table=magic_type1 --pk=i_num
// --dry-run: yazmadan ilk kaydı ve sayıyı gösterir.
// Not: sqlcmd çıktısı satır sonları içerebilir; satır sonları temizlenip parse edilir.

import { readFileSync } from 'node:fs';

const args = process.argv.slice(2);
const dryRun = args.includes('--dry-run');
const opt = (name, def) => (args.find((a) => a.startsWith(`--${name}=`)) || '').split('=')[1] || def;
const table = opt('table', 'magic');
const pk = opt('pk', 'magic_num');
const file = args.find((a) => !a.startsWith('--'));
if (!file) throw new Error('JSON yolu verilmedi');
const BATCH = 500;
const URL_BASE = process.env.SUPABASE_URL || 'http://127.0.0.1:54321';
const KEY = process.env.SUPABASE_SECRET;

const raw = readFileSync(file, 'utf8').replace(/\r/g, '').replace(/\n/g, '');
const list = JSON.parse(raw);

const toSnake = (k) => k.replace(/([a-z0-9])([A-Z])/g, '$1_$2').toLowerCase();
const rows = list.map((r) => {
  const row = {};
  for (const [k, v] of Object.entries(r)) {
    row[toSnake(k)] = typeof v === 'string' ? v.trim() : v ?? 0;
  }
  return row;
});

console.log(`Tablo: ${table}, kayıt: ${rows.length}`);
console.log('İlk kayıt:', rows[0]);
if (dryRun) process.exit(0);
if (!KEY) throw new Error('SUPABASE_SECRET ortam değişkeni gerekli');

for (let i = 0; i < rows.length; i += BATCH) {
  const chunk = rows.slice(i, i + BATCH);
  const res = await fetch(`${URL_BASE}/rest/v1/${table}?on_conflict=${pk}`, {
    method: 'POST',
    headers: {
      apikey: KEY,
      Authorization: `Bearer ${KEY}`,
      'Content-Type': 'application/json',
      Prefer: 'resolution=merge-duplicates,return=minimal',
    },
    body: JSON.stringify(chunk),
  });
  if (!res.ok) throw new Error(`Batch ${i}: ${res.status} ${await res.text()}`);
  process.stdout.write(`\r${Math.min(i + BATCH, rows.length)}/${rows.length}`);
}
console.log('\nTamam.');
