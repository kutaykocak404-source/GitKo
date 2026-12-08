# GitKo — 1298 kuralları (spec ve şema eşleme)

Kaynak: OpenKO (1298 sürümü, `__VERSION = 1298`)
- Sunucu/istemci kodu: https://github.com/kutaykocak404-source/kutayonlinerepo (okuma kaynağı)
- Şema: https://github.com/Open-KO/OpenKO-db (`jsonSchema/`, 76 tablo, 70 saklı yordam)
- Not: Orijinal 1298 veritabanı MSSQL. GitKo Postgres. Tablo ve kolon mantığı alınır, sözdizimi Postgres olur.

Durum etiketleri:
- [OKUNDU] kaynak kodda doğrulandı
- [KISMEN] bir kısmı okundu, eksik kısım belirtildi
- [BEKLIYOR] henüz okunmadı

---

## 1. Mob drop ve kutu (loot)

### 1.1 Drop hesabı [OKUNDU]
Kaynak: `src/Server/AIServer/Npc.cpp` (~5975–6060)
- Altın: `iMoney = m_iMoney * rastgele(70..100) / 100`. Yani her ölümde taban paranın %70–100'ü.
- Altın 32767'yi geçerse 32000'e kırpılır (int16 sınırı).
- Eşya: mob'un drop grubu (`m_iItem`) ile eşleşen her tablo satırı için, her (eşya, oran) çifti için `rastgele(1..10000) <= oran` kontrolü. Oran 10000 üzerinden.
- Grup kodu: eşya ID < 100 ise `ItemProdution`, değilse `GetItemGroupNumber` ile grup çözülür.
- Ok (ARROW_MIN–ARROW_MAX aralığı) düşerse miktar 20, diğerleri 1.
- Kutu başına en fazla 6 eşya (`NPC_HAVE_ITEM_LIST = 6`).
- UYARI: Kaynak kodda `break` sadece iç döngüyü kırıyor, dış döngü devam ediyor. Bu durumda 6'dan fazla eşya dizisine yazılabilir. GitKo'da sınır mutlaka SQL tarafında garanti edilmeli.

GitKo karşılaştırması:
- Şans hesabı (`loot_roll`, `random()*10000 < chance*carpan`) 1298 ile aynı. Carpan 1.0 olmalı (şu an test için 10000).
- Altın: GitKo'da %70–100 rastgelelik var mı, kontrol edilmeli.

### 1.2 Kutu (bundle) yaşam döngüsü [KISMEN]
- Oluşturma: `src/Server/Ebenezer/AISocket.cpp`, `RecvNpcGiveItem` (AI sunucusu drop'u oyun sunucusuna iletir, `tDropTime` kaydedilir).
- Açma (`0x24`): `src/Server/Ebenezer/User.cpp`, `BundleOpenReq`. Kutu varlığı, ölü değil, menzil kontrolü (`MAX_LOOT_RANGE`).
- Alma (`0x26`): `ItemGet` (aynı dosyada, 1950 öncesi sürüm). Menzil, ticaret kontrolü, envantere ekleme ve kutudan silme.
- Süre sonu: bu repoda kutu silme/süre sonu kodu bulunamadı. [BEKLIYOR] Ebenezer'da bölge eşya temizliği aranmalı.

GitKo karşılaştırması:
- `loot_boxes.expires_at = now() + 60 seconds` sabit. 1298'de süre kanıtlanamadı, karar bize ait.

---

## 2. Seviye ve tecrübe [OKUNDU]

- Tablo: `LEVEL_UP` (`level` tinyint, `Exp` gerekli tecrübe). GitKo'da `level_up` zaten var.
- Seviye atlamada stat ve skill puanı (`src/Server/Ebenezer/User.cpp`, `LevelChange`):
  - 2–59. seviye: +3 stat
  - 60. seviye ve üzeri: +5 stat
  - Skill puanı: seviye ≥ 10 ve toplam skill < `2 × (seviye − 9)` ise +2
- GitKo'da kullanıcı isteğiyle farklı: 2. seviyeden itibaren +2 skill, sınır yok. Bu 1298'den SAPMA ve bilinçli bir karar. Spec'te işaretli kalsın.

---

## 3. Meslek değişimi ve skill puanı [KISMEN]

- Meslek değişimi: `CUser::ClassChange` (`User.cpp` ~7111). Opcode ile alt istekler (ClassChangeReq vb.).
- İndirim: `ClassChange` içinde puan ve skill puanı için indirim hesabı var (`money` değişkeni).
- Skill sıfırlama: `SkillPointResetRequest` (`User.cpp` ~9297). Minimum seviye, harcanan puan kontrolü, altın yeterliliği.
- Reset ücreti: `ClassChange` içinde, `CHANGE_MONEY_REQ` için: `money = (seviye × 2)^3.4`; 30 altı ×0.4, 60 üstü ×1.5, ulus indirimi varsa yarıya. [OKUNDU, eski 1975 repodan doğrulandı; 1298'de formül aynı mı, [BEKLIYOR]]
- GitKo'da reset ücreti şu an `seviye × 1000`. 1298 formülüne geçilmesi önerilir.
- Gerçek meslek değişimi bu sürümde eşya + NPC ile mi, yoksa başka şekilde mi, [BEKLIYOR] (ClassChange'in tam gövdesi okunmalı).

---

## 4. Yükseltme (örs / anvil) [KISMEN]

Kaynak: `src/Server/Ebenezer/User.cpp`, `CUser::ItemUpgrade` (~13486).

Doğrulanan kontroller, sırayla:
1. Ticaret açık değil (`m_sExchangeUser == -1`).
2. Kaynak eşya pozisyonu geçerli (`< HAVE_MAX`).
3. NPC var, `NPC_ANVIL` tipinde, aynı bölgede.
4. Mesafe: `MAX_INTERACTION_RANGE_SQUARED` içinde.
5. Gereken eşyalar (`ANVIL_REQ_MAX` kadar): pozisyon 255 ise boş; değilse pozisyon geçerli, eşya ID tabloda var, envanterde en az 1 adet.
6. Kullanılan pozisyonlar birbirinden farklı (`usedItemPositions`).

[BEKLIYOR] Devamı: tarif eşleşmesi (`item_upgrade` tablosu: `nNPCNum`, `nOriginItem`, `nReqItem1..8`, `nReqNoah`, `bRateType`, `nGenRate`, `nGiveItem`), başarı olasılığı (`itemup_probability` ve `nMaxSuccess`, `nMaxFail`, `nCurSuccess` mantığı), sonuç eşyası ve ücret düşümü.

GitKo'da yükseltme tabloları yok. Bu bölüm tamamlanınca tablo ve RPC eklenecek.

---

## 5. Büyü ve skill [BEKLIYOR]
- Tablolar: `magic`, `magic_type1` … `magic_type9`, `coefficient`, `battle`.
- Hasar formülü ve katsayılar okunmadı.

---

## 6. Karakter ve kullanıcı verisi [BEKLIYOR]
- Tablolar: `tb_user`, `userdata`, `userdata_skillshortcut`, `user_saved_magic`, `warehouse`, `start_position`.
- Yordamlar: `load_user_data`, `update_user_data`, `update_warehouse`, `skillshortcut_load/save`, `load_char_info`, `create_new_char`.

---

## 7. Şema eşleme (OpenKO → GitKo)

| OpenKO tablosu | GitKo karşılığı | Durum |
|---|---|---|
| `LEVEL_UP` | `level_up` | Var |
| `K_MONSTER_ITEM` | `monster_drops` | Var (sid / drop_index mantığı) |
| `K_MONSTER` | `monster_drops` içinde değil, ayrı tablo gerekir | [BEKLIYOR] |
| `ITEM_GROUP` | `item_groups` | Var (`20261207020000`) |
| `ITEM` | `items` | Var |
| `ITEM_UPGRADE` | yok | Eklenecek |
| `ITEMUP_PROBABILITY` | yok | Eklenecek |
| `MAGIC`, `MAGIC_TYPE1..9` | `magic`, `magic_type1` (kısmen) | Kısmen |
| `COEFFICIENT` | `class_coefficient` (benzer) | [BEKLIYOR] kontrol |
| `BATTLE` | yok | [BEKLIYOR] |
| `TB_USER`, `USERDATA` | `characters` ve auth | Kısmen |
| `WAREHOUSE` | yok | Eklenecek |
| `USERDATA_SKILLSHORTCUT` | yok | Eklenecek |
| `START_POSITION` | yok | Eklenecek |
| `ZONE_INFO` | `zones` | Kısmen |
| `MAKE_ITEM*`, `MAKE_WEAPON`, `MAKE_DEFENSIVE` | yok | Eklenecek (eşya üretimi) |
| `ITEM_EXCHANGE` | yok | [BEKLIYOR] |
| `KNIGHTS*`, `KING_*`, `RENTAL_*`, `WEB_ITEMMALL*` | Kapsam dışı (ilk aşama) | — |

---

## 8. Sıradaki adımlar
1. Yükseltme olasılık ve tarif kısmını oku (`ItemUpgrade` devamı, `itemup_probability.json`, `item_upgrade.json`).
2. `ClassChange` gövdesini oku, meslek değişimi kuralını netleştir.
3. Mob K_MONSTER tablosunu ekle (drop eşleme için).
4. Her bölümü GitKo'da migration olarak uygula, oyunda test et.
