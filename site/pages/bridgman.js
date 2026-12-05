const S = DATA.surveys, CATS = DATA.cats;
const y0 = s => parseInt(s.y), y1 = s => parseInt(String(s.y).slice(-4));
const key = s => `${s.c} ${s.y}`;
const cname = k => CATS.find(c => c.k === k);
const nCodes = s => Object.values(s.codes).reduce((a, v) => a + v.length, 0);
const bucketOf = (s, code) => { for (const [k, v] of Object.entries(s.codes)) if (v.includes(code)) return k; return null; };

$('#flow').innerHTML = `
 <div class="card small"><b>Raw diary episode</b><br>"code 311, 45 min"<br><span class="muted">country-specific number</span></div>
 <div style="font-size:1.4rem">→</div>
 <div class="card small"><b>Survey's code list</b><br>market: 10 11 12 …<br>home: 20 21 22 …<br>leisure: 41 42 43 …<br><span class="muted">one MATLAB array per bucket</span></div>
 <div style="font-size:1.4rem">→</div>
 <div class="card small"><b>Weekly hours</b><br>5 buckets × age group × sex</div>`;

$('#stats').innerHTML = [[S.length, 'surveys (country-years)'], [new Set(S.map(s => s.c)).size, 'countries'],
  [Math.min(...S.map(y0)) + '–' + Math.max(...S.map(y1)), 'survey years'], [S.reduce((a, s) => a + nCodes(s), 0).toLocaleString(), 'raw codes mapped'],
  [S.filter(s => s.amb).length, 'surveys with context-dependent codes']].map(([b, l]) => `<div class="stat"><b>${b}</b><span>${l}</span></div>`).join('');

const tot = Object.fromEntries(CATS.map(c => [c.k, S.reduce((a, s) => a + (s.codes[c.k] || []).length, 0)]));
$('#cats').innerHTML = CATS.map(c => `<div class="card" style="padding:12px"><i class="sw cat-${c.k}"></i><b>${esc(c.label)}</b>
  <div class="small muted" style="margin-top:4px">${esc(c.desc)}</div><div class="small mono" style="margin-top:6px">${tot[c.k].toLocaleString()} codes across all surveys</div></div>`).join('');

const legendHTML = '<div class="legend" style="margin:6px 0">' + CATS.map(c => `<span><i class="sw cat-${c.k}"></i>${esc(c.short)}</span>`).join('') + '</div>';
const bar = (s, w) => { const n = nCodes(s); return `<div style="display:flex;height:14px;width:${w};border-radius:3px;overflow:hidden;background:var(--soft)">` +
  CATS.map(c => { const m = (s.codes[c.k] || []).length; return m ? `<i class="cat-${c.k}" style="width:${m / n * 100}%" title="${esc(c.short)}: ${m}"></i>` : ''; }).join('') + '</div>'; };

const opts = [...S].sort((a, b) => a.c.localeCompare(b.c) || y0(a) - y0(b));
$('#pick').innerHTML = opts.map(s => `<option value="${esc(s.f)}">${esc(key(s))}</option>`).join('');
$('#pick').value = opts.find(s => s.c === 'India')?.f || opts[0].f;

function showOne() {
  const s = S.find(x => x.f === $('#pick').value), n = nCodes(s);
  const all = Object.entries(s.codes).flatMap(([k, v]) => v.map(c => [c, k])).sort((a, b) => a[0] - b[0]);
  $('#one').innerHTML = `<div class="small"><b>${esc(key(s))}</b> · ${n} raw codes mapped · script <code>${esc(s.f)}</code></div>` + bar(s, '100%') + legendHTML +
    `<div id="strip" style="display:flex;flex-wrap:wrap;gap:3px;margin-top:6px">` +
    all.map(([c, k]) => `<span class="cat-${k}" data-c="${c}" data-k="${k}" style="min-width:34px;padding:2px 4px;border-radius:3px;font:.68rem var(--f-mono);color:#fff;text-align:center;text-shadow:0 0 2px rgba(0,0,0,.35)">${c}</span>`).join('') + `</div>` +
    (s.amb ? `<p class="note" style="margin-top:10px">This survey has a block of codes that cannot be sorted by the code alone (shown in purple). They are split episode by episode using an extra variable. See "When a code alone cannot say".</p>` : '');
}
$('#pick').addEventListener('input', showOne);
$('#one').addEventListener('mousemove', e => { const c = e.target.closest('[data-c]'); if (!c) return hideTip(); showTip(e, `<b>code ${c.dataset.c}</b><br>→ ${esc(cname(c.dataset.k).label)}`); });
$('#one').addEventListener('mouseleave', hideTip);
showOne();

function showSame() {
  const code = +$('#codeq').value;
  const rs = opts.map(s => [s, bucketOf(s, code)]);
  const present = rs.filter(r => r[1]);
  $('#same').innerHTML = legendHTML + `<div style="display:flex;flex-wrap:wrap;gap:4px">` + rs.map(([s, k]) =>
    `<span data-f="${esc(s.f)}" class="${k ? 'cat-' + k : ''}" style="padding:3px 7px;border-radius:4px;font-size:.74rem;${k ? 'color:#fff;text-shadow:0 0 2px rgba(0,0,0,.35)' : 'background:var(--soft);color:var(--muted)'}">${esc(key(s))}</span>`).join('') + `</div>`;
  const cnt = {}; present.forEach(([, k]) => cnt[k] = (cnt[k] || 0) + 1);
  const top = Object.entries(cnt).sort((a, b) => b[1] - a[1])[0];
  $('#agree').textContent = present.length ? `Code ${code} appears in ${present.length} of ${S.length} surveys; the most common bucket (${cname(top[0]).short}) holds it in ${Math.round(top[1] / present.length * 100)}%.` : `Code ${code} appears in no survey.`;
}
$('#codeq').addEventListener('input', showSame);
showSame();

// overall agreement for codes in at least 10 surveys
{
  const m = {};
  S.forEach(s => Object.entries(s.codes).forEach(([k, v]) => v.forEach(c => { (m[c] ||= {})[k] = (m[c][k] || 0) + 1; })));
  let used = 0, agree = 0, nc = 0;
  for (const c in m) { const t = Object.values(m[c]).reduce((a, b) => a + b, 0); if (t >= 10) { nc++; used += t; agree += Math.max(...Object.values(m[c])); } }
  $('#agree').insertAdjacentHTML('afterend', `<div class="small muted" style="flex-basis:100%">Across the ${nc} code numbers that appear in at least 10 surveys, the surveys agree with the majority bucket in ${Math.round(agree / used * 100)}% of cases. The rest is why a single raw-code list cannot be pooled.</div>`);
}

function showAll() {
  const k = $('#sortall').value;
  const v = [...S].sort((a, b) => k === 'year' ? y0(a) - y0(b) || a.c.localeCompare(b.c) : k === 'n' ? nCodes(b) - nCodes(a) : a.c.localeCompare(b.c) || y0(a) - y0(b));
  $('#all').innerHTML = legendHTML + v.map(s => `<div class="allrow" data-f="${esc(s.f)}" style="display:grid;grid-template-columns:170px 1fr 54px;gap:8px;align-items:center;padding:2px 0;cursor:pointer"><span class="small">${esc(key(s))}${s.amb ? ' <span class="pill amber">split</span>' : ''}</span>${bar(s, '100%')}<span class="small mono muted" style="text-align:right">${nCodes(s)}</span></div>`).join('');
}
$('#sortall').addEventListener('input', showAll);
$('#all').addEventListener('click', e => { const r = e.target.closest('[data-f]'); if (!r) return; $('#pick').value = r.dataset.f; showOne(); $('#pick').scrollIntoView({behavior: 'smooth', block: 'center'}); });
showAll();

$('#amb').innerHTML = [
  ['India 1998', 'withinHH', '143 codes across the two surveys could be paid work or household production, and the code alone does not say which. The script looks at each episode: if the activity happened within the household it is Home Work, otherwise Market Work. A separate paid flag is read in but not used in the split.'],
  ['Bangladesh 2012', 'location code', 'The same problem. Each 30-minute slot has a location; if the location code equals 1 the slot counts as Home Work, otherwise Market Work. Check the Bangladesh codebook for what location 1 means before copying the rule.'],
].map(([t, v, d]) => `<div class="card"><h3>${t}</h3><p class="small muted" style="margin:2px 0 8px">Split variable: <code>${v}</code></p><p class="small">${d}</p>
  <div class="small" style="margin-top:8px;display:flex;gap:6px;align-items:center;flex-wrap:wrap"><span class="pill">ambiguous code</span>→<span class="pill">within household?</span>→<span class="pill ok">yes: Home Work</span><span class="pill amber">no: Market Work</span></div></div>`).join('') +
  `<div class="card"><h3>Dropped codes</h3><p class="small">Some surveys also list codes that are not specified, other, or unclassified. ${tot.nnspec + tot.dropped} codes in all. They sit in no bucket. Scripts such as India 1998 then discard any diary whose buckets do not add up to 1,440 minutes, so a high share of these codes costs observations.</p></div>
  <div class="card"><h3>Water and fuel</h3><p class="small">Bridgman et al. follow Ramey (2009): collecting water and fuel counts as home production. Other harmonisations differ: Charmes (2019, ILO) puts them in paid (SNA) work and Gottlieb et al. (2024) count them as market work. Pick one convention and make it a switch.</p></div>`;

$('#dlcsv').onclick = () => download('bridgman_survey_summary.csv', toCSV(['survey', 'year', 'codes', ...CATS.map(c => c.short)], opts.map(s => [s.c, s.y, nCodes(s), ...CATS.map(c => (s.codes[c.k] || []).length)])), 'text/csv');
