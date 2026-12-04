import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import harbor from '../assets/harbor-report.webp';
import press from '../assets/printing-room.webp';
import garden from '../assets/night-garden.webp';

const artwork = { 'harbor-report': harbor, 'printing-room': press, 'night-garden': garden };
const values = form => Object.fromEntries(new FormData(form));
const typed = input => Object.fromEntries(Object.entries(input).map(([key, value]) => [key, /(^id$|_id$|^version$|^page_number$|^page_count$|^issue_number$)/.test(key) ? Number(value) : value]));

export default class Edition extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'desk', loading: true, busy: false, error: '', notice: '', desk: { editions: [], sections: [] }, dossier: null, sources: [], total: 0, query: '', offset: 0, source: null, publication: null, drafts: {}, epoch: 0, confirmDelete: false, loadFailed: false } });
    this.api = new MkFrame.API.Resource({ baseURL: import.meta.env.VITE_SAMPLE_APP22_API_BASE_URL || '/api/backend22' });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error, true);
    this.onError = this.router.onError;
    this.router.route('/', ctx => this.open('desk', ctx));
    this.router.route('/flatplan', ctx => this.open('flatplan', ctx));
    this.router.route('/pitches', ctx => this.open('pitches', ctx));
    this.router.route('/pitch/new', ctx => this.open('pitch', ctx));
    this.router.route('/pitch/:id/edit', ctx => this.open('pitch', ctx));
    this.router.route('/issue/new', ctx => this.open('issue', ctx));
    this.router.route('/story/:id', ctx => this.open('story', ctx));
    this.router.route('/story/:id/write', ctx => this.open('write', ctx));
    this.router.route('/story/:id/review', ctx => this.open('review', ctx));
    this.router.route('/sources', ctx => this.open('sources', ctx));
    this.router.route('/source/new', ctx => this.open('source-edit', ctx));
    this.router.route('/source/:id', ctx => this.open('source', ctx));
    this.router.route('/source/:id/edit', ctx => this.open('source-edit', ctx));
    this.router.route('/publication/:id', ctx => this.open('publication', ctx));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  async open(view, context = {}) {
    this.context = context;
    const { signal, params = {} } = context;
    this.setState({ view, loading: true, loadFailed: false, error: '', notice: '', drafts: {}, confirmDelete: false });
    const desk = await this.api.request('GET', '/desk', { signal, query: this.issueId ? { edition_id: this.issueId } : {} });
    if (signal?.aborted) return;
    this.issueId = desk.edition?.id;
    const next = { desk, dossier: null, source: null, pitch: null, publication: null };
    if (['story', 'write', 'review'].includes(view)) {
      next.dossier = await this.api.request('GET', `/dossiers/${params.id}`, { signal });
      if (next.dossier.edition.id !== this.issueId) {
        this.issueId = next.dossier.edition.id;
        next.desk = await this.api.request('GET', '/desk', { signal, query: { edition_id: this.issueId } });
      }
    }
    if (view === 'sources' || view === 'review') {
      const result = await this.api.request('GET', '/sources', { signal, query: { q: view === 'sources' ? this.state.query : '', limit: 25, offset: view === 'sources' ? this.state.offset : 0 } });
      next.sources = result.records; next.total = result.total;
    }
    if (['source', 'source-edit'].includes(view) && params.id) next.source = (await this.api.request('GET', `/sources/${params.id}`, { signal })).record;
    if (view === 'pitch' && params.id) next.pitch = (await this.api.request('GET', `/pitches/${params.id}`, { signal })).record;
    if (view === 'publication') {
      const record = (await this.api.request('GET', `/snapshots/${params.id}`, { signal })).record;
      next.publication = { ...record, manifest: JSON.parse(record.manifest) };
      if (record.edition_id !== this.issueId) {
        this.issueId = record.edition_id;
        next.desk = await this.api.request('GET', '/desk', { signal, query: { edition_id: this.issueId } });
      }
    }
    if (signal?.aborted) return;
    this.setState({ ...next, loading: false, epoch: this.state.epoch + 1 });
    // Morphing the `selected` attribute does not move a live select's value, so keep the issue picker in step.
    const picker = this.root?.querySelector('#issue-choice');
    if (picker && this.issueId) picker.value = String(this.issueId);
    // A new route starts at the top with focus on main; same-route refreshes keep their place.
    const path = location.hash || '#/';
    if (this.lastPath && this.lastPath !== path) {
      window.scrollTo(0, 0);
      this.root?.querySelector('main')?.focus({ preventScroll: true });
    }
    this.lastPath = path;
  }
  // loadFailed: the route's records never arrived, so its view must not render with stale or blank data.
  // Write failures keep the form (and its drafts) on screen and offer no Retry, which would re-run the route.
  fail(error, loadFailed = false) {
    if (error.name === 'AbortError') return;
    const details = Object.entries(error.data?.details || {}).map(([name, messages]) => `${name}: ${[].concat(messages).join(', ')}`).join(' · ');
    this.setState({ loading: false, loadFailed, error: [error.message, details].filter(Boolean).join(' — ') });
    if (!loadFailed) this.root?.querySelector('.error-banner')?.scrollIntoView({ block: 'nearest' });
  }
  async mutate(callback) {
    if (this.state.busy) return;
    const signal = this.router.abort?.signal;
    this.setState({ busy: true, error: '', notice: '' });
    try { await callback(signal); } catch (error) { if (!signal?.aborted) this.fail(error); }
    finally { this.setState({ busy: false }); }
  }
  async refresh(message = 'Saved to the newsroom record.') {
    await this.open(this.state.view, this.context);
    this.setState({ notice: message });
  }
  locals() {
    const { desk, dossier, drafts } = this.state;
    return { ...super.locals(), art: artwork, image: key => artwork[key] || harbor,
      issue: desk.edition, stories: desk.stories || [], slots: desk.slots || [], pitches: desk.pitches || [],
      sections: desk.sections || [], snapshots: desk.snapshots || [], d: dossier,
      form: (name, defaults = {}) => ({ ...defaults, ...(drafts[name] || {}) }),
      stamp: number => String(number).padStart(2, '0'),
      date: value => value ? new Date(value).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) : '',
      paragraphs: body => (body || '').split(/\n\s*\n/),
      wordCount: text => (text || '').trim().split(/\s+/).filter(Boolean).length,
      readyStories: (desk.stories || []).filter(s => s.revision.status === 'approved' && !s.blockers.length),
      pendingCount: (desk.stories || []).filter(s => s.blockers.length || s.revision.status !== 'approved').length,
      filledCount: (desk.slots || []).filter(s => s.revision_id).length,
      proof: state => ({ verified: '✓', rejected: '✗', stale: '↻', unreviewed: '?', approved: '✓', cleared: '✓', denied: '✗', attention: '!', draft: '¶', published: '■', planning: '¶' }[state] || '·'),
      claimLabel: state => ({ verified: 'Verified', rejected: 'Needs reporting', stale: 'Evidence changed', unreviewed: 'Awaiting review' }[state]),
    };
  }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main')?.focus(); },
    retry() { return this.router.handleNavigation(); },
    remember(event, element) {
      const form = element.closest('form');
      if (form?.dataset.form) this.state.drafts[form.dataset.form] = values(form);
    },
    chooseIssue(event, select) { this.issueId = Number(select.value); if (this.state.view === 'desk') return this.open('desk', this.context); this.router.navigate('/'); },
    search(event, form) { this.setState({ query: values(form).q, offset: 0 }); return this.open('sources', this.context); },
    page(event, button) { this.setState({ offset: Math.max(0, this.state.offset + Number(button.dataset.delta) * 25) }); return this.open('sources', this.context); },
    findSources(event, form) { return this.mutate(async signal => { const result = await this.api.request('GET', '/sources', { signal, query: { q: values(form).q, limit: 25 } }); this.setState({ sources: result.records, total: result.total }); }); },
    saveCatalog(event, form) {
      const data = typed(values(form)); const resource = form.dataset.resource; const id = form.dataset.record;
      this.state.drafts[form.dataset.form] = values(form);
      return this.mutate(async signal => {
        const result = await this.api.request(id ? 'PATCH' : 'POST', `/${resource}${id ? `/${id}` : ''}`, { data, signal });
        if (signal?.aborted) return;
        if (resource === 'editions') { this.issueId = result.id; this.router.navigate('/flatplan'); }
        if (resource === 'pitches') this.router.navigate('/pitches');
        if (resource === 'sources') this.router.navigate(`/source/${result.id}`);
        if (resource === 'sections') await this.refresh('Section added.');
      });
    },
    operation(event, form) {
      const data = typed(values(form)); const name = form.dataset.operation;
      this.state.drafts[form.dataset.form] = values(form);
      return this.mutate(async signal => {
        const { record } = await this.api.request('POST', '/actions', { signal, data: { ...data, action: name } });
        if (signal?.aborted) return;
        if (name === 'commission') this.router.navigate(`/story/${record.id}/write`);
        else if (name === 'revise') this.router.navigate(`/story/${record.story_id}`);
        else if (name === 'publish' || name === 'publish_correction') this.router.navigate(`/publication/${record.id}`);
        else if (name === 'begin_correction') this.router.navigate(`/story/${record.story_id}/review`);
        else await this.refresh();
      });
    },
    askDelete() { this.setState({ confirmDelete: true }); },
    cancelDelete() { this.setState({ confirmDelete: false }); },
    remove(event, button) {
      return this.mutate(async signal => { await this.api.request('DELETE', `/${button.dataset.resource}/${button.dataset.record}`, { data: {}, signal }); if (!signal?.aborted) this.router.navigate(button.dataset.resource === 'sources' ? '/sources' : '/pitches'); });
    },
  };
}
