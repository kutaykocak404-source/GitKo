// KO yaratık verisini yerel Supabase'e yükler: monsters (istatistik) + monster_drops (düşen eşya).
// Kullanım (repo kökünden):
//   SUPABASE_URL=http://127.0.0.1:54321 SUPABASE_SECRET=<secret> node scripts/seed-ko-monsters.mjs <K_MONSTER.json> <K_MONSTER_ITEM.json>
// --dry-run: yazmadan sayıları ve ilk kayıtları gösterir.
// Not: monsters.model ve monsters.boss alanlarına dokunulmaz (mevcut yaratıklarda korunur).
// spawners tablosuna dokunulmaz.

import { readFileSync } from 'node:fs';

const args = process.argv.slice(2);
const dryRun = args.includes('--dry-run');
const files = args.filter((a) => !a.startsWith('--'));
if (files.length < 2) throw new Error('Kullanım: seed-ko-monsters.mjs <K_MONSTER.json> <K_MONSTER_ITEM.json>');
const BATCH = 500;
const URL_BASE = process.env.SUPABASE_URL || 'http://127.0.0.1:54321';
const KEY = process.env.SUPABASE_SECRET;

const load = (p) => JSON.parse(readFileSync(p, 'utf8').replace(/\r/g, '').replace(/\n/g, ''));
const ko = load(files[0]);
const koDrop = load(files[1]);

const n = (v) => (v === null || v === undefined ? 0 : Number(v) || 0);
const trimS = (v) => (typeof v === 'string' ? v.trim() : v);

// KO sütun -> monsters sütunu (model ve boss hariç; onlar korunur)
const monsters = ko.map((r) => ({
  sid: n(r.sSid),
  name: trimS(r.strName) || '',
  pid: n(r.sPid),
  size: n(r.sSize),
  weapon1: n(r.iWeapon1),
  weapon2: n(r.iWeapon2),
  act_type: n(r.byActType),
  family: n(r.byFamily),
  level: n(r.sLevel),
  exp: n(r.iExp),
  loyalty: n(r.iLoyalty),
  max_hp: n(r.iHpPoint),
  mp: n(r.sMpPoint),
  atk: n(r.sAtk),
  ac: n(r.sAc),
  hit_rate: n(r.sHitRate),
  evade_rate: n(r.sEvadeRate),
  damage: n(r.sDamage),
  attack_delay: n(r.sAttackDelay),
  speed1: n(r.bySpeed1),
  speed2: n(r.bySpeed2),
  standtime: n(r.sStandtime),
  magic1: n(r.iMagic1),
  magic2: n(r.iMagic2),
  magic3: n(r.iMagic3),
  fire_r: n(r.sFireR),
  cold_r: n(r.sColdR),
  lightning_r: n(r.sLightningR),
  magic_r: n(r.sMagicR),
  disease_r: n(r.sDiseaseR),
  poison_r: n(r.sPoisonR),
  attack_range: n(r.byAttackRange),
  search_range: n(r.bySearchRange),
  tracing_range: n(r.byTracingRange),
  money: n(r.iMoney),
  drop_index: n(r.sItem),
  direct_attack: n(r.byDirectAttack),
  magic_attack: n(r.byMagicAttack),
}));

// Düşen eşya: her yaratık için (iItemNN, sPersentNN) çiftleri; item 0 olanlar atlanır
const drops = [];
for (const r of koDrop) {
  for (let i = 1; i <= 20; i++) {
    const key = String(i).padStart(2, '0');
    const item = n(r[`iItem${key}`]);
    if (!item) continue;
    drops.push({ sid: n(r.sIndex), item_num: item, chance: n(r[`sPersent${key}`]) });
  }
}

console.log(`Yaratık: ${monsters.length}, düşen eşya satırı: ${drops.length}`);
console.log('Yaratık örneği:', monsters[0]);
console.log('Düşen eşya örneği:', drops[0]);
if (dryRun) process.exit(0);
if (!KEY) throw new Error('SUPABASE_SECRET ortam değişkeni gerekli');

const headers = (extra = {}) => ({ apikey: KEY, Authorization: `Bearer ${KEY}`, 'Content-Type': 'application/json', ...extra });

async function post(table, rows, onConflict) {
  for (let i = 0; i < rows.length; i += BATCH) {
    const chunk = rows.slice(i, i + BATCH);
    const q = onConflict ? `?on_conflict=${onConflict}` : '';
    const res = await fetch(`${URL_BASE}/rest/v1/${table}${q}`, {
      method: 'POST',
      headers: headers({ Prefer: `resolution=merge-duplicates,return=minimal` }),
      body: JSON.stringify(chunk),
    });
    if (!res.ok) throw new Error(`${table} batch ${i}: ${res.status} ${await res.text()}`);
    process.stdout.write(`\r${table} ${Math.min(i + BATCH, rows.length)}/${rows.length}`);
  }
  console.log();
}

await post('monsters', monsters, 'sid');

// monster_drops: önce temizle, sonra yaz (id serial)
const del = await fetch(`${URL_BASE}/rest/v1/monster_drops?id=gt.0`, { method: 'DELETE', headers: headers({ Prefer: 'return=minimal' }) });
if (!del.ok) throw new Error(`monster_drops temizleme: ${del.status} ${await del.text()}`);
// monster_drops.id otomatik artmıyor: 1'den başlayarak ver
await post('monster_drops', drops.map((d, i) => ({ id: i + 1, ...d })), null);
console.log('Tamam.');
