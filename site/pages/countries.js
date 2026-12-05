const rows = DATA.rows;
const cols = [
  ['n', 'Country'], ['r', 'Region'], ['i', 'Income'], ['k', 'Rounds'], ['span', 'Span'], ['years', 'Years available'],
  ['src', 'Data source'], ['acc', 'Best access'], ['harm', 'Harmonised with'], ['trk', 'Tracker (Grace)'],
];
const uniq = a => [...new Set(a)].sort();
fillSelect($('#f-region'), uniq(rows.map(r => r.r)), 'All regions');
fillSelect($('#f-income'), ['High', 'Upper-middle', 'Lower-middle', 'Low', 'Not classified'], 'All income groups');
fillSelect($('#f-fam'), DATA.families, 'All sources');
fillSelect($('#f-paper'), uniq(rows.flatMap(r => r.papers.map(p => p.p))), 'Any paper');
$('#f-tier').innerHTML = '<option value="">Any level</option>' + DATA.tiers.map(([k, l]) => `<option value="${k}">${l}</option>`).join('');
$('#f-acc').innerHTML = '<option value="">Any access</option>' + [6,5,4,3,2,1].map(k => `<option value="${k}">${ACCESS[k]} or better</option>`).join('');
$('#f-ins').innerHTML = '<option value="">Any instrument</option>' + [6,5,4,3,2].map(k => `<option value="${k}">${INSTR[k]} or better</option>`).join('');

const TIERNAME = Object.fromEntries(DATA.tiers);
const micro = r => r.tier === 'diary' || r.tier === 'bridgman' || r.tier === 'paper';

let sortKey = 'n', sortDesc = false, view = rows;
const text = r => [r.n, r.iso, r.r, ...r.rounds.map(x => x.d), ...r.papers.map(p => p.p)].join(' ').toLowerCase();

function apply() {
  const q = $('#q').value.trim().toLowerCase(), reg = $('#f-region').value, inc = $('#f-income').value,
    fam = $('#f-fam').value, pap = $('#f-paper').value, acc = +$('#f-acc').value || 0, ins = +$('#f-ins').value || 0,
    y0 = +$('#y0').value || 0, y1 = +$('#y1').value || 9999, diary = $('#c-diary').checked, tier = $('#f-tier').value, dls = $('#c-dls').checked;
  view = rows.filter(r =>
    (!q || text(r).includes(q)) && (!reg || r.r === reg) && (!inc || r.i === inc) &&
    (!fam || r.fams.includes(fam)) && (!pap || r.papers.some(p => p.p === pap)) &&
    (!acc || r.acc >= acc) && (!ins || r.ins >= ins) &&
    ((!$('#y0').value && !$('#y1').value) || r.rounds.some(x => x.b >= y0 && x.a <= y1)) &&
    (!diary || r.ins >= 5) && (!tier || r.tier === tier) && (!dls || r.dls));
  const val = r => ({ n: r.n, r: r.r, i: r.i, k: r.k, span: r.last || 0, years: r.first || 0, src: r.fams.length, acc: r.acc, harm: ['none','published','paper','bridgman','diary'].indexOf(r.tier), trk: r.pri }[sortKey]);
  view = [...view].sort((a, b) => { const x = val(a), y = val(b); const c = x < y ? -1 : x > y ? 1 : a.n.localeCompare(b.n); return sortDesc ? -c : c; });
  render();
}

function render() {
  const nR = view.reduce((s, r) => s + r.k, 0);
  $('#stats').innerHTML = [
    [view.length, 'countries shown'], [nR, 'survey rounds'],
    [view.filter(r => r.fams.some(f => f !== 'National TUS' && f !== 'World Bank EHCVM')).length, 'in an IPUMS or HETUS harmonised diary'],
    [view.filter(micro).length, 'with a microdata harmonisation'], [view.filter(r => r.tier === 'published' || r.tier === 'none').length, 'needing new crosswalk work'],
  ].map(([b, s]) => `<div class="stat"><b>${b}</b><span>${s}</span></div>`).join('');
  $('#count').textContent = `${view.length} of ${rows.length} countries`;
  $('#tbl thead').innerHTML = '<tr>' + cols.map(([k, l]) => `<th data-k="${k}" class="${sortKey === k ? 'sorted' + (sortDesc ? ' desc' : '') : ''}">${l}</th>`).join('') + '</tr>';
  $('#tbl tbody').innerHTML = view.map(rowHTML).join('');
}

function rowHTML(r) {
  const span = r.k ? (r.first === r.last ? r.first : `${r.first}–${r.last}`) : '—';
  const names = uniq(r.rounds.map(x => x.d));
  const src = r.fams.map(famPill).join('') + (r.dls ? pill('LFS panel', 'ok') : '') +
    `<details><summary>${names.length} dataset${names.length === 1 ? '' : 's'}</summary>${names.map(n => `<span class="paper">${esc(n)}</span>`).join('')}</details>`;
  const accCls = r.acc >= 5 ? 'ok' : r.acc >= 3 ? 'amber' : 'warn';
  let harm = pill(TIERNAME[r.tier], r.tier === 'diary' || r.tier === 'bridgman' ? 'ok' : r.tier === 'none' ? 'warn' : 'amber') + '<br>' + r.papers.map(p => `<span class="paper ${p.tu ? '' : 'notu'}" title="${esc(p.c)}"><b>${esc(p.p)}</b>${p.tu ? '' : ' (no time-use data)'}</span>`).join('');
  if (r.bridgman.length) harm += `<span class="paper muted">Bridgman crosswalk: ${r.bridgman.join(', ')}</span>`;
    const det = r.papers.filter(p => p.tu).map(p => `<span class="paper small muted">${esc(p.p)}: ${esc(p.c)}</span>`).join('');
  if (det) harm += `<details><summary>how they classified it</summary>${det}</details>`;
  const t = r.trk.length ? pill(r.pri === 'P1' ? 'P1 core diary' : r.pri, r.pri === 'P1' ? 'ok' : 'amber') +
    `<details><summary>${r.trk.length} tracker row${r.trk.length === 1 ? '' : 's'}</summary>${r.trk.map(x => `<span class="paper"><b>${esc(x.family)}</b>: ${esc(x.route)}. ${esc(x.next)}</span>`).join('')}</details>` : '<span class="muted">—</span>';
  return `<tr><td><b>${esc(r.n)}</b> <span class="muted mono">${r.iso}</span></td><td>${esc(r.r)}</td><td>${esc(r.i)}</td>
    <td class="num">${r.k}</td><td>${span}</td><td class="small">${esc(r.years.join(', '))}</td><td>${src}</td>
    <td>${pill(ACCESS[r.acc], accCls)}<br>${pill(INSTR[r.ins])}</td><td>${harm}</td><td>${t}</td></tr>`;
}

$('#tbl thead').addEventListener('click', e => {
  const th = e.target.closest('th'); if (!th) return;
  const k = th.dataset.k; if (sortKey === k) sortDesc = !sortDesc; else { sortKey = k; sortDesc = false; }
  apply();
});
$('#controls').addEventListener('input', apply);
$('#reset').onclick = () => { $$('#controls input[type=search],#controls input[type=number]').forEach(i => i.value = ''); $$('#controls select').forEach(s => s.value = ''); $$('#controls input[type=checkbox]').forEach(c => c.checked = false); apply(); };
$('#dl').onclick = () => {
  const head = ['iso3', 'country', 'region', 'income_group', 'rounds', 'first_year', 'last_year', 'years', 'harmonisation_level', 'source_families', 'datasets', 'best_access', 'best_instrument', 'harmonised_with', 'bridgman_crosswalk_years', 'lfs_panel_dls', 'tracker_priority'];
  download('time_use_countries.csv', toCSV(head, view.map(r => [r.iso, r.n, r.r, r.i, r.k, r.first, r.last, r.years.join('; '), TIERNAME[r.tier], r.fams.join('; '),
    uniq(r.rounds.map(x => x.d)).join('; '), ACCESS[r.acc], INSTR[r.ins], r.papers.filter(p => p.tu).map(p => p.p).join('; '), r.bridgman.join('; '), r.dls ? 'yes' : '', r.pri])), 'text/csv');
};
const qp = new URLSearchParams(location.search).get('q'); if (qp) $('#q').value = qp;
apply();
