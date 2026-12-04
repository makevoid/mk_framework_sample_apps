import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
const label = value => ({ 'pc-builds': 'PC builds', 'graphics-cards': 'Graphics cards', battery_health: 'Battery health (%)', storage: 'Storage', cpu: 'CPU', gpu: 'GPU', ram: 'RAM', memory: 'Memory', chipset: 'Chipset', size: 'Screen size', resolution: 'Resolution', compatibility: 'Compatibility', pending: 'Pending review' }[value] || value?.replace(/^./, c => c.toUpperCase()));
const readCompared = () => { try { return JSON.parse(sessionStorage.getItem('reboot.compare') || '[]').filter(id => Number.isSafeInteger(id) && id > 0).slice(0, 3).map(id => ({ id })); } catch { return []; } };
const storeCompared = items => { try { sessionStorage.setItem('reboot.compare', JSON.stringify(items.map(x => x.id))); } catch { /* Browser storage may be unavailable. */ } };
const blank = () => ({ title: '', description: '', category: 'phones', brand: '', price_cents: 0, condition: 'Good', town: 'Zurich', neighborhood: '', pickup: 'Flexible', status: 'draft', specs: { storage: '', battery_health: '' }, photos: [] });
// Mirrors Market::TRANSITIONS: members may only move a listing along these edges (administrators may choose any state).
const TRANSITIONS = { draft: ['draft', 'pending'], pending: ['pending', 'draft'], published: ['published', 'pending', 'draft', 'reserved', 'sold'], reserved: ['reserved', 'pending', 'published', 'sold', 'draft'], sold: ['sold', 'draft', 'pending'], rejected: ['rejected', 'draft', 'pending'], hidden: ['hidden', 'draft'] };
const STATES = ['draft', 'pending', 'published', 'reserved', 'sold', 'rejected', 'hidden'];
const PHOTO_TYPES = ['image/png', 'image/jpeg', 'image/webp'];
const MAX_PHOTO_BYTES = 5_000_000;
const reducedMotion = () => window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
const readFile = file => new Promise((resolve, reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read ' + file.name + '.')); reader.readAsDataURL(file); });
export default class App extends MkFrame.Component {
  constructor() {
    super({ template, state: { view: 'browse', loading: true, busy: false, error: '', notice: '', user: null, catalog: { categories: {}, towns: [], conditions: [], brands: [] }, listings: [], total: 0, offset: 0, filters: {}, listing: null, draft: blank(), searches: [], inquiries: [], reports: [], compared: readCompared(), version: 0, registering: false, photoIndex: 0, loadFailed: false, uploadError: '' } });
    this.baseURL = import.meta.env.VITE_SAMPLE_APP12_API_BASE_URL || '/api/backend12';
    this.api = new API({ baseURL: this.baseURL });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.onError = error => this.fail(error); this.router.onError = error => this.fail(error, true);
    this.router.route('/', c => this.list(c));
    this.router.route('/saved', c => this.list(c, 'saved'));
    this.router.route('/manage', c => this.list(c, 'manage'));
    this.router.route('/listings/:id', c => this.detail(c));
    this.router.route('/sell/:id', c => this.editor(c));
    this.router.route('/login', c => this.loginPage(c));
    this.router.route('/inbox', c => this.privateList(c, 'inbox'));
    this.router.route('/reports', c => this.privateList(c, 'reports'));
    this.router.route('/compare', c => this.comparePage(c));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  locals() { return { ...super.locals(), art, label, categories: Object.keys(this.state.catalog.categories), money: cents => 'CHF ' + new Intl.NumberFormat('en-CH', { maximumFractionDigits: 2 }).format(cents / 100), image: key => key?.startsWith('/uploads/') ? this.baseURL + key : art[key] || art.hero, compareIds: this.state.compared.map(x => x.id), states: STATES, nextStates: item => this.state.user?.role === 'admin' ? STATES : TRANSITIONS[item.status] || [item.status], hasFilters: Object.keys(this.state.filters).some(key => key !== 'offset'), searchUrl: filters => '#/?' + new URLSearchParams(filters), priceParts: cents => ({ whole: new Intl.NumberFormat('en-CH', { maximumFractionDigits: 0 }).format(Math.floor(cents / 100)), dec: cents % 100 ? '.' + String(cents % 100).padStart(2, '0') : '.–' }), grade: condition => ({ 'Like new': 3, Good: 2, Fair: 1 })[condition] || 0, initials: name => String(name || '?').split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase() }; }
  async request(method, path, data, signal) { return this.api.request(method, path, { data, signal }); }
  fail(error, loadFailed = false) {
    if (error.name === 'AbortError') return;
    if (error.status === 401) { this.setState({ view: 'login', user: null, listings: [], inquiries: [], reports: [], listing: null, draft: blank(), loading: false, loadFailed: false, error: error.message }); return; }
    if (loadFailed && error.status === 404) { this.setState({ loading: false, error: '', loadFailed: 'missing' }); return; }
    this.setState({ loading: false, error: error.message, loadFailed: loadFailed && 'error' });
    // Action errors render at the top of main, which can be off-screen on mobile.
    if (!loadFailed) this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest' });
  }
  async setup(view, signal) { this.setState({ view, loading: true, error: '', notice: this.flash || '', loadFailed: false, uploadError: '' }); this.flash = ''; const [session, catalog] = await Promise.all([this.request('GET', '/sessions', undefined, signal), this.request('GET', '/catalog', undefined, signal)]); if (!signal.aborted) this.setState({ user: session.user, catalog }); return session.user; }
  allowed(user, admin = false) { if (!user) { this.done({ view: 'login' }); return false; } if (admin && user.role !== 'admin') { this.done({ view: 'denied' }); return false; } return true; }
  // Finish a route load, then reset scroll/focus when the route changed (not on first load or a reload of the same URL).
  done(state) {
    this.setState({ ...state, loading: false });
    const hash = this.router.window.location.hash, { path } = this.router.location();
    const [previousHash, previousPath] = [this.lastHash, this.lastPath];
    [this.lastHash, this.lastPath] = [hash, path];
    const focus = this.focusAfter && this.root.querySelector(this.focusAfter); this.focusAfter = '';
    if (previousHash === undefined || previousHash === hash) return;
    if (previousPath !== path) { window.scrollTo(0, 0); this.root.querySelector('main')?.focus({ preventScroll: true }); return; }
    const target = this.root.querySelector('#market') || this.root.querySelector('main');
    if (target && target.getBoundingClientRect().top < 0) target.scrollIntoView({ block: 'start' });
    focus?.focus({ preventScroll: true });
  }
  async list({ signal, query }, view = 'browse') { const user = await this.setup(view, signal); if (view !== 'browse' && !this.allowed(user)) return; const filters = Object.fromEntries(query); const offset = Math.max(0, Number(filters.offset) || 0); const path = view === 'saved' ? '/favorites' : view === 'manage' ? '/manage_listings' : '/listings'; const result = await this.api.request('GET', path, { signal, query: { ...filters, offset, limit: 12 } }); const searches = view === 'saved' ? (await this.request('GET', '/saved_searches', undefined, signal)).searches : []; if (!signal.aborted) this.done({ ...result, searches, filters, offset }); }
  async detail({ signal, params }) { await this.setup('detail', signal); const result = await this.request('GET', '/listings/' + params.id, undefined, signal); if (!signal.aborted) this.done({ ...result, photoIndex: 0, version: this.state.version + 1 }); }
  async editor({ signal, params }) { const user = await this.setup('editor', signal); if (!this.allowed(user)) return; const draft = params.id === 'new' ? blank() : (await this.request('GET', '/manage_listings/' + params.id, undefined, signal)).listing; if (!signal.aborted) this.done({ draft, version: this.state.version + 1 }); }
  async loginPage({ signal }) { await this.setup('login', signal); if (!signal.aborted) this.done({ registering: false }); }
  async privateList({ signal, query }, view) { const user = await this.setup(view, signal); if (!this.allowed(user, view === 'reports')) return; const offset = Math.max(0, Number(query.get('offset')) || 0); const result = await this.api.request('GET', view === 'inbox' ? '/inquiries' : '/reports', { signal, query: { limit: 12, offset } }); if (!signal.aborted) this.done({ ...result, offset }); }
  async comparePage({ signal }) { await this.setup('compare', signal); const items = await Promise.all(this.state.compared.map(x => this.request('GET', '/listings/' + x.id, undefined, signal).then(r => r.listing).catch(e => { if (e.status === 404) return null; throw e; }))); if (!signal.aborted) { storeCompared(items.filter(Boolean)); this.done({ compared: items.filter(Boolean) }); } }
  async mutate(fn) { if (this.state.busy) return; const signal = this.router.abort.signal; this.setState({ busy: true, error: '', notice: '' }); try { await fn(signal); } catch (e) { if (!signal.aborted) this.fail(e); } finally { if (this.root) this.setState({ busy: false }); } }
  draftFrom(form) { const raw = Object.fromEntries(new FormData(form)); const specs = Object.fromEntries(Object.entries(raw).filter(([key]) => key.startsWith('spec_')).map(([key, value]) => [key.slice(5), value])); for (const key of Object.keys(raw)) if (key.startsWith('spec_') || key === 'photo') delete raw[key]; raw.price_cents = Math.round(Number(raw.price) * 100); delete raw.price; return { ...this.state.draft, ...raw, specs }; }
  currentRoute() { return this.router.window.location.hash.slice(1) || '/'; }
  requireSignIn() { this.returnTo = this.currentRoute(); this.router.navigate('/login'); }
  page(delta) { const path = { saved: '/saved', manage: '/manage', inbox: '/inbox', reports: '/reports' }[this.state.view] || '/'; this.router.navigate(path + '?' + new URLSearchParams({ ...this.state.filters, offset: Math.max(0, this.state.offset + delta) })); }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main')?.focus(); },
    explore() { const market = this.root.querySelector('#market'); market?.scrollIntoView({ behavior: reducedMotion() ? 'auto' : 'smooth' }); market?.querySelector('h2, h1')?.focus({ preventScroll: true }); },
    retry() { this.router.handleNavigation(); }, next() { this.page(12); }, previous() { this.page(-12); },
    signIn() { this.returnTo = this.currentRoute(); },
    filter(event, form) { const filters = Object.fromEntries(new FormData(form)); for (const key of ['min_price', 'max_price']) if (filters[key]) filters[key] = String(Math.round(Number(filters[key]) * 100)); for (const key of Object.keys(filters)) if (!filters[key]) delete filters[key]; this.focusAfter = 'form[data-submit=filter] [type=submit]'; this.router.navigate((this.state.view === 'manage' ? '/manage' : '/') + '?' + new URLSearchParams(filters)); },
    toggleRegister() { this.setState({ registering: !this.state.registering, error: '' }); },
    login(event, form) { const data = Object.fromEntries(new FormData(form)); form.querySelector('[name=password]').value = ''; return this.mutate(async signal => { const result = await this.request('POST', this.state.registering ? '/accounts' : '/sessions', data, signal); if (!signal.aborted) { this.setState({ user: result.user }); const back = this.returnTo; this.returnTo = ''; if (this.router.location().path !== '/login') this.router.handleNavigation(); else this.router.navigate(back && back !== '/login' ? back : '/manage'); } }); },
    logout() { return this.mutate(async signal => { await this.request('DELETE', '/sessions/current', {}, signal); if (!signal.aborted) { this.setState({ view: 'browse', user: null, listings: [], inquiries: [], reports: [], draft: blank(), loading: true }); this.router.navigate('/'); } }); },
    favorite(event, button) { if (!this.state.user) return this.requireSignIn(); const id = Number(button.dataset.id), item = this.state.listing?.id === id ? this.state.listing : this.state.listings.find(x => x.id === id); return this.mutate(async signal => { await this.request(item.favorite ? 'DELETE' : 'POST', item.favorite ? '/favorites/' + id : '/favorites', item.favorite ? {} : { listing_id: id }, signal); if (!signal.aborted) { const changed = { ...item, favorite: !item.favorite }; this.setState({ listing: this.state.listing?.id === id ? changed : this.state.listing, listings: this.state.listings.map(x => x.id === id ? changed : x), notice: changed.favorite ? 'Saved to your favorites.' : 'Removed from favorites.' }); } }); },
    compare(event, button) { const id = Number(button.dataset.id); const existing = this.state.compared.some(x => x.id === id); if (!existing && this.state.compared.length === 3) return this.fail(new Error('Compare up to three listings. Remove one to add another.')); const item = this.state.listing?.id === id ? this.state.listing : this.state.listings.find(x => x.id === id); this.setState({ compared: existing ? this.state.compared.filter(x => x.id !== id) : [...this.state.compared, item], error: '' }); storeCompared(this.state.compared); },
    saveSearch(event, form) { if (!this.state.user) return this.requireSignIn(); const { name } = Object.fromEntries(new FormData(form)); const { offset, status, ...filters } = this.state.filters; return this.mutate(async signal => { await this.request('POST', '/saved_searches', { name, filters }, signal); if (!signal.aborted) { form.reset(); this.setState({ notice: 'Search saved. Find it in Saved.' }); } }); },
    deleteSearch(event, button) { return this.mutate(async signal => { const result = await this.request('DELETE', '/saved_searches/' + button.dataset.id, {}, signal); if (!signal.aborted) { this.setState({ ...result, notice: 'Saved search removed.' }); this.root.querySelector('.saved-title')?.focus(); } }); },
    photo(event, button) { this.setState({ photoIndex: Number(button.dataset.index) }); },
    // Uncontrolled fields keep their values across renders, so draft changes need no form rebuild (which would drop focus).
    category(event, input) { const draft = this.draftFrom(input.form); draft.specs = Object.fromEntries(this.state.catalog.categories[input.value].map(key => [key, draft.specs[key] || ''])); this.setState({ draft }); },
    async upload(event, input) {
      const files = [...input.files]; input.value = ''; // let the same file be chosen again after an error
      if (!files.length || this.state.busy) return;
      const draft = this.draftFrom(input.form), room = 6 - draft.photos.length;
      const problem = files.length > room ? (room ? `You can add ${room} more photo${room === 1 ? '' : 's'}; a listing has six at most.` : 'This listing already has six photos. Remove one to add another.')
        : files.map(file => !PHOTO_TYPES.includes(file.type) ? `${file.name} is not a PNG, JPEG or WebP image.` : file.size > MAX_PHOTO_BYTES ? `${file.name} is larger than 5 MB.` : '').find(Boolean);
      if (problem) return this.setState({ draft, uploadError: problem });
      const signal = this.router.abort.signal, added = [];
      let uploadError = '';
      this.setState({ draft, busy: true, error: '', notice: '', uploadError: '' });
      try {
        // Keep each photo that uploaded even if a later one fails.
        for (const file of files) added.push((await this.request('POST', '/uploads', { data: await readFile(file) }, signal)).image_url);
      } catch (error) {
        if (error.status === 401 || error.name === 'AbortError') { this.setState({ busy: false }); return this.fail(error); }
        uploadError = error.message;
      }
      if (signal.aborted || !this.root) return this.root && this.setState({ busy: false });
      this.setState({ busy: false, uploadError, notice: added.length ? (added.length === 1 ? 'Photo added. Save the listing to keep it.' : added.length + ' photos added. Save the listing to keep them.') : '', draft: { ...this.state.draft, photos: [...this.state.draft.photos, ...added] } });
      this.root.querySelector('input[name=photo]')?.focus();
    },
    removePhoto(event, button) { const index = Number(button.dataset.index), draft = this.draftFrom(button.form); this.setState({ draft: { ...draft, photos: draft.photos.filter((_, i) => i !== index) }, uploadError: '' }); const remaining = this.root.querySelectorAll('.upload-photo button'); (remaining[Math.min(index, remaining.length - 1)] || this.root.querySelector('input[name=photo]'))?.focus(); },
    saveListing(event, form) { const draft = this.draftFrom(form); const { id, title, description, category, brand, price_cents, condition, town, neighborhood, pickup, status, specs, photos } = draft; if (!photos.length) { this.setState({ draft, uploadError: 'Add at least one photo before saving.' }); return this.root.querySelector('input[name=photo]')?.focus(); } return this.mutate(async signal => { const result = await this.request(id ? 'PATCH' : 'POST', '/manage_listings' + (id ? '/' + id : ''), { title, description, category, brand, price_cents, condition, town, neighborhood, pickup, status, specs, photos }, signal); if (signal.aborted) return; const notice = 'Saved as ' + label(result.listing.status).toLowerCase() + '.'; if (!id) { this.flash = notice; return this.router.navigate('/sell/' + result.listing.id); } this.setState({ draft: result.listing, notice, version: this.state.version + 1 }); this.root.querySelector('form.editor [type=submit]')?.focus({ preventScroll: true }); }); },
    transition(event, form) { const data = Object.fromEntries(new FormData(form)); return this.mutate(async signal => { await this.request('PATCH', '/manage_listings/' + data.id, { status: data.status, ...(data.review_note !== undefined ? { review_note: data.review_note } : {}) }, signal); if (!signal.aborted) { this.flash = 'Status updated to ' + label(data.status).toLowerCase() + '.'; this.router.handleNavigation(); } }); },
    inquire(event, form) { const data = Object.fromEntries(new FormData(form)); return this.mutate(async signal => { await this.request('POST', '/inquiries', { ...data, listing_id: this.state.listing.id }, signal); if (!signal.aborted) this.setState({ notice: 'Inquiry sent to the local inbox. See replies in Inbox.', version: this.state.version + 1 }); }); },
    // Pass the current page so the write's list response keeps the same 12-item window.
    reply(event, form) { const data = Object.fromEntries(new FormData(form)); return this.mutate(async signal => { const result = await this.api.request('PATCH', '/inquiries/' + data.id, { data: { reply: data.reply }, signal, query: { limit: 12, offset: this.state.offset } }); if (!signal.aborted) this.setState({ ...result, notice: 'Reply saved.' }); }); },
    report(event, form) { const data = Object.fromEntries(new FormData(form)); return this.mutate(async signal => { await this.request('POST', '/reports', { ...data, listing_id: this.state.listing.id }, signal); if (!signal.aborted) this.setState({ notice: 'Report submitted for review.', version: this.state.version + 1 }); }); },
    resolve(event, button) { return this.mutate(async signal => { const result = await this.api.request('PATCH', '/reports/' + button.dataset.id, { data: { status: button.dataset.status }, signal, query: { limit: 12, offset: this.state.offset } }); if (!signal.aborted) { this.setState({ ...result, notice: 'Report ' + button.dataset.status + '.' }); this.root.querySelector('main h1')?.focus({ preventScroll: true }); } }); }
  };
}
