import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import PlotshareAPI from '../api.js';
import leafy from '../assets/leafy.webp';
import roots from '../assets/roots.webp';
import legumes from '../assets/legumes.webp';
import fruiting from '../assets/fruiting.webp';
import herbs from '../assets/herbs.webp';
import flowers from '../assets/flowers.webp';
import garden from '../assets/garden.webp';
import pottingTable from '../assets/potting-table.webp';
const art = { leafy, roots, legumes, fruiting, herbs, flowers, garden, pottingTable };
const values = form => Object.fromEntries(new FormData(form));
const field = (name, label, type = 'text', options = []) => ({ name, label, type, options });
const note = (name, label) => field(name, label, 'textarea');
const choose = (name, label, rows) => field(name, label, 'select', rows.map(r => ({ id: r.id, name: r.name || r.title })));
const numeric = /(^id$|_id$|^version$|^garden_version$|^width$|^height$|^year$|^week$|^liters$|^budget_liters$|^min_cells$|^max_cells$)/;
const typed = data => Object.fromEntries(Object.entries(data).filter(([k]) => !k.startsWith('cell_')).map(([k, v]) => [k, k === 'preferred_household_id' && !v ? null : numeric.test(k) ? Number(v) : v]));
const cellIds = assignment => JSON.parse(assignment.cells);
export default class Plotshare extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'plan', loading: true, busy: false, error: '', failed: false, actionError: '', notice: '', d: { gardens: [] }, cellId: null, quotaId: null, editor: null, draft: {}, epoch: 0 } });
    this.api = new PlotshareAPI(); this.gardenId = Number(sessionStorage.getItem('plotshare-garden')) || null; this.seasonId = Number(sessionStorage.getItem('plotshare-season')) || null; this.draftId = null;
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error, true); this.onError = this.router.onError;
    for (const view of ['plan', 'neighbors', 'crops', 'water', 'seasons', 'garden']) this.router.route(view === 'plan' ? '/' : `/${view}`, ctx => this.open(view, ctx));
    this.router.route('/plot/:id', ctx => this.open('plan', ctx));
  }
  onMount() {
    this.keys = event => {
      if (!this.state.editor) return;
      if (event.key === 'Escape' && !this.state.busy) { event.preventDefault(); this.actions.close.call(this); }
      if (event.key !== 'Tab') return;
      const controls = [...this.root.querySelectorAll('.editor button:not(:disabled), .editor input:not(:disabled), .editor select, .editor textarea')], first = controls[0], last = controls.at(-1);
      if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last?.focus(); }
      if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first?.focus(); }
    };
    this.root.addEventListener('keydown', this.keys); this.router.start();
  }
  onUnmount() { this.root.removeEventListener('keydown', this.keys); this.router.stop(); }
  render() {
    super.render(); this.root?.querySelectorAll('header, nav, footer, main > :not(.modal)').forEach(el => { el.inert = Boolean(this.state.editor); });
    // Keep the current tab visible in the horizontally scrolling mobile nav.
    const nav = this.root?.querySelector('.main-nav'), active = nav?.querySelector('a.active');
    if (active && this.shownView !== this.state.view) { this.shownView = this.state.view; nav.scrollLeft = Math.max(0, active.offsetLeft - 24); }
  }
  async open(view, ctx = {}) {
    this.setState({ view, loading: true, editor: null, error: '', failed: false, actionError: '', notice: '' });
    if (ctx.params?.id) {
      const { record: plot } = await this.api.request('GET', `/plot_assignments/${ctx.params.id}`, { signal: ctx.signal });
      const { record: draft } = await this.api.request('GET', `/allocation_drafts/${plot.draft_id}`, { signal: ctx.signal });
      const { record: season } = await this.api.request('GET', `/seasons/${draft.season_id}`, { signal: ctx.signal });
      this.gardenId = season.garden_id; this.seasonId = season.id; this.draftId = draft.id; this.setState({ cellId: cellIds(plot)[0] });
    }
    await this.load(ctx.signal);
  }
  async load(signal) {
    let d;
    try { d = await this.api.desk(this.gardenId, this.seasonId, this.draftId, signal); }
    catch (error) { if (error.status !== 404) throw error; this.seasonId = null; this.draftId = null; try { d = await this.api.desk(this.gardenId, null, null, signal); } catch (next) { if (next.status !== 404) throw next; this.gardenId = null; d = await this.api.desk(null, null, null, signal); } }
    if (signal?.aborted) return;
    this.gardenId = d.garden?.id; this.seasonId = d.season?.id; this.draftId = d.draft?.id;
    for (const [key, id] of [['garden', this.gardenId], ['season', this.seasonId]]) { if (id) sessionStorage.setItem(`plotshare-${key}`, id); else sessionStorage.removeItem(`plotshare-${key}`); }
    this.setState({ d, loading: false, failed: false, epoch: this.state.epoch + 1 });
  }
  fail(error, isLoad = false) {
    if (error.name === 'AbortError') return;
    const detail = Object.entries(error.data?.details || {}).map(([k, v]) => `${k}: ${[].concat(v).join(', ')}`).join(' · '), message = [error.message, detail].filter(Boolean).join(' — ');
    if (isLoad || this.state.loading) this.setState({ error: message, failed: true, loading: false });
    else if (this.state.editor) this.setState({ error: message });
    else this.setState({ actionError: message });
  }
  async mutate(callback) { if (this.state.busy) return; this.setState({ busy: true, error: '', actionError: '', notice: '' }); try { await callback(); } catch (error) { this.fail(error); } finally { this.setState({ busy: false }); } }
  snapshot() { const s = this.state.d.snapshots?.find(s => s.season_id === this.seasonId); return s ? { ...s, data: JSON.parse(s.manifest) } : null; }
  editorFor(kind, id, assignmentId, householdId) {
    const d = this.state.d;
    const resources = { garden: 'gardens', cell: 'bed_cells', season: 'seasons', household: 'households', application: 'applications', allocation: 'allocation_drafts', plot: 'plot_assignments', family: 'crop_families', rule: 'rotation_rules', planting: 'planting_plans', quota: 'water_quotas' };
    const lists = { cell: d.cells, household: d.households, application: d.applications, allocation: d.drafts, plot: d.assignments, family: d.families, rule: d.rotation_rules, planting: d.plans, quota: d.water?.map(w => w.quota) };
    const old = kind === 'garden' && id ? d.garden : kind === 'season' && id ? d.season : lists[kind]?.find(x => x.id === id);
    const defaults = { garden_id: d.garden?.id, season_id: d.season?.id, draft_id: d.draft?.id, width: 6, height: 4, year: (d.seasons?.at(-1)?.year || 2025) + 1, min_cells: 3, max_cells: 5, preferred_household_id: '', color: 'sage', kind: 'bed', asset_key: 'leafy', severity: 'block', week: 18, budget_liters: 1000, liters: 100, ...old };
    if (kind === 'plot') { const used = new Set(d.assignments.map(a => a.household_id)); defaults.household_id ||= d.applications.find(a => !used.has(a.household_id))?.household_id; for (const c of d.cells) defaults[`cell_${c.id}`] = old ? cellIds(old).includes(c.id) : false; }
    if (kind === 'planting' && !old) defaults.assignment_id = assignmentId;
    if (kind === 'publish') Object.assign(defaults, { id: d.draft.id, version: d.draft.version, garden_version: d.garden.version, title: `Our ${d.season.year} garden` });
    if (kind === 'reserve') { const quota = d.water.find(w => w.quota.id === (id || this.state.quotaId))?.quota || d.water[0]?.quota; Object.assign(defaults, { id: quota?.id, version: quota?.version, assignment_id: d.assignments[0]?.id }); }
    if (['use', 'release'].includes(kind)) { const reservation = d.water.flatMap(w => w.reservations).find(r => r.id === id); Object.assign(defaults, { id, version: reservation.version }); }
    if (kind === 'application' && !old && householdId) defaults.household_id = householdId;
    const families = d.families || [], households = d.households || [];
    const configs = {
      garden: { title: old ? 'A place with a name.' : 'Make room to grow.', fields: [field('name', 'Garden name'), note('description', 'A note about this place'), ...(!old ? [field('width', 'Columns / 2–8', 'number'), field('height', 'Rows / 2–8', 'number')] : [])] },
      cell: { title: 'Give this square a purpose.', help: 'Set the working garden layout for future plans. Published maps keep their original paths and beds.', fields: [choose('kind', 'Square type', [{ id: 'bed', name: 'Growing bed' }, { id: 'path', name: 'Shared path' }])] },
      season: { title: old ? 'Name this growing season.' : 'Another year, together.', fields: [field('name', 'Season name'), ...(!old ? [field('year', 'Year', 'number')] : [])] },
      household: { title: old ? 'A familiar face.' : 'Meet a new neighbor.', fields: [field('name', 'Household name'), note('description', 'A little introduction'), choose('color', 'Plot color', ['sage', 'clay', 'lilac', 'ochre'].map(id => ({ id, name: id })))] },
      application: { title: 'A little growing room.', help: 'Minimum size is checked when publishing. Preferred neighbors are a soft preference and remain visible in the final record.', fields: [...(!old ? [choose('household_id', 'Household', households)] : []), field('min_cells', 'Minimum cells', 'number'), field('max_cells', 'Maximum cells', 'number'), choose('preferred_household_id', 'Preferred neighbor', [{ id: '', name: 'No preference' }, ...households]), note('notes', 'Request notes')] },
      allocation: { title: old ? 'Explain this arrangement.' : 'A fresh arrangement.', fields: [field('name', 'Draft name'), note('explanation', 'How did you share the space?')] },
      plot: { title: old ? 'Shape this patch.' : 'A patch to call yours.', help: 'Choose connected growing squares. Paths stay shared; a square can belong to one household in this draft.', fields: [...(!old ? [choose('household_id', 'Household with an application', households.filter(h => d.applications.some(a => a.household_id === h.id)))] : []), field('title', 'Plot name')] },
      planting: { title: 'What will grow here?', help: 'One crop family covers this whole plot. Rules compare these cells with the most recent published season. These are community-defined examples, not growing advice.', fields: [choose('family_id', 'Crop family', families), note('notes', 'Planting notes'), note('warning_ack', 'Acknowledgement / only needed for a warning')] },
      family: { title: old ? 'A note from the seed box.' : 'Add to the seed box.', fields: [field('name', 'Family name'), choose('asset_key', 'Illustration', ['leafy', 'roots', 'legumes', 'fruiting', 'herbs', 'flowers'].map(id => ({ id, name: id }))), note('notes', 'Family notes')] },
      rule: { title: 'Leave a little space between.', help: 'This rule applies when planning future seasons. A warning needs an acknowledgement; a block needs another family or plot.', fields: [choose('from_family_id', 'Previous family', families), choose('to_family_id', 'Following family', families), choose('severity', 'Response', [{ id: 'block', name: 'Block this succession' }, { id: 'warn', name: 'Flag for acknowledgement' }]), note('reason', 'Why this rule?')] },
      quota: { title: old ? 'Adjust the shared allowance.' : 'Water for the week.', help: 'Set a whole-liter budget for a numbered simulation week. Water already used or held cannot be removed from the allowance.', fields: [...(!old ? [field('week', 'Simulation week / 1–52', 'number')] : []), field('budget_liters', 'Shared allowance / liters', 'number')] },
      publish: { title: 'Let’s make it our garden.', action: 'publish', help: 'Preserve this entire allocation, crop plans, requests and explanations together. This season’s plan becomes a permanent local record.', fields: [field('title', 'Publication title')] },
      reserve: { title: 'Take only your share.', action: 'reserve', help: 'Hold water from this week’s allowance for a published plot. Log what you use and return any unused liters.', fields: [choose('assignment_id', 'Published plot', d.assignments || []), field('liters', 'Liters to reserve', 'number'), note('notes', 'Reservation note')] },
      use: { title: 'A drink for the garden.', action: 'use', fields: [field('liters', 'Liters used', 'number'), note('notes', 'Usage note')] },
      release: { title: 'A little more to share.', action: 'release', help: 'Return unused reserved water to the shared allowance. Water already used stays accounted for.', fields: [field('liters', 'Unused liters to return', 'number'), note('notes', 'Return note')] },
    };
    return { ...configs[kind], resource: resources[kind], kind, id: old?.id, defaults };
  }
  locals() {
    const { d, cellId, editor, quotaId } = this.state, snapshot = this.snapshot(), frozen = snapshot?.data;
    const cells = this.state.view === 'garden' ? d.cells || [] : frozen?.cells || d.cells || [];
    const households = frozen?.households || d.households || [], assignments = frozen ? frozen.plots.map(p => p.assignment) : d.assignments || [];
    const plans = frozen ? frozen.plots.map(p => p.plan) : d.plans || [], families = frozen ? frozen.plots.map(p => p.family) : d.families || [];
    const household = id => households.find(h => h.id === id) || { name: 'Unassigned', color: 'empty' };
    const assignmentAt = id => assignments.find(a => cellIds(a).includes(id));
    const cell = cells.find(c => c.id === cellId) || cells[0], assignment = cell && assignmentAt(cell.id), plan = plans.find(p => p.assignment_id === assignment?.id), family = families.find(f => f.id === plan?.family_id);
    const previousPlots = d.previous?.plots || [], previousAt = id => previousPlots.find(p => cellIds(p.assignment).includes(id));
    const water = d.water?.find(w => w.quota.id === quotaId) || d.water?.[0];
    const conflicts = assignment ? (d.rotation_rules || []).flatMap(rule => previousPlots.filter(p => p.family.id === rule.from_family_id && cellIds(p.assignment).some(id => cellIds(assignment).includes(id))).map(p => ({ ...rule, previous: p.family.name }))) : [];
    return { ...super.locals(), art, snapshot, frozen, cells, households, assignments, plans, families, cell, assignment, plan, family, water, conflicts, previousPlots,
      planning: d.season?.status === 'planning', household, assignmentAt, previousAt, cellIds, form: editor ? { ...editor.defaults, ...this.state.draft } : {},
      limits: { width: [2, 8], height: [2, 8], year: [2000, 2100], week: [1, 52], budget_liters: [1, 1000000], liters: [1, 1000000], min_cells: [1, 64], max_cells: [1, 64] },
      image: key => art[key] || leafy, coord: c => String.fromCharCode(65 + c.x) + (c.y + 1),
      mapSummary: (list, owner, who) => { const plots = new Map(); let paths = 0, free = 0; for (const c of list) { if (c.kind === 'path') { paths += 1; continue; } const o = owner(c.id); if (!o) { free += 1; continue; } const name = who(o); plots.set(name, (plots.get(name) || 0) + 1); } return [...plots].map(([name, n]) => `${name}: ${n} squares`).concat(`${free} available beds`, `${paths} shared path squares`).join('; ') + '.'; },
      pct: (n, total) => total ? Math.max(0, Math.min(100, n / total * 100)).toFixed(2) + '%' : '0%', number: n => String(n).padStart(2, '0'), liters: n => Number(n || 0).toLocaleString('en-GB'),
      familyName: id => (d.families || []).find(f => f.id === id)?.name || `Family ${id}`,
      familyFor: a => families.find(f => f.id === plans.find(p => p.assignment_id === a.id)?.family_id),
      plotName: id => assignments.find(a => a.id === id)?.title || `Plot ${id}`,
      assignedCount: assignments.reduce((n, a) => n + cellIds(a).length, 0), bedCount: cells.filter(c => c.kind === 'bed').length,
      changes: assignments.map(a => { const prior = previousPlots.find(p => p.assignment.household_id === a.household_id), now = families.find(f => f.id === plans.find(p => p.assignment_id === a.id)?.family_id); return { assignment: a, prior, now, moved: prior ? [...cellIds(prior.assignment)].sort().join() !== [...cellIds(a)].sort().join() : true }; }),
    };
  }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { return this.router.handleNavigation(); },
    dismiss() { this.setState({ actionError: '' }); },
    garden(event, select) { this.gardenId = Number(select.value); this.seasonId = null; this.draftId = null; this.setState({ cellId: null, quotaId: null }); return this.router.navigate('/'); },
    season(event, select) { this.seasonId = Number(select.value); this.draftId = null; this.setState({ cellId: null, quotaId: null }); return this.open(this.state.view); },
    allocation(event, select) { this.draftId = Number(select.value); this.setState({ cellId: null }); return this.open('plan'); },
    archive(event, button) { this.seasonId = Number(button.dataset.id); this.draftId = null; return this.router.navigate('/'); },
    week(event, select) { this.setState({ quotaId: Number(select.value) }); },
    cell(event, button) { this.setState({ cellId: Number(button.dataset.id) }); },
    edit(event, button) { this.trigger = button; this.setState({ editor: this.editorFor(button.dataset.kind, Number(button.dataset.id) || null, Number(button.dataset.assignment) || null, Number(button.dataset.household) || null), draft: {}, error: '', epoch: this.state.epoch + 1 }); requestAnimationFrame(() => this.root.querySelector('.editor input, .editor select, .editor textarea')?.focus()); },
    close() { this.setState({ editor: null, draft: {}, error: '' }); if (this.trigger?.isConnected) this.trigger.focus(); },
    remember(event, input) { const form = input.closest('form'); this.state.draft = values(form); if (this.state.editor.kind === 'plot') for (const c of this.state.d.cells) this.state.draft[`cell_${c.id}`] = form.elements[`cell_${c.id}`]?.checked || false; },
    save(event, form) {
      this.actions.remember.call(this, event, form); const editor = this.state.editor;
      return this.mutate(async () => {
        const data = typed({ ...editor.defaults, ...this.state.draft });
        if (editor.kind === 'plot') data.cells = JSON.stringify(this.state.d.cells.filter(c => form.elements[`cell_${c.id}`]?.checked).map(c => c.id));
        const result = editor.action ? await this.api.act(editor.action, data) : await this.api.save(editor.resource, editor.id, data);
        if (editor.kind === 'garden') { this.gardenId = result.id; this.seasonId = null; this.draftId = null; }
        if (editor.kind === 'season') { this.seasonId = result.id; this.draftId = null; }
        if (editor.kind === 'allocation') this.draftId = result.id;
        if (editor.kind === 'plot') this.setState({ cellId: JSON.parse(data.cells)[0] });
        if (editor.kind === 'quota') this.setState({ quotaId: result.id });
        await this.load(); this.setState({ editor: null, draft: {}, notice: editor.kind === 'publish' ? 'Our garden, agreed. This season is preserved.' : 'Saved in the garden almanac.' });
      });
    },
    remove(event, button) { return this.mutate(async () => { await this.api.request('DELETE', `/${button.dataset.resource}/${button.dataset.id}`, { data: { version: Number(button.dataset.version) } }); if (button.dataset.resource === 'gardens') { this.gardenId = null; this.seasonId = null; this.draftId = null; } await this.load(); }); },
  };
}
