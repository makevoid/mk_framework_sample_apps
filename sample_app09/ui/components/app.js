import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/hero.webp';
import footerArt from '../assets/footer.webp';
import brand from '../assets/brand.webp';
import sprites from '../assets/sprites.webp';
import adminShowroom from '../assets/admin-showroom.webp';
import adminIcons from '../assets/admin-icons.webp';
const art = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const images = Object.fromEntries(Object.entries(art).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
class Records extends MkFrame.API.Resource { static path = `/${config.resource}`; }
class Requests extends MkFrame.API.Resource {}
const data = form => Object.fromEntries(new FormData(form));
const pageSize = 24;
// The API filters name, email and phone out of error details, so map the failing keys to guidance.
const fieldMessages = { name: 'Enter your full name.', email: 'Enter a valid email address, such as name@example.com.', phone: 'Enter a phone number with 7–15 digits.' };
const reducedMotion = () => window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
// Spec-sheet meters share one fixed scale per metric, so cars compare honestly across pages.
const scales = { range: 800, dc: 350, ac: 22 };
const ratio = (value, max) => Math.max(0, Math.min(1, Number(value) / max || 0)).toFixed(3);
// Focal points (fraction of width/height) for the gallery detail crops of each artwork.
const focal = {
  'sedan-pearl': { light: [.565, .54], wheel: [.455, .665] }, 'sedan-slate': { light: [.55, .527], wheel: [.417, .654] },
  'coupe-red': { light: [.53, .52], wheel: [.443, .613] }, 'coupe-graphite': { light: [.57, .59], wheel: [.45, .67] },
};
const wholeFrancs = new Intl.NumberFormat('en-CH', { maximumFractionDigits: 0 });
const francs = new Intl.NumberFormat('en-CH', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const shortDate = new Intl.DateTimeFormat('en-GB', { day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' });
export default class App extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { records: [], record: null, comments: [], cart: { items: [], quantity: 0, total_cents: 0 }, view: 'index', busy: false, loading: true, error: '', notice: '', more: false, query: '', filter: '', version: 0, confirmDelete: false, reservation: null, authenticated: false, reservations: [], adminTotal: 0, totalReservations: 0, availableVehicles: 0, adminQuery: '', adminOffset: 0, adminUpdated: '', canRetry: true, fieldErrors: {} } });
    this.baseURL = import.meta.env[`VITE_SAMPLE_APP${config.number}_API_BASE_URL`] || `/api/backend${config.number}`;
    this.api = new Records({ baseURL: this.baseURL });
    this.http = new Requests({ baseURL: this.baseURL });
    this.onError = error => this.fail(error);
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = this.onError;
    this.router.route('/admin', context => this.loadAdmin(context));
    this.router.route('/', context => this.load(context));
    this.router.route('/new', () => this.setState({ view: 'editor', record: null, loading: false, error: '', notice: '', version: this.state.version + 1 }));
    this.router.route('/cart', context => this.loadCart(context));
    this.router.route('/items/:id/edit', context => this.show(context, 'editor'));
    this.router.route('/items/:id', context => this.show(context));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  locals() {
    const s = this.state;
    const needle = (s.query || '').trim().toLowerCase();
    // Search what a visitor can see, not image keys or timestamps.
    const haystack = record => config.mode === 'cars' ? [record.name, record.description, record.body_style, record.body_style === 'coupe' ? 'sports coupe' : '', record.condition, record.year, record.availability].join(' ').toLowerCase() : JSON.stringify(record).toLowerCase();
    const visible = s.records.filter(record => (!needle || haystack(record).includes(needle)) && (!s.filter || (config.mode === 'todo' ? String(record.completed) : config.mode === 'cars' ? record.body_style : record.category || record.status) === s.filter));
    const image = record => record.image_url?.startsWith('/uploads/') ? `${this.baseURL}${record.image_url}` : images[record.image_url] || (config.mode === 'blog' ? images[record.id % 2 ? 'journal-studio' : 'journal-light'] : null) || hero;
    // Brochure-cover figures for the loaded collection (only shown when there are records).
    const values = key => s.records.map(record => Number(record[key])).filter(Number.isFinite);
    const fleet = { maxRange: Math.max(...values('range_km')), fastest: Math.min(...values('charge_minutes')), maxDc: Math.max(...values('dc_charge_kw')), fromPrice: Math.min(...values('price_cents')),
      available: s.records.filter(record => record.availability === 'available').length, sedan: s.records.filter(record => record.body_style === 'sedan').length, coupe: s.records.filter(record => record.body_style === 'coupe').length };
    return { ...super.locals(), config, hero, footerArt, brand, sprites, adminShowroom, adminIcons, visible, images, statuses: ['Todo', 'In Progress', 'Done'],
      draft: s.record || {}, title: record => record.name || record.title || record.location || 'Untitled',
      money: cents => new Intl.NumberFormat('en-CH', { style: 'currency', currency: 'CHF' }).format(Number(cents || 0) / 100),
      // Swiss brochure pricing: "CHF 87’900.–" for whole francs, decimals only when there are rappen.
      price: cents => { const value = Number(cents || 0) / 100; const whole = Number.isInteger(value); return { amount: (whole ? wholeFrancs : francs).format(value), whole }; },
      fleet, scales, ratio, image,
      headline: config.headline.split(/(?<=\.)\s+/),
      bodyLabel: record => record.body_style === 'coupe' ? 'Sports coupe' : 'Sedan',
      crop: (record, kind) => {
        const [x, y] = focal[record.image_url]?.[kind] || (kind === 'light' ? [.58, .55] : [.43, .66]);
        const zoom = 2.6, at = f => `${Math.max(0, Math.min(100, (f * zoom - .5) / (zoom - 1) * 100)).toFixed(1)}%`;
        return `background-image:url(${image(record)});background-size:${zoom * 100}% auto;background-position:${at(x)} ${at(y)}`;
      },
      initials: name => { const words = String(name || '').trim().split(/\s+/).filter(Boolean); return words.length ? (words[0][0] + (words.length > 1 ? words[words.length - 1][0] : '')).toUpperCase() : '·'; },
      shortDate: value => value ? shortDate.format(new Date(value)) : '',
      date: value => value ? new Date(value).toLocaleString() : '',
      fields: config.fields || [], canCreate: !['weather', 'cars'].includes(config.mode),
      categories: [...new Set(s.records.map(record => record.category).filter(Boolean))],
    };
  }
  fail(error, canRetry = true) {
    if (error.name === 'AbortError') return;
    const details = Object.entries(error.data?.details || {}).map(([key, value]) => fieldMessages[key] || `${key}: ${[].concat(value).join(', ')}`).join(' · ');
    this.setState({ error: [error.message, details].filter(Boolean).join(' — '), loading: false, canRetry });
  }
  // After a route change, start at the top of the new page and move focus there (not on first load or same-view refreshes).
  arrive(from) {
    const first = !this.arrived;
    this.arrived = true;
    if (first || from === this.state.view || !this.root) return;
    window.scrollTo(0, 0);
    this.root.querySelector('main')?.focus({ preventScroll: true });
  }
  async loadAdmin({ signal } = {}, offset = 0, query = this.state.adminQuery) {
    const from = this.state.view;
    const request = this.adminRequest = (this.adminRequest || 0) + 1;
    this.setState({ view: 'admin', loading: true, error: '' });
    try {
      const result = await this.http.request('GET', '/admin_reservations', { signal, query: { limit: 20, offset, q: query } });
      // Ignore a slower, older search or page that resolves after a newer one.
      if (signal?.aborted || request !== this.adminRequest) return;
      this.setState({ authenticated: true, reservations: result.reservations, adminTotal: result.total,
        totalReservations: result.total_reservations, availableVehicles: result.available_vehicles,
        adminOffset: offset, adminQuery: query, loading: false, adminUpdated: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) });
      this.arrive(from);
    } catch (error) {
      if (signal?.aborted || request !== this.adminRequest) return;
      if (error.status === 401) { this.setState({ authenticated: false, reservations: [], loading: false, adminTotal: 0, totalReservations: 0, availableVehicles: 0 }); this.arrive(from); }
      else this.fail(error);
    }
  }
  async load({ signal } = {}, append = false) {
    const from = this.state.view;
    const offset = append ? this.state.records.length : 0;
    this.setState({ view: 'index', loading: true, error: '', record: null, confirmDelete: false });
    const result = await this.api.index({ signal, query: { limit: pageSize, offset } });
    if (signal?.aborted) return;
    const records = Array.isArray(result) ? result : result[config.resource];
    this.setState({ records: append ? [...this.state.records, ...records] : records, loading: false, more: records.length === pageSize });
    if (append) {
      // "Load more" disappears on the last page; keep keyboard focus in the list instead of dropping it.
      const active = document.activeElement;
      if ((!active || active === document.body) && records[0]) this.root.querySelector(`.records [data-key="${records[0].id}"] .record-title a`)?.focus();
    } else this.arrive(from);
    if (config.mode === 'shop') await this.refreshCart(signal);
  }
  async show({ params, signal }, view = 'detail') {
    const from = this.state.view;
    this.setState({ view, record: null, loading: true, error: '', notice: '', comments: [], confirmDelete: false, reservation: null, fieldErrors: {}, authenticated: false, reservations: [], adminTotal: 0, totalReservations: 0, availableVehicles: 0, adminQuery: '', adminOffset: 0, adminUpdated: '' });
    const result = await this.api.show({ id: params.id, signal });
    if (signal.aborted) return;
    this.setState({ record: result[config.singular] || result, comments: result.comments || [], loading: false, version: this.state.version + 1, commentMore: (result.comments || []).length === 25 });
    this.arrive(from);
  }
  // Returns true on success. Failed saves show a non-retry alert (Retry would reload the route and discard input),
  // bring it into view and put focus back where it was if disabling the form dropped it.
  async mutate(callback) {
    if (this.state.busy) return false;
    const focused = document.activeElement;
    this.setState({ busy: true, error: '', notice: '' });
    const signal = this.router.abort?.signal;
    let ok = true;
    try { await callback(signal); } catch (error) { ok = false; if (!signal?.aborted) this.fail(error, false); }
    finally { if (this.root) this.setState({ busy: false }); }
    if (!ok && this.root && !signal?.aborted) {
      this.root.querySelector('main > .alert')?.scrollIntoView({ block: 'nearest' });
      const active = document.activeElement;
      if (focused?.isConnected && (!active || active === document.body)) focused.focus({ preventScroll: true });
    }
    return ok;
  }
  async refreshCart(signal) {
    const cart = await this.http.request('GET', '/cart', { signal });
    if (!signal?.aborted) this.setState({ cart });
  }
  async loadCart({ signal }) { this.setState({ view: 'cart', loading: true, error: '' }); await this.refreshCart(signal); if (!signal.aborted) this.setState({ loading: false }); }
  async comments(signal, append = false) {
    const result = await this.http.request('GET', `/${config.resource}/${this.state.record.id}/comments`, { signal, query: { limit: 25, offset: append ? this.state.comments.length : 0 } });
    if (!signal?.aborted) this.setState({ comments: append ? [...this.state.comments, ...result] : result, commentMore: result.length === 25 });
  }
  actions = {
    skipToContent(event) { event.preventDefault(); this.root.querySelector('main')?.focus(); },
    explore() {
      const target = this.root.querySelector(config.mode === 'weather' ? '#location-search' : '#collection');
      target?.scrollIntoView({ behavior: reducedMotion() ? 'auto' : 'smooth' });
      target?.querySelector('h2, input')?.focus({ preventScroll: true });
    },
    async adminLogin(event, form) {
      const password = new FormData(form).get('password');
      form.reset();
      const ok = await this.mutate(async signal => {
        await this.http.request('POST', '/admin_sessions', { data: { password }, signal });
        await this.loadAdmin({ signal }, 0, '');
      });
      if (ok && this.state.authenticated) this.root.querySelector('.admin-heading h1')?.focus();
    },
    async adminLogout() {
      const ok = await this.mutate(async signal => {
        try { await this.http.request('DELETE', '/admin_sessions/current', { data: {}, signal }); }
        catch (error) { if (error.status !== 401) throw error; }
        if (!signal?.aborted) this.setState({ authenticated: false, reservations: [], adminTotal: 0, totalReservations: 0, availableVehicles: 0, adminQuery: '', adminOffset: 0 });
      });
      if (ok) this.root.querySelector('.admin-login-form h2')?.focus();
    },
    adminSearch(event, form) { return this.loadAdmin({ signal: this.router.abort.signal }, 0, new FormData(form).get('q').trim()); },
    adminClear() {
      const input = this.root.querySelector('.admin-search [name="q"]');
      if (input) { input.value = ''; input.focus(); }
      return this.loadAdmin({ signal: this.router.abort.signal }, 0, '');
    },
    adminRefresh() { return this.loadAdmin({ signal: this.router.abort.signal }, this.state.adminOffset); },
    // Pagination buttons use aria-disabled so focus stays on them at the first/last page.
    adminNext() { const s = this.state; if (s.loading || s.adminOffset + s.reservations.length >= s.adminTotal) return; return this.loadAdmin({ signal: this.router.abort.signal }, s.adminOffset + 20); },
    adminPrevious() { const s = this.state; if (s.loading || s.adminOffset === 0) return; return this.loadAdmin({ signal: this.router.abort.signal }, Math.max(0, s.adminOffset - 20)); },
    retry() { this.router.handleNavigation(); },
    // Guard double activation: the retained view does not re-render the disabled state while loading.
    more() { if (this.state.loading) return; return this.load({ signal: this.router.abort.signal }, true); },
    search(event, form) { const values = data(form); this.setState({ query: (values.q || '').trim(), filter: values.filter || '' }); },
    // The body-style segmented control applies as soon as a style is picked (Apply still submits the search text).
    filterChange(event, element) { const form = element.closest('form'); if (form) this.actions.search.call(this, event, form); },
    // "Reserve this car" in the summary jumps to the reservation panel and puts the cursor in the first field.
    toReserve() {
      const form = this.root.querySelector('form.reservation');
      form?.scrollIntoView({ behavior: reducedMotion() ? 'auto' : 'smooth', block: 'start' });
      form?.querySelector('input')?.focus({ preventScroll: true });
    },
    clearSearch() {
      const input = this.root.querySelector('form.search [name="q"]');
      if (input) { input.value = ''; input.focus(); }
      this.setState({ query: '', filter: '' });
    },
    save(event, form) {
      const values = data(form);
      return this.mutate(async signal => {
        const attributes = {};
        for (const field of config.fields) {
          if (field.name === 'image_url') continue;
          attributes[field.name] = field.type === 'checkbox' ? values[field.name] === 'on' : field.type === 'number' ? Number(values[field.name]) : values[field.name];
        }
        if (config.mode === 'shop') {
          attributes.price_cents = Math.round(Number(values.price) * 100);
          const file = form.querySelector('[name="image"]').files[0];
          attributes.image_url = this.state.record?.image_url || '';
          if (file) {
            if (file.size > 5_000_000) throw new Error('Choose an image smaller than 5 MB.');
            const encoded = await new Promise((resolve, reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read the image.')); reader.readAsDataURL(file); });
            const uploaded = await this.http.request('POST', '/uploads', { data: { data: encoded }, signal });
            attributes.image_url = uploaded.image_url;
          }
          if (!attributes.image_url) throw new Error('Choose a product image.');
        }
        const result = this.state.record ? await this.api.update({ id: this.state.record.id, data: attributes, signal }) : await this.api.create({ data: attributes, signal });
        if (!signal?.aborted) { const record = result[config.singular] || result; this.router.navigate(`/items/${record.id}`); }
      });
    },
    toggle(event, button) {
      const record = this.state.records.find(item => String(item.id) === button.dataset.id);
      return this.mutate(async signal => { await this.api.update({ id: record.id, data: { completed: !record.completed }, signal }); if (!signal?.aborted) this.setState({ records: this.state.records.map(item => item.id === record.id ? { ...item, completed: !item.completed } : item) }); });
    },
    move(event, form) { const values = data(form); return this.mutate(async signal => { await this.api.update({ id: values.id, data: { status: values.status }, signal }); await this.load({ signal }); }); },
    askDelete() { this.setState({ confirmDelete: true }); },
    cancelDelete() { this.setState({ confirmDelete: false }); },
    remove() { return this.mutate(async signal => { await this.api.delete({ id: this.state.record.id, signal }); if (!signal?.aborted) this.router.navigate('/'); }); },
    comment(event, form) { const values = data(form); return this.mutate(async signal => { await this.http.request('POST', `/${config.resource}/${this.state.record.id}/comments`, { data: values, signal }); await this.comments(signal); if (!signal?.aborted) this.setState({ version: this.state.version + 1 }); }); },
    editComment(event, form) { const values = data(form); return this.mutate(async signal => { await this.http.request('PATCH', `/${config.resource}/${this.state.record.id}/comments/${values.id}`, { data: { content: values.content, author: values.author }, signal }); await this.comments(signal); }); },
    deleteComment(event, button) { return this.mutate(async signal => { await this.http.request('DELETE', `/${config.resource}/${this.state.record.id}/comments/${button.dataset.id}`, { signal }); await this.comments(signal); }); },
    moreComments() { return this.comments(this.router.abort.signal, true); },
    weather(event, form) { const location = data(form).location.trim(); if (location) this.router.navigate(`/items/${encodeURIComponent(location)}`); },
    addToCart(event, button) { return this.mutate(async signal => { await this.http.request('POST', '/cart_items', { data: { product_id: Number(button.dataset.id), quantity: 1 }, signal }); await this.refreshCart(signal); if (!signal?.aborted) this.setState({ notice: 'Added to your bag.' }); }); },
    quantity(event, form) { const values = data(form); return this.mutate(async signal => { await this.http.request('PATCH', `/cart_items/${values.id}`, { data: { quantity: Number(values.quantity) }, signal }); await this.refreshCart(signal); }); },
    removeCart(event, button) { return this.mutate(async signal => { await this.http.request('DELETE', `/cart_items/${button.dataset.id}`, { signal }); await this.refreshCart(signal); }); },
    async reserve(event, form) {
      const values = data(form);
      this.setState({ fieldErrors: {} });
      const ok = await this.mutate(async signal => {
        try {
          const result = await this.http.request('POST', '/reservations', { data: { ...values, vehicle_id: this.state.record.id }, signal });
          if (!signal?.aborted) this.setState({ reservation: result.reservation, record: { ...this.state.record, availability: 'reserved' }, version: this.state.version + 1 });
        } catch (error) {
          // 409: someone else reserved it first, so replace the form with the reserved notice.
          if (error.status === 409) this.setState({ record: { ...this.state.record, availability: 'reserved' } });
          if (error.status === 422) this.setState({ fieldErrors: Object.fromEntries(Object.keys(error.data?.details || {}).filter(key => fieldMessages[key]).map(key => [key, fieldMessages[key]])) });
          throw error;
        }
      });
      if (ok) this.root.querySelector('.confirmation')?.focus();
      else {
        const invalid = Object.keys(this.state.fieldErrors)[0];
        if (invalid) form.querySelector(`[name="${invalid}"]`)?.focus();
        else if (!form.isConnected) this.root.querySelector('.reserved-note')?.focus();
      }
    },
  };
}
