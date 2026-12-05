const N = DATA.n, T = N.tiers, F = N.by_family;
const list = a => a.join(', ');
$('#lede').textContent = `We want as many countries and years of time-use data as possible and one analysis layer on top. The atlas holds ${N.countries} countries and ${N.rounds} survey rounds. Most of what we will actually get is IPUMS (MTUS and ATUS) or a national survey. IPUMS and HETUS already come harmonised. National surveys need a crosswalk each. This page says what to do for each.`;
$('#stats').innerHTML = [
  [T.diary, 'countries in a harmonised diary set (IPUMS MTUS/ATUS, HETUS)'],
  [T.bridgman, 'more with a Bridgman crosswalk (5 buckets, specific years)'],
  [T.published, 'with published tables only (Charmes, UN Women)'],
  [T.none, 'with nothing harmonised yet'],
  [N.need_work_recent, 'of those with a round since 2015'],
].map(([b, l]) => `<div class="stat"><b>${b}</b><span>${l}</span></div>`).join('');

const ROWS = [
  ['IPUMS MTUS', `${F['IPUMS MTUS']}`, 'Yes. IPUMS has already recoded national diaries to one activity list and one set of person and household variables.',
    'About 69 harmonised activity codes plus coarser groupings (check the current codebook). Episode or day level.',
    'Register on IPUMS, request the country-wave files, extract. Write one MTUS-to-target crosswalk, which covers every MTUS country at once.',
    'Per-sample permissions. Some samples are light diaries or review samples, so flag diary type. Confirm each country-wave has the variables we need (age, sex, marital status, children, employment).'],
  ['IPUMS ATUS / AHTUS', `${F['IPUMS ATUS']} (United States)`, 'Yes. Harmonised ATUS lexicon, with historic US diaries in the AHTUS.',
    'Three-tier ATUS lexicon, from major categories down to detailed activities.',
    'Extract; one lexicon-to-target crosswalk. Doubles as the test case for the target schema, since the US is also in Bridgman (1965).',
    'Match historic years to the current lexicon.'],
  ['Eurostat HETUS', `${F['Eurostat HETUS']}`, 'Yes at the source: a common European guideline, 10-minute diaries, one activity list.',
    'Common HETUS activity list at several digit levels (check which level the scientific-use files carry).',
    'Apply for scientific-use files (institutional route, Harvard eligibility to check). One HETUS-to-target crosswalk covers every country.',
    'Application and timeline are the bottleneck (not yet started in the tracker). Older rounds (2000s) may use an earlier list (check).'],
  ['National TUS with a Bridgman crosswalk', `${N.bridgman_countries} countries, ${N.bridgman_surveys} surveys`, 'Partly. Bridgman et al. sorted each survey\'s raw codes into 5 buckets, for specific years from 1964 to 2014.',
    'Five buckets. No care bucket.',
    'Reuse as a starting crosswalk. The code-to-bucket table is in harmonisation/bridgman/. Add the finer layer on top.',
    'Raw code descriptions are not in the package (only the bucket). We need the survey codebooks to split Home Work into domestic and care. Later rounds of the same country are not covered.'],
  ['National TUS aligned to ICATUS', `${N.un_women_countries} countries (UN Women 2026)`, 'Partly. The Women Count surveys are recoded to 10 major categories broadly aligned with ICATUS 2016.',
    'ICATUS 2016 divisions (9), with domestic, care and volunteer separate.',
    'Request microdata from the national statistics office; map to ICATUS divisions directly.',
    'Access is by outreach and usually not open. Some are not yet published (for example Zimbabwe 2025).'],
  ['National TUS, published tables only', `${T.published} countries`, 'Aggregates only. Charmes (2019, 2025) regroup published national tables into trial ICATUS 2005 or ICATUS 2016 groups.',
    'Group-level averages, not episodes or persons.',
    'Use for benchmarking and validation of our microdata results. No crosswalk is possible without microdata.',
    'Look for microdata in each country\'s NSO catalogue. Note the water and fuel rule differs by publication.'],
  ['National TUS, nothing harmonised', `${T.none} countries`, 'No.', 'Whatever the survey uses: national activity codes, from a few dozen to hundreds.',
    `Build a crosswalk per survey: raw code to ICATUS division to five buckets. Start with ones open or behind a free account and with a round since 2015: ${list(N.first_wave_names)}.`,
    `Codebook per survey, a decision on diary versus recall, access check (${N.access_best['Not checked']} countries have no checked access route yet), and episode-level flags where codes are ambiguous.`],
  ['Recall modules (EHCVM, LSMS, labour force surveys with a time-use module)', `${F['World Bank EHCVM']} EHCVM countries and others`, 'No, and not comparable to diaries: 7-day recall of selected unpaid activities, not a 24-hour diary.',
    'A handful of activity groups, in hours per week.',
    `Treat as a separate tier: market versus domestic versus care hours per week. Eight EHCVM countries: ${list(N.ehcvm_names)}.`,
    'Do not pool with diary data. Check the recall window and the activity list per country.'],
];
$('#plan tbody').innerHTML = ROWS.map(r => `<tr><td><b>${esc(r[0])}</b></td><td>${esc(r[1])}</td>${r.slice(2).map(c => `<td>${esc(c)}</td>`).join('')}</tr>`).join('');

$('#ladder').innerHTML = [
  ['Raw national codes', 'tens to hundreds per survey. Not comparable across surveys.'],
  ['IPUMS MTUS / ATUS / HETUS lists', 'about 70 and up. Harmonised within the platform.'],
  ['ICATUS 2016 divisions', '9 divisions, with domestic, care, volunteer and own-use production separate.'],
  ['Bridgman five buckets', '5: market, home, personal care, leisure, education. No care.'],
  ['Market versus non-market', '2. The coarsest, and the only one every source supports.'],
].map(([t, d], i) => `<div style="display:flex;gap:8px;align-items:center;margin:3px 0"><div style="width:${100 - i * 15}%;background:var(--q${5 - i});color:${i < 2 ? '#fff' : 'var(--ink)'};padding:5px 10px;border-radius:4px"><b>${t}</b></div></div><div class="muted" style="margin:0 0 4px 4px">${d}</div>`).join('');

$('#dlsn').textContent = N.dls_with_tus;
$('#dis').textContent = DATA.disagree + '%';
$('#steps').innerHTML = [
  `Fix the target schema: ICATUS-style detail layer plus the five-bucket and market / domestic / care layers, and written switches for water and fuel, own-farm work and ambiguous codes.`,
  `Register for IPUMS MTUS and ATUS, and start the HETUS application now (longest lead time). Build the three platform crosswalks. This puts ${T.diary} countries on a common base.`,
  `Load Bridgman's table as the starting crosswalk for its ${N.bridgman_countries} countries. Get the codebooks to separate care from home work.`,
  `Take the first-wave national surveys (open or free account, round since 2015) and build one crosswalk per survey.`,
  `Open the outreach items in Grace's tracker for countries with restricted access. Keep the tracker's priority order (P0, P1).`,
  `Where a country has an LFS panel, run the Donovan B/W/U/N states alongside, using the same age, sex and education bins.`,
].map(t => `<li>${esc(t)}</li>`).join('');
