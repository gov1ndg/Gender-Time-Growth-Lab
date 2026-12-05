const DATA = JSON.parse(document.getElementById('data').textContent);
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const INSTR = {6:'Stand-alone diary',5:'Diary',4:'Diary or list (not checked)',3:'Light diary',2:'Recall questions',0:'—'};
const ACCESS = {6:'Open download',5:'Free account',4:'Licensed',3:'On request',2:'Not public',1:'Not checked',0:'—'};
const FAMCLS = {'IPUMS MTUS':'f-mtus','IPUMS ATUS':'f-atus','Eurostat HETUS':'f-hetus','World Bank EHCVM':'f-ehcvm','National TUS':'f-national'};
const pill = (t, cls = '') => `<span class="pill ${cls}">${esc(t)}</span>`;
const famPill = f => pill(f, FAMCLS[f]);
const tip = $('#tip');
function showTip(ev, html) {
  tip.innerHTML = html; tip.style.display = 'block';
  const w = tip.offsetWidth, h = tip.offsetHeight;
  let x = ev.clientX + 14, y = ev.clientY + 14;
  if (x + w > innerWidth - 8) x = ev.clientX - w - 14;
  if (y + h > innerHeight - 8) y = ev.clientY - h - 14;
  tip.style.left = Math.max(4, x) + 'px'; tip.style.top = Math.max(4, y) + 'px';
}
const hideTip = () => { tip.style.display = 'none'; };
function download(name, text, mime) {
  const blob = new Blob([text], {type: mime});
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob); a.download = name;
  document.body.appendChild(a); a.click(); a.remove();
  setTimeout(() => URL.revokeObjectURL(a.href), 1000);
}
const csvCell = v => { v = String(v ?? ''); return /[",\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; };
const toCSV = (head, rows) => [head, ...rows].map(r => r.map(csvCell).join(',')).join('\n');
function fillSelect(sel, values, all) {
  sel.innerHTML = `<option value="">${all}</option>` + values.map(v => `<option>${esc(v)}</option>`).join('');
}
