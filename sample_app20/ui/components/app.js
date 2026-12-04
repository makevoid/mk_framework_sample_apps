import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
// Calendar dates are local (the API uses the server's Date.today), never UTC-shifted.
const today = () => { const d = new Date(); return [d.getFullYear(), String(d.getMonth() + 1).padStart(2, '0'), String(d.getDate()).padStart(2, '0')].join('-'); };
const dayNumber = value => Math.round(Date.parse(String(value).slice(0, 10) + 'T00:00:00Z') / 864e5);
const formData = form => Object.fromEntries(new FormData(form));
const plural = (n, word) => n + ' ' + word + (n === 1 ? '' : 's');
const reduceMotion = () => window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
const KIND_WORDS = { water: 'Watering', feed: 'Feeding', repot: 'Repotting', prune: 'Pruning' };

export default class App extends MkFrame.Component {
  constructor() {
    super({ template, state: { view: 'home', loading: true, busy: false, user: null, error: '', canRetry: false, loadFailed: false, notice: '', registering: false, draft: null, formKey: 0, pendingDelete: null, catalog: {}, plants: [], plant: null, total: 0, filters: {}, locations: [], stats: {}, care_logs: [], growth_entries: [] } });
    this.baseURL = import.meta.env.VITE_SAMPLE_APP20_API_BASE_URL || '/api/backend20';
    this.api = new API({ baseURL: this.baseURL });
    this.flash = '';
    this.lastPath = null;
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false, error: '', loadFailed: false, canRetry: false }) });
    this.router.onError = error => this.fail(error, true);
    this.router.route('/login', context => this.loginPage(context));
    this.router.route('/', c => this.home(c)); this.router.route('/plants/:id', c => this.detail(c)); this.router.route('/edit/:id', c => this.editor(c));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  // Due state for a care rhythm, always expressed in words (never colour alone).
  due(plant, kind) {
    if (plant.archived) return { key: 'paused', text: 'paused', days: null, progress: 0 };
    const days = dayNumber(plant[kind + '_due']) - dayNumber(today());
    const every = plant[kind + '_every'];
    const last = plant['last_' + kind] || plant.acquired_on;
    const progress = Math.max(0, Math.min(1, (dayNumber(today()) - dayNumber(last)) / every));
    if (days < 0) return { key: 'overdue', text: 'overdue by ' + plural(-days, 'day'), days, progress: 1 };
    if (days === 0) return { key: 'today', text: 'due today', days, progress: 1 };
    if (days === 1) return { key: 'soon', text: 'due tomorrow', days, progress };
    return { key: days <= 3 ? 'soon' : 'later', text: 'due in ' + plural(days, 'day'), days, progress };
  }
  locals() {
    return { ...super.locals(), art, today: today(), kindWord: kind => KIND_WORDS[kind] || kind,
      due: (plant, kind) => this.due(plant, kind),
      accession: id => 'FW-' + String(id).padStart(4, '0'),
      label: value => String(value || '').replaceAll('_', ' ').replace(/^./, c => c.toUpperCase()),
      image: key => key?.startsWith('/uploads/') ? this.baseURL + key : art[key] || art.hero,
      date: value => value ? new Date(String(value).slice(0, 10) + 'T12:00:00Z').toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'UTC' }) : 'Not yet',
      admin: this.state.user?.role === 'admin' };
  }
  request(method, path, data, signal) { return this.api.request(method, path, { data, signal }); }
  // Load errors (canRetry) replace the view with a failure panel; save errors keep the form and its typing.
  fail(error, canRetry = false) {
    if (error.name === 'AbortError') return;
    if (error.status === 401) { this.setState({ user: null, view: 'login', error: 'Please sign in again.', canRetry: false, loadFailed: false, loading: false }); return; }
    this.setState({ error: error.message || 'Something went wrong.', canRetry, loadFailed: canRetry || this.state.loadFailed, loading: false });
    if (!canRetry) this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest', behavior: reduceMotion() ? 'auto' : 'smooth' });
  }
  go(path) { if (location.hash === '#' + path) this.router.handleNavigation(); else this.router.navigate(path); }
  async setup(view, signal) {
    const notice = this.flash; this.flash = '';
    const path = location.hash.split('?')[0];
    this.scrollPending = this.lastPath !== null && this.lastPath !== path; this.lastPath = path;
    this.setState({ view, loading: true, error: '', canRetry: false, loadFailed: false, notice, draft: null, pendingDelete: null, plants: [], plant: null, total: 0, filters: {}, locations: [], stats: {}, care_logs: [], growth_entries: [] });
    const [session, catalog] = await Promise.all([this.request('GET', '/sessions', undefined, signal), this.request('GET', '/catalog', undefined, signal)]);
    if (!signal.aborted) this.setState({ user: session.user, catalog });
    return session.user;
  }
  settle(patch) {
    this.setState({ ...patch, loading: false });
    if (this.scrollPending) { this.scrollPending = false; window.scrollTo(0, 0); this.root?.querySelector('main')?.focus({ preventScroll: true }); }
  }
  allowed(user) { if (user) return true; this.settle({ view: 'login' }); return false; }
  async loginPage({ signal }) { await this.setup('login', signal); if (!signal.aborted) this.settle({}); }
  async mutate(work) { if (this.state.busy) return; const signal = this.router.abort.signal; this.setState({ busy: true, error: '', canRetry: false, notice: '' }); try { await work(signal); } catch (error) { if (!signal.aborted) this.fail(error); } finally { if (this.root) this.setState({ busy: false }); } }
  focusLater(selector) { const el = this.root?.querySelector(selector); el?.focus(); }
  async uploadFile(input, signal) {
    const file = input.files[0]; if (!file) return '';
    if (file.size > 5000000) throw new Error('Choose an image under 5 MB.');
    const data = await new Promise((resolve, reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read the image.')); reader.readAsDataURL(file); });
    return (await this.request('POST', '/uploads', { data }, signal)).image_url;
  }
  async home({ signal, query }) { const user = await this.setup('home', signal); const filters = { q: query.get('q') || '', location: query.get('location') || '', status: query.get('status') || '', offset: Number(query.get('offset') || 0), limit: 12 }; const result = user ? await this.api.request('GET', '/plants', { signal, query: filters }) : { plants: [], total: 0, locations: [], stats: { total: 0, water: 0, feed: 0, logs: 0 } }; if (!signal.aborted) this.settle({ ...result, filters }); }
  async detail({ signal, params }) { if (!this.allowed(await this.setup('detail', signal))) return; const result = await this.request('GET', '/plants/' + params.id, undefined, signal); if (!signal.aborted) this.settle(result); }
  async editor({ signal, params }) { if (!this.allowed(await this.setup('editor', signal))) return; const result = params.id === 'new' ? { plant: { name: '', species: '', location: '', light: 'bright_indirect', image_url: 'monstera', notes: '', water_every: 7, feed_every: 30, acquired_on: today(), archived: false } } : await this.request('GET', '/plants/' + params.id, undefined, signal); if (!signal.aborted) this.settle({ draft: result.plant, formKey: this.state.formKey + 1 }); }

  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { this.router.handleNavigation(); },
    dismiss() { this.setState({ error: '' }); },
    register() { this.setState({ registering: !this.state.registering, error: '' }); },
    login(event, form) { const values = formData(form); form.elements.password.value = ''; return this.mutate(async signal => { const result = await this.request('POST', this.state.registering ? '/accounts' : '/sessions', values, signal); if (!signal.aborted) { this.setState({ user: result.user }); const path = (location.hash.slice(1) || '/'); this.go(path.startsWith('/login') ? '/' : path); } }); },
    logout() { return this.mutate(async signal => { await this.request('DELETE', '/sessions/current', {}, signal); if (!signal.aborted) { this.setState({ user: null, plants: [], plant: null, total: 0, filters: {}, locations: [], stats: {}, care_logs: [], growth_entries: [] }); this.go('/'); } }); },
    closeDraft() { const type = this.state.draft?.type; this.setState({ draft: null }); this.focusLater(type === 'care' ? '[data-click=newCare]' : '[data-click=newGrowth]'); },
    askDelete(event, button) { this.setState({ pendingDelete: { type: button.dataset.type, id: Number(button.dataset.id), after: button.dataset.after || '', what: button.dataset.what || 'this record' } }); this.focusLater('.confirm .danger'); },
    cancelDelete() { this.setState({ pendingDelete: null }); },
    confirmDelete() { const target = this.state.pendingDelete; return this.mutate(async signal => { await this.request('DELETE', '/' + target.type + '/' + target.id, {}, signal); if (!signal.aborted) { this.flash = 'Deleted ' + target.what + '.'; target.after ? this.go(target.after) : this.router.handleNavigation(); } }); },
    upload(event, input) { if (!input.files[0]) return; const draft = { ...this.state.draft, ...formData(input.form) }; return this.mutate(async signal => { const url = await this.uploadFile(input, signal); if (!signal.aborted) this.setState({ draft: { ...draft, image_url: url }, formKey: this.state.formKey + 1 }); }); },
    filter(event, form) { this.router.navigate('/?' + new URLSearchParams(formData(form))); },
    page(event, button) { this.router.navigate('/?' + new URLSearchParams({ ...this.state.filters, offset: Math.max(0, this.state.filters.offset + Number(button.dataset.delta)) })); },
    savePlant(event, form) { const values = { ...this.state.draft, ...formData(form) }; values.water_every = Number(values.water_every); values.feed_every = Number(values.feed_every); return this.mutate(async signal => { const result = await this.request(values.id ? 'PATCH' : 'POST', '/plants' + (values.id ? '/' + values.id : ''), values, signal); if (!signal.aborted) { this.flash = values.id ? 'Specimen record saved.' : values.name + ' was added to the collection.'; this.go('/plants/' + result.plant.id); } }); },
    chooseImage(event, button) { const values = { ...this.state.draft, ...formData(button.form), image_url: button.dataset.image }; this.setState({ draft: values, formKey: this.state.formKey + 1 }); this.focusLater(`[data-image="${button.dataset.image}"]`); },
    archive() { const { plant } = this.state; return this.mutate(async signal => { await this.request('PATCH', '/plants/' + plant.id, { version: plant.version, archived: !plant.archived }, signal); if (!signal.aborted) { this.flash = plant.archived ? plant.name + ' is back in the collection.' : plant.name + ' was moved to the archive.'; this.router.handleNavigation(); } }); },
    quickCare(event, button) { return this.mutate(async signal => { await this.request('POST', '/care_logs', { plant_id: Number(button.dataset.id), kind: button.dataset.kind, date: today(), notes: '' }, signal); if (!signal.aborted) { this.flash = KIND_WORDS[button.dataset.kind] + ' logged for ' + button.dataset.name + ' today.'; this.router.handleNavigation(); } }); },
    newCare() { this.setState({ draft: { type: 'care', kind: 'water', date: today(), notes: '' }, formKey: this.state.formKey + 1 }); this.focusLater('.care-form select'); },
    saveCare(event, form) { const values = formData(form); return this.mutate(async signal => { await this.request('POST', '/care_logs', { ...values, plant_id: this.state.plant.id }, signal); if (!signal.aborted) { this.flash = KIND_WORDS[values.kind] + ' recorded.'; this.router.handleNavigation(); } }); },
    newGrowth() { this.setState({ draft: { type: 'growth', title: '', date: today(), height_cm: '', notes: '', image_url: '' }, formKey: this.state.formKey + 1 }); this.focusLater('.growth-form input'); },
    editGrowth(event, button) { const row = this.state.growth_entries.find(g => g.id === Number(button.dataset.id)); this.setState({ draft: { ...row, type: 'growth' }, formKey: this.state.formKey + 1 }); this.focusLater('.growth-form input'); },
    saveGrowth(event, form) { const values = { ...this.state.draft, ...formData(form), plant_id: this.state.plant.id }; if (values.height_cm) values.height_cm = Number(values.height_cm); else delete values.height_cm; return this.mutate(async signal => { await this.request(values.id ? 'PATCH' : 'POST', '/growth_entries' + (values.id ? '/' + values.id : ''), values, signal); if (!signal.aborted) { this.flash = 'Journal entry saved.'; this.router.handleNavigation(); } }); }
  };
}
