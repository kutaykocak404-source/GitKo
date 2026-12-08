// Hesap oturum kilidi: ayni hesap bir yerde acikken baska yerden girilirse eski oturum dusurulur.
const KEY = 'ko-hesap-tok';
let timer = null, acik = false;

function tok() {
  let t = null;
  try { t = sessionStorage.getItem(KEY); } catch {}
  if (!t) {
    t = (crypto.randomUUID ? crypto.randomUUID() : String(Date.now()) + Math.random().toString(36).slice(2) + Math.random().toString(36).slice(2));
    try { sessionStorage.setItem(KEY, t); } catch {}
  }
  return t;
}

export async function oturumBaslat(sb) {
  if (acik) return true;
  const t = tok();
  const r = await sb.rpc('hesap_oturum_ac', { p_token: t });
  if (r.error || !r.data || r.data.ok !== true) {
    console.warn('hesap oturumu acilamadi', r.error || r.data);
    return false;
  }
  acik = true;
  timer = setInterval(async () => {
    const n = await sb.rpc('hesap_nabiz', { p_token: t });
    if (n.error) return;
    if (n.data && n.data.ok === false) await atildi(sb);
  }, 5000);
  return true;
}

async function atildi(sb) {
  clearInterval(timer); timer = null; acik = false;
  try { await sb.auth.signOut({ scope: 'local' }); } catch {}
  alert('Hesab\u0131n ba\u015fka bir yerden girildi\u011fi i\u00e7in oyundan \u00e7\u0131kar\u0131ld\u0131n.');
  location.reload();
}
