import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import KinshipAPI from '../api.js';
import elin from '../assets/elin-portrait.webp';
import tomas from '../assets/tomas-portrait.webp';
import mira from '../assets/mira-portrait.webp';
import jonas from '../assets/jonas-portrait.webp';
import archive from '../assets/archive-table.webp';
import village from '../assets/river-village.webp';
const art = { 'elin-portrait': elin, 'tomas-portrait': tomas, 'mira-portrait': mira, 'jonas-portrait': jonas, 'archive-table': archive, 'river-village': village };
const values = form => Object.fromEntries(new FormData(form));
const dates = ['birth_earliest', 'birth_latest', 'death_earliest', 'death_latest', 'earliest', 'latest'];
const typed = data => Object.fromEntries(Object.entries(data).map(([key, value]) => [key, dates.includes(key) ? (value === '' || value === null ? null : Number(value)) : /(^id$|_id$|^version$)/.test(key) ? Number(value) : value]));
const field = (name, label, type = 'text', options = null, optional = false) => ({ name, label, type, options, optional });
// Uncertain year bounds, written the way a genealogist would: exact, "c. 1852 (1850–54)", "after 1850", "before 1854".
const short = (a, b) => String(a).slice(0, 2) === String(b).slice(0, 2) ? String(b).slice(2) : String(b);
const circa = (first, last) => first == null && last == null ? 'unknown' : first === last ? String(first) : first == null ? `before ${last}` : last == null ? `after ${first}` : `c. ${Math.round((first + last) / 2)} (${first}–${short(first, last)})`;
const spoken = (first, last) => first == null && last == null ? 'date unknown' : first === last ? `in ${first}` : first == null ? `no later than ${last}` : last == null ? `no earlier than ${first}` : `between ${first} and ${last}`;
const exact = (first, last) => first != null && first === last;
// Review states carry a glyph and a word, never colour alone.
const MARKS = { accepted: ['✓', 'Accepted'], rejected: ['✕', 'Rejected'], proposed: ['?', 'Awaiting review'], merged: ['≍', 'Joined'], undone: ['↺', 'Separated'], supports: ['+', 'Supports'], contradicts: ['−', 'Contradicts'], stale: ['!', 'Evidence changed'] };

export default class Kinship extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'tree', loading: true, busy: false, error: '', loadFailed: false, notice: '', missing: '', d: { trees: [] }, selected: null, claimId: null, editor: null, draft: {}, epoch: 0, query: '' } });
    this.api = new KinshipAPI();
    this.treeId = Number(sessionStorage.getItem('kinship-tree')) || null;
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', missing: '', loading: false, error: '', loadFailed: false }) });
    this.router.onError = error => this.fail(error, true); this.onError = error => this.fail(error);
    for (const view of ['tree', 'timeline', 'sources', 'identities', 'snapshots']) this.router.route(view === 'tree' ? '/' : `/${view}`, ctx => this.open(view, ctx));
    this.router.route('/person/:id', ctx => this.open('person', ctx));
    this.router.route('/claim/:id', ctx => this.open('claim', ctx));
  }
  onMount() {
    this.keyHandler = event => {
      if (!this.state.editor) return;
      if (event.key === 'Escape' && !this.state.busy) { event.preventDefault(); this.actions.close.call(this); }
      if (event.key !== 'Tab') return;
      const controls = [...this.root.querySelectorAll('.editor button:not(:disabled), .editor input, .editor select, .editor textarea')];
      const first = controls[0], last = controls.at(-1);
      if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last?.focus(); }
      if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first?.focus(); }
    };
    this.root.addEventListener('keydown', this.keyHandler); this.router.start();
  }
  onUnmount() { this.root.removeEventListener('keydown', this.keyHandler); this.router.stop(); }
  render() { super.render(); this.root?.querySelectorAll('.masthead, .sidebar, footer, main > :not(.modal)').forEach(el => { el.inert = Boolean(this.state.editor); }); }
  async open(view, context = {}) {
    const changed = this.opened && this.state.view !== view || this.opened && context.params?.id !== this.lastParam;
    this.opened = true; this.lastParam = context.params?.id;
    // A notice set just before navigating (save → detail) survives one route change.
    const notice = this.flash || ''; this.flash = '';
    this.setState({ view, loading: true, error: '', loadFailed: false, missing: '', notice, editor: null, claimId: null });
    if (changed) { scrollTo(0, 0); this.root?.querySelector('main')?.focus({ preventScroll: true }); }
    if (['person', 'claim'].includes(view)) {
      let record;
      try { ({ record } = await this.api.request('GET', `/${view === 'person' ? 'people' : 'relationship_claims'}/${context.params.id}`, { signal: context.signal })); }
      catch (error) { if (error.status !== 404) throw error; await this.load(context.signal); return this.setState({ view: 'missing', missing: view }); }
      this.treeId = record.tree_id;
      this.setState(view === 'person' ? { selected: record.id } : { claimId: record.id });
    }
    await this.load(context.signal);
  }
  async load(signal) {
    let d;
    try { d = await this.api.atlas(this.treeId, signal); }
    catch (error) { if (error.status !== 404 || !this.treeId) throw error; this.treeId = null; d = await this.api.atlas(null, signal); }
    if (signal?.aborted) return;
    this.treeId = d.tree?.id;
    if (this.treeId) sessionStorage.setItem('kinship-tree', String(this.treeId)); else sessionStorage.removeItem('kinship-tree');
    this.setState({ d, loading: false, epoch: this.state.epoch + 1 });
  }
  // canRetry: only route loads may offer "Reload", which re-runs the route and would discard an open form.
  fail(error, canRetry = false) {
    if (error.name === 'AbortError') return;
    const detail = Object.entries(error.data?.details || {}).map(([key, messages]) => `${key}: ${[].concat(messages).join(', ')}`).join(' · ');
    this.setState({ error: [error.message || 'The archive could not be reached.', detail].filter(Boolean).join(' — '), loading: false, loadFailed: canRetry });
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    try { await callback(); } catch (error) { this.fail(error); }
    finally { this.setState({ busy: false }); }
  }
  editorFor(kind, id) {
    const d = this.state.d, people = (d.people || []).map(p => ({ id: p.id, name: p.display_name + (p.merged_into_id ? ' · original alias' : '') }));
    const note = (name, label) => field(name, label, 'textarea');
    const person = (name, label) => field(name, label, 'select', people);
    const year = (name, label) => field(name, label, 'number', null, true);
    const choose = (name, label, options) => field(name, label, 'select', options);
    const options = items => items.map(name => ({ id: name, name }));
    const table = { tree: 'research_trees', person: 'people', event: 'events', source: 'sources', excerpt: 'excerpts' }[kind];
    const collection = table === 'research_trees' ? d.trees : d[table];
    const record = id && table ? collection?.find(r => r.id === id) : null;
    const defaultPerson = this.state.selected || people[0]?.id;
    const defaults = { tree_id: this.treeId, person_id: defaultPerson, portrait: 'mira-portrait', asset_key: 'archive-table', kind: 'register', decision: 'accepted', stance: 'supports', ...record };
    if (kind === 'evidence') defaults.claim_id = this.state.claimId;
    if (kind === 'review') { defaults.id = this.state.claimId; defaults.fingerprint = d.states[this.state.claimId].fingerprint; }
    if (kind === 'excerpt' && !record) defaults.source_id = id;
    if (['merge', 'undo'].includes(kind)) defaults.id = id;
    if (kind === 'snapshot') defaults.fingerprint = d.fingerprint;
    const configs = {
      tree: { title: record ? 'The research collection' : 'Begin a family archive', resource: 'research_trees', fields: [field('name', 'Collection name'), note('description', 'Research question & boundaries')] },
      person: { title: record ? 'Amend a person’s record' : 'A person enters the story', resource: 'people', fields: [field('display_name', 'Recorded name'), choose('portrait', 'Illustrative portrait', options(['elin-portrait', 'tomas-portrait', 'mira-portrait', 'jonas-portrait'])), year('birth_earliest', 'Born no earlier than'), year('birth_latest', 'Born no later than'), year('death_earliest', 'Died no earlier than'), year('death_latest', 'Died no later than'), note('biography', 'What is known, and what remains uncertain?')] },
      name: { title: 'Preserve another name', action: 'add_name', fields: [person('person_id', 'Original person record'), field('text', 'Name exactly as recorded'), field('kind', 'Name type / record'), note('notes', 'Provenance and uncertainty')] },
      event: { title: record ? 'Revisit the event record' : 'Place an event in time', resource: 'events', fields: [field('title', 'Event title'), field('kind', 'Event type'), field('place', 'Recorded place'), year('earliest', 'Earliest possible year'), year('latest', 'Latest possible year'), note('notes', 'What does the record establish?')] },
      participate: { title: 'Connect a person to an event', action: 'participate', fields: [person('person_id', 'Person / original record'), choose('event_id', 'Event', (d.events || []).map(e => ({ id: e.id, name: e.title }))), field('role', 'Role in the record'), note('notes', 'Evidence and limits')] },
      source: { title: record ? 'Correct a source record' : 'Accession a source', resource: 'sources', fields: [field('title', 'Source title'), field('reference', 'Archive reference'), field('kind', 'Source type'), choose('asset_key', 'Illustrative plate', options(['archive-table', 'river-village'])), note('notes', 'Provenance, reliability & limits')] },
      excerpt: { title: record ? 'Correct the transcription' : 'Transcribe the evidence', resource: 'excerpts', fields: [choose('source_id', 'Source', (d.sources || []).map(s => ({ id: s.id, name: s.title }))), field('locator', 'Page / line / location'), note('text', 'Exact manually entered excerpt')] },
      claim: { title: 'Propose a relationship', action: 'claim', fields: [person('parent_id', 'Proposed parent'), person('child_id', 'Proposed child'), note('argument', 'Argument and competing explanations')] },
      evidence: { title: 'Connect a source excerpt', action: 'attach_evidence', fields: [choose('excerpt_id', 'Evidence excerpt', (d.excerpts || []).map(e => ({ id: e.id, name: e.locator + ' · ' + e.text.slice(0, 75) }))), choose('stance', 'How does it bear on this claim?', options(['supports', 'contradicts'])), note('notes', 'Explain the connection')] },
      review: { title: 'Record your interpretation', action: 'review', fields: [choose('decision', 'Research decision', options(['accepted', 'rejected'])), field('reviewer', 'Reviewed by'), note('notes', 'Reasoning, contradictions & uncertainty')] },
      proposal: { title: 'Could these be one person?', action: 'propose_merge', fields: [person('source_id', 'Possible duplicate / retain original'), person('target_id', 'Primary identity'), note('reason', 'Why might these records match?')] },
      merge: { title: 'Confirm the identity match', action: 'merge', fields: [field('reviewer', 'Reviewed by'), note('notes', 'Comparison of the original records')] },
      undo: { title: 'Separate the identities again', action: 'undo_merge', fields: [note('reason', 'Reason for reversing the match')] },
      snapshot: { title: 'Preserve this research moment', action: 'snapshot', fields: [field('title', 'Snapshot title'), note('notes', 'State of the research / open questions')] },
    };
    return { ...configs[kind], kind, id: record?.id, defaults };
  }
  locals() {
    const { d, selected, claimId, editor, query } = this.state;
    const people = d.people || [];
    const person = people.find(p => p.id === selected) || people.find(p => !p.merged_into_id);
    const personName = id => people.find(p => p.id === id)?.display_name || `Person ${id}`;
    const nodes = (d.graph?.nodes || []).map(n => {
      const siblings = d.graph.nodes.filter(p => p.level === n.level);
      return { ...n, record: people.find(p => p.id === n.id), x: (siblings.findIndex(p => p.id === n.id) + 0.5) / siblings.length * 100, y: 70 + n.level * 220 };
    });
    const edge = c => ({ ...c, from: nodes.find(n => n.id === d.identities[c.parent_id]), to: nodes.find(n => n.id === d.identities[c.child_id]) });
    const claims = d.claims || [], dossier = claims.find(c => c.id === claimId);
    const years = people.flatMap(p => [p.birth_earliest, p.birth_latest, p.death_earliest, p.death_latest]).filter(y => y != null);
    const scale = { from: Math.floor((Math.min(...years, 1900) - 5) / 10) * 10, to: Math.ceil((Math.max(...years, 1800) + 5) / 10) * 10 };
    scale.ticks = Array.from({ length: Math.floor((scale.to - scale.from) / 20) + 1 }, (_, i) => scale.from + i * 20).filter(y => y <= scale.to).map(y => ({ y, at: ((y - scale.from) / (scale.to - scale.from) * 100).toFixed(1) }));
    const relatedIds = person ? nodes.find(n => n.members.includes(person.id))?.members || [person.id] : [];
    return { ...super.locals(), art, people, person, personName, nodes, claims, dossier,
      personClaims: claims.filter(c => relatedIds.includes(c.parent_id) || relatedIds.includes(c.child_id)),
      edges: claims.filter(c => c.status !== 'rejected').map(edge).filter(e => e.from && e.to),
      graphWidth: Math.max(580, ...nodes.map(n => nodes.filter(x => x.level === n.level).length * 180)),
      graphHeight: Math.max(440, ...nodes.map(n => n.y + 160)),
      filteredPeople: people.filter(p => `${p.display_name} ${p.biography}`.toLowerCase().includes(query.toLowerCase())),
      names: (d.names || []).filter(n => relatedIds.includes(n.person_id)), relatedIds,
      personEvents: (d.events || []).map(e => ({ ...e, role: (d.participations || []).find(p => p.event_id === e.id && relatedIds.includes(p.person_id))?.role })).filter(e => e.role !== undefined).sort((a, b) => (a.earliest ?? a.latest ?? 9999) - (b.earliest ?? b.latest ?? 9999)),
      state: id => d.states?.[id], image: key => art[key] || mira,
      span: (first, last) => first == null && last == null ? 'Date unknown' : first === last ? String(first) : first == null ? `By ${last}` : last == null ? `After ${first}` : `${first}–${last}`,
      birth: p => p ? (p.birth_earliest === p.birth_latest && p.birth_earliest !== null ? String(p.birth_earliest) : `${p.birth_earliest || '?'}–${p.birth_latest || '?'}`) : '',
      form: editor ? { ...editor.defaults, ...this.state.draft } : {},
      sourceName: id => (d.sources || []).find(s => s.id === id)?.title || '',
      excerptsFor: id => (d.excerpts || []).filter(e => e.source_id === id),
      mergeFor: id => (d.merges || []).find(m => m.proposal_id === id),
      date: text => new Date(text).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }),
      count: n => String(n).padStart(2, '0'),
      circa, spoken, exact, mark: status => MARKS[status] || ['·', status],
      claimStatus: c => d.states?.[c.id]?.stale ? 'stale' : c.status,
      lifespan: p => {
        const pct = y => y == null ? null : Math.max(0, Math.min(100, (y - scale.from) / (scale.to - scale.from) * 100)).toFixed(1);
        const b0 = pct(p.birth_earliest ?? p.birth_latest), b1 = pct(p.birth_latest ?? p.birth_earliest), d0 = pct(p.death_earliest ?? p.death_latest), d1 = pct(p.death_latest ?? p.death_earliest);
        if (b0 == null) return null;
        return `--b0:${b0}%;--b1:${b1}%;--d0:${d0 ?? Math.min(100, +b1 + 12)}%;--d1:${d1 ?? Math.min(100, +b1 + 12)}%`;
      },
      sortedEvents: (d.events || []).slice().sort((a, b) => (a.earliest ?? a.latest ?? 9999) - (b.earliest ?? b.latest ?? 9999)),
      openDeath: p => p.death_earliest == null && p.death_latest == null,
      scale,
      places: [...new Set((d.events || []).map(e => e.place))].map(place => ({ place, events: d.events.filter(e => e.place === place) })),
    };
  }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { return this.router.handleNavigation(); },
    tree(event, select) { this.treeId = Number(select.value); this.setState({ selected: null }); if (this.state.view !== 'tree') this.router.navigate('/'); else return this.open('tree'); },
    edit(event, button) { this.trigger = button; const id = Number(button.dataset.id) || null; const addingExcerpt = button.dataset.kind === 'excerpt' && !button.dataset.existing; const editor = this.editorFor(button.dataset.kind, addingExcerpt ? null : id); if (addingExcerpt) editor.defaults.source_id = id; this.setState({ editor, draft: {}, epoch: this.state.epoch + 1, error: '' }); requestAnimationFrame(() => this.root.querySelector('.editor input, .editor select, .editor textarea')?.focus()); },
    close() { this.setState({ editor: null, draft: {}, error: '' }); if (this.trigger?.isConnected) this.trigger.focus(); },
    remember(event, input) { this.state.draft = values(input.closest('form')); },
    save(event, form) {
      this.state.draft = values(form); const editor = this.state.editor;
      const data = typed({ ...editor.defaults, ...this.state.draft });
      return this.mutate(async () => {
        const result = editor.action ? await this.api.act(editor.action, data) : await this.api.save(editor.resource, editor.id, data);
        if (editor.kind === 'tree') this.treeId = result.id;
        await this.load(); this.setState({ editor: null, draft: {}, notice: 'Preserved in your research archive.' });
        if (this.trigger?.isConnected) this.trigger.focus();
        if (['claim', 'person'].includes(editor.kind)) this.flash = 'Preserved in your research archive.';
        if (editor.kind === 'claim') this.router.navigate(`/claim/${result.record.id}`);
        if (editor.kind === 'person') this.router.navigate(`/person/${result.id}`);
      });
    },
    search(event, form) { this.setState({ query: values(form).q.trim() }); },
    clearSearch() { const input = this.root.querySelector('.person-search input'); if (input) { input.value = ''; input.focus(); } this.setState({ query: '' }); },
    remove(event, button) { return this.mutate(async () => { await this.api.request('DELETE', `/${button.dataset.resource}/${button.dataset.id}`, { data: { version: Number(button.dataset.version) } }); if (button.dataset.resource === 'research_trees') this.treeId = null; await this.load(); this.setState({ notice: 'Unused record removed.' }); }); },
  };
}
