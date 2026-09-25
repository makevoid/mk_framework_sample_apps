import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
const today = () => new Date().toISOString().slice(0, 10);
const formData = form => Object.fromEntries(new FormData(form));
export default class App extends MkFrame.Component {
  constructor() {
    super({ template, state: { view: 'home', loading: true, busy: false, user: null, error: '', notice: '', registering: false, draft: null, formKey: 0, pendingDelete: null, catalog: {}, entries: [], entry: null, total: 0, filters: {}, collections: [], collection: null, saved_entries: [], observations: [], discovered: false } });
    this.baseURL = import.meta.env.VITE_SAMPLE_APP19_API_BASE_URL || '/api/backend19';
    this.api = new API({ baseURL: this.baseURL });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error);
    this.router.route('/login', context => this.loginPage(context));
    this.router.route('/', c => this.home(c)); this.router.route('/entries/:id', c => this.entryPage(c)); this.router.route('/collections', c => this.collectionsPage(c)); this.router.route('/collections/:id', c => this.collectionPage(c)); this.router.route('/journal', c => this.journalPage(c));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  locals() { return { ...super.locals(), art, today: today(), label: value => String(value || '').replaceAll('_', ' ').replace(/^./, c => c.toUpperCase()), image: key => key?.startsWith('/uploads/') ? this.baseURL + key : art[key] || art.hero, date: value => value ? new Date(String(value).slice(0, 10) + 'T12:00:00Z').toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) : 'Not yet', admin: this.state.user?.role === 'admin',  }; }
  request(method, path, data, signal) { return this.api.request(method, path, { data, signal }); }
  fail(error) { if (error.name === 'AbortError') return; if (error.status === 401) this.setState({ user: null, view: 'login' }); this.setState({ error: error.message, loading: false }); }
  async setup(view, signal) {
    this.setState({ view, loading: true, error: '', notice: '', draft: null, pendingDelete: null, entries: [], entry: null, total: 0, filters: {}, collections: [], collection: null, saved_entries: [], observations: [], discovered: false });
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
    async home({ signal, query }) { await this.setup('home', signal); const filters = { q: query.get('q') || '', offset: Number(query.get('offset') || 0), limit: 12 }; const result = await this.api.request('GET', '/entries', { signal, query: filters }); if (!signal.aborted) this.setState({ ...result, filters, loading: false }); }
  async entryPage({ signal, params }) { const user = await this.setup('entry', signal); const result = await this.request('GET', '/entries/' + params.id, undefined, signal); const groups = user ? await this.request('GET', '/collections', undefined, signal) : { collections: [] }; if (!signal.aborted) this.setState({ ...result, ...groups, loading: false }); }
  async collectionsPage({ signal }) { if (!this.allowed(await this.setup('collections', signal))) return; const result = await this.request('GET', '/collections', undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }
  async collectionPage({ signal, params }) { if (!this.allowed(await this.setup('collection', signal))) return; const result = await this.request('GET', '/collections/' + params.id, undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }
  async journalPage({ signal }) { if (!this.allowed(await this.setup('journal', signal))) return; const result = await this.request('GET', '/observations', undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }

  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { this.router.handleNavigation(); },
    register() { this.setState({ registering: !this.state.registering, error: '' }); },
    login(event, form) { const values = formData(form); form.elements.password.value = ''; return this.mutate(async signal => { const result = await this.request('POST', this.state.registering ? '/accounts' : '/sessions', values, signal); if (!signal.aborted) { this.setState({ user: result.user }); this.router.navigate('/'); } }); },
    logout() { return this.mutate(async signal => { await this.request('DELETE', '/sessions/current', {}, signal); if (!signal.aborted) { this.setState({ user: null, entries: [], entry: null, total: 0, filters: {}, collections: [], collection: null, saved_entries: [], observations: [], discovered: false }); this.router.navigate('/'); } }); },
    closeDraft() { this.setState({ draft: null }); },
    askDelete(event, button) { this.setState({ pendingDelete: { type: button.dataset.type, id: Number(button.dataset.id), after: button.dataset.after || '' } }); },
    cancelDelete() { this.setState({ pendingDelete: null }); },
    confirmDelete() { const target = this.state.pendingDelete; return this.mutate(async signal => { await this.request('DELETE', '/' + target.type + '/' + target.id, {}, signal); if (!signal.aborted) target.after ? this.router.navigate(target.after) : this.router.handleNavigation(); }); },
    upload(event, input) { if (!input.files[0]) return; const draft = { ...this.state.draft, ...formData(input.form) }; return this.mutate(async signal => { const url = await this.uploadFile(input, signal); if (!signal.aborted) this.setState({ draft: { ...draft, image_url: url }, formKey: this.state.formKey + 1 }); }); },
        search(event, form) { this.router.navigate('/?' + new URLSearchParams(formData(form))); },
    page(event, button) { this.router.navigate('/?' + new URLSearchParams({ ...this.state.filters, offset: Math.max(0, this.state.filters.offset + Number(button.dataset.delta)) })); },
    discover(event, form) { const query = formData(form); return this.mutate(async signal => { const result = await this.api.request('GET', '/discovery', { query, signal }); if (!signal.aborted) this.setState({ entries: result.entries, total: result.entries.length, notice: result.warning || (result.source === 'cache' ? 'From your local NASA archive.' : 'Fresh from NASA, now saved in the local archive.'), discovered: true }); }); },
    newCollection() { this.setState({ draft: { type: 'collection', name: '', description: '' }, formKey: this.state.formKey + 1 }); },
    editCollection() { this.setState({ draft: { ...this.state.collection, type: 'collection' }, formKey: this.state.formKey + 1 }); },
    saveCollection(event, form) { const values = { ...this.state.draft, ...formData(form) }; return this.mutate(async signal => { const result = await this.request(values.id ? 'PATCH' : 'POST', '/collections' + (values.id ? '/' + values.id : ''), values, signal); if (!signal.aborted) this.router.navigate('/collections/' + result.collection.id); }); },
    saveEntry(event, form) { const values = formData(form); return this.mutate(async signal => { await this.request('POST', '/saved_entries', { entry_id: this.state.entry.id, collection_id: Number(values.collection_id), notes: values.notes }, signal); if (!signal.aborted) this.router.navigate('/collections/' + values.collection_id); }); },
    editNotes(event, button) { const row = this.state.saved_entries.find(s => s.id === Number(button.dataset.id)); this.setState({ draft: { ...row, type: 'notes' }, formKey: this.state.formKey + 1 }); },
    saveNotes(event, form) { return this.mutate(async signal => { await this.request('PATCH', '/saved_entries/' + this.state.draft.id, { ...formData(form), version: this.state.draft.version }, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    newObservation() { this.setState({ draft: { type: 'observation', title: '', date: today(), equipment: '', conditions: '', notes: '', image_url: '' }, formKey: this.state.formKey + 1 }); },
    editObservation(event, button) { const row = this.state.observations.find(o => o.id === Number(button.dataset.id)); this.setState({ draft: { ...row, type: 'observation' }, formKey: this.state.formKey + 1 }); },
    saveObservation(event, form) { const values = { ...this.state.draft, ...formData(form) }; return this.mutate(async signal => { await this.request(values.id ? 'PATCH' : 'POST', '/observations' + (values.id ? '/' + values.id : ''), values, signal); if (!signal.aborted) this.router.handleNavigation(); }); }

  };
}
