import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
const today = () => new Date().toISOString().slice(0, 10);
const formData = form => Object.fromEntries(new FormData(form));
export default class App extends MkFrame.Component {
  constructor() {
    super({ template, state: { view: 'home', loading: true, busy: false, user: null, error: '', notice: '', registering: false, draft: null, formKey: 0, pendingDelete: null, catalog: {}, plants: [], plant: null, total: 0, filters: {}, locations: [], stats: {}, care_logs: [], growth_entries: [] } });
    this.baseURL = import.meta.env.VITE_SAMPLE_APP20_API_BASE_URL || '/api/backend20';
    this.api = new API({ baseURL: this.baseURL });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error);
    this.router.route('/login', context => this.loginPage(context));
    this.router.route('/', c => this.home(c)); this.router.route('/plants/:id', c => this.detail(c)); this.router.route('/edit/:id', c => this.editor(c));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  locals() { return { ...super.locals(), art, today: today(), label: value => String(value || '').replaceAll('_', ' ').replace(/^./, c => c.toUpperCase()), image: key => key?.startsWith('/uploads/') ? this.baseURL + key : art[key] || art.hero, date: value => value ? new Date(String(value).slice(0, 10) + 'T12:00:00Z').toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) : 'Not yet', admin: this.state.user?.role === 'admin',  }; }
  request(method, path, data, signal) { return this.api.request(method, path, { data, signal }); }
  fail(error) { if (error.name === 'AbortError') return; if (error.status === 401) this.setState({ user: null, view: 'login' }); this.setState({ error: error.message, loading: false }); }
  async setup(view, signal) {
    this.setState({ view, loading: true, error: '', notice: '', draft: null, pendingDelete: null, plants: [], plant: null, total: 0, filters: {}, locations: [], stats: {}, care_logs: [], growth_entries: [] });
    const [session, catalog] = await Promise.all([this.request('GET', '/sessions', undefined, signal), this.request('GET', '/catalog', undefined, signal)]);
    if (!signal.aborted) this.setState({ user: session.user, catalog });
    return session.user;
  }
  allowed(user) { if (user) return true; this.setState({ view: 'login', loading: false }); return false; }
  async loginPage({ signal }) { await this.setup('login', signal); if (!signal.aborted) this.setState({ loading: false }); }
  async mutate(work) { if (this.state.busy) return; const signal = this.router.abort.signal; this.setState({ busy: true, error: '', notice: '' }); try { await work(signal); } catch (error) { if (!signal.aborted) this.fail(error); } finally { if (this.root) this.setState({ busy: false }); } }
  async uploadFile(input, signal) {
    const file = input.files[0]; if (!file) return '';
    if (file.size > 5000000) throw new Error('Choose an image under 5 MB.');
    const data = await new Promise((resolve, reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read the image.')); reader.readAsDataURL(file); });
    return (await this.request('POST', '/uploads', { data }, signal)).image_url;
  }
    async home({ signal, query }) { const user = await this.setup('home', signal); const filters = { q: query.get('q') || '', location: query.get('location') || '', status: query.get('status') || '', offset: Number(query.get('offset') || 0), limit: 12 }; const result = user ? await this.api.request('GET', '/plants', { signal, query: filters }) : { plants: [], total: 0, locations: [], stats: { total: 0, water: 0, feed: 0, logs: 0 } }; if (!signal.aborted) this.setState({ ...result, filters, loading: false }); }
  async detail({ signal, params }) { if (!this.allowed(await this.setup('detail', signal))) return; const result = await this.request('GET', '/plants/' + params.id, undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }
  async editor({ signal, params }) { if (!this.allowed(await this.setup('editor', signal))) return; const result = params.id === 'new' ? { plant: { name: '', species: '', location: '', light: 'bright_indirect', image_url: 'monstera', notes: '', water_every: 7, feed_every: 30, acquired_on: today(), archived: false } } : await this.request('GET', '/plants/' + params.id, undefined, signal); if (!signal.aborted) this.setState({ draft: result.plant, formKey: this.state.formKey + 1, loading: false }); }

  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { this.router.handleNavigation(); },
    register() { this.setState({ registering: !this.state.registering, error: '' }); },
    login(event, form) { const values = formData(form); form.elements.password.value = ''; return this.mutate(async signal => { const result = await this.request('POST', this.state.registering ? '/accounts' : '/sessions', values, signal); if (!signal.aborted) { this.setState({ user: result.user }); this.router.navigate('/'); } }); },
    logout() { return this.mutate(async signal => { await this.request('DELETE', '/sessions/current', {}, signal); if (!signal.aborted) { this.setState({ user: null, plants: [], plant: null, total: 0, filters: {}, locations: [], stats: {}, care_logs: [], growth_entries: [] }); this.router.navigate('/'); } }); },
    closeDraft() { this.setState({ draft: null }); },
    askDelete(event, button) { this.setState({ pendingDelete: { type: button.dataset.type, id: Number(button.dataset.id), after: button.dataset.after || '' } }); },
    cancelDelete() { this.setState({ pendingDelete: null }); },
    confirmDelete() { const target = this.state.pendingDelete; return this.mutate(async signal => { await this.request('DELETE', '/' + target.type + '/' + target.id, {}, signal); if (!signal.aborted) target.after ? this.router.navigate(target.after) : this.router.handleNavigation(); }); },
    upload(event, input) { if (!input.files[0]) return; const draft = { ...this.state.draft, ...formData(input.form) }; return this.mutate(async signal => { const url = await this.uploadFile(input, signal); if (!signal.aborted) this.setState({ draft: { ...draft, image_url: url }, formKey: this.state.formKey + 1 }); }); },
        filter(event, form) { this.router.navigate('/?' + new URLSearchParams(formData(form))); },
    page(event, button) { this.router.navigate('/?' + new URLSearchParams({ ...this.state.filters, offset: Math.max(0, this.state.filters.offset + Number(button.dataset.delta)) })); },
    savePlant(event, form) { const values = { ...this.state.draft, ...formData(form) }; values.water_every = Number(values.water_every); values.feed_every = Number(values.feed_every); return this.mutate(async signal => { const result = await this.request(values.id ? 'PATCH' : 'POST', '/plants' + (values.id ? '/' + values.id : ''), values, signal); if (!signal.aborted) this.router.navigate('/plants/' + result.plant.id); }); },
    chooseImage(event, button) { const values = { ...this.state.draft, ...formData(button.form), image_url: button.dataset.image }; this.setState({ draft: values, formKey: this.state.formKey + 1 }); },
    archive() { return this.mutate(async signal => { await this.request('PATCH', '/plants/' + this.state.plant.id, { version: this.state.plant.version, archived: !this.state.plant.archived }, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    quickCare(event, button) { return this.mutate(async signal => { await this.request('POST', '/care_logs', { plant_id: Number(button.dataset.id), kind: button.dataset.kind, date: today(), notes: '' }, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    newCare() { this.setState({ draft: { type: 'care', kind: 'water', date: today(), notes: '' }, formKey: this.state.formKey + 1 }); },
    saveCare(event, form) { return this.mutate(async signal => { await this.request('POST', '/care_logs', { ...formData(form), plant_id: this.state.plant.id }, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    newGrowth() { this.setState({ draft: { type: 'growth', title: '', date: today(), height_cm: '', notes: '', image_url: '' }, formKey: this.state.formKey + 1 }); },
    editGrowth(event, button) { const row = this.state.growth_entries.find(g => g.id === Number(button.dataset.id)); this.setState({ draft: { ...row, type: 'growth' }, formKey: this.state.formKey + 1 }); },
    saveGrowth(event, form) { const values = { ...this.state.draft, ...formData(form), plant_id: this.state.plant.id }; if (values.height_cm) values.height_cm = Number(values.height_cm); else delete values.height_cm; return this.mutate(async signal => { await this.request(values.id ? 'PATCH' : 'POST', '/growth_entries' + (values.id ? '/' + values.id : ''), values, signal); if (!signal.aborted) this.router.handleNavigation(); }); }

  };
}
