const STATES = [
  ['B', 'Self-employed', 'Proprietors, own-account workers and employers. Unpaid family workers count here only if they work 15 or more hours a week (a rule worth testing as a sensitivity choice).'],
  ['W', 'Wage worker', 'Works for someone else for pay.'],
  ['U', 'Unemployed', 'ILO three-part test: no job, actively looked in the last 4 weeks, available to start. Temporarily absent (sick, holiday) stays in B or W. Laid off counts as U.'],
  ['N', 'Inactive', 'Everyone else: students, homemakers, retired, discouraged workers.'],
];
const SC = {B: '#c2410c', W: '#b45309', U: '#4f46e5', N: '#6b7280'};
$('#states').innerHTML = STATES.map(([k, n, d]) => `<div class="card" style="display:flex;gap:12px"><div style="font:700 2rem var(--f-display);color:${SC[k]};width:2rem">${k}</div><div><b>${n}</b><div class="small muted">${d}</div></div></div>`).join('');

const KEY = {fls: ['NW', 'NB', 'WN', 'BN']};
const NOTE = {EU: 'Employment to unemployment (BU, WU)', EN: 'Employment to inactivity (BN, WN)', UE: 'Unemployment to employment (UB, UW)', NE: 'Inactivity to employment (NB, NW)',
  NW: 'Entry into wage work from inactivity', NB: 'Entry into self-employment from inactivity', WN: 'Exit from wage work to inactivity', BN: 'Exit from self-employment to inactivity'};
const EMP = ['B', 'W'];
const isKey = (t, h) => h === 'paper'
  ? (EMP.includes(t[0]) && ['U', 'N'].includes(t[1])) || (['U', 'N'].includes(t[0]) && EMP.includes(t[1]))
  : KEY.fls.includes(t);
let hl = 'paper';
function matrix() {
  const L = ['B', 'W', 'U', 'N'];
  let h = '<table class="dt" style="text-align:center"><thead><tr><th style="cursor:default">from \\ to</th>' + L.map(x => `<th style="cursor:default;text-align:center">${x}</th>`).join('') + '</tr></thead><tbody>';
  for (const a of L) { h += `<tr><th style="cursor:default">${a}</th>`; for (const b of L) { const t = a + b, on = isKey(t, hl);
    h += `<td data-t="${t}" style="font:600 1rem var(--f-mono);${on ? 'background:var(--accent);color:var(--accent-ink)' : a === b ? 'color:var(--muted)' : ''}">${t}</td>`; } h += '</tr>'; }
  $('#matrix').innerHTML = h + '</tbody></table>';
}
matrix();
$$('#hl .tab').forEach(b => b.onclick = () => { hl = b.dataset.h; $$('#hl .tab').forEach(t => t.setAttribute('aria-selected', t === b)); matrix(); });
$('#matrix').addEventListener('mousemove', e => { const c = e.target.closest('[data-t]'); if (!c) return hideTip(); const t = c.dataset.t;
  const grp = ['B', 'W'].includes(t[0]) && ['B', 'W'].includes(t[1]) ? 'Stays in employment' : t[0] === t[1] ? 'Stays in the same state' : '';
  const key = (['B','W'].includes(t[0]) ? 'E' : t[0]) + (['B','W'].includes(t[1]) ? 'E' : t[1]);
  showTip(e, `<b>${t}</b><br>${esc(NOTE[t] || NOTE[key] || grp || 'Moves between states')}`); });
$('#matrix').addEventListener('mouseleave', hideTip);

const STEPS = [
  ['Read and harmonise', 'CrossSection_[Country].dta', 'Raw LFS file to common schema. Ages 16–65. Education to 7 bins, occupation to ISCO-08, industry to indgen, employment status to B/W/U/N, hours, earnings, formality, firm size.'],
  ['Split old and new', 'RawPanel_[Country].dta', 'For each person seen in a quarter, create the "next quarter" copy: take the later appearance, shift its date back one quarter, suffix its variables _t1. Uses the rotation group where known.'],
  ['Match and validate', 'in the same file', 'Join on person ID × date. Reject pairs whose age differs by more than 2 years or whose sex differs, and non-unique matches. If over 10–15% of matches fail, the rotation handling is wrong.'],
  ['Rake the weights', 'AdjPanel (adj_weight)', 'The matched sample is not the same as the cross-section. Re-weight to the cross-sectional age × sex and education × employment totals (survwgt rake, up to 100 iterations).'],
  ['Label and save', 'AdjPanel_[Country].dta', 'Build the two-letter transition code (for example NW), keep analysis variables, label everything, record median weight change.'],
];
$('#steps').innerHTML = STEPS.map(([t, f, d], i) => `<div class="card"><div class="eyebrow">Step ${i + 1}</div><h3>${t}</h3><div class="small mono muted" style="margin:2px 0 6px">${f}</div><div class="small">${d}</div></div>`).join('');

$('#edu').innerHTML = ['No primary', 'Some primary', 'Primary complete', 'Some secondary', 'Secondary complete', 'Some tertiary', 'Tertiary complete'].map((l, i) => `<div><span class="pill mono">${i + 1}</span> ${l}</div>`).join('');
$('#ind').innerHTML = [['10', 'Agriculture', 'Agriculture'], ['20', 'Mining', 'Manufacturing'], ['30–50', 'Food, textile, other manufacturing', 'Manufacturing'], ['60–120', 'Utilities, construction, trade, transport, communications, finance, services', 'Services']]
  .map(([c, l, s]) => `<div><span class="pill mono">${c}</span> ${l} <span class="muted">→ ${s}</span></div>`).join('');

const GROUPS = [
  ['Freely available online', 'Albania, Bolivia, Chile, Costa Rica, Dominican Republic, Ecuador, Georgia, Guyana, India (PLFS), Mexico, Mongolia, Nicaragua, Palestine, Paraguay, Peru, South Africa, United Kingdom, United States'],
  ['EU application required (Eurostat)', 'Austria, Bulgaria, Croatia, Cyprus, Czech Republic, Denmark, Estonia, France, Greece, Hungary, Iceland, Ireland, Italy, Latvia, Lithuania, Luxembourg, Malta, Netherlands, Poland, Portugal, Romania, Slovak Republic, Slovenia, Spain, Sweden'],
  ['Personal correspondence', 'Argentina, Botswana, Brazil, Switzerland'],
];
$('#ctry').innerHTML = GROUPS.map(([t, c]) => `<div class="card"><h3>${t}</h3><div style="margin-top:6px">${c.split(', ').map(x => pill(x)).join('')}</div></div>`).join('') +
  `<div class="card small muted">Grouping from the replication package notes. India uses only the 2017–18 PLFS, the first wave with a rotating-panel design. Chile and Mexico go back to 1986 and 1995; the United States to 1976. See the <a href="countries.html">country table</a> for time-use coverage of the same countries.</div>`;

const V = DATA.vars;
fillSelect($('#vav'), [...new Set(V.map(v => v.availability).filter(Boolean))], 'Any');
function vars() {
  const q = $('#vq').value.toLowerCase(), a = $('#vav').value;
  const rs = V.filter(v => (!a || v.availability === a) && (!q || Object.values(v).join(' ').toLowerCase().includes(q)));
  $('#vt tbody').innerHTML = rs.map(v => `<tr><td class="mono"><b>${esc(v.variable)}</b></td><td>${esc(v.type)}</td><td class="small">${esc(v.values)}</td><td>${esc(v.description)}</td><td class="small">${esc(v.female_labour_supply_relevance)}</td><td>${pill(v.availability || '—', v.availability === 'All countries' ? 'ok' : v.availability === 'Most countries' ? '' : 'amber')}</td></tr>`).join('');
  $('#vcount').textContent = `${rs.length} of ${V.length} variables`;
}
$('#vq').addEventListener('input', vars); $('#vav').addEventListener('input', vars); vars();
