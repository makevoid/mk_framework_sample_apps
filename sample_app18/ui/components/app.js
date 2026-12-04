import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
const today = () => new Date().toISOString().slice(0, 10);
const formData = form => Object.fromEntries(new FormData(form));
export default class App extends MkFrame.Component {
  constructor() {
    super({ template, state: { view: 'home', loading: true, busy: false, user: null, error: '', notice: '', loadFailed: false, canRetry: false, registering: false, draft: null, formKey: 0, pendingDelete: null, catalog: {}, requests: [], total: 0, filters: {}, request: null, comments: [], history: [], releases: [], release: null } });
    this.baseURL = import.meta.env.VITE_SAMPLE_APP18_API_BASE_URL || '/api/backend18';
    this.api = new API({ baseURL: this.baseURL });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error, true);
    this.router.route('/login', context => this.loginPage(context));
    this.router.route('/', c => this.home(c)); this.router.route('/roadmap', c => this.home(c, 'roadmap')); this.router.route('/requests/:id', c => this.detail(c)); this.router.route('/edit/:id', c => this.editor(c)); this.router.route('/releases', c => this.releasesPage(c)); this.router.route('/releases/:id', c => this.releasePage(c));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  locals() { return { ...super.locals(), art, today: today(), label: value => String(value || '').replaceAll('_', ' ').replace(/^./, c => c.toUpperCase()), image: key => key?.startsWith('/uploads/') ? this.baseURL + key : art[key] || art.hero, date: value => value ? new Date(String(value).slice(0, 10) + 'T12:00:00Z').toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) : 'Not yet', admin: this.state.user?.role === 'admin',
    initials: name => String(name || '?').split(/\s+/).filter(Boolean).slice(0, 2).map(w => w[0].toUpperCase()).join(''),
    // Signal meter: 1–5 lit bars relative to the loudest idea in view.
    level: votes => { const max = Math.max(1, ...this.state.requests.map(r => r.votes || 0)); return votes ? Math.max(1, Math.ceil(votes / max * 5)) : 0; },
    filtering: Boolean(this.state.filters.q || this.state.filters.tag || this.state.filters.status || this.state.filters.mine),
  }; }
  request(method, path, data, signal) { return this.api.request(method, path, { data, signal }); }
  // load=true for route loads: those offer Retry and hide the half-loaded view; a failed save keeps the form and offers Dismiss.
  fail(error, load = false) {
    if (error.name === 'AbortError') return;
    if (error.status === 401) return this.setState({ user: null, view: 'login', loading: false, loadFailed: false, error: load ? '' : 'Please sign in to continue.', canRetry: false });
    if (error.status === 404 && load) return this.setState({ view: 'missing', loading: false, loadFailed: false, error: '' });
    this.setState({ error: error.message, loading: false, loadFailed: load || this.state.loadFailed, canRetry: load });
    if (!load) this.root?.querySelector('.error')?.scrollIntoView({ block: 'nearest' });
  }
  async setup(view, signal) {
    const path = this.router.location().path;
    if (this.lastPath !== undefined && this.lastPath !== path) { window.scrollTo(0, 0); this.root?.querySelector('main')?.focus({ preventScroll: true }); }
    this.lastPath = path;
    const notice = this.flash || ''; this.flash = '';
    this.setState({ view, loading: true, error: '', notice, loadFailed: false, canRetry: false, draft: null, pendingDelete: null, requests: [], total: 0, filters: {}, request: null, comments: [], history: [], releases: [], release: null });
    const [session, catalog] = await Promise.all([this.request('GET', '/sessions', undefined, signal), this.request('GET', '/catalog', undefined, signal)]);
    if (!signal.aborted) this.setState({ user: session.user, catalog });
    return session.user;
  }
  allowed(user) { if (user) return true; this.setState({ view: 'login', loading: false }); return false; }
  async loginPage({ signal }) { await this.setup('login', signal); if (!signal.aborted) this.setState({ loading: false }); }
  async mutate(work) { if (this.state.busy) return; const signal = this.router.abort.signal; this.setState({ busy: true, error: '', notice: '' }); try { await work(signal); } catch (error) { if (!signal.aborted) this.fail(error, false); } finally { if (this.root) this.setState({ busy: false }); } }
  async uploadFile(input, signal) {
    const file = input.files[0]; if (!file) return '';
    if (file.size > 5000000) throw new Error('Choose an image under 5 MB.');
    const data = await new Promise((resolve, reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read the image.')); reader.readAsDataURL(file); });
    return (await this.request('POST', '/uploads', { data }, signal)).image_url;
  }
    async home({ signal, query }, view = 'home') {
    await this.setup(view, signal);
    const filters = { q: query.get('q') || '', tag: query.get('tag') || '', status: query.get('status') || '', sort: query.get('sort') || 'votes', mine: query.get('mine') || '', offset: Number(query.get('offset') || 0), limit: view === 'roadmap' ? 100 : 12 };
    const result = await this.api.request('GET', '/requests', { signal, query: filters });
    if (!signal.aborted) this.setState({ ...result, filters, loading: false });
  }
  async detail({ signal, params }) { await this.setup('detail', signal); const result = await this.request('GET', '/requests/' + params.id, undefined, signal); const releases = this.state.user?.role === 'admin' ? await this.request('GET', '/releases', undefined, signal) : { releases: [] }; if (!signal.aborted) this.setState({ ...result, ...releases, loading: false }); }
  async editor({ signal, params }) { if (!this.allowed(await this.setup('editor', signal))) return; const result = params.id === 'new' ? { request: { title: '', description: '', tag: 'experience', image_url: '' } } : await this.request('GET', '/requests/' + params.id, undefined, signal); if (!signal.aborted) this.setState({ draft: result.request, formKey: this.state.formKey + 1, loading: false }); }
  async releasesPage({ signal }) { await this.setup('releases', signal); const result = await this.request('GET', '/releases', undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }
  async releasePage({ signal, params }) { await this.setup('release', signal); const result = await this.request('GET', '/releases/' + params.id, undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }

  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { this.router.handleNavigation(); },
    dismiss() { this.setState({ error: '' }); },
    register() { this.setState({ registering: !this.state.registering, error: '' }); },
    login(event, form) { const values = formData(form); form.elements.password.value = ''; return this.mutate(async signal => { const result = await this.request('POST', this.state.registering ? '/accounts' : '/sessions', values, signal); if (!signal.aborted) { this.setState({ user: result.user, registering: false }); this.router.location().path === '/login' ? this.router.navigate('/') : this.router.handleNavigation(); } }); },
    logout() { return this.mutate(async signal => { await this.request('DELETE', '/sessions/current', {}, signal); if (!signal.aborted) { this.setState({ user: null, requests: [], total: 0, filters: {}, request: null, comments: [], history: [], releases: [], release: null }); this.router.navigate('/'); } }); },
    closeDraft() { this.setState({ draft: null }); },
    askDelete(event, button) { this.setState({ pendingDelete: { type: button.dataset.type, id: Number(button.dataset.id), after: button.dataset.after || '' } }); },
    cancelDelete() { this.setState({ pendingDelete: null }); },
    confirmDelete() { const target = this.state.pendingDelete; return this.mutate(async signal => { await this.request('DELETE', '/' + target.type + '/' + target.id, {}, signal); if (!signal.aborted) target.after ? this.router.navigate(target.after) : this.router.handleNavigation(); }); },
    upload(event, input) { if (!input.files[0]) return; const draft = { ...this.state.draft, ...formData(input.form) }; return this.mutate(async signal => { const url = await this.uploadFile(input, signal); if (!signal.aborted) this.setState({ draft: { ...draft, image_url: url }, formKey: this.state.formKey + 1 }); }); },
        filter(event, form) { this.router.navigate('/?' + new URLSearchParams(Object.entries(formData(form)).filter(([, v]) => v !== ''))); },
    page(event, button) { this.router.navigate('/?' + new URLSearchParams({ ...this.state.filters, offset: Math.max(0, this.state.filters.offset + Number(button.dataset.delta)) })); },
    // Send only editable fields: the full record carried release_id, which the API reserves for maintainers.
    saveRequest(event, form) { const { id, version, image_url } = this.state.draft; const values = { ...formData(form), image_url: image_url || '', ...(id ? { id, version } : {}) }; return this.mutate(async signal => { const result = await this.request(values.id ? 'PATCH' : 'POST', '/requests' + (values.id ? '/' + values.id : ''), values, signal); if (!signal.aborted) { this.flash = result.request.status === 'pending' ? 'Thanks. Your idea is waiting for a quick review before it goes public.' : 'Idea saved.'; this.router.navigate('/requests/' + result.request.id); } }); },
    // Patch the count in place so focus stays on the pressed button (aria-pressed carries the state).
    vote(event, button) {
      if (!this.state.user) return this.router.navigate('/login');
      const key = Number(button.dataset.id); const voted = button.getAttribute('aria-pressed') === 'true';
      return this.mutate(async signal => {
        const { request: row } = await this.request(voted ? 'DELETE' : 'POST', voted ? '/votes/' + key : '/votes', { request_id: key }, signal);
        if (signal.aborted) return;
        const patch = item => item && item.id === key ? { ...item, votes: row.votes, voted: row.voted } : item;
        this.setState({ requests: this.state.requests.map(patch), request: patch(this.state.request), notice: (row.voted ? 'Signal added to “' : 'Signal removed from “') + row.title + '”. ' + row.votes + (row.votes === 1 ? ' signal.' : ' signals.') });
      });
    },
    comment(event, form) { const values = formData(form); return this.mutate(async signal => { await this.request('POST', '/comments', { request_id: this.state.request.id, body: values.body }, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    editComment(event, button) { const row = this.state.comments.find(c => c.id === Number(button.dataset.id)); this.setState({ draft: { ...row, type: 'comment' }, formKey: this.state.formKey + 1 }); },
    saveComment(event, form) { return this.mutate(async signal => { await this.request('PATCH', '/comments/' + this.state.draft.id, formData(form), signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    status(event, form) { const values = formData(form); if (values.release_id) values.release_id = Number(values.release_id); else delete values.release_id; return this.mutate(async signal => { await this.request('PATCH', '/requests/' + this.state.request.id, { ...values, version: this.state.request.version }, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    merge(event, form) { const values = formData(form); return this.mutate(async signal => { const result = await this.request('POST', '/merges', { source_id: this.state.request.id, target_id: Number(values.target_id) }, signal); if (!signal.aborted) this.router.navigate('/requests/' + result.request.id); }); },
    newRelease() { this.setState({ draft: { title: '', body: '', date: today(), published: false }, formKey: this.state.formKey + 1 }); },
    editRelease() { this.setState({ draft: { ...this.state.release }, formKey: this.state.formKey + 1 }); },
    saveRelease(event, form) { const values = { ...this.state.draft, ...formData(form), published: form.elements.published.checked }; return this.mutate(async signal => { const result = await this.request(values.id ? 'PATCH' : 'POST', '/releases' + (values.id ? '/' + values.id : ''), values, signal); if (!signal.aborted) this.router.navigate('/releases/' + result.release.id); }); }

  };
}
