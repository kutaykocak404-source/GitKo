// Yetenek verisini (assets/yetenek/magic.json: bölümler magic ve magic_type1) yerel Supabase'e yükler.
// Kullanım (repo kökünden, Windows'ta set ile):
//   set SUPABASE_SECRET=<service_role anahtarı>   (npx supabase status ile görünür)
//   node scripts/seed-skills.mjs
// --dry-run: yazmadan sayıları ve eşlemeyi gösterir.
// Anahtarlar küçük harf ve alt çizgisiz (magicnum, inum…); tablo sütunlarıyla alt çizgisiz karşılaştırılır.
// Tabloda olmayan alanlar (unk1…, magic_type1 için add_dmg_perc_* ayrıca yoksa varsayılan 0) atlanır.

import { readFileSync } from 'node:fs';

const DOSYA = 'assets/yetenek/magic.json';
const URL_BASE = process.env.SUPABASE_URL || 'http://127.0.0.1:54321';
const KEY = process.env.SUPABASE_SECRET;
const dryRun = process.argv.includes('--dry-run');
const BATCH = 500;

const TABLOLAR = {
  magic: { pk: 'magic_num', sutunlar: ['magic_num','en_name','kr_name','description','before_action','target_action','self_effect','flying_effect','target_effect','moral','skill_level','skill','msp','hp','s_sp','item_group','use_item','cast_time','re_cast_time','success_rate','type1','type2','range','etc','use_standing'] },
  magic_type1: { pk: 'i_num', sutunlar: ['i_num','type','hit_rate','hit','add_damage','combo_type','combo_count','combo_damage','range','delay','add_dmg_perc_to_user','add_dmg_perc_to_npc'] },
};
// bölüm anahtarı → tablo sütunu (alt çizgisiz eşleşme)
const anahtar = (s) => s.replace(/_/g, '').toLowerCase();
const KAYNAK = { magic: 'magic', magic_type1: 'magic_type1' };
const veri = JSON.parse(readFileSync(DOSYA, 'utf8'));

async function yukle(tablo) {
  const { pk, sutunlar } = TABLOLAR[tablo];
  const harita = new Map(sutunlar.map((c) => [anahtar(c), c]));
  const kaynak = veri[KAYNAK[tablo]];
  const satirlar = kaynak.map((r) => {
    const satir = {};
    for (const [k, v] of Object.entries(r)) {
      const c = harita.get(anahtar(k));
      if (c) satir[c] = typeof v === 'string' ? v.trim() : (v ?? 0);
    }
    return satir;
  });
  const eksik = [...harita.values()].filter((c) => !satirlar.some((s) => c in s));
  console.log(`${tablo}: ${satirlar.length} kayıt, eşlenmeyen sütun: ${eksik.length ? eksik.join(', ') : 'yok'}`);
  console.log('  ilk kayıt:', JSON.stringify(satirlar[0]).slice(0, 200));
  if (dryRun) return;
  if (!KEY) throw new Error('SUPABASE_SECRET ortam değişkeni gerekli');
  for (let i = 0; i < satirlar.length; i += BATCH) {
    const res = await fetch(`${URL_BASE}/rest/v1/${tablo}?on_conflict=${pk}`, {
      method: 'POST',
      headers: { apikey: KEY, Authorization: `Bearer ${KEY}`, 'Content-Type': 'application/json', Prefer: 'resolution=merge-duplicates,return=minimal' },
      body: JSON.stringify(satirlar.slice(i, i + BATCH)),
    });
    if (!res.ok) throw new Error(`${tablo} ${i}: ${res.status} ${await res.text()}`);
  }
  console.log(`  ${tablo} yüklendi.`);
}

for (const t of Object.keys(TABLOLAR)) await yukle(t);
console.log(dryRun ? 'Kuru çalıştırma tamam.' : 'Tamam.');
