import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import CommonGroundAPI from '../api.js';
import garden from '../assets/pocket-garden.webp';
import reading from '../assets/reading-room.webp';
import cycle from '../assets/cycle-workshop.webp';
import play from '../assets/play-street.webp';
import rain from '../assets/rain-garden.webp';
import neighborhood from '../assets/neighborhood.webp';
const art = { 'pocket-garden': garden, 'reading-room': reading, 'cycle-workshop': cycle, 'play-street': play, 'rain-garden': rain, neighborhood };
const values = form => Object.fromEntries(new FormData(form));
const field = (name, label, type = 'text', options = []) => ({ name, label, type, options });
const typed = data => Object.fromEntries(Object.entries(data).map(([key, value]) => [key, /(^id$|_id$|^version$)/.test(key) ? Number(value) : value]));
const decimal = cents => `${Math.floor(cents / 100)}.${String(cents % 100).padStart(2, '0')}`;
const cents = text => {
  const match = String(text).trim().match(/^(\d{1,7})(?:\.(\d{1,2}))?$/);
  if (!match) throw new Error('Enter euros with at most two decimal places.');
  const value = Number(match[1]) * 100 + Number((match[2] || '').padEnd(2, '0'));
  if (value < 1 || value > 100000000) throw new Error('Enter an amount from €0.01 to €1,000,000.');
  return value;
};
const exact = value => new Intl.NumberFormat('en-IE', { style: 'currency', currency: 'EUR', minimumFractionDigits: 2 }).format((value || 0) / 100);
// Share of the budget from integer cents: basis points, rounded half up, shown with two decimals.
const share = (part, whole) => whole ? `${(Math.round(part * 10000 / whole) / 100).toFixed(2)}%` : '0.00%';
const money = value => new Intl.NumberFormat('en-IE', { style: 'currency', currency: 'EUR', minimumFractionDigits: value % 100 ? 2 : 0, maximumFractionDigits: 2 }).format((value || 0) / 100);

export default class CommonGround extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'projects', loading: true, busy: false, error: '', notice: '', d: { rounds: [] }, projectId: null, countId: null, resultId: null, choices: [], editor: null, draft: {}, epoch: 0, query: '', loadFailed: false, stampBallot: false } });
    this.api = new CommonGroundAPI(); this.roundId = Number(sessionStorage.getItem('commons-round')) || null;
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false, error: '', loadFailed: false }) });
    // Only route loads offer Retry; action errors keep the current view and any typed input.
    this.router.onError = error => this.fail(error, true); this.onError = this.router.onError;
    for (const view of ['projects', 'ballot', 'allocation', 'facilitator', 'history']) this.router.route(view === 'projects' ? '/' : `/${view}`, ctx => this.open(view, ctx));
    this.router.route('/project/:id', ctx => this.open('project', ctx));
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
  render() { super.render(); this.root?.querySelectorAll('.masthead, .round-nav, footer, main > :not(.modal)').forEach(el => { el.inert = Boolean(this.state.editor); }); }
  async open(view, ctx = {}) {
    const moved = view !== this.state.view || view === 'project';
    this.setState({ view, loading: true, error: '', loadFailed: false, notice: this.flash || '', editor: null, stampBallot: false });
    this.flash = '';
    if (moved && this.hasOpened) { window.scrollTo(0, 0); this.root.querySelector('main')?.focus({ preventScroll: true }); }
    this.hasOpened = true;
    if (view === 'project') {
      let record;
      try { ({ record } = await this.api.request('GET', `/project_proposals/${ctx.params.id}`, { signal: ctx.signal })); }
      catch (error) { if (error.status !== 404) throw error; await this.load(ctx.signal); this.setState({ view: 'missing' }); return; }
      this.roundId = record.round_id; this.setState({ projectId: record.id });
    }
    await this.load(ctx.signal);
  }
  async load(signal) {
    let d;
    try { d = await this.api.board(this.roundId, signal); }
    catch (error) { if (error.status !== 404 || !this.roundId) throw error; this.roundId = null; d = await this.api.board(null, signal); }
    if (signal?.aborted) return;
    this.roundId = d.round?.id;
    if (this.roundId) sessionStorage.setItem('commons-round', this.roundId); else sessionStorage.removeItem('commons-round');
    const sameBallot = d.round?.id === this.state.d.round?.id && d.user?.id === this.state.d.user?.id;
    const choices = sameBallot && this.unsavedChoices ? this.state.choices : d.submitted ? d.submitted_choices : d.draft ? JSON.parse(d.draft.choices) : [];
    if (!sameBallot) this.unsavedChoices = false;
    this.setState({ d, loading: false, choices, epoch: this.state.epoch + 1 });
  }
  fail(error, canRetry = false) {
    if (error.name === 'AbortError') return;
    const detail = Object.entries(error.data?.details || {}).map(([key, val]) => `${key}: ${[].concat(val).join(', ')}`).join(' · ');
    this.setState({ error: [error.message, detail].filter(Boolean).join(' — '), loading: false, loadFailed: canRetry });
    if (!canRetry) this.root?.querySelector('.editor-error, .action-error')?.scrollIntoView({ block: 'nearest' });
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    try { await callback(); } catch (error) { this.fail(error); } finally { this.setState({ busy: false }); }
  }
  projects() {
    const d = this.state.d;
    return (d.projects || []).map(project => ({ ...project, cost: (d.costs || []).filter(c => c.project_id === project.id).at(-1), eligibility: (d.eligibility || []).filter(e => e.project_id === project.id).at(-1) }));
  }
  editorFor(kind, id) {
    const d = this.state.d, project = this.projects().find(p => p.id === id);
    const note = (name, label) => field(name, label, 'textarea');
    const choose = (name, label, options) => field(name, label, 'select', options.map(x => ({ id: x.id, name: x.name })));
    const old = kind === 'round' && id ? d.round : kind === 'project' && id ? project : null;
    const defaults = { id: d.round?.id, version: d.round?.version, round_id: d.round?.id, project_id: id, decision: 'eligible', asset_key: 'pocket-garden', ...old };
    if (kind === 'round') defaults.amount = old ? decimal(old.budget_cents) : '100000.00';
    if (kind === 'cost') defaults.amount = project?.cost ? decimal(project.cost.amount_cents) : '';
    if (kind === 'publish') defaults.count_id = id;
    if (kind === 'review-ballot') { defaults.ballot_id = id; defaults.decision = 'excluded'; }
    if (kind === 'submit') defaults.version = d.draft?.version;
    if (kind === 'open') this.projects().filter(p => p.eligibility?.decision === 'eligible').forEach((p, i) => { defaults[`rank_${p.id}`] = i + 1; });
    const configs = {
      login: { title: 'Welcome to the neighborhood.', auth: 'sessions', fields: [field('email', 'Email', 'email'), field('password', 'Password', 'password')] },
      signup: { title: 'A place in the conversation.', auth: 'accounts', help: 'Create a local participant account for this fictional simulation. It is not civic identity verification.', fields: [field('name', 'Your name'), field('email', 'Email', 'email'), field('password', 'Password / at least 10 characters', 'password')] },
      round: { title: old ? 'Shape the round' : 'Begin a shared budget', resource: 'rounds', fields: [field('name', 'Round name'), field('amount', 'Available budget / euros'), note('description', 'Scope and purpose')] },
      project: { title: old ? 'Refine the proposal' : 'An idea for the neighborhood', resource: 'project_proposals', fields: [field('title', 'Project title'), field('category', 'Theme'), choose('asset_key', 'Illustrative project model', Object.keys(art).map(id => ({ id, name: id }))), note('description', 'What would it make possible?')] },
      cost: { title: 'Record a new estimate', resource: 'cost_revisions', help: 'The estimate is stored in exact cents. Opening voting freezes the latest estimate; no funds are transferred.', fields: [field('amount', 'All-in project cost / euros'), note('notes', 'Basis and limits of the estimate')] },
      eligibility: { title: 'Is this idea ready for the round?', resource: 'eligibility_decisions', fields: [choose('decision', 'Eligibility', [{ id: 'eligible', name: 'Eligible' }, { id: 'ineligible', name: 'Outside this round' }]), note('reason', 'Review explanation')] },
      open: { title: 'Make the rules common ground.', action: 'open', help: 'Opening voting freezes budget, eligible projects and costs. Give every eligible project a distinct priority. Equal approval totals use this order, then each project is funded only if it fits the remaining budget.', fields: [] },
      'close-voting': { title: 'Close the ballot box', action: 'close', help: 'New ballots and draft edits will stop. You can then run the reproducible allocation count.', fields: [] },
      count: { title: 'Follow the count', action: 'count', help: 'Rank approval totals from highest to lowest, resolve ties by the frozen order, then fund each project if it fits. Skipping an expensive project leaves the remaining budget available for smaller ones. Zero-approval projects remain eligible.', fields: [] },
      publish: { title: d.results?.length ? 'Publish a corrected result' : 'Share the result', action: 'publish', help: 'This creates an immutable result in the local simulation. A later correction supersedes it with an explanation; the original remains inspectable.', fields: [field('title', 'Result title'), note('reason', 'Review or correction explanation')] },
      'review-ballot': { title: 'Record a counting correction', action: 'review_ballot', help: 'This changes whether a submitted ballot participates in future counts. Original choices remain untouched. Explain the simulated correction, then recount and publish a superseding result.', fields: [choose('decision', 'Counting status', [{ id: 'excluded', name: 'Exclude from future counts' }, { id: 'included', name: 'Include in future counts' }]), note('reason', 'Reason for the correction')] },
      submit: { title: 'One account. One submitted ballot.', action: 'submit', help: 'Submit your saved approval choices exactly as shown. The ballot will be immutable. An empty approval ballot is permitted; no funding moves when you submit.', fields: [] },
    };
    return { ...configs[kind], kind, id: old?.id, defaults };
  }
  locals() {
    const { d, choices, editor, projectId, countId, resultId, query } = this.state, projects = this.projects();
    const rules = d.rules ? JSON.parse(d.rules.manifest) : null;
    const count = d.counts?.find(c => c.id === countId) || d.counts?.at(-1), result = d.results?.find(r => r.id === resultId) || d.results?.at(-1);
    const allocations = (d.allocations || []).filter(a => a.count_id === count?.id).sort((a, b) => a.rank - b.rank);
    const canVote = d.user?.role === 'member' && d.round?.status === 'voting' && !d.submitted;
    const changed = JSON.stringify([...choices].sort()) !== JSON.stringify(d.draft ? JSON.parse(d.draft.choices).sort() : []);
    const manifest = result ? JSON.parse(result.manifest) : null, latestResult = d.results?.at(-1);
    const timeline = [...(d.counts || []).map(c => ({ kind: 'count', key: 'c' + c.id, at: c.created_at, item: c })), ...(d.results || []).map(r => ({ kind: 'result', key: 'r' + r.id, at: r.created_at, item: r }))]
      .sort((a, b) => (a.at < b.at ? 1 : a.at > b.at ? -1 : 0));
    const fundedTotal = allocations.filter(a => a.funded).reduce((sum, a) => sum + a.cost_cents, 0);
    return { ...super.locals(), art, money, exact, share, projects, manifest, latestResult, timeline, fundedTotal,
      maxApprovals: Math.max(1, ...allocations.map(a => a.approvals)),
      approved: id => choices.includes(id), project: projects.find(p => p.id === projectId), rules, count, result, allocations, canVote, changed,
      facilitator: d.user?.role === 'facilitator', image: key => art[key] || garden,
      filtered: projects.filter(p => `${p.title} ${p.category}`.toLowerCase().includes(query.toLowerCase())),
      selectedProjects: projects.filter(p => choices.includes(p.id)), selectedCost: projects.filter(p => choices.includes(p.id)).reduce((sum, p) => sum + (p.cost?.amount_cents || 0), 0),
      eligible: projects.filter(p => p.eligibility?.decision === 'eligible'),
      projectName: id => projects.find(p => p.id === id)?.title || `Project ${id}`,
      projectArt: id => art[projects.find(p => p.id === id)?.asset_key] || garden,
      form: editor ? { ...editor.defaults, ...this.state.draft } : {},
      date: value => new Date(value).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }),
      when: value => new Date(value).toLocaleString('en-GB', { day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' }),
      number: n => String(n).padStart(2, '0'),
      decision: id => (d.ballot_decisions || []).filter(b => b.ballot_id === id).at(-1),
      tie: entry => allocations.filter(a => a.approvals === entry.approvals).length > 1,
    };
  }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { return this.router.handleNavigation(); },
    round(event, select) {
      this.roundId = Number(select.value); this.setState({ countId: null, resultId: null });
      if (this.state.view === 'project' || this.state.view === 'missing') return this.router.navigate('/');
      return this.open(this.state.view).catch(error => this.fail(error, true));
    },
    inspectCount(event, button) { this.setState({ countId: Number(button.dataset.id) }); this.router.navigate('/allocation'); },
    edit(event, button) { this.trigger = button; const editor = this.editorFor(button.dataset.kind, Number(button.dataset.id) || null); this.setState({ editor, draft: {}, error: '', epoch: this.state.epoch + 1 }); requestAnimationFrame(() => this.root.querySelector('.editor input, .editor select, .editor textarea, .editor button[type=submit]')?.focus()); },
    close() { this.setState({ editor: null, draft: {}, error: '' }); if (this.trigger?.isConnected) this.trigger.focus(); },
    remember(event, input) { this.state.draft = values(input.closest('form')); },
    demo(event, button) { const admin = button.dataset.role === 'facilitator'; this.setState({ draft: { email: admin ? 'facilitator@commonground.test' : 'neighbor@commonground.test', password: admin ? 'commons275208' : 'neighbor275208' }, epoch: this.state.epoch + 1 }); },
    toggle(event, input) {
      const d = this.state.d;
      if (!(d.user?.role === 'member' && d.round?.status === 'voting' && !d.submitted)) return;
      this.unsavedChoices = true; const id = Number(input.dataset.id), choices = this.state.choices;
      const on = input.type === 'checkbox' ? input.checked : !choices.includes(id);
      this.setState({ choices: on ? [...new Set([...choices, id])] : choices.filter(x => x !== id), notice: '', error: '' });
    },
    saveBallot() { return this.mutate(async () => { await this.api.act('save_draft', { id: this.roundId, version: this.state.d.draft?.version || 0, choices: JSON.stringify(this.state.choices) }); this.unsavedChoices = false; await this.load(); this.setState({ notice: 'Your ballot draft is saved. You can review it before submitting.' }); }); },
    save(event, form) {
      this.state.draft = values(form); const editor = this.state.editor;
      return this.mutate(async () => {
        const data = typed({ ...editor.defaults, ...this.state.draft });
        if (editor.kind === 'round') data.budget_cents = cents(data.amount);
        if (editor.kind === 'cost') data.amount_cents = cents(data.amount);
        if (editor.kind === 'open') {
          const order = this.projects().filter(p => p.eligibility?.decision === 'eligible').map(p => ({ id: p.id, rank: Number(data[`rank_${p.id}`]) }));
          if (new Set(order.map(p => p.rank)).size !== order.length) throw new Error('Give every eligible project a distinct priority number.');
          data.tie_order = JSON.stringify(order.sort((a, b) => a.rank - b.rank).map(p => p.id));
        }
        const result = editor.auth ? await this.api.request('POST', `/${editor.auth}`, { data }) : editor.action ? await this.api.act(editor.action, data) : await this.api.save(editor.resource, editor.id, data);
        if (editor.kind === 'submit') this.unsavedChoices = false;
        if (editor.kind === 'round') this.roundId = result.id;
        if (editor.kind === 'count') this.setState({ countId: result.record.id });
        await this.load(); this.setState({ editor: null, draft: {}, stampBallot: editor.kind === 'submit', notice: editor.kind === 'submit' ? 'Your approval ballot is submitted and preserved.' : 'Saved in the neighborhood record.' });
        if (editor.kind === 'count' || editor.kind === 'publish') { this.flash = this.state.notice; this.router.navigate(editor.kind === 'count' ? '/allocation' : '/history'); }
      });
    },
    logout() { return this.mutate(async () => { await this.api.request('DELETE', '/sessions/current', { data: {} }); this.unsavedChoices = false; this.setState({ choices: [] }); await this.load(); this.router.navigate('/'); }); },
    search(event, form) { this.setState({ query: values(form).q }); },
    selectCount(event, input) { this.setState({ countId: Number(input.value) }); },
    selectResult(event, button) { this.setState({ resultId: Number(button.dataset.id) }); },
    remove(event, button) { return this.mutate(async () => { await this.api.request('DELETE', `/${button.dataset.resource}/${button.dataset.id}`, { data: { version: Number(button.dataset.version) } }); if (button.dataset.resource === 'rounds') this.roundId = null; await this.load(); }); },
  };
}
