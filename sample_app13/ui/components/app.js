import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
const label = value => ({ cafes: 'Cafés', 'study-spaces': 'Study spaces', 'repair-shops': 'Repair shops', makerspaces: 'Makerspaces', landmarks: 'Landmarks' }[value] || value?.replace(/^./, c => c.toUpperCase()));
const blank = () => ({ name: '', description: '', category: 'cafes', latitude: 47.378, longitude: 8.534, opening_notes: '', accessibility: '', photos: [], amenities: [] });
export default class App extends MkFrame.Component {
  constructor() {
    super({ template, elements: MkFrame.elements(import.meta.glob('./place-map.js')), state: { view: 'browse', loading: true, busy: false, error: '', notice: '', user: null, catalog: { categories: [], amenities: [], total: 0 }, places: [], total: 0, offset: 0, filters: {}, place: null, draft: blank(), submissions: [], selectedId: null, bounds: null, mapMoved: false, mobileView: 'list', version: 0, registering: false, submitted: false, photoIndex: 0 } });
    this.baseURL = import.meta.env.VITE_SAMPLE_APP13_API_BASE_URL || '/api/backend13'; this.api = new API({ baseURL: this.baseURL });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.onError = error => this.fail(error); this.router.onError = this.onError;
    this.router.route('/', c => this.browse(c)); this.router.route('/places/:id', c => this.detail(c));
    this.router.route('/suggest/:id', c => this.editor(c)); this.router.route('/login', c => this.loginPage(c)); this.router.route('/contributions', c => this.contributions(c));
  }
  onMount() { this.router.start(); } onUnmount() { this.router.stop(); }
  locals() { const selected = this.state.places.find(x => x.id === this.state.selectedId); return { ...super.locals(), art, label, selected, image: key => key?.startsWith('/uploads/') ? this.baseURL + key : art[key] || art.cafe, chosenAmenities: (this.state.filters.amenities || '').split(','), date: value => new Date(value).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) }; }
  async request(method, path, data, signal) { return this.api.request(method, path, { data, signal }); }
  fail(error) { if (error.name === 'AbortError') return; if (error.status === 401) this.setState({ view: 'login', user: null, submissions: [], draft: blank() }); this.setState({ loading: false, error: error.message }); }
  async setup(view, signal) { this.setState({ view, loading: true, error: '', notice: '', submitted: false }); const [session, catalog] = await Promise.all([this.request('GET', '/sessions', undefined, signal), this.request('GET', '/catalog', undefined, signal)]); if (!signal.aborted) this.setState({ user: session.user, catalog }); return session.user; }
  allowed(user) { if (user) return true; this.setState({ view: 'login', loading: false }); return false; }
  async browse({ signal, query }) { await this.setup('browse', signal); const filters = Object.fromEntries(query); const offset = Math.max(0, Number(filters.offset) || 0); const result = await this.api.request('GET', '/places', { signal, query: { ...filters, offset, limit: 12 } }); if (!signal.aborted) this.setState({ ...result, filters, offset, selectedId: null, mapMoved: false, loading: false }); }
  async detail({ signal, params }) { await this.setup('detail', signal); const result = await this.request('GET', '/places/' + params.id, undefined, signal); if (!signal.aborted) this.setState({ ...result, photoIndex: 0, loading: false }); }
  async editor({ signal, params }) { const user = await this.setup('editor', signal); if (!this.allowed(user)) return; let draft = blank(); if (params.id !== 'new') { const place = (await this.request('GET', '/places/' + params.id, undefined, signal)).place; draft = { ...place, place_id: place.id, base_version: place.version }; } if (!signal.aborted) this.setState({ draft, version: this.state.version + 1, loading: false }); }
  async loginPage({ signal }) { await this.setup('login', signal); if (!signal.aborted) this.setState({ registering: false, loading: false }); }
  async contributions({ signal, query }) { const user = await this.setup('contributions', signal); if (!this.allowed(user)) return; const filters = Object.fromEntries(query); const offset = Math.max(0, Number(filters.offset) || 0); const result = await this.api.request('GET', '/submissions', { signal, query: { ...filters, offset, limit: 12 } }); if (!signal.aborted) this.setState({ ...result, filters, offset, loading: false }); }
  async mutate(fn) { if (this.state.busy) return; const signal = this.router.abort.signal; this.setState({ busy: true, error: '', notice: '' }); try { await fn(signal); } catch (e) { if (!signal.aborted) this.fail(e); } finally { if (this.root) this.setState({ busy: false }); } }
  draftFrom(form) { if (!form) return this.state.draft; const fd = new FormData(form); const data = Object.fromEntries(fd); delete data.photo; return { ...this.state.draft, ...data, latitude: Number(data.latitude), longitude: Number(data.longitude), amenities: fd.getAll('amenities') }; }
  page(delta) { this.router.navigate((this.state.view === 'contributions' ? '/contributions' : '/') + '?' + new URLSearchParams({ ...this.state.filters, offset: Math.max(0, this.state.offset + delta) })); }
  events = {
    placeSelected(id) { this.setState({ selectedId: id }); const card = this.root.querySelector('.place-card[data-id="' + id + '"]'); card?.scrollIntoView({ behavior: 'smooth', block: 'nearest' }); },
    mapMoved(bounds) { this.state.bounds = bounds; if (!this.state.mapMoved && this.state.view === 'browse') this.setState({ mapMoved: true }); },
    pinDropped(coordinates) { const draft = this.draftFrom(this.root.querySelector('form.editor')); this.setState({ draft: { ...draft, ...coordinates } }); }
  };
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main')?.focus(); }, explore() { this.root.querySelector('#directory')?.scrollIntoView({ behavior: 'smooth' }); }, retry() { this.router.handleNavigation(); },
    next() { this.page(12); }, previous() { this.page(-12); },
    filter(event, form) { const fd = new FormData(form); const filters = Object.fromEntries(fd); filters.amenities = fd.getAll('amenities').join(','); for (const key of Object.keys(filters)) if (!filters[key]) delete filters[key]; this.router.navigate('/?' + new URLSearchParams(filters)); },
    reviewFilter(event, form) { this.router.navigate('/contributions?' + new URLSearchParams(new FormData(form))); },
    select(event, button) { this.setState({ selectedId: Number(button.dataset.id) }); },
    viewMode(event, button) { this.setState({ mobileView: button.dataset.mode }); },
    searchArea() { if (!this.state.bounds) return; const { offset, ...filters } = this.state.filters; this.router.navigate('/?' + new URLSearchParams({ ...filters, ...this.state.bounds })); },
    toggleRegister() { this.setState({ registering: !this.state.registering, error: '' }); },
    login(event, form) { const data = Object.fromEntries(new FormData(form)); form.querySelector('[name=password]').value = ''; return this.mutate(async signal => { const result = await this.request('POST', this.state.registering ? '/accounts' : '/sessions', data, signal); if (!signal.aborted) { this.setState({ user: result.user }); this.router.navigate('/contributions'); } }); },
    logout() { return this.mutate(async signal => { await this.request('DELETE', '/sessions/current', {}, signal); if (!signal.aborted) { this.setState({ view: 'browse', user: null, submissions: [], draft: blank(), loading: true }); this.router.navigate('/'); } }); },
    coordinates(event, input) { const draft = this.draftFrom(input.form); if (Number.isFinite(draft.latitude) && Number.isFinite(draft.longitude)) this.setState({ draft }); },
    upload(event, input) { const files = [...input.files]; if (!files.length) return; const draft = this.draftFrom(input.form); return this.mutate(async signal => { if (draft.photos.length + files.length > 6) throw new Error('Add up to six photographs.'); const photos = [...draft.photos]; for (const file of files) { if (file.size > 5_000_000) throw new Error('Each photo must be smaller than 5 MB.'); const data = await new Promise((resolve, reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read image.')); reader.readAsDataURL(file); }); const result = await this.request('POST', '/uploads', { data }, signal); photos.push(result.image_url); } if (!signal.aborted) this.setState({ draft: { ...draft, photos }, version: this.state.version + 1 }); }); },
    removePhoto(event, button) { const draft = this.draftFrom(button.form); this.setState({ draft: { ...draft, photos: draft.photos.filter((_, index) => index !== Number(button.dataset.index)) }, version: this.state.version + 1 }); },
    photo(event, button) { this.setState({ photoIndex: Number(button.dataset.index) }); },
    submitPlace(event, form) { const draft = this.draftFrom(form); const { name, description, category, latitude, longitude, opening_notes, accessibility, photos, amenities, place_id, base_version } = draft; return this.mutate(async signal => { await this.request('POST', '/submissions', { name, description, category, latitude, longitude, opening_notes, accessibility, photos, amenities, ...(place_id ? { place_id, base_version } : {}) }, signal); if (!signal.aborted) this.setState({ submitted: true, notice: 'Your suggestion is in the review queue.' }); }); },
    review(event, form) { const { id, status, review_note } = Object.fromEntries(new FormData(form)); return this.mutate(async signal => { await this.request('PATCH', '/submissions/' + id, { status, review_note }, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    hide(event, button) { return this.mutate(async signal => { await this.request('PATCH', '/manage_places/' + button.dataset.id, { visible: false }, signal); if (!signal.aborted) this.router.navigate('/'); }); }
  };
}
