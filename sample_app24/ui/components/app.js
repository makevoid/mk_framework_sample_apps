import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import DigsiteAPI from '../api.js';
import aerial from '../assets/excavation-aerial.webp';
import section from '../assets/section-wall.webp';
import ceramic from '../assets/ceramic-fragment.webp';
import bronze from '../assets/bronze-pin.webp';
import lab from '../assets/field-lab.webp';

const art = { 'excavation-aerial': aerial, 'section-wall': section, 'ceramic-fragment': ceramic, 'bronze-pin': bronze, 'field-lab': lab };
const values = form => Object.fromEntries(new FormData(form));
const typed = data => Object.fromEntries(Object.entries(data).filter(([, v]) => v !== '').map(([k, v]) => [k, /(^id$|_id$|^version$|^x$|^y$|^width$|^height$|^depth$)/.test(k) ? Number(v) : v]));
const field = (name, label, type = 'text', options = null) => ({ name, label, type, options });

export default class Digsite extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'plan', loading: true, busy: false, error: '', notice: '', data: { sites: [] }, editor: null, draft: {}, epoch: 0, selected: null, query: '', draw: false, anchor: null, rectangle: null, compareA: null, compareB: null } });
    this.api = new DigsiteAPI();
    this.siteId = Number(sessionStorage.getItem('digsite-site')) || null;
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error);
    this.onError = this.router.onError;
    for (const view of ['plan', 'matrix', 'finds', 'readings', 'archive']) this.router.route(view === 'plan' ? '/' : `/${view}`, ctx => this.open(view, ctx));
    this.router.route('/context/:id', ctx => this.open('context', ctx));
  }
  onMount() {
    this.keyHandler = event => {
      if (!this.state.editor) return;
      if (event.key === 'Escape' && !this.state.busy) { event.preventDefault(); this.actions.closeEditor.call(this); }
      if (event.key !== 'Tab') return;
      const controls = [...this.root.querySelectorAll('.editor button:not(:disabled), .editor input, .editor select, .editor textarea')];
      const first = controls[0], last = controls.at(-1);
      if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last?.focus(); }
      else if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first?.focus(); }
    };
    this.root.addEventListener('keydown', this.keyHandler);
    this.router.start();
  }
  onUnmount() { this.root.removeEventListener('keydown', this.keyHandler); this.router.stop(); }
  render() {
    super.render();
    if (!this.root) return;
    this.root.querySelectorAll('.masthead, .navigation, footer, main > :not(.editor-backdrop)').forEach(element => { element.inert = Boolean(this.state.editor); });
  }
  async open(view, context = {}) {
    this.context = context;
    this.setState({ view, loading: true, error: '', notice: '', editor: null, draw: false, anchor: null, rectangle: null });
    if (view === 'context' && context.params?.id) {
      const { record } = await this.api.request('GET', `/contexts/${context.params.id}`, { signal: context.signal });
      const { record: trench } = await this.api.request('GET', `/trenches/${record.trench_id}`, { signal: context.signal });
      if (context.signal?.aborted) return;
      this.siteId = trench.site_id;
    }
    await this.load(context.signal);
    if (!context.signal?.aborted) this.setState({ selected: context.params?.id ? Number(context.params.id) : this.state.selected });
  }
  async load(signal) {
    let data;
    try { data = await this.api.workspace(this.siteId, signal); }
    catch (error) { if (error.status !== 404 || !this.siteId) throw error; this.siteId = null; data = await this.api.workspace(null, signal); }
    if (signal?.aborted) return;
    this.siteId = data.site?.id;
    if (this.siteId) sessionStorage.setItem('digsite-site', String(this.siteId)); else sessionStorage.removeItem('digsite-site');
    this.setState({ data, loading: false, epoch: this.state.epoch + 1 });
  }
  fail(error) {
    if (error.name === 'AbortError') return;
    const details = Object.entries(error.data?.details || {}).map(([key, messages]) => `${key}: ${[].concat(messages).join(', ')}`).join(' · ');
    this.setState({ loading: false, error: [error.message, details].filter(Boolean).join(' — ') });
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    try { await callback(); } catch (error) { this.fail(error); }
    finally { this.setState({ busy: false }); }
  }
  editorFor(kind, id) {
    const d = this.state.data;
    const contexts = (d.contexts || []).map(c => ({ id: c.id, name: c.name }));
    const trenches = (d.trenches || []).map(t => ({ id: t.id, name: t.name }));
    const plates = Object.keys(art).map(key => ({ id: key, name: key.replaceAll('-', ' ') }));
    const cSelect = (key = 'context_id', label = 'Recorded context') => field(key, label, 'select', contexts);
    const note = (key, label) => field(key, label, 'textarea');
    const number = (key, label) => field(key, label, 'number');
    const decision = [field('decision', 'Decision', 'select', [{ id: 'accepted', name: 'Accept' }, { id: 'rejected', name: 'Reject' }]), field('reviewer', 'Reviewed by'), note('notes', 'Evidence and reasoning')];
    const record = kind === 'site' ? (id ? d.site : null) : kind === 'trench' ? d.trenches?.find(t => t.id === id) : kind === 'context' ? d.contexts?.find(c => c.id === id) : kind === 'relocate' ? d.finds?.find(f => f.id === id) : null;
    const defaults = { site_id: this.siteId, context_id: this.state.selected || contexts[0]?.id, trench_id: trenches[0]?.id, kind: 'deposit', asset_key: kind === 'photo' ? 'section-wall' : 'ceramic-fragment', depth: 0, decision: 'accepted', fingerprint: d.fingerprint, ...record, ...this.state.rectangle };
    if (kind === 'relocate' && record) Object.assign(defaults, [...d.locations].reverse().find(l => l.find_id === record.id), { id: record.id, version: record.version, reason: '' });
    if (['review-equivalence', 'review-reading'].includes(kind)) defaults.id = id;
    if (kind === 'interpret' && id) defaults.parent_id = id;
    const configs = {
      site: { title: record ? 'Amend the site record' : 'Open a new excavation', resource: 'sites', fields: [field('name', 'Site name'), note('description', 'Setting and field objectives')] },
      trench: { title: record ? 'Adjust trench geometry' : 'Set out a trench', resource: 'trenches', fields: [field('name', 'Trench reference'), number('x', 'West / x (m)'), number('y', 'North / y (m)'), number('width', 'Width (m)'), number('height', 'Height (m)')] },
      context: { title: record ? 'Revise the observation' : 'Record a context', resource: 'contexts', fields: [field('trench_id', 'Trench', 'select', trenches), field('name', 'Context number & name'), field('kind', 'Context type', 'select', ['deposit', 'cut', 'structure', 'natural'].map(name => ({ id: name, name }))), note('description', 'What did you observe?'), note('dating', 'Dating notes / uncertainty'), ...(record ? [note('reason', 'Reason for this revision')] : [])] },
      link: { title: 'Connect observed layers', action: 'link', fields: [cSelect('upper_id', 'Above / later context'), cSelect('lower_id', 'Below / earlier context'), note('notes', 'Observed contact and supporting evidence')] },
      equivalence: { title: 'Propose an equivalent horizon', action: 'propose_equivalence', fields: [cSelect('left_id', 'First context'), cSelect('right_id', 'Possibly equivalent context'), note('reason', 'What supports this connection?')] },
      'review-equivalence': { title: 'Review the proposed equivalence', action: 'review_equivalence', fields: decision },
      find: { title: 'Accession a recovered object', action: 'record_find', fields: [field('name', 'Find reference & name'), field('material', 'Material'), note('description', 'Object description'), field('asset_key', 'Illustrative specimen plate', 'select', plates), cSelect(), number('x', 'Site x (m)'), number('y', 'Site y (m)'), number('depth', 'Depth below datum (m)'), note('reason', 'Recovery note')] },
      relocate: { title: 'Correct the find location', action: 'relocate_find', fields: [cSelect(), number('x', 'Corrected x (m)'), number('y', 'Corrected y (m)'), number('depth', 'Corrected depth (m)'), note('reason', 'Reason for relocation / provenance')] },
      photo: { title: 'Attach a field photograph', action: 'attach_photo', fields: [cSelect(), field('asset_key', 'Local photographic plate', 'select', plates), field('caption', 'Observation / caption'), field('credit', 'Credit and provenance')] },
      interpret: { title: id ? 'Develop a new interpretation' : 'Write an interpretation', action: 'interpret', fields: [field('title', 'A working hypothesis'), note('narrative', 'Argument, supporting observations & uncertainties')] },
      'review-reading': { title: 'Review the frozen interpretation', action: 'review_interpretation', fields: decision },
    };
    return { ...configs[kind], kind, id: record?.id, defaults };
  }
  locals() {
    const { data: d, selected, editor, query } = this.state;
    const contexts = d.contexts || [];
    const current = contexts.find(c => c.id === selected) || contexts[0];
    const name = id => contexts.find(c => c.id === id)?.name || `Context ${id}`;
    const groups = (d.graph?.groups || []).map(group => {
      const siblings = d.graph.groups.filter(g => g.level === group.level);
      return { ...group, x: 100 * (siblings.findIndex(g => g.id === group.id) + 0.5) / siblings.length, y: 70 + group.level * 130 };
    });
    const links = (d.graph?.edges || []).map(edge => ({ ...edge, from: groups.find(g => g.id === edge.upper), to: groups.find(g => g.id === edge.lower), id: `${edge.upper}-${edge.lower}` }));
    const readings = (d.interpretations || []).map(r => ({ ...r, frozen: JSON.parse(r.evidence), stale: r.fingerprint !== d.fingerprint, review: d.reviews.find(v => v.target_type === 'interpretation' && v.target_id === r.id), snapshot: d.snapshots.find(s => s.interpretation_id === r.id) }));
    return { ...super.locals(), d, art, contexts, current, name, groups, links, readings,
      graphWidth: Math.max(340, ...groups.map(g => groups.filter(n => n.level === g.level).length * 170 + 10)),
      graphHeight: Math.max(360, ...groups.map(g => g.y + 110)),
      image: key => art[key] || aerial, date: text => new Date(text).toLocaleDateString('en-GB', { day: 'numeric', month: 'short' }),
      count: n => String(n).padStart(2, '0'),
      trenches: d.trenches || [], finds: (d.finds || []).filter(f => `${f.name} ${f.material} ${f.description}`.toLowerCase().includes(query.toLowerCase())),
      location: id => [...(d.locations || [])].reverse().find(l => l.find_id === id),
      history: id => (d.locations || []).filter(l => l.find_id === id),
      revisionList: (d.revisions || []).filter(r => r.context_id === current?.id).reverse(),
      photos: (d.photographs || []).filter(p => p.context_id === current?.id),
      form: editor ? { ...editor.defaults, ...this.state.draft } : {},
      compare: [readings.find(r => r.id === this.state.compareA) || readings[0], readings.find(r => r.id === this.state.compareB) || readings[1]].filter(Boolean),
      box: t => `left:${t.x}%;top:${t.y / 70 * 100}%;width:${t.width}%;height:${t.height / 70 * 100}%;`,
      dot: l => `left:${l.x}%;top:${l.y / 70 * 100}%;`,
    };
  }
  actions = {
    retry() { return this.router.handleNavigation(); },
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    chooseSite(event, select) { this.siteId = Number(select.value); this.setState({ selected: null }); if (this.state.view !== 'plan') return this.router.navigate('/'); return this.open('plan', {}); },
    selectContext(event, button) { this.setState({ selected: Number(button.dataset.id) }); },
    edit(event, button) {
      this.editorTrigger = button;
      const kind = button.dataset.kind;
      this.setState({ editor: this.editorFor(kind, Number(button.dataset.id) || null), draft: {}, error: '', notice: '', epoch: this.state.epoch + 1 });
      requestAnimationFrame(() => this.root.querySelector('.editor input:not([type=hidden]), .editor select')?.focus());
    },
    closeEditor() { this.setState({ editor: null, draft: {}, rectangle: null, error: '' }); if (this.editorTrigger?.isConnected) this.editorTrigger.focus(); else this.root.querySelector('main').focus(); },
    remember(event, input) { this.state.draft = values(input.closest('form')); },
    save(event, form) {
      this.state.draft = values(form);
      const e = this.state.editor;
      const data = typed({ ...e.defaults, ...this.state.draft });
      return this.mutate(async () => {
        const result = e.action ? await this.api.act(e.action, data) : await this.api.save(e.resource, e.id, data);
        if (e.kind === 'site') this.siteId = result.id;
        if (e.kind === 'context') this.setState({ selected: result.id });
        await this.load();
        this.setState({ editor: null, draft: {}, rectangle: null, notice: 'Saved to the field record.', ...(e.kind === 'interpret' ? { compareB: result.record.id } : {}) });
      });
    },
    archive(event, button) { return this.mutate(async () => { await this.api.act('archive', { id: Number(button.dataset.id) }); await this.load(); this.setState({ notice: 'Interpretation sealed. Its evidence will remain unchanged.' }); }); },
    deleteEmpty(event, button) { return this.mutate(async () => { await this.api.request('DELETE', `/${button.dataset.resource}/${button.dataset.id}`, { data: { version: Number(button.dataset.version) } }); if (button.dataset.resource === 'sites') this.siteId = null; await this.load(); this.setState({ notice: 'Empty record removed.' }); }); },
    search(event, form) { this.setState({ query: values(form).q }); },
    compare(event, select) { this.setState({ [select.dataset.side]: Number(select.value) }); },
    draw() { this.setState({ draw: !this.state.draw, anchor: null, rectangle: null }); },
    gridClick(event, element) {
      if (!this.state.draw) return;
      const rect = element.getBoundingClientRect();
      const p = { x: Math.round((event.clientX - rect.left) / rect.width * 100), y: Math.round((event.clientY - rect.top) / rect.height * 70) };
      if (!this.state.anchor) { this.setState({ anchor: p }); return; }
      const a = this.state.anchor;
      const rectangle = { x: Math.min(a.x, p.x), y: Math.min(a.y, p.y), width: Math.max(1, Math.abs(a.x - p.x)), height: Math.max(1, Math.abs(a.y - p.y)) };
      this.setState({ draw: false, anchor: null, rectangle });
      this.setState({ editor: this.editorFor('trench'), draft: {}, epoch: this.state.epoch + 1 });
    },
  };
}
