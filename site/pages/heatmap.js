const rows = DATA.rows, Y0 = 1961, Y1 = 2026, CW = 12, CH = 13, LW = 138;
const uniq = a => [...new Set(a)].sort();
fillSelect($('#f-region'), uniq(rows.map(r => r.r)), 'All regions');
fillSelect($('#f-fam'), DATA.families, 'All sources');
const FAMCOL = {'IPUMS MTUS':'#3b82f6','IPUMS ATUS':'#6366f1','Eurostat HETUS':'#16a34a','World Bank EHCVM':'#d97706','National TUS':'#64748b'};
const RAMP = {6:'#0e4a56',5:'#247d7c',4:'#56a8a0',3:'#9dd0c6',2:'#e07a5f',1:'#c9ced1'};
const STATUS = [['br','In the Bridgman crosswalk','#c2410c'],['dia','In an IPUMS / HETUS harmonised diary','#247d7c'],['nat','National or recall source, not harmonised','#d9c27a']];
const statusOf = x => x.br ? 'br' : x.fam.some(f => ['IPUMS MTUS','IPUMS ATUS','Eurostat HETUS'].includes(f)) ? 'dia' : 'nat';
const rank = {br: 3, dia: 2, nat: 1};
let view = 'country';

function colour(mode, rs, y) {
  // best round covering the year for the chosen mode
  let best = null, bs = -1;
  for (const x of rs) {
    const s = mode === 'status' ? rank[statusOf(x)] : mode === 'family' ? 10 - FAMILIES_ORDER(x) : mode === 'access' ? x.acc : x.ins;
    if (s > bs) { bs = s; best = x; }
  }
  const c = mode === 'status' ? STATUS.find(s => s[0] === statusOf(best))[2] : mode === 'family' ? FAMCOL[best.fam[0]] : RAMP[mode === 'access' ? best.acc : best.ins] || RAMP[1];
  return c;
}
const FAMILIES_ORDER = x => DATA.families.indexOf(x.fam[0]);

function legend(mode) {
  const items = mode === 'status' ? STATUS.map(s => [s[2], s[1]]) : mode === 'family' ? DATA.families.map(f => [FAMCOL[f], f]) :
    (mode === 'access' ? [6,5,4,3,2,1].map(k => [RAMP[k], ACCESS[k]]) : [6,5,4,3,2].map(k => [RAMP[k], INSTR[k]]));
  $('#legend').innerHTML = items.map(([c, l]) => `<span><i class="sw" style="background:${c}"></i>${esc(l)}</span>`).join('');
}

function draw() {
  const mode = $('#color').value, reg = $('#f-region').value, fam = $('#f-fam').value, sort = $('#sort').value;
  $('#l-color').style.display = $('#l-sort').style.display = view === 'country' ? '' : 'none';
  if (view === 'country') drawCountries(mode, reg, fam, sort); else drawRegions(reg, fam);
}

function axis(top) {
  let s = '';
  for (let y = Y0; y <= Y1; y++) if (y % 5 === 0) s += `<text x="${LW + (y - Y0) * CW + CW / 2}" y="${top - 6}" font-size="9" text-anchor="middle" fill="currentColor" opacity=".7">${y}</text>`;
  return s;
}

function drawCountries(mode, reg, fam, sort) {
  legend(mode);
  let rs = rows.filter(r => r.k && (!reg || r.r === reg) && (!fam || r.fams.includes(fam)));
  const key = { name: r => r.n, last: r => -r.last, k: r => -r.k }[sort];
  rs.sort((a, b) => a.r.localeCompare(b.r) || (key(a) < key(b) ? -1 : key(a) > key(b) ? 1 : a.n.localeCompare(b.n)));
  const top = 22, H = top + rs.length * CH + uniq(rs.map(r => r.r)).length * 14 + 6, W = LW + (Y1 - Y0 + 1) * CW + 6;
  let s = `<svg width="${W}" height="${H}" role="img" aria-label="Coverage by country and year" style="color:var(--ink)">` + axis(top);
  let y = top, lastReg = null;
  for (const r of rs) {
    if (r.r !== lastReg) { lastReg = r.r; y += 14; s += `<text x="0" y="${y - 3}" font-size="10" font-weight="600" fill="currentColor" opacity=".85" font-family="IBM Plex Sans Condensed,sans-serif">${esc(r.r.toUpperCase())}</text>`; }
    s += `<text x="${LW - 6}" y="${y + CH - 3}" font-size="10" text-anchor="end" fill="currentColor">${esc(r.n)}</text>`;
    for (let yr = Y0; yr <= Y1; yr++) {
      const cov = r.rounds.filter(x => x.a <= yr && yr <= x.b);
      const x = LW + (yr - Y0) * CW;
      if (!cov.length) { s += `<rect x="${x}" y="${y}" width="${CW - 1}" height="${CH - 1}" rx="2" fill="currentColor" opacity=".06"/>`; continue; }
      const solid = cov.some(c => c.a === yr || c.b === yr);
      s += `<rect class="cell" data-i="${rows.indexOf(r)}" data-y="${yr}" x="${x}" y="${y}" width="${CW - 1}" height="${CH - 1}" rx="2" fill="${colour(mode, cov, yr)}" opacity="${solid ? 1 : .5}"/>`;
    }
    y += CH;
  }
  $('#hm').innerHTML = s + '</svg>';
}

function drawRegions(reg, fam) {
  const regions = uniq(rows.map(r => r.r)).filter(r => !reg || r === reg);
  const cnt = {}, who = {};
  let mx = 1;
  for (const g of regions) for (let yr = Y0; yr <= Y1; yr++) {
    const w = rows.filter(r => r.r === g && (!fam || r.fams.includes(fam)) && r.rounds.some(x => x.a <= yr && yr <= x.b && (!fam || x.fam.includes(fam)))).map(r => r.n);
    cnt[g + yr] = w.length; who[g + yr] = w; mx = Math.max(mx, w.length);
  }
  const ramp = ['#d3e9e4', '#9dd0c6', '#56a8a0', '#247d7c', '#0e4a56'];
  $('#legend').innerHTML = `<span>Countries with a round in the field that year:</span>` +
    ramp.map((c, i) => `<span><i class="sw" style="background:${c}"></i>${Math.max(1, Math.round(mx * i / 5) + 1)}–${Math.round(mx * (i + 1) / 5)}</span>`).join('');
  const CW2 = 14, CH2 = 26, top = 22, W = 200 + (Y1 - Y0 + 1) * CW2 + 6, H = top + regions.length * CH2 + 6;
  let s = `<svg width="${W}" height="${H}" style="color:var(--ink)">`;
  for (let yr = Y0; yr <= Y1; yr++) if (yr % 5 === 0) s += `<text x="${200 + (yr - Y0) * CW2 + CW2 / 2}" y="${top - 6}" font-size="9" text-anchor="middle" fill="currentColor" opacity=".7">${yr}</text>`;
  regions.forEach((g, i) => {
    const y = top + i * CH2;
    s += `<text x="194" y="${y + 17}" font-size="11" text-anchor="end" fill="currentColor">${esc(g)}</text>`;
    for (let yr = Y0; yr <= Y1; yr++) {
      const n = cnt[g + yr], x = 200 + (yr - Y0) * CW2;
      const c = n ? ramp[Math.min(4, Math.floor((n - 1) / mx * 5))] : null;
      s += c ? `<rect class="rcell" data-g="${esc(g)}" data-y="${yr}" x="${x}" y="${y}" width="${CW2 - 1}" height="${CH2 - 2}" rx="2" fill="${c}"/>` :
        `<rect x="${x}" y="${y}" width="${CW2 - 1}" height="${CH2 - 2}" rx="2" fill="currentColor" opacity=".06"/>`;
    }
  });
  $('#hm').innerHTML = s + '</svg>';
  $('#hm').__who = who;
}

$('#hm').addEventListener('mousemove', e => {
  const c = e.target.closest('.cell,.rcell'); if (!c) return hideTip();
  const yr = +c.dataset.y;
  if (c.classList.contains('rcell')) {
    const w = $('#hm').__who[c.dataset.g + yr];
    return showTip(e, `<b>${esc(c.dataset.g)} · ${yr}</b><br>${w.length} countries<br><span style="opacity:.85">${esc(w.join(', '))}</span>`);
  }
  const r = rows[+c.dataset.i], cov = r.rounds.filter(x => x.a <= yr && yr <= x.b);
  const pp = r.papers.filter(p => p.tu).map(p => p.p);
  showTip(e, `<b>${esc(r.n)} · ${yr}</b>` + cov.map(x => `<br>${esc(x.d)}<br><span style="opacity:.85">${esc(x.l)} · ${esc(x.fam.join(' + '))} · ${esc(INSTR[x.ins])} · ${esc(ACCESS[x.acc])}${x.br ? ' · in Bridgman crosswalk' : ''}</span>`).join('') +
    `<br><span style="opacity:.85">Harmonised with (country-level): ${pp.length ? esc(pp.join('; ')) : 'none yet'}</span>`);
});
$('#hm').addEventListener('mouseleave', hideTip);
$('#hm').addEventListener('click', e => { const c = e.target.closest('.cell'); if (c) location.href = 'countries.html?q=' + encodeURIComponent(rows[+c.dataset.i].n); });
$$('#viewtabs .tab').forEach(b => b.onclick = () => { view = b.dataset.v; $$('#viewtabs .tab').forEach(t => t.setAttribute('aria-selected', t === b)); draw(); });
['color', 'sort', 'f-region', 'f-fam'].forEach(id => $('#' + id).addEventListener('input', draw));
draw();
