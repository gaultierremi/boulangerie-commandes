// Outils partagés par la page client et la page admin
(function () {
  const cfg = window.CONFIG || {};
  const ready = cfg.SUPABASE_URL && !String(cfg.SUPABASE_URL).includes('A_REMPLIR');
  const sb = ready ? supabase.createClient(cfg.SUPABASE_URL, cfg.SUPABASE_ANON_KEY) : null;

  const h = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const pad = n => String(n).padStart(2, '0');
  const ymd = d => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
  const parse = s => { const [y, m, d] = s.split('-').map(Number); return new Date(y, m - 1, d); };
  const longDate = ds => parse(ds).toLocaleDateString('fr-BE', { weekday: 'long', day: 'numeric', month: 'long' });
  const dlText = iso => new Date(iso).toLocaleString('fr-BE', { weekday: 'long', day: 'numeric', hour: '2-digit', minute: '2-digit' });
  const eur = n => (+n || 0).toLocaleString('fr-BE', { style: 'currency', currency: 'EUR' });
  function left(iso) {
    const m = Math.round((new Date(iso) - new Date()) / 60000);
    if (m <= 0) return '';
    const j = Math.floor(m / 1440), hh = Math.floor(m % 1440 / 60), mm = m % 60;
    return 'encore ' + (j ? j + ' j ' : '') + (hh ? hh + ' h ' : '') + (j ? '' : mm + ' min');
  }
  function fmtQty(q, u) {
    q = Math.round(q * 100) / 100;
    const f = x => x.toLocaleString('fr-BE', { maximumFractionDigits: 2 });
    if (u === 'g' && q >= 1000) return f(q / 1000) + ' kg';
    if (u === 'ml' && q >= 1000) return f(q / 1000) + ' l';
    if (u === 'pièce') return Math.ceil(q).toLocaleString('fr-BE') + ' pc';
    return f(q) + ' ' + u;
  }
  const MSG = {
    CODE_INVALIDE: 'Code incorrect ou compte désactivé.',
    COMMANDES_CLOTUREES: 'Trop tard : les commandes pour ce jour sont clôturées.',
    QUANTITE_INVALIDE: 'Une quantité n\'est pas valable.',
    PRODUIT_INVALIDE: 'Un produit n\'est plus disponible. Rechargez la page.',
    ACCES_REFUSE: 'Accès refusé.',
    'Invalid login credentials': 'E-mail ou mot de passe incorrect.',
    'User already registered': 'Un compte existe déjà avec cette adresse. Connectez-vous.',
    'Password should be at least': 'Le mot de passe doit faire au moins 6 caractères.',
    'Signups not allowed': 'Les inscriptions sont fermées pour le moment.',
    'Email not confirmed': 'Adresse e-mail pas encore confirmée.',
    '23503': 'Impossible : cet élément est utilisé ailleurs (commande ou recette). Masquez-le plutôt.',
    '23505': 'Ce code ou ce nom existe déjà.'
  };
  function errText(e) {
    if (!e) return '';
    const m = e.message || String(e);
    for (const k in MSG) if (m.includes(k) || e.code === k) return MSG[k];
    if (/fetch|network/i.test(m)) return 'Pas de connexion. Réessayez dans un instant.';
    return 'Erreur : ' + m;
  }
  function toast(t) {
    let e = document.getElementById('toast');
    if (!e) { e = document.createElement('div'); e.id = 'toast'; e.className = 'toast'; document.body.appendChild(e); }
    e.textContent = t; e.classList.add('on'); clearTimeout(toast.t); toast.t = setTimeout(() => e.classList.remove('on'), 2600);
  }
  const store = {
    get: k => { try { return localStorage.getItem(k); } catch (e) { return null; } },
    set: (k, v) => { try { localStorage.setItem(k, v); } catch (e) {} },
    del: k => { try { localStorage.removeItem(k); } catch (e) {} }
  };
  const num = (n, d = 3) => (+n || 0).toLocaleString('fr-BE', { maximumFractionDigits: d });
  const shortDate = ds => parse(ds).toLocaleDateString('fr-BE', { weekday: 'short', day: 'numeric', month: 'short' });
  window.B = { sb, ready, h, pad, ymd, parse, longDate, shortDate, dlText, eur, left, fmtQty, errText, toast, store, num };
})();
