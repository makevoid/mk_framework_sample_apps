import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import HexworldAPI from '../api.js';
import grassland from '../assets/grassland.webp';
import forest from '../assets/forest.webp';
import mountain from '../assets/mountain.webp';
import desert from '../assets/desert.webp';
import water from '../assets/water.webp';
import marsh from '../assets/marsh.webp';
import sun from '../assets/sun.webp';
import heron from '../assets/heron.webp';
import moon from '../assets/moon.webp';
import oak from '../assets/oak.webp';
import citadel from '../assets/citadel.webp';
import village from '../assets/village.webp';
import harbor from '../assets/harbor.webp';
import atlas from '../assets/atlas.webp';
const art = { grassland, forest, mountain, desert, water, marsh, sun, heron, moon, oak, citadel, village, harbor, atlas };
const terrains = ['grassland', 'forest', 'mountain', 'desert', 'water', 'marsh'];
const colors = { coral: '#b7634e', teal: '#4a8482', gold: '#b59141', violet: '#897398' };
const values = form => Object.fromEntries(new FormData(form));
const field = (name, label, type = 'text', options = [], min = null, max = null) => ({ name, label, type, options, min, max });
const count = (n, one, many = one + 's') => `${n} ${n === 1 ? one : many}`;
const note = (name, label) => field(name, label, 'textarea');
const choose = (name, label, rows) => field(name, label, 'select', rows.map(r => ({ id: r.id, name: r.name || r.title })));
const coordinate = c => c ? `${String.fromCharCode(65 + c.q)}${c.r + 1}` : '—';
const ids = row => JSON.parse(row.cells);
const numeric = /(^id$|_id$|^version$|^draft_version$|^year$|^width$|^height$)/;
const typed = data => Object.fromEntries(Object.entries(data).filter(([k]) => !/^cell_\d+$/.test(k)).map(([k, v]) => [k, numeric.test(k) ? Number(v) : v]));
export default class Hexworld extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'atlas', loading: true, busy: false, error: '', loadFailed: false, notice: '', d: { worlds: [] }, cellId: null, historyIndex: null, compareId: null, layer: 'terrain', zoom: false, editor: null, draft: {}, epoch: 0 } });
    this.api = new HexworldAPI(); this.worldId = Number(sessionStorage.getItem('hexworld-world')) || null; this.draftId = Number(sessionStorage.getItem('hexworld-draft')) || null;
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) }); this.router.onError = error => this.fail(error, true); this.onError = this.router.onError;
    for (const view of ['atlas', 'places', 'factions', 'chronicle', 'proposals', 'compare']) this.router.route(view === 'atlas' ? '/' : `/${view}`, ctx => this.open(view, ctx));
    this.router.route('/era/:id', ctx => this.open('atlas', ctx));
  }
  onMount() {
    this.keys = event => {
      if (!this.state.editor) {
        const cell = event.target.closest?.('.hex-cell[data-id]'); if (!cell) return;
        if (['Enter', ' '].includes(event.key)) { event.preventDefault(); this.actions.cell.call(this, event, cell); return; }
        const step = { ArrowRight: [1, 0], ArrowLeft: [-1, 0], ArrowDown: [0, 1], ArrowUp: [0, -1] }[event.key]; if (!step) return;
        const q = Number(cell.dataset.q) + step[0], r = Number(cell.dataset.r) + step[1], next = cell.parentNode.querySelector(`.hex-cell[data-q="${q}"][data-r="${r}"]`);
        event.preventDefault(); if (!next) return;
        this.setState({ cellId: Number(next.dataset.id) }); this.root.querySelector(`.hex-cell[data-id="${next.dataset.id}"]`)?.focus();
        return;
      }
      if (event.key === 'Escape' && !this.state.busy) { event.preventDefault(); this.actions.close.call(this); }
      if (event.key !== 'Tab') return;
      const controls = [...this.root.querySelectorAll('.editor button:not(:disabled), .editor input:not(:disabled), .editor select, .editor textarea')], first = controls[0], last = controls.at(-1);
      if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last?.focus(); }
      if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first?.focus(); }
    };
    this.root.addEventListener('keydown', this.keys); this.router.start();
  }
  onUnmount() { this.root.removeEventListener('keydown', this.keys); this.router.stop(); }
  render() { super.render(); this.root?.querySelectorAll('header, nav, footer, main > :not(.modal)').forEach(el => { el.inert = Boolean(this.state.editor); }); }
  async open(view, ctx = {}) {
    const changed = this.routed && view !== this.state.view; this.routed = true;
    this.setState({ view, loading: true, editor: null, error: '', loadFailed: false, notice: this.flash || '', historyIndex: null }); this.flash = '';
    if (changed) { scrollTo(0, 0); this.root.querySelector('main')?.focus({ preventScroll: true }); }
    if (ctx.params?.id) {
      let era;
      try { ({ record: era } = await this.api.request('GET', `/era_snapshots/${ctx.params.id}`, { signal: ctx.signal })); }
      catch (error) { if (error.status !== 404) throw error; this.setState({ view: 'missing', loading: false }); return; }
      this.worldId = era.world_id; this.draftId = era.draft_id; this.setState({ cellId: null });
    }
    await this.load(ctx.signal);
  }
  async load(signal) {
    let d;
    try { d = await this.api.atlas(this.worldId, this.draftId, signal); }
    catch (error) { if (error.status !== 404) throw error; this.draftId = null; try { d = await this.api.atlas(this.worldId, null, signal); } catch (next) { if (next.status !== 404) throw next; this.worldId = null; d = await this.api.atlas(null, null, signal); } }
    if (signal?.aborted) return;
    this.worldId = d.world?.id; this.draftId = d.draft?.id;
    for (const [key, id] of [['world', this.worldId], ['draft', this.draftId]]) { if (id) sessionStorage.setItem(`hexworld-${key}`, id); else sessionStorage.removeItem(`hexworld-${key}`); }
    this.setState({ d, loading: false, epoch: this.state.epoch + 1 });
  }
  go(path) { return location.hash === `#${path}` ? this.router.handleNavigation() : this.router.navigate(path); }
  fail(error, loadFailed = false) { if (error.name === 'AbortError') return; const detail = Object.entries(error.data?.details || {}).map(([k, v]) => `${k}: ${[].concat(v).join(', ')}`).join(' · '); this.setState({ error: [error.message, detail].filter(Boolean).join(' — '), loading: false, ...(loadFailed ? { loadFailed: true } : {}) }); }
  async mutate(callback) { if (this.state.busy) return; this.setState({ busy: true, error: '', notice: '' }); try { await callback(); } catch (error) { this.fail(error); } finally { this.setState({ busy: false }); } }
  editorFor(kind, id, factionId) {
    const d = this.state.d, map = d.map;
    const resources = { world: 'worlds', draft: 'atlas_drafts', settlement: 'settlements', road: 'road_segments', river: 'river_segments', territory: 'territory_drafts', faction: 'factions', event: 'historical_events', proposal: 'change_proposals' };
    const lists = { settlement: map?.settlements, road: map?.road_segments, river: map?.river_segments, territory: map?.territory_drafts, event: map?.events };
    const old = kind === 'world' && id ? d.world : kind === 'draft' && id ? d.draft : lists[kind]?.find(x => x.id === id);
    const selected = this.state.cellId || d.cells?.[0]?.id, terrain = map?.terrain.find(t => t.cell_id === selected);
    const defaults = { world_id: d.world?.id, draft_id: d.draft?.id, width: 6, height: 4, year: d.draft?.year || 100, cell_id: selected, from_cell_id: selected, to_cell_id: d.cells?.find(c => c.id !== selected)?.id, kind: 'village', color: 'coral', crest: 'sun', allow_enclaves: false, ...old };
    if (kind === 'paint') Object.assign(defaults, { id: d.draft.id, version: d.draft.version, cell_id: selected, terrain: terrain.terrain, outlet: terrain.outlet });
    if (kind === 'publish') Object.assign(defaults, { id: d.draft.id, version: d.draft.version, title: `${d.draft.title} · Year ${d.draft.year}` });
    if (kind === 'branch') { const snapshot = d.snapshots.find(s => s.id === id) || d.snapshot; Object.assign(defaults, { id: snapshot.id, year: snapshot.year + 20, title: '' }); }
    if (kind === 'territory' && !old && factionId) defaults.faction_id = factionId;
    if (kind === 'proposal') Object.assign(defaults, { kind: 'territory', faction_id: d.factions[0]?.id });
    if (['territory', 'event', 'proposal'].includes(kind)) for (const c of d.cells) defaults[`cell_${c.id}`] = old ? ids(old).includes(c.id) : false;
    const cells = d.cells?.map(c => ({ id: c.id, name: `${coordinate(c)} / ${map?.terrain.find(t => t.cell_id === c.id)?.terrain || 'unpainted'}` })) || [];
    const configs = {
      world: { title: old ? 'A world by another name.' : 'Begin an imagined place.', fields: [field('name', 'World name'), note('description', 'A note from the cartographer'), ...(!old ? [field('width', 'Axial columns / 2–8', 'number', [], 2, 8), field('height', 'Axial rows / 2–8', 'number', [], 2, 8)] : [])] },
      draft: { title: old ? 'Name this unwritten era.' : 'A blank page in history.', help: 'A new independent atlas begins with grassland in every hex. To preserve an existing geography, branch a published era instead.', fields: [field('title', 'Draft title'), field('year', 'Fictional year / 0–9999', 'number', [], 0, 9999)] },
      paint: { title: 'Shape the land beneath the story.', action: 'paint', help: 'Append a terrain revision for this hex. Settlements, roads and borders are checked again before publishing. A river outlet must be water.', fields: [choose('terrain', 'Terrain', terrains.map(id => ({ id, name: id }))), choose('outlet', 'River outlet', [{ id: 'false', name: 'Not an outlet' }, { id: 'true', name: 'Configured terminal outlet' }])] },
      settlement: { title: old ? 'The story of this place.' : 'Put a place on the map.', fields: [field('name', 'Settlement name'), choose('cell_id', 'Land hex', cells), choose('kind', 'Settlement character', ['village', 'citadel', 'harbor'].map(id => ({ id, name: id }))), note('description', 'What makes this place itself?')] },
      road: { title: old ? 'A road between places.' : 'Draw a road through the world.', help: 'Each segment connects two adjacent land hexes. Roads work in both directions; reversed duplicates are the same road.', fields: [field('name', 'Road name'), choose('from_cell_id', 'First hex', cells), choose('to_cell_id', 'Adjacent hex', cells)] },
      river: { title: old ? 'Follow the current.' : 'Trace a thread of water.', help: 'A river points downstream to an adjacent hex. Streams may join, but cannot split or loop. Every terminal must reach a configured water outlet before publication.', fields: [field('name', 'River name'), choose('from_cell_id', 'Upstream hex', cells), choose('to_cell_id', 'Downstream hex', cells)] },
      territory: { title: old ? 'A line with a story behind it.' : 'Give a faction its place.', help: 'Claim connected land hexes. No two factions can claim the same hex. Enclaves need an explicit exception.', fields: [...(!old ? [choose('faction_id', 'Faction', d.factions)] : []), choose('allow_enclaves', 'Disconnected enclaves', [{ id: 'false', name: 'Require a connected territory' }, { id: 'true', name: 'Explicitly allow enclaves' }])] },
      faction: { title: 'Raise a banner, begin a story.', help: 'Faction identities are permanent reference records. Their names, crests and colors remain stable across alternate histories.', fields: [field('name', 'Faction name'), note('description', 'Who are they?'), choose('color', 'Political color', Object.keys(colors).map(id => ({ id, name: id }))), choose('crest', 'Heraldic emblem', ['sun', 'heron', 'moon', 'oak'].map(id => ({ id, name: id })))] },
      event: { title: old ? 'A chapter, carefully told.' : 'What changed the world?', help: 'Record an event within this era. Branch events follow the parent year; selected hexes show where the story happened. You may leave the location empty.', fields: [field('title', 'Event title'), field('year', 'Fictional year', 'number', [], 0, 9999), note('description', 'What happened, and why?')] },
      proposal: { title: 'Imagine a different border.', help: 'Propose a complete replacement territory for one faction. Applying it validates the border and records the associated historical event together. An invalid proposal stays pending for review or rejection.', fields: [field('title', 'Proposal title'), choose('faction_id', 'Faction', d.factions), choose('allow_enclaves', 'Disconnected enclaves', [{ id: 'false', name: 'Require a connected territory' }, { id: 'true', name: 'Explicitly allow enclaves' }]), field('event_title', 'Historical event on adoption'), note('description', 'The event and reasons behind this change')] },
      publish: { title: 'An era, set down for good.', action: 'publish', help: 'Validate roads, river outlets, connected territories and dated events. Resolve all proposals. The entire map becomes a preserved local era; later history begins with a branch.', fields: [field('title', 'Published era title')] },
      branch: { title: 'From here, another possibility.', action: 'branch', help: 'Copy this exact era’s terrain, places, roads, rivers and borders. Its original history remains preserved. New events and proposals belong to the new branch.', fields: [field('title', 'Alternate-history title'), field('year', 'A year after the parent era', 'number', [], (d.snapshots.find(s => s.id === id) || d.snapshot || { year: -1 }).year + 1, 9999)] },
    };
    return { ...configs[kind], resource: resources[kind], kind, id: old?.id, defaults };
  }
  mapDrawing(map) {
    if (!map) return null;
    const size = 36, root = Math.sqrt(3), center = c => ({ x: 50 + root * size * (c.q + c.r / 2), y: 50 + 1.5 * size * c.r });
    const faction = id => map.factions.find(f => f.id === id);
    const hexes = map.cells.map(c => { const point = center(c), terrain = map.terrain.find(t => t.cell_id === c.id), territory = map.territory_drafts.find(t => ids(t).includes(c.id)), settlement = map.settlements.find(s => s.cell_id === c.id); return { ...c, ...point, terrain, territory, faction: faction(territory?.faction_id), settlement, points: Array.from({ length: 6 }, (_, i) => { const a = (i * 60 - 30) * Math.PI / 180; return `${point.x + size * Math.cos(a)},${point.y + size * Math.sin(a)}`; }).join(' ') }; });
    const edge = e => ({ ...e, from: hexes.find(c => c.id === e.from_cell_id), to: hexes.find(c => c.id === e.to_cell_id) });
    const tally = {}; for (const h of hexes) tally[h.terrain?.terrain || 'unpainted'] = (tally[h.terrain?.terrain || 'unpainted'] || 0) + 1;
    const summary = [`${map.world.width} by ${map.world.height} hex map of ${map.world.name}`, Object.entries(tally).map(([k, n]) => `${n} ${k}`).join(', '),
      map.settlements.length ? `settlements: ${map.settlements.map(s => `${s.name} (${s.kind}, ${coordinate(hexes.find(h => h.id === s.cell_id))})`).join(', ')}` : 'no settlements',
      map.territory_drafts.length ? `territories: ${map.territory_drafts.map(t => `${faction(t.faction_id)?.name || 'a faction'} holds ${count(ids(t).length, 'hex', 'hexes')}`).join(', ')}` : 'no territories',
      `${count(map.road_segments.length, 'road segment')} and ${count(map.river_segments.length, 'river segment')}`].join('. ') + '.';
    return { map, hexes, summary, width: Math.max(...hexes.map(c => c.x)) + 50, height: Math.max(...hexes.map(c => c.y)) + 50, roads: map.road_segments.map(edge), rivers: map.river_segments.map(edge) };
  }
  locals() {
    const { d, editor, historyIndex, compareId, cellId } = this.state;
    const frames = d.map ? [...(d.ancestry || []).map(s => ({ title: s.title, year: s.year, map: JSON.parse(s.manifest), snapshotId: s.id })), { title: d.draft.title, year: d.draft.year, map: d.map, snapshotId: d.snapshot?.id }] : [];
    const frameIndex = historyIndex === null ? frames.length - 1 : Math.min(historyIndex, frames.length - 1), frame = frames[frameIndex], map = frame?.map;
    const drawing = this.mapDrawing(map), cell = drawing?.hexes.find(c => c.id === cellId) || drawing?.hexes[0];
    const editable = Boolean(d.draft && d.draft.status === 'draft' && frameIndex === frames.length - 1);
    const candidates = (d.comparable || []).filter(s => s.id !== d.snapshot?.id), counterpart = candidates.find(s => s.id === compareId) || candidates[0], otherMap = counterpart ? JSON.parse(counterpart.manifest) : null;
    const ownerAt = (m, id) => m?.factions.find(f => f.id === m.territory_drafts.find(t => ids(t).includes(id))?.faction_id);
    const differences = d.map && otherMap ? d.map.cells.filter(c => ownerAt(d.map, c.id)?.id !== ownerAt(otherMap, c.id)?.id || d.map.terrain.find(t => t.cell_id === c.id).terrain !== otherMap.terrain.find(t => t.cell_id === c.id).terrain).map(c => ({ cell: c, first: ownerAt(d.map, c.id)?.name || 'Unclaimed', second: ownerAt(otherMap, c.id)?.name || 'Unclaimed', firstTerrain: d.map.terrain.find(t => t.cell_id === c.id).terrain, secondTerrain: otherMap.terrain.find(t => t.cell_id === c.id).terrain })) : [];
    return { ...super.locals(), art, terrains, colors, coordinate, ids, frames, frameIndex, frame, map, drawing, cell, editable, candidates, counterpart, otherMap, differences,
      review: frameIndex < frames.length - 1 ? { errors: [], pending: 0 } : d.review,
      comparisonDrawings: counterpart ? [{ title: d.draft.title, drawing: this.mapDrawing(d.map), prefix: 'first' }, { title: counterpart.title, drawing: this.mapDrawing(otherMap), prefix: 'second' }] : [],
      form: editor ? { ...editor.defaults, ...this.state.draft } : {}, image: key => art[key] || grassland, number: n => String(n).padStart(2, '0'),
      factionName: id => d.factions?.find(f => f.id === id)?.name || `Faction ${id}`,
      cellName: id => coordinate(d.cells?.find(c => c.id === id)),
      cellEvents: (map?.events || []).filter(e => ids(e).includes(cell?.id)),
      pending: (d.map?.proposals || []).filter(p => p.status === 'pending'),
    };
  }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { return this.router.handleNavigation(); },
    world(event, select) { this.worldId = Number(select.value); this.draftId = null; this.setState({ cellId: null, compareId: null }); return this.go('/'); },
    draft(event, select) { this.draftId = Number(select.value); this.setState({ cellId: null, compareId: null }); return this.open(this.state.view); },
    history(event, button) { this.setState({ historyIndex: Number(button.dataset.index) }); },
    step(event, button) { const total = this.state.d.map ? (this.state.d.ancestry || []).length + 1 : 1, current = this.state.historyIndex === null ? total - 1 : this.state.historyIndex; this.setState({ historyIndex: Math.max(0, Math.min(total - 1, current + Number(button.dataset.step))) }); },
    dismiss() { this.setState({ error: '' }); },
    zoom() { this.setState({ zoom: !this.state.zoom }); },
    layer(event, button) { this.setState({ layer: button.dataset.layer }); },
    cell(event, button) { this.setState({ cellId: Number(button.dataset.id) }); },
    comparison(event, select) { this.setState({ compareId: Number(select.value) }); },
    edit(event, button) { this.trigger = button; this.setState({ editor: this.editorFor(button.dataset.kind, Number(button.dataset.id) || null, Number(button.dataset.faction) || null), draft: {}, error: '', epoch: this.state.epoch + 1 }); requestAnimationFrame(() => this.root.querySelector('.editor input, .editor select, .editor textarea')?.focus()); },
    close() { this.setState({ editor: null, draft: {}, error: '' }); if (this.trigger?.isConnected) this.trigger.focus(); },
    remember(event, input) { const form = input.closest('form'); this.state.draft = values(form); if (['territory', 'event', 'proposal'].includes(this.state.editor.kind)) for (const c of this.state.d.cells) this.state.draft[`cell_${c.id}`] = form.elements[`cell_${c.id}`]?.checked || false; },
    save(event, form) {
      this.actions.remember.call(this, event, form); const editor = this.state.editor;
      return this.mutate(async () => {
        const data = typed({ ...editor.defaults, ...this.state.draft });
        if ('allow_enclaves' in data) data.allow_enclaves = String(data.allow_enclaves) === 'true';
        if ('outlet' in data) data.outlet = String(data.outlet) === 'true';
        const chosen = this.state.d.cells?.filter(c => form.elements[`cell_${c.id}`]?.checked).map(c => c.id) || [];
        if (['territory', 'event'].includes(editor.kind)) data.cells = JSON.stringify(chosen);
        if (editor.kind === 'proposal') { data.subject_id = data.faction_id; data.value = JSON.stringify({ cells: chosen, allow_enclaves: data.allow_enclaves }); }
        const result = editor.action ? await this.api.act(editor.action, data) : await this.api.save(editor.resource, editor.id, data);
        if (editor.kind === 'world') { this.worldId = result.id; this.draftId = null; this.setState({ cellId: null, compareId: null }); }
        if (editor.kind === 'draft') this.draftId = result.id;
        if (editor.kind === 'branch') this.draftId = result.record.id;
        const notice = editor.kind === 'publish' ? 'This era is preserved. Its next chapter begins with a branch.' : 'Recorded in the atlas.';
        if (['world', 'draft', 'branch'].includes(editor.kind)) { this.flash = notice; this.setState({ editor: null, draft: {} }); await this.go('/'); return; }
        await this.load(); this.setState({ editor: null, draft: {}, historyIndex: null, notice });
        if (this.trigger?.isConnected) this.trigger.focus();
      });
    },
    resolve(event, button) { if (this.state.busy) return; return this.mutate(async () => { const proposal = this.state.d.map.proposals.find(p => p.id === Number(button.dataset.id)); await this.api.act(button.dataset.action, { id: proposal.id, version: proposal.version, draft_version: this.state.d.draft.version }); await this.load(); this.setState({ notice: button.dataset.action === 'apply' ? 'Border and historical event recorded together.' : 'Proposal preserved as rejected.' }); }); },
    remove(event, button) { if (this.state.busy) return; return this.mutate(async () => { await this.api.request('DELETE', `/${button.dataset.resource}/${button.dataset.id}`, { data: { version: Number(button.dataset.version) } }); if (button.dataset.resource === 'worlds') { this.worldId = null; this.draftId = null; } if (button.dataset.resource === 'atlas_drafts') this.draftId = null; await this.load(); this.setState({ notice: 'Removed from the atlas.' }); }); },
  };
}
