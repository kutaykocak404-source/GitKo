// Quest sistemi: config yükleyici + HUD tracker paneli + NPC teslim diyalogu.
// Sunucu yetkili; istemci yalnız gösterir ve kullanıcı aksiyonlarını RPC'ye iletir.

import { hud } from './hud.js';

let _sb = null, _char = null;

async function _ensureBoot() {
  if (_sb && _char) return;
  const boot = window.KO_BOOT ? await window.KO_BOOT : null;
  if (boot) { _sb = boot.sb; _char = boot.character; }
}

export function questInit(sb, character) { _sb = sb; _char = character; }

let CONFIG = null; let CONFIG_P = null;

/** questconfig.json'u istemci tarafında yükler ve doğrular. Sunucu zaten kendi kopyasını kullanır. */
export class QuestConfigLoader {
  static async load() {
    if (CONFIG) return CONFIG;
    CONFIG_P ||= fetch('./assets/questconfig.json', { cache: 'no-cache' })
      .then((r) => (r.ok ? r.json() : null))
      .then((j) => (CONFIG = QuestConfigLoader.validate(j)))
      .catch(() => (CONFIG = null));
    return CONFIG_P;
  }
  static validate(c) {
    if (!c || typeof c !== 'object' || !c.quests) return null;
    for (const [id, q] of Object.entries(c.quests)) {
      if (!q.id || q.id !== id) return null;
      if (!Array.isArray(q.targets) || q.targets.length === 0) return null;
      for (const t of q.targets) {
        if (!t.key || !t.name || typeof t.count !== 'number' || t.count <= 0) return null;
      }
    }
    return c;
  }
  static get(questId) { return CONFIG?.quests?.[questId] || null; }
}

/** Sunucudan güncel durum (sayaç + status) çeker. */
export async function questDurumCek(questId) {
  await _ensureBoot();
  const { data, error } = await _sb.rpc('quest_durum', { p_char: _char.id, p_quest: questId });
  if (error || !data?.ok) return null;
  return data;
}

export async function questAl(questId) {
  const { data, error } = await _sb.rpc('quest_al', { p_char: _char.id, p_quest: questId });
  if (error) return { ok: false, reason: error.message };
  return data;
}

export async function questTamamla(questId) {
  const { data, error } = await _sb.rpc('quest_tamamla', { p_char: _char.id, p_quest: questId });
  if (error) return { ok: false, reason: error.message };
  return data;
}

// ---------- HUD TRACKER PANELI ----------

let trackerEl = null; let trackerTimer = null; let aktifQuest = null;

function trackerKur() {
  if (trackerEl) return trackerEl;
  trackerEl = document.createElement('div');
  trackerEl.id = 'ko-quest-tracker';
  Object.assign(trackerEl.style, {
    position: 'fixed', top: '140px', right: '12px', minWidth: '220px',
    background: 'rgba(0,0,0,0.75)', color: '#fff', border: '1px solid #8b7a3e',
    borderRadius: '4px', padding: '8px 10px', font: '12px Arial, sans-serif',
    zIndex: '40', display: 'none', boxShadow: '0 2px 10px rgba(0,0,0,0.5)'
  });
  document.body.append(trackerEl);
  return trackerEl;
}

function trackerCiz(durum) {
  if (!durum || durum.status === 'COMPLETED' || durum.status === 'LOCKED' || durum.status === 'AVAILABLE') {
    if (trackerEl) trackerEl.style.display = 'none';
    return;
  }
  const el = trackerKur();
  const q = durum.config;
  const hazir = durum.status === 'READY_TO_COMPLETE';
  const satirlar = (durum.targets || []).map((t) => {
    const cnt = Number(durum.counters?.[t.key] || 0);
    const tam = cnt >= t.count;
    return `<div style="display:flex;justify-content:space-between;margin:2px 0;color:${tam ? '#9bd470' : '#ddd'}">
      <span>${t.name}</span><span>${cnt}/${t.count}</span></div>`;
  }).join('');
  el.innerHTML = `
    <div style="color:#ffd27f;font-weight:bold;margin-bottom:6px">${q.name}</div>
    <div style="font-size:11px;color:#bbb;margin-bottom:6px">${q.description || ''}</div>
    ${satirlar}
    ${hazir ? '<div style="margin-top:6px;color:#ffd27f;text-align:center">[Return to the Class Master]</div>' : ''}
  `;
  el.style.display = 'block';
}

/** Takibi başlat (periyodik sunucu sorgusu). Oyuna girişte ve görev alınca çağır. */
export async function trackerBaslat(questId = 'class_unlock_10') {
  aktifQuest = questId;
  await trackerYenile();
  if (trackerTimer) clearInterval(trackerTimer);
  trackerTimer = setInterval(trackerYenile, 5000);
}

export async function trackerYenile() {
  if (!aktifQuest) return;
  const d = await questDurumCek(aktifQuest);
  trackerCiz(d);
}

export function trackerKapat() {
  if (trackerTimer) { clearInterval(trackerTimer); trackerTimer = null; }
  if (trackerEl) trackerEl.style.display = 'none';
  aktifQuest = null;
}

// Mob öldüğünde sayaç anında güncellensin (combat.js dispatch'i)
addEventListener('ko-mob-oldurdum', () => { if (aktifQuest) trackerYenile(); });

// ---------- NPC TESLIM EKRANI ----------

/** Class Master NPC tıklandığında bu panel açılır. */
export async function sinifMasterPanelAc() {
  await QuestConfigLoader.load();
  const d = await questDurumCek('class_unlock_10');
  if (!d) return hud.notice?.('Server error', 'hata');

  const pen = document.createElement('div');
  Object.assign(pen.style, {
    position: 'fixed', left: '50%', top: '50%', transform: 'translate(-50%,-50%)',
    minWidth: '420px', maxWidth: '520px', background: 'rgba(14,10,6,0.95)',
    color: '#fff', border: '2px solid #8b7a3e', borderRadius: '6px',
    padding: '18px 22px', font: '13px Arial, sans-serif', zIndex: '100'
  });

  const kapat = () => pen.remove();
  const q = d.config;
  const hazir = d.status === 'READY_TO_COMPLETE';
  const tamam = d.status === 'COMPLETED';
  const kilit = d.status === 'LOCKED';
  const mevcut = d.status === 'AVAILABLE';
  const devam = d.status === 'IN_PROGRESS';

  let govde = '';
  if (tamam) {
    govde = '<div style="color:#9bd470">You have already completed this trial.</div>';
  } else if (kilit) {
    govde = `<div style="color:#e59b9b">You must reach level ${q.requiredLevel} first.<br>Current level: ${d.myLevel}</div>`;
  } else if (mevcut) {
    const satirlar = (q.targets || []).map((t) => `<li>${t.name} × ${t.count}</li>`).join('');
    const odul = q.rewards?.gold || 0;
    const agaclar = (q.rewards?.skillTrees?.[String(d.config?.myClass || '')] || []).join(', ');
    govde = `<div>${q.description}</div><ul style="margin:10px 0">${satirlar}</ul>
      <div style="color:#ffd27f">Reward: ${odul.toLocaleString('en-US')} Noah${agaclar ? ' · Unlocks: ' + agaclar : ''}</div>`;
  } else if (devam || hazir) {
    const satirlar = (d.targets || []).map((t) => {
      const cnt = Number(d.counters?.[t.key] || 0);
      const tam = cnt >= t.count;
      return `<li style="color:${tam ? '#9bd470' : '#ddd'}">${t.name}: ${cnt}/${t.count}</li>`;
    }).join('');
    govde = `<ul style="margin:10px 0">${satirlar}</ul>` + (hazir
      ? '<div style="color:#ffd27f">All targets completed. Receive your reward.</div>'
      : '<div style="color:#bbb">Continue hunting around Moradon.</div>');
  }

  let dugmeler = '';
  if (mevcut) dugmeler = '<button data-k="al" style="padding:6px 16px">Accept Quest</button>';
  else if (hazir) dugmeler = '<button data-k="tamamla" style="padding:6px 16px;background:#8b7a3e;color:#fff;border:none">Claim Reward</button>';
  dugmeler += '<button data-k="kapat" style="padding:6px 16px;margin-left:8px">Close</button>';

  pen.innerHTML = `
    <div style="color:#ffd27f;font-weight:bold;font-size:15px;margin-bottom:10px">${q.name}</div>
    <div>${govde}</div>
    <div style="margin-top:14px;text-align:right">${dugmeler}</div>
  `;
  document.body.append(pen);

  pen.querySelector('[data-k="kapat"]')?.addEventListener('click', kapat);
  pen.querySelector('[data-k="al"]')?.addEventListener('click', async () => {
    const r = await questAl('class_unlock_10');
    if (!r?.ok) return hud.notice?.(r?.reason || 'error', 'hata');
    hud.info?.('Quest accepted.', 'beceri');
    trackerBaslat('class_unlock_10');
    kapat();
  });
  pen.querySelector('[data-k="tamamla"]')?.addEventListener('click', async () => {
    const r = await questTamamla('class_unlock_10');
    if (!r?.ok) return hud.notice?.(r?.reason || 'error', 'hata');
    const odul = r.gold ? `+${Number(r.gold).toLocaleString('en-US')} Noah` : '';
    const dallar = (r.unlockedTrees || []).join(', ');
    hud.info?.(`Quest complete! ${odul}${dallar ? ' · Unlocked: ' + dallar : ''}`, 'beceri');
    trackerKapat();
    kapat();
  });
}
