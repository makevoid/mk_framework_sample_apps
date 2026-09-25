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
export default class App extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { records: [], record: null, comments: [], cart: { items: [], quantity: 0, total_cents: 0 }, view: 'index', busy: false, loading: true, error: '', notice: '', more: false, query: '', filter: '', version: 0, confirmDelete: false, reservation: null, authenticated: false, reservations: [], adminTotal: 0, totalReservations: 0, availableVehicles: 0, adminQuery: '', adminOffset: 0, adminUpdated: '' } });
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
    const visible = s.records.filter(record => (!s.query || JSON.stringify(record).toLowerCase().includes(s.query.toLowerCase())) && (!s.filter || (config.mode === 'todo' ? String(record.completed) : config.mode === 'cars' ? record.body_style : record.category || record.status) === s.filter));
    return { ...super.locals(), config, hero, footerArt, brand, sprites, adminShowroom, adminIcons, visible, images, statuses: ['Todo', 'In Progress', 'Done'],
      draft: s.record || {}, title: record => record.name || record.title || record.location || 'Untitled',
      money: cents => new Intl.NumberFormat('en-CH', { style: 'currency', currency: 'CHF' }).format(Number(cents || 0) / 100),
      image: record => record.image_url?.startsWith('/uploads/') ? `${this.baseURL}${record.image_url}` : images[record.image_url] || (config.mode === 'blog' ? images[record.id % 2 ? 'journal-studio' : 'journal-light'] : null) || hero,
      date: value => value ? new Date(value).toLocaleString() : '',
      fields: config.fields || [], canCreate: !['weather', 'cars'].includes(config.mode),
      categories: [...new Set(s.records.map(record => record.category).filter(Boolean))],
    };
  }
  fail(error) {
    if (error.name === 'AbortError') return;
    const details = Object.entries(error.data?.details || {}).map(([key, value]) => `${key}: ${[].concat(value).join(', ')}`).join(' · ');
    this.setState({ error: [error.message, details].filter(Boolean).join(' — '), loading: false });
  }
  async loadAdmin({ signal } = {}, offset = 0, query = this.state.adminQuery) {
    this.setState({ view: 'admin', loading: true, error: '' });
    try {
      const result = await this.http.request('GET', '/admin_reservations', { signal, query: { limit: 20, offset, q: query } });
      if (signal?.aborted) return;
      this.setState({ authenticated: true, reservations: result.reservations, adminTotal: result.total,
        totalReservations: result.total_reservations, availableVehicles: result.available_vehicles,
        adminOffset: offset, adminQuery: query, loading: false, adminUpdated: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) });
    } catch (error) {
      if (signal?.aborted) return;
      if (error.status === 401) this.setState({ authenticated: false, reservations: [], loading: false, adminTotal: 0, totalReservations: 0, availableVehicles: 0 });
      else this.fail(error);
    }
  }
  async load({ signal } = {}, append = false) {
    this.setState({ view: 'index', loading: true, error: '', record: null, confirmDelete: false });
    const result = await this.api.index({ signal, query: { limit: pageSize, offset: append ? this.state.records.length : 0 } });
    if (signal?.aborted) return;
    const records = Array.isArray(result) ? result : result[config.resource];
    this.setState({ records: append ? [...this.state.records, ...records] : records, loading: false, more: records.length === pageSize });
    if (config.mode === 'shop') await this.refreshCart(signal);
  }
  async show({ params, signal }, view = 'detail') {
    this.setState({ view, record: null, loading: true, error: '', notice: '', comments: [], confirmDelete: false, reservation: null, authenticated: false, reservations: [], adminTotal: 0, totalReservations: 0, availableVehicles: 0, adminQuery: '', adminOffset: 0, adminUpdated: '' });
    const result = await this.api.show({ id: params.id, signal });
    if (signal.aborted) return;
    this.setState({ record: result[config.singular] || result, comments: result.comments || [], loading: false, version: this.state.version + 1, commentMore: (result.comments || []).length === 25 });
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    const signal = this.router.abort?.signal;
    try { await callback(signal); } catch (error) { if (!signal?.aborted) this.fail(error); }
    finally { if (this.root) this.setState({ busy: false }); }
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
    explore() { this.root.querySelector(config.mode === 'weather' ? '#location-search' : '#collection')?.scrollIntoView({ behavior: 'smooth' }); },
    adminLogin(event, form) {
      const password = new FormData(form).get('password');
      form.reset();
      return this.mutate(async signal => {
        await this.http.request('POST', '/admin_sessions', { data: { password }, signal });
        await this.loadAdmin({ signal }, 0, '');
      });
    },
    adminLogout() {
      return this.mutate(async signal => {
        try { await this.http.request('DELETE', '/admin_sessions/current', { data: {}, signal }); }
        catch (error) { if (error.status !== 401) throw error; }
        if (!signal?.aborted) this.setState({ authenticated: false, reservations: [], adminTotal: 0, totalReservations: 0, availableVehicles: 0, adminQuery: '', adminOffset: 0 });
      });
    },
    adminSearch(event, form) { return this.loadAdmin({ signal: this.router.abort.signal }, 0, new FormData(form).get('q').trim()); },
    adminClear() { return this.loadAdmin({ signal: this.router.abort.signal }, 0, ''); },
    adminRefresh() { return this.loadAdmin({ signal: this.router.abort.signal }, this.state.adminOffset); },
    adminNext() { return this.loadAdmin({ signal: this.router.abort.signal }, this.state.adminOffset + 20); },
    adminPrevious() { return this.loadAdmin({ signal: this.router.abort.signal }, Math.max(0, this.state.adminOffset - 20)); },
    retry() { this.router.handleNavigation(); },
    more() { return this.load({ signal: this.router.abort.signal }, true); },
    search(event, form) { const values = data(form); this.setState({ query: values.q, filter: values.filter || '' }); },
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
    reserve(event, form) { const values = data(form); return this.mutate(async signal => { const result = await this.http.request('POST', '/reservations', { data: { ...values, vehicle_id: this.state.record.id }, signal }); if (!signal?.aborted) this.setState({ reservation: result.reservation, record: { ...this.state.record, availability: 'reserved' }, version: this.state.version + 1 }); }); },
  };
}
