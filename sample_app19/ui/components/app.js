import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
const pad = n => String(n).padStart(2, '0');
// Local calendar day, so the "max" on date inputs matches the observer's own night.
const today = () => { const d = new Date(); return d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate()); };
const formData = form => Object.fromEntries(new FormData(form));
// API dates are plain calendar days; format them in UTC so they never shift a day.
const asDay = value => new Date(String(value).slice(0, 10) + 'T12:00:00Z');
const fmt = (value, options) => value ? asDay(value).toLocaleDateString('en-GB', { timeZone: 'UTC', ...options }) : '';
const reduceMotion = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
const blank = { entries: [], entry: null, total: 0, filters: {}, collections: [], collection: null, saved_entries: [], observations: [], discovered: false };
export default class App extends MkFrame.Component {
  constructor() {
    super({ template, state: { view: 'home', loading: true, busy: false, user: null, error: '', loadFailed: false, notice: '', registering: false, draft: null, formKey: 0, pendingDelete: null, catalog: {}, ...blank } });
    this.baseURL = import.meta.env.VITE_SAMPLE_APP19_API_BASE_URL || '/api/backend19';
    this.api = new API({ baseURL: this.baseURL });
    this.router = new MkFrame.Router({ notFound: () => { this.resetScroll(); this.setState({ view: 'missing', loading: false, error: '', loadFailed: false, draft: null, pendingDelete: null }); } });
    this.router.onError = error => this.fail(error, true);
    this.router.route('/login', context => this.loginPage(context));
    this.router.route('/', c => this.home(c)); this.router.route('/entries/:id', c => this.entryPage(c)); this.router.route('/collections', c => this.collectionsPage(c)); this.router.route('/collections/:id', c => this.collectionPage(c)); this.router.route('/journal', c => this.journalPage(c));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  locals() {
    return { ...super.locals(), art, today: today(),
      image: key => key?.startsWith('/uploads/') ? this.baseURL + key : art[key] || art.hero,
      date: value => fmt(value, { day: 'numeric', month: 'short', year: 'numeric' }) || 'Not yet',
      longDate: value => fmt(value, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }),
      dayNum: value => String(Number(String(value).slice(8, 10))),
      monthYear: value => fmt(value, { month: 'short', year: 'numeric' }),
      plate: value => 'Nº ' + String(value || '').slice(0, 10).replaceAll('-', '·'),
      apod: value => 'https://apod.nasa.gov/apod/ap' + String(value).slice(2, 10).replaceAll('-', '') + '.html',
      admin: this.state.user?.role === 'admin' };
  }
  request(method, path, data, signal) { return this.api.request(method, path, { data, signal }); }
  // Retry is offered only for failed loads: re-running the route after a failed save would discard the form.
  fail(error, loadError = false) {
    if (error.name === 'AbortError') return;
    if (error.status === 401) this.setState({ user: null, view: 'login', draft: null });
    this.setState({ error: error.message || 'Something went wrong.', loadFailed: loadError && error.status !== 401, loading: false });
    this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest', behavior: reduceMotion() ? 'auto' : 'smooth' });
  }
  resetScroll() { const hash = location.hash || '#/'; if (this.lastHash !== undefined && this.lastHash !== hash) { window.scrollTo(0, 0); this.root?.querySelector('main')?.focus({ preventScroll: true }); } this.lastHash = hash; }
  async setup(view, signal) {
    this.resetScroll();
    this.setState({ view, loading: true, error: '', loadFailed: false, notice: '', draft: null, pendingDelete: null, ...blank });
    const [session, catalog] = await Promise.all([this.request('GET', '/sessions', undefined, signal), this.request('GET', '/catalog', undefined, signal)]);
    if (!signal.aborted) this.setState({ user: session.user, catalog });
    return session.user;
  }
  allowed(user) { if (user) return true; this.setState({ view: 'login', loading: false }); return false; }
  async loginPage({ signal }) { await this.setup('login', signal); if (!signal.aborted) this.setState({ loading: false }); }
  async mutate(work) { if (this.state.busy) return; const signal = this.router.abort.signal; this.setState({ busy: true, error: '', loadFailed: false, notice: '' }); try { await work(signal); } catch (error) { if (!signal.aborted) this.fail(error); } finally { if (this.root) this.setState({ busy: false }); } }
  // Editors render under the page heading; bring the first field into view and focus it.
  openDraft(draft) {
    this.setState({ draft, formKey: this.state.formKey + 1, pendingDelete: null });
    const field = this.root?.querySelector('.editor input:not([type=file]), .editor textarea');
    field?.closest('.editor')?.scrollIntoView({ block: 'nearest', behavior: reduceMotion() ? 'auto' : 'smooth' });
    field?.focus({ preventScroll: true });
  }
  async uploadFile(input, signal) {
    const file = input.files[0]; if (!file) return '';
    if (file.size > 5000000) throw new Error('Choose an image under 5 MB.');
    const data = await new Promise((resolve, reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read the image.')); reader.readAsDataURL(file); });
    return (await this.request('POST', '/uploads', { data }, signal)).image_url;
  }
  async home({ signal, query }) { await this.setup('home', signal); const filters = { q: query.get('q') || '', offset: Math.max(0, Number(query.get('offset')) || 0), limit: 12 }; const result = await this.api.request('GET', '/entries', { signal, query: filters }); if (!signal.aborted) this.setState({ ...result, filters, loading: false }); }
  async entryPage({ signal, params }) { const user = await this.setup('entry', signal); const result = await this.request('GET', '/entries/' + params.id, undefined, signal); const groups = user ? await this.request('GET', '/collections', undefined, signal) : { collections: [] }; if (!signal.aborted) this.setState({ ...result, ...groups, loading: false }); }
  async collectionsPage({ signal }) { if (!this.allowed(await this.setup('collections', signal))) return; const result = await this.request('GET', '/collections', undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }
  async collectionPage({ signal, params }) { if (!this.allowed(await this.setup('collection', signal))) return; const result = await this.request('GET', '/collections/' + params.id, undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }
  async journalPage({ signal }) { if (!this.allowed(await this.setup('journal', signal))) return; const result = await this.request('GET', '/observations', undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }

  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { this.router.handleNavigation(); },
    toGallery() { const target = this.root.querySelector('.gallery-section'); target?.scrollIntoView({ behavior: reduceMotion() ? 'auto' : 'smooth' }); target?.querySelector('h2')?.focus({ preventScroll: true }); },
    dismiss() { this.setState({ error: '', loadFailed: false }); },
    register() { this.setState({ registering: !this.state.registering, error: '' }); },
    // A protected route renders sign-in inline; after signing in, re-run that route instead of jumping home.
    login(event, form) { const values = formData(form); form.elements.password.value = ''; return this.mutate(async signal => { const result = await this.request('POST', this.state.registering ? '/accounts' : '/sessions', values, signal); if (!signal.aborted) { this.setState({ user: result.user }); if ((location.hash || '#/').startsWith('#/login')) this.router.navigate('/'); else this.router.handleNavigation(); } }); },
    logout() { return this.mutate(async signal => { await this.request('DELETE', '/sessions/current', {}, signal); if (!signal.aborted) { this.setState({ user: null, ...blank }); this.router.navigate('/'); } }); },
    closeDraft() { this.setState({ draft: null }); },
    askDelete(event, button) { this.setState({ pendingDelete: { type: button.dataset.type, id: Number(button.dataset.id), after: button.dataset.after || '', label: button.dataset.label || 'this record' } }); const dialog = this.root.querySelector('.confirm'); dialog?.scrollIntoView({ block: 'nearest', behavior: reduceMotion() ? 'auto' : 'smooth' }); dialog?.querySelector('button')?.focus({ preventScroll: true }); },
    cancelDelete() { this.setState({ pendingDelete: null }); },
    confirmDelete() { const target = this.state.pendingDelete; return this.mutate(async signal => { await this.request('DELETE', '/' + target.type + '/' + target.id, {}, signal); if (!signal.aborted) target.after ? this.router.navigate(target.after) : this.router.handleNavigation(); }); },
    upload(event, input) { if (!input.files[0]) return; const draft = { ...this.state.draft, ...formData(input.form) }; return this.mutate(async signal => { const url = await this.uploadFile(input, signal); if (!signal.aborted) this.setState({ draft: { ...draft, image_url: url }, formKey: this.state.formKey + 1 }); }); },
    search(event, form) { const q = String(formData(form).q || '').trim(); this.router.navigate(q ? '/?' + new URLSearchParams({ q }) : '/'); },
    clearSearch() { this.router.navigate('/'); },
    page(event, button) { this.router.navigate('/?' + new URLSearchParams({ q: this.state.filters.q || '', offset: Math.max(0, this.state.filters.offset + Number(button.dataset.delta)) })); },
    discover(event, form) { const query = formData(form); if (query.start_date > query.end_date) { this.setState({ error: 'The start date must come before the end date.', loadFailed: false }); return; } return this.mutate(async signal => { const result = await this.api.request('GET', '/discovery', { query, signal }); if (!signal.aborted) this.setState({ entries: result.entries, total: result.entries.length, notice: result.warning || (result.source === 'cache' ? 'From your local NASA archive.' : 'Fresh from NASA, now saved in the local archive.'), discovered: true }); }); },
    newCollection() { this.openDraft({ type: 'collection', name: '', description: '' }); },
    editCollection() { this.openDraft({ ...this.state.collection, type: 'collection' }); },
    saveCollection(event, form) { const { id, version } = this.state.draft; const values = { ...formData(form), ...(id ? { version } : {}) }; return this.mutate(async signal => { const result = await this.request(id ? 'PATCH' : 'POST', '/collections' + (id ? '/' + id : ''), values, signal); if (!signal.aborted) id === result.collection.id && this.state.view === 'collection' ? this.router.handleNavigation() : this.router.navigate('/collections/' + result.collection.id); }); },
    saveEntry(event, form) { const values = formData(form); return this.mutate(async signal => { await this.request('POST', '/saved_entries', { entry_id: this.state.entry.id, collection_id: Number(values.collection_id), notes: values.notes }, signal); if (!signal.aborted) this.router.navigate('/collections/' + values.collection_id); }); },
    editNotes(event, button) { const row = this.state.saved_entries.find(s => s.id === Number(button.dataset.id)); this.openDraft({ ...row, type: 'notes' }); },
    saveNotes(event, form) { return this.mutate(async signal => { await this.request('PATCH', '/saved_entries/' + this.state.draft.id, { ...formData(form), version: this.state.draft.version }, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    newObservation() { this.openDraft({ type: 'observation', title: '', date: today(), equipment: '', conditions: '', notes: '', image_url: '' }); },
    editObservation(event, button) { const row = this.state.observations.find(o => o.id === Number(button.dataset.id)); this.openDraft({ ...row, type: 'observation' }); },
    saveObservation(event, form) { const { id, version, image_url } = this.state.draft; const values = { ...formData(form), image_url: image_url || '', ...(id ? { version } : {}) }; return this.mutate(async signal => { await this.request(id ? 'PATCH' : 'POST', '/observations' + (id ? '/' + id : ''), values, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    removePhoto() { this.setState({ draft: { ...this.state.draft, ...formData(this.root.querySelector('.observation-form')), image_url: '' }, formKey: this.state.formKey + 1 }); }
  };
}
