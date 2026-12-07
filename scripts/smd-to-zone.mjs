// SMD (KO harita) → zone paketi dönüştürücü.
// Kullanım: node scripts/smd-to-zone.mjs <girdi.smd> <çıktı_klasörü> [tabanZone=zones/moradon]
//
// SMD düzeni (SMDFile.cpp'den):
//   int mapSize | float unitDist | float heights[N*N]
//   int olayAdedi | olay[adet] (27 bayt/kayıt, byLife hariç)
//   short tiles[N*N]
//   regen (int adet, 20 bayt/kayıt) | warp (int adet, WARP_INFO kayıtları)
//
// Çıktı (zone formatı, js/terrain.js ile uyumlu):
//   terrain.bin = float32 heights[N*N] + uint32 bits[N*N]   (bits = 1 | tile<<11)
//   meta.json   = taban meta, size/tileSize/worldSize güncel
//   tiles.bin, colormap.png, water.bin, sky/ taban zone'dan kopyalanır (karo dokuları taban zone'un)
//   objects/olaylar.json = SMD olay kayıtları (konum, npc, tür) — nesne modelleri henüz eşlenmedi

import fs from 'node:fs';
import path from 'node:path';

const [, , girdi, cikti, taban = 'zones/moradon'] = process.argv;
if (!girdi || !cikti) { console.error('Kullanım: node scripts/smd-to-zone.mjs <girdi.smd> <çıktı_klasörü> [tabanZone]'); process.exit(1); }

const buf = fs.readFileSync(girdi);
const N = buf.readInt32LE(0);
const unit = buf.readFloatLE(4);
if (!(N > 1 && N < 4096) || !(unit > 0)) throw new Error(`Geçersiz SMD başlığı: N=${N}, unit=${unit}`);

// yükseklikler
const hOff = 8;
const heights = new Float32Array(N * N);
for (let i = 0; i < N * N; i++) heights[i] = buf.readFloatLE(hOff + i * 4);

// çarpışma verisi: float genişlik, float uzunluk, int yüz sayısı, yüzler (yüz × 3 × Vector3[12 bayt])
let p = hOff + N * N * 4;
const carpYuzSayisi = buf.readInt32LE(p + 8);
p += 12 + carpYuzSayisi * 3 * 12;

// olaylar (27 bayt/kayıt)
const EV = 27;
const olayAdedi = buf.readInt32LE(p); p += 4;
const olaylar = [];
for (let i = 0; i < olayAdedi; i++, p += EV) {
  olaylar.push({
    nation: buf.readInt32LE(p),
    index: buf.readInt16LE(p + 4),
    type: buf.readInt16LE(p + 6),
    npc: buf.readInt16LE(p + 8),
    status: buf.readInt16LE(p + 10),
    x: buf.readFloatLE(p + 12),
    y: buf.readFloatLE(p + 16),
    z: buf.readFloatLE(p + 20),
  });
}

// karo (tile) dizisi: short N*N
const tiles = new Uint16Array(N * N);
for (let i = 0; i < N * N; i++) tiles[i] = buf.readUInt16LE(p + i * 2) & 1023;
p += N * N * 2;

// doğrulama: tile id'leri taban zone'un karo sayısının içinde mi?
const tabanMeta = JSON.parse(fs.readFileSync(path.join(taban, 'meta.json'), 'utf8'));
const maxTile = tiles.reduce((m, v) => (v > m ? v : m), 0);
const hepsiTanimli = tiles.every((v) => v <= 1023);
console.log(`N=${N} birim=${unit}m toplam=${N * unit}m olay=${olaylar.length} maxTile=${maxTile} (taban tileCount=${tabanMeta.tileCount})`);
if (maxTile >= tabanMeta.tileCount) console.warn(`UYARI: bazı tile id'leri (${maxTile}) taban karo sayısını (${tabanMeta.tileCount}) aşıyor. Karo eşlemesi gerekebilir.`);
if (!hepsiTanimli) console.warn('UYARI: tile değerleri 10 bit sınırını aşıyor.');

// terrain.bin
// SMD karo ID'leri (0..28058) taban zone'un 226 karo katmanına doğrudan eşlenmiyor.
// Bu yüzden şimdilik bits = 0: istemci renk haritasını (colormap.png) kullanır.
// Karo eşlemesi bulunduğunda bits = 1 | (eşlenmişKaro << 11) yapılacak.
const bits = new Uint32Array(N * N);
void tiles;

fs.mkdirSync(path.join(cikti, 'objects'), { recursive: true });
const bin = Buffer.concat([Buffer.from(heights.buffer), Buffer.from(bits.buffer)]);
fs.writeFileSync(path.join(cikti, 'terrain.bin'), bin);

// meta: taban meta'yı al, boyutu SMD'ye göre güncelle
const meta = { ...tabanMeta, size: N, tileSize: unit, worldSize: (N - 1) * unit };
fs.writeFileSync(path.join(cikti, 'meta.json'), JSON.stringify(meta));

// karo dokuları, renk haritası, su ve gökyüzü taban zone'dan
for (const f of ['tiles.bin', 'colormap.png', 'water.bin', 'ka_water.png', 'caustics.png']) {
  const kaynak = path.join(taban, f);
  if (fs.existsSync(kaynak)) fs.copyFileSync(kaynak, path.join(cikti, f));
}
if (fs.existsSync(path.join(taban, 'sky'))) fs.cpSync(path.join(taban, 'sky'), path.join(cikti, 'sky'), { recursive: true });

fs.writeFileSync(path.join(cikti, 'objects', 'olaylar.json'), JSON.stringify(olaylar, null, 1));
console.log(`Yazıldı: ${cikti} (terrain.bin ${bin.length} bayt)`);
