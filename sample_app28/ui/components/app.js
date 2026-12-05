import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import BiomeAPI from '../api.js';
import glowmoss from '../assets/glowmoss.webp';
import seedhopper from '../assets/seedhopper.webp';
import velvetfox from '../assets/velvetfox.webp';
import poolskimmer from '../assets/poolskimmer.webp';
import meadow from '../assets/meadow.webp';
import woodland from '../assets/woodland.webp';
import wetland from '../assets/wetland.webp';
import stone from '../assets/stone.webp';
import island from '../assets/island.webp';
import terrarium from '../assets/terrarium.webp';
const art = { glowmoss, seedhopper, velvetfox, poolskimmer, meadow, woodland, wetland, stone, island, terrarium };
const habitats = ['meadow', 'woodland', 'wetland', 'stone'];
const factors = { meadow: 100, woodland: 80, wetland: 60, stone: 20 };
const values = form => Object.fromEntries(new FormData(form));
const field = (name, label, type = 'text', options = []) => ({ name, label, type, options });
const typed = data => Object.fromEntries(Object.entries(data).map(([key, value]) => [key, /(^id$|_id$|^version$|^seed$|^turn_number$|^value$|^demand$|^width$|^height$|_pct$|^capacity$)/.test(key) ? Number(value) : value]));
const letter = n => String.fromCharCode(65 + n);
const patchName = c => `${letter(c.x)}${c.y + 1}`;
const total = state => Object.values(state).reduce((sum, cell) => sum + Object.values(cell).reduce((n, v) => n + v, 0), 0);

export default class Biome extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'island', loading: true, busy: false, error: '', loadFailed: false, notice: '', d: { worlds: [] }, cellId: null, turnNo: null, compareId: null, brush: 'meadow', painting: false, editor: null, draft: {}, epoch: 0, phase: 'all' } });
    this.api = new BiomeAPI(); this.worldId = Number(sessionStorage.getItem('biome-world')) || null; this.runId = Number(sessionStorage.getItem('biome-run')) || null;
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error, true); this.onError = this.router.onError;
    for (const view of ['island', 'nursery', 'species', 'experiments', 'compare', 'ledger']) this.router.route(view === 'island' ? '/' : `/${view}`, ctx => this.open(view, ctx));
    this.router.route('/run/:id', ctx => this.open('island', ctx));
  }
  onMount() {
    this.keys = event => {
      if (!this.state.editor) return;
      if (event.key === 'Escape' && !this.state.busy) { event.preventDefault(); this.actions.close.call(this); }
      if (event.key !== 'Tab') return;
      const controls = [...this.root.querySelectorAll('.editor button:not(:disabled), .editor input, .editor select, .editor textarea')], first = controls[0], last = controls.at(-1);
      if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last?.focus(); }
      if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first?.focus(); }
    };
    this.root.addEventListener('keydown', this.keys); this.router.start();
  }
  onUnmount() { this.root.removeEventListener('keydown', this.keys); this.router.stop(); }
  render() { super.render(); this.root?.querySelectorAll('.topbar, .side-rail, footer, main > :not(.modal)').forEach(el => { el.inert = Boolean(this.state.editor); }); }
  async open(view, ctx = {}) {
    const moved = this.lastView !== undefined && this.lastView !== view; this.lastView = view;
    this.setState({ view, loading: true, editor: null, error: '', loadFailed: false, notice: '', painting: false });
    if (moved) { scrollTo(0, 0); this.root?.querySelector('main')?.focus({ preventScroll: true }); }
    if (ctx.params?.id) {
      let run;
      try { ({ record: run } = await this.api.request('GET', `/runs/${ctx.params.id}`, { signal: ctx.signal })); }
      catch (error) { if (error.status === 404) return this.setState({ view: 'missing', loading: false }); throw error; }
      const { record: scenario } = await this.api.request('GET', `/scenario_snapshots/${run.scenario_id}`, { signal: ctx.signal });
      this.worldId = scenario.world_id; this.runId = run.id; this.setState({ turnNo: null, cellId: null });
    }
    await this.load(ctx.signal);
  }
  async load(signal) {
    let d;
    try { d = await this.api.observatory(this.worldId, this.runId, signal); }
    catch (error) { if (error.status !== 404) throw error; this.runId = null; try { d = await this.api.observatory(this.worldId, null, signal); } catch (next) { if (next.status !== 404) throw next; this.worldId = null; d = await this.api.observatory(null, null, signal); } }
    if (signal?.aborted) return;
    this.worldId = d.world?.id; this.runId = d.run?.id;
    for (const [key, id] of [['world', this.worldId], ['run', this.runId]]) { if (id) sessionStorage.setItem(`biome-${key}`, id); else sessionStorage.removeItem(`biome-${key}`); }
    this.setState({ d, loading: false, epoch: this.state.epoch + 1 });
  }
  // loadError: the view's records could not be fetched, so the view is replaced and Retry re-runs the route.
  // Otherwise (a rejected write) the view and any editor draft stay on screen with the message.
  fail(error, loadError = false) {
    if (error.name === 'AbortError') return;
    const detail = Object.entries(error.data?.details || {}).map(([key, value]) => `${key}: ${[].concat(value).join(', ')}`).join(' · ');
    this.setState({ error: [error.message, detail].filter(Boolean).join(' — '), loading: false, ...(loadError ? { loadFailed: true } : {}) });
    if (!loadError && !this.state.editor) this.root?.querySelector('.inline-alert')?.scrollIntoView({ block: 'nearest' });
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    try { await callback(); } catch (error) { this.fail(error); } finally { this.setState({ busy: false }); }
  }
  frozen() { const d = this.state.d; return d.run ? JSON.parse(d.scenarios.find(s => s.id === d.run.scenario_id).manifest) : null; }
  editorFor(kind, id) {
    const d = this.state.d, frozen = this.frozen();
    const choose = (name, label, choices) => field(name, label, 'select', choices.map(x => ({ id: x.id, name: x.name || x.title })));
    const note = (name, label) => field(name, label, 'textarea');
    const old = kind === 'world' && id ? d.world : kind === 'cell' ? d.cells.find(c => c.id === id) : kind === 'species' && id ? d.species.find(s => s.id === id) : kind === 'feeding' && id ? d.feeding.find(f => f.id === id) : null;
    const defaults = { world_id: d.world?.id, version: d.world?.version, width: 4, height: 4, kind: 'producer', asset_key: 'glowmoss', growth_pct: 40, birth_pct: 20, mortality_pct: 8, migration_pct: 12, capacity: 200, demand: 2, seed: 280054, ...old };
    if (kind === 'species') for (const habitat of habitats) defaults[`habitat_${habitat}`] = old ? JSON.parse(old.habitats).includes(habitat) : habitat === 'meadow';
    if (kind === 'cell') for (const species of d.species) defaults[`population_${species.id}`] = JSON.parse(old.populations)[species.id] || 0;
    if (['branch', 'shortage', 'population'].includes(kind)) Object.assign(defaults, { id: d.run.id, version: d.run.version, turn_number: this.state.turnNo ?? d.run.current_turn });
    if (kind === 'shortage') Object.assign(defaults, { kind: 'shortage', value: 15 });
    if (kind === 'population') Object.assign(defaults, { kind: 'population', cell_id: this.state.cellId || frozen.cells[0].id, species_id: frozen.species[0].id, value: 0 });
    if (kind === 'freeze') defaults.rule_revision_id = d.rules.at(-1)?.id;
    if (kind === 'start') defaults.scenario_id = id || d.scenarios.at(-1)?.id;
    const configs = {
      world: { title: old ? 'Give this world a name.' : 'Make a little somewhere.', resource: 'worlds', fields: [field('name', 'World name'), note('description', 'What are you curious about?'), ...(!old ? [field('width', 'Grid width / 2–6', 'number'), field('height', 'Grid height / 2–6', 'number')] : [])] },
      cell: { title: `A small patch of possibility.`, resource: 'habitat_cells', help: 'Edit the next scenario’s starting habitat and populations. Existing experiments keep their frozen island.', fields: [choose('habitat', 'Habitat', habitats.map(id => ({ id, name: id })))] },
      species: { title: old ? 'Meet this inhabitant.' : 'Imagine an inhabitant.', resource: 'species', fields: [field('name', 'Species name'), choose('kind', 'Food-chain role', [{ id: 'producer', name: 'Producer' }, { id: 'consumer', name: 'Consumer' }]), choose('asset_key', 'Illustrative specimen', ['glowmoss', 'seedhopper', 'velvetfox', 'poolskimmer'].map(id => ({ id, name: id }))), note('description', 'A fictional field note')] },
      feeding: { title: 'Who eats what?', resource: 'feeding_rules', help: 'Each consumer has one food species. Lower food-chain levels feed first; equal levels use species ID order.', fields: [choose('consumer_id', 'Consumer', d.species.filter(s => s.kind === 'consumer')), choose('prey_id', 'Food species', d.species), field('demand', 'Whole food units per individual / 1–10', 'number')] },
      rules: { title: 'A different rhythm of life.', resource: 'rule_revisions', help: 'Save an immutable rule revision. Percentages use seeded integer rounding; this is a deliberately simplified model.', fields: [field('title', 'Revision title'), field('growth_pct', 'Producer growth / %', 'number'), field('birth_pct', 'Consumer births / %', 'number'), field('mortality_pct', 'Natural mortality / %', 'number'), field('migration_pct', 'Migration / %', 'number'), field('capacity', 'Meadow capacity per species / 10–10000', 'number')] },
      freeze: { title: 'Bottle this beginning.', action: 'freeze', help: 'Preserve the complete island, suitable starting populations, species, food chain and exact rules. Later edits will not change this scenario.', fields: [field('title', 'Scenario title'), choose('rule_revision_id', 'Exact rules', d.rules)] },
      start: { title: 'Let a small world unfold.', action: 'start', help: 'The same scenario and seed produce the same seasons. Each run keeps its own history.', fields: [field('title', 'Experiment title'), choose('scenario_id', 'Frozen starting scenario', d.scenarios), field('seed', 'Random seed / 0–2147483647', 'number')] },
      branch: { title: 'What if things went differently?', action: 'branch', help: 'Create a new experiment from this exact recorded season, with the same frozen scenario and seed. The parent stays unchanged; future queued interventions are not copied.', fields: [field('title', 'Branch title'), choose('turn_number', 'Exact parent season', d.turns.map(t => ({ id: t.number, name: `Season ${t.number}` })))] },
      shortage: { title: 'A season with less to eat.', action: 'intervene', help: 'Before next season’s growth, retain this percentage of all producer populations. A one-season shock; recorded interventions apply in order.', fields: [field('value', 'Producer food remaining / 0–100%', 'number'), note('reason', 'Why this experiment?')] },
      population: { title: 'Change one starting count.', action: 'intervene', help: 'Set one population before the next season begins. Use a nonnegative count within the frozen habitat capacity; original turns remain unchanged.', fields: [choose('cell_id', 'Frozen habitat cell', (frozen?.cells || []).map(c => ({ id: c.id, name: `${patchName(c)} / ${c.habitat}` }))), choose('species_id', 'Frozen species', frozen?.species || []), field('value', 'Absolute population / 0 or more', 'number'), note('reason', 'Why this experiment?')] },
    };
    return { ...configs[kind], kind, id: old?.id, defaults };
  }
  chart(speciesId, first, second) {
    const maxTurn = Math.max(1, ...first.map(p => p.number), ...second.map(p => p.number));
    const max = Math.max(1, ...first.map(p => p.totals[speciesId] || 0), ...second.map(p => p.totals[speciesId] || 0));
    const points = series => series.map(p => `${36 + p.number / maxTurn * 564},${184 - (p.totals[speciesId] || 0) / max * 155}`).join(' ');
    return { first: points(first), second: points(second), max, maxTurn };
  }
  locals() {
    const { d, view, cellId, turnNo, compareId, editor, phase } = this.state, frozen = this.frozen();
    const draftView = view === 'nursery' || !frozen, cells = draftView ? d.cells || [] : frozen.cells, species = draftView ? d.species || [] : frozen.species;
    const turn = d.turns?.find(t => t.number === turnNo) || d.turns?.at(-1);
    const populations = draftView ? Object.fromEntries(cells.map(c => [c.id, JSON.parse(c.populations)])) : JSON.parse(turn.state);
    const cell = cells.find(c => c.id === cellId) || cells[0], current = !turn || turn.number === d.run?.current_turn;
    const eventRows = (d.events || []).filter(e => e.turn_id === turn?.id && (phase === 'all' || e.phase === phase));
    const counterpart = d.comparable?.find(r => r.id === compareId && r.id !== d.run?.id) || d.comparable?.find(r => r.id !== d.run?.id);
    const first = (d.series || []).filter(p => p.run_id === d.run?.id), second = (d.series || []).filter(p => p.run_id === counterpart?.id);
    const overlap = first.filter(a => second.some(b => b.number === a.number));
    const identical = overlap.length > 0 && overlap.every(a => second.find(b => b.number === a.number).fingerprint === a.fingerprint);
    const seasons = [...new Set([...first.map(p => p.number), ...second.map(p => p.number)])].sort((a, b) => a - b);
    const seasonStrip = seasons.map(number => { const a = first.find(p => p.number === number), b = second.find(p => p.number === number); return { number, status: a && b ? (a.fingerprint === b.fingerprint ? 'same' : 'differs') : a ? 'only-a' : 'only-b' }; });
    const divergence = seasonStrip.find(s => s.status === 'differs');
    const shared = overlap.at(-1), sharedB = shared && second.find(b => b.number === shared.number);
    const diffRows = shared ? (frozen?.species || []).map(s => { const a = shared.totals[s.id] || 0, b = sharedB.totals[s.id] || 0; return { species: s, a, b, delta: b - a, scale: Math.max(1, a, b) }; }) : [];
    const totalsOf = id => Object.values(populations[id] || {}).reduce((sum, n) => sum + n, 0);
    const peak = Math.max(1, ...cells.map(c => totalsOf(c.id)));
    const counts = habitats.map(h => [h, cells.filter(c => c.habitat === h).length]).filter(([, n]) => n);
    const busiest = cells.reduce((top, c) => !top || totalsOf(c.id) > totalsOf(top.id) ? c : top, null);
    const width = draftView ? d.world?.width : frozen?.world.width, height = draftView ? d.world?.height : frozen?.world.height;
    const gridSummary = cells.length ? `${width} by ${height} ${draftView ? 'starting' : 'recorded'} habitat${draftView ? '' : `, season ${turn?.number}`}: ${counts.map(([h, n]) => `${n} ${h}`).join(', ')}. ${total(populations).toLocaleString('en-GB')} individuals in all; busiest patch ${patchName(busiest)} with ${totalsOf(busiest.id)}. Columns A to ${letter(width - 1)}, rows 1 to ${height}.` : '';
    return { ...super.locals(), art, habitats, factors, frozen, draftView, cells, species, turn, populations, cell, current, eventRows, counterpart, first, second, identical, overlap,
      seasonStrip, divergence, shared, diffRows, peak, gridSummary, width, height, letter, patchName, prevTurn: d.turns?.[d.turns.indexOf(turn) - 1], nextTurn: d.turns?.[d.turns.indexOf(turn) + 1],
      populationTotal: total(populations), cellTotal: id => Object.values(populations[id] || {}).reduce((sum, n) => sum + n, 0),
      cellCounts: cell ? populations[cell.id] || {} : {}, form: editor ? { ...editor.defaults, ...this.state.draft } : {},
      charts: (frozen?.species || []).map(s => ({ species: s, ...this.chart(s.id, first, second) })),
      limit: name => ({ width: [2, 6], height: [2, 6], demand: [1, 10], growth_pct: [0, 100], birth_pct: [0, 100], mortality_pct: [0, 100], migration_pct: [0, 100], capacity: [10, 10000], seed: [0, 2147483647], value: editor && editor.kind === 'shortage' ? [0, 100] : [0, 10000] })[name] || [0, null],
      image: key => art[key] || glowmoss, number: n => String(n).padStart(2, '0'),
      speciesName: id => species.find(s => s.id === id)?.name || `Species ${id}`,
      coordinate: id => { const c = cells.find(c => c.id === id); return c ? patchName(c) : id; },
      runName: id => d.runs?.find(r => r.id === id)?.title || `Experiment ${id}`,
      pending: (d.interventions || []).filter(i => i.turn_number > d.run?.current_turn),
      capacity: (c, s) => JSON.parse(s.habitats).includes(c.habitat) ? Math.floor((draftView ? d.rules?.at(-1)?.capacity || 200 : frozen.rules.capacity) * factors[c.habitat] / 100) : 0,
    };
  }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { return this.router.handleNavigation(); },
    dismiss() { this.setState({ error: '' }); },
    stepSeason(event, button) { this.setState({ turnNo: Number(button.dataset.season) }); },
    world(event, select) { this.worldId = Number(select.value); this.runId = null; this.setState({ cellId: null, turnNo: null, compareId: null }); return this.router.navigate('/'); },
    run(event, select) { return this.router.navigate(`/run/${select.value}`); },
    season(event, select) { this.setState({ turnNo: Number(select.value) }); },
    comparison(event, select) { this.setState({ compareId: Number(select.value) }); },
    phase(event, select) { this.setState({ phase: select.value }); },
    brush(event, button) { this.setState({ brush: button.dataset.habitat }); },
    painting() { this.setState({ painting: !this.state.painting }); },
    cell(event, button) {
      const id = Number(button.dataset.id); if (this.state.busy) return; this.setState({ cellId: id });
      if (this.state.view !== 'nursery' || !this.state.painting) return;
      return this.mutate(async () => { const cell = this.state.d.cells.find(c => c.id === id); await this.api.save('habitat_cells', id, { version: cell.version, habitat: this.state.brush }); await this.load(); this.setState({ notice: `Painted patch ${patchName(cell)} as ${this.state.brush}.` }); });
    },
    edit(event, button) { this.trigger = button; this.setState({ editor: this.editorFor(button.dataset.kind, Number(button.dataset.id) || null), draft: {}, error: '', epoch: this.state.epoch + 1 }); requestAnimationFrame(() => this.root.querySelector('.editor input, .editor select, .editor textarea, .editor button[type=submit]')?.focus()); },
    close() { if (this.state.busy) return; this.setState({ editor: null, draft: {}, error: '' }); if (this.trigger?.isConnected) this.trigger.focus(); },
    remember(event, input) { const form = input.closest('form'); this.state.draft = values(form); if (this.state.editor.kind === 'species') for (const habitat of habitats) this.state.draft[`habitat_${habitat}`] = form.elements[`habitat_${habitat}`].checked; },
    save(event, form) {
      this.state.draft = values(form); const editor = this.state.editor;
      return this.mutate(async () => {
        const data = typed({ ...editor.defaults, ...this.state.draft });
        if (editor.kind === 'species') data.habitats = JSON.stringify(habitats.filter(h => form.elements[`habitat_${h}`].checked));
        if (editor.kind === 'cell') data.populations = JSON.stringify(Object.fromEntries(this.state.d.species.map(s => [s.id, Number(data[`population_${s.id}`])])));
        const result = editor.action ? await this.api.act(editor.action, data) : await this.api.save(editor.resource, editor.id, data);
        if (editor.kind === 'world') { this.worldId = result.id; this.runId = null; }
        if (['start', 'branch'].includes(editor.kind)) { this.runId = result.record.id; this.setState({ turnNo: null, compareId: null }); }
        await this.load(); this.setState({ editor: null, draft: {}, notice: 'Preserved in your ecosystem notebook.' });
        if (editor.kind === 'world') this.router.navigate('/nursery');
        if (['start', 'branch'].includes(editor.kind)) this.router.navigate(`/run/${this.runId}`);
        if (editor.kind === 'freeze') this.router.navigate('/experiments');
      });
    },
    advance() { return this.mutate(async () => { const run = this.state.d.run; await this.api.act('advance', { id: run.id, version: run.version, turn_number: run.current_turn }); this.setState({ turnNo: null }); await this.load(); this.setState({ notice: `Season ${this.state.d.run.current_turn} is recorded. Explore what changed.` }); }); },
    remove(event, button) { return this.mutate(async () => { await this.api.request('DELETE', `/${button.dataset.resource}/${button.dataset.id}`, { data: { version: Number(button.dataset.version) } }); if (button.dataset.resource === 'worlds') { this.worldId = null; this.runId = null; } await this.load(); }); },
  };
}
