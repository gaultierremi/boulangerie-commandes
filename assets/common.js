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

  // Tri des produits : catégories dans l'ordre de la boulangerie, puis familles regroupées (toutes les miches ensemble…)
  const CAT_ORDER = ['Pains', 'Sucrés', 'Biscuits', 'Salés', 'Farines'];
  const catRank = c => { const i = CAT_ORDER.indexOf(c); return i < 0 ? 99 : i; };
  const norm = s => String(s ?? '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
  const FAM_SKIP = new Set(['petit', 'petite', 'petits', 'petites', 'mini', 'gros', 'grosse', 'grand', 'grande', 'part', 'de', 'du', 'des', 'la', 'le', 'les', 'l', 'au', 'aux']);
  const famKey = name => { const w = norm(name).replace(/[^a-z0-9]+/g, ' ').split(' ').filter(Boolean); return (w.find(x => !FAM_SKIP.has(x)) || w[0] || '').replace(/s$/, ''); };
  function sortProducts(list) {
    const idx = new Map(list.map((p, i) => [p, i])), first = {};
    for (const p of list) { const k = p.category + '|' + famKey(p.name), r = (+p.sort || 0) * 1e4 + idx.get(p); if (!(k in first) || r < first[k]) first[k] = r; }
    const fk = p => p.category + '|' + famKey(p.name);
    return [...list].sort((a, b) => catRank(a.category) - catRank(b.category) || a.category.localeCompare(b.category) || first[fk(a)] - first[fk(b)] || (+a.sort || 0) - (+b.sort || 0) || idx.get(a) - idx.get(b));
  }
  // Recherche : masque les produits dont le nom ne contient pas tous les mots tapés
  function prodSearch(q) {
    const words = norm(q).trim().split(/\s+/).filter(Boolean);
    document.querySelectorAll('.prod[data-n]').forEach(el => { el.hidden = words.length > 0 && !words.every(w => el.dataset.n.includes(w)); });
    document.querySelectorAll('[data-grp]').forEach(g => { g.hidden = words.length > 0 && !g.querySelector('.prod[data-n]:not([hidden])'); });
    if (words.length) document.querySelectorAll('details.more').forEach(d => { d.open = true; });
    const none = document.getElementById('psearch-none'); if (none) none.hidden = !words.length || !!document.querySelector('.prod[data-n]:not([hidden])');
  }
  const searchBox = (q, ph = 'Rechercher un produit (ex. : miche)') => `<div class="card psearch"><input class="i" type="search" id="psearch" value="${h(q)}" placeholder="${h(ph)}" aria-label="Rechercher un produit" autocomplete="off"><p class="muted" id="psearch-none" hidden style="margin:8px 0 0">Aucun produit ne correspond.</p></div>`;
  window.B = { sb, ready, h, pad, ymd, parse, longDate, shortDate, dlText, eur, left, fmtQty, errText, toast, store, num, CAT_ORDER, catRank, norm, famKey, sortProducts, prodSearch, searchBox };
})();
