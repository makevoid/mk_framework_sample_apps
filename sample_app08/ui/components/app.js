import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/hero.webp';
import footerArt from '../assets/footer.webp';
import brand from '../assets/brand.webp';
import sprites from '../assets/sprites.webp';
// Gather is shop-only (config.mode 'shop'). It no longer shares this file with apps 04/06.
const art = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const images = Object.fromEntries(Object.entries(art).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
class Records extends MkFrame.API.Resource { static path = `/${config.resource}`; }
class Requests extends MkFrame.API.Resource {}
const data = form => Object.fromEntries(new FormData(form));
const pageSize = 24;
const lowStock = 5;
const maxImage = 5_000_000;
const reduceMotion = () => typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches;
const searchText = record => [record.name, record.description, record.category].filter(Boolean).join(' ').toLowerCase();
const currency = new Intl.NumberFormat('en-CH', { style: 'currency', currency: 'CHF' });
const money = cents => currency.format(Number(cents || 0) / 100);
// Sprite sheet (1536×864): cup, vase, kraft bag, parcel. 420px square crops measured from the sheet.
const spriteCells = { cup: '1.792% 60.811%', vase: '34.946% 52.928%', bag: '65.860% 47.297%', parcel: '98.746% 55.180%' };
const sprite = name => `background-image:url(${sprites});background-size:365.714% 205.714%;background-position:${spriteCells[name] || spriteCells.parcel}`;
const categorySprite = category => ({ ceramics: 'cup', glass: 'vase' })[String(category).toLowerCase()] || 'parcel';
const sizeLabel = bytes => bytes >= 1_000_000 ? `${(bytes / 1_000_000).toFixed(1)} MB` : `${Math.max(1, Math.round(bytes / 1000))} KB`;

export default class App extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { records: [], record: null, cart: { items: [], quantity: 0, total_cents: 0 }, view: 'index', busy: false, loading: true, error: '', notice: '', more: false, query: '', filter: '', version: 0, confirmDelete: false, editing: false, retry: false, preview: null, live: null, bagBump: 0 } });
    this.baseURL = import.meta.env[`VITE_SAMPLE_APP${config.number}_API_BASE_URL`] || `/api/backend${config.number}`;
    this.api = new Records({ baseURL: this.baseURL });
    this.http = new Requests({ baseURL: this.baseURL });
    this.onError = error => this.fail(error);
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = this.onError;
    this.router.route('/', context => this.load(context));
    this.router.route('/new', () => { this.clearPreview(); this.setState({ view: 'editor', record: null, editing: false, loading: false, error: '', notice: '', live: null, version: this.state.version + 1 }); });
    this.router.route('/items/:id/edit', context => this.show(context, 'editor'));
    this.router.route('/cart', context => this.loadCart(context));
    this.router.route('/items/:id', context => this.show(context));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); this.clearPreview(); }
  locals() {
    const s = this.state;
    const query = s.query.trim().toLowerCase();
    const visible = s.records.filter(record => (!query || searchText(record).includes(query)) && (!s.filter || record.category === s.filter));
    const counts = s.records.reduce((all, record) => record.category ? { ...all, [record.category]: (all[record.category] || 0) + 1 } : all, {});
    const prices = s.records.map(record => Number(record.price_cents)).filter(Number.isFinite);
    const bag = Object.fromEntries((s.cart.items || []).map(item => [String(item.product?.id ?? item.product_id), item.quantity]));
    const live = s.live || {};
    const draft = s.record || {};
    const livePrice = live.price !== undefined ? Math.round(Number(live.price) * 100) : draft.price_cents;
    return { ...super.locals(), config, hero, footerArt, brand, visible, images, sprite, categorySprite, money,
      draft, title: record => record.name || 'Untitled',
      image: record => record?.image_url?.startsWith('/uploads/') ? `${this.baseURL}${record.image_url}` : images[record?.image_url] || hero,
      // Price as tag parts: "CHF" · "129" · "00". Visual only; the full amount is also given as text.
      tag: cents => {
        const parts = currency.formatToParts(Number(cents || 0) / 100);
        const pick = type => parts.filter(part => part.type === type).map(part => part.value).join('');
        return { cur: pick('currency'), whole: parts.filter(part => ['integer', 'group'].includes(part.type)).map(part => part.value).join(''), frac: pick('fraction'), text: money(cents) };
      },
      stock: record => {
        const n = Math.max(0, Number(record?.stock) || 0);
        if (!n) return { key: 'out', n, label: 'Sold out', detail: 'None on the shelf' };
        if (n <= lowStock) return { key: 'low', n, label: `Only ${n} left`, detail: 'running low' };
        return { key: 'in', n, label: 'In stock', detail: `${n} on the shelf` };
      },
      inBag: record => bag[String(record?.id)] || 0,
      itemNo: record => `Nº ${String(record?.id ?? '').padStart(3, '0')}`,
      filtering: Boolean(query || s.filter),
      categories: Object.keys(counts).sort().map(name => ({ name, count: counts[name] })),
      shelf: { products: s.records.length, categories: Object.keys(counts).length, inStock: s.records.filter(record => Number(record.stock) > 0).length, from: prices.length ? money(Math.min(...prices)) : '' },
      headline: (() => { const [first, ...rest] = config.headline.split(/(?<=\.)\s+/); return { first, rest: rest.join(' ') }; })(),
      fields: config.fields.filter(field => field.name !== 'image_url'),
      swing: s.bagBump ? (s.bagBump % 2 ? 'swing-a' : 'swing-b') : '',
      receiptDate: new Date().toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }),
      livePreview: { name: (live.name ?? draft.name) || 'Your product', category: (live.category ?? draft.category) || 'Category', price: Number.isFinite(livePrice) ? livePrice : 0, stock: live.stock !== undefined ? (live.stock === '' ? null : Number(live.stock)) : draft.stock ?? null, image: s.preview?.url || '' },
      sizeLabel, maxImage,
    };
  }
  // Route loads can be retried; a failed save keeps the form as typed and offers Dismiss instead.
  fail(error, retry = true) {
    if (error.name === 'AbortError') return;
    const details = Object.entries(error.data?.details || {}).map(([key, value]) => `${key}: ${[].concat(value).join(', ')}`).join(' · ');
    this.setState({ error: [error.message, details].filter(Boolean).join(' — '), loading: false, retry });
    this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest' });
  }
  clearPreview() { if (this.state.preview?.url) URL.revokeObjectURL(this.state.preview.url); this.state.preview = null; }
  async load({ signal } = {}, append = false) {
    this.setState({ view: 'index', loading: true, error: '', record: null, confirmDelete: false });
    const result = await this.api.index({ signal, query: { limit: pageSize, offset: append ? this.state.records.length : 0 } });
    if (signal?.aborted) return;
    const records = Array.isArray(result) ? result : result[config.resource];
    this.setState({ records: append ? [...this.state.records, ...records] : records, loading: false, more: records.length === pageSize });
    await this.refreshCart(signal);
  }
  async show({ params, signal }, view = 'detail') {
    if (view === 'editor') this.clearPreview();
    this.setState({ view, editing: view === 'editor', record: null, loading: true, error: '', notice: '', confirmDelete: false, live: null });
    const result = await this.api.show({ id: params.id, signal });
    if (signal.aborted) return;
    this.setState({ record: result[config.singular] || result, loading: false, version: this.state.version + 1 });
    await this.refreshCart(signal);
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    const signal = this.router.abort?.signal;
    try { await callback(signal); } catch (error) { if (!signal?.aborted) this.fail(error, false); }
    finally { if (this.root) this.setState({ busy: false }); }
  }
  async refreshCart(signal) {
    const cart = await this.http.request('GET', '/cart', { signal });
    if (!signal?.aborted) this.setState({ cart });
  }
  async loadCart({ signal }) { this.setState({ view: 'cart', loading: true, error: '', notice: '' }); await this.refreshCart(signal); if (!signal.aborted) this.setState({ loading: false }); }
  focusOn(selector) { this.root?.querySelector(selector)?.focus({ preventScroll: true }); }
  actions = {
    skipToContent(event) { event.preventDefault(); this.root.querySelector('main')?.focus(); },
    explore() {
      const target = this.root.querySelector('#collection h2');
      target?.scrollIntoView({ behavior: reduceMotion() ? 'auto' : 'smooth', block: 'start' });
      target?.focus({ preventScroll: true });
    },
    retry() { this.router.handleNavigation(); },
    dismiss() { this.setState({ error: '' }); },
    dismissNotice() { this.setState({ notice: '' }); },
    clearSearch() {
      const input = this.root.querySelector('input[name="q"]');
      if (input) { input.value = ''; input.focus(); }
      this.setState({ query: '', filter: '' });
    },
    more() { return this.load({ signal: this.router.abort.signal }, true); },
    search(event, form) { this.setState({ query: (data(form).q || '').trim() }); },
    category(event, button) { this.setState({ filter: button.dataset.category || '' }); },
    // Editor: live shelf-tag preview and a local preview of the chosen photo (the native input keeps the file).
    typeDraft(event, form) { this.setState({ live: data(form) }); },
    pickImage(event, input) {
      const file = input.files?.[0];
      this.clearPreview();
      this.setState({ preview: file ? { url: URL.createObjectURL(file), name: file.name, size: file.size, tooLarge: file.size > maxImage } : null });
    },
    save(event, form) {
      const values = data(form);
      return this.mutate(async signal => {
        const attributes = {};
        for (const field of config.fields) {
          if (field.name === 'image_url') continue;
          attributes[field.name] = field.type === 'number' ? Number(values[field.name]) : values[field.name];
        }
        attributes.price_cents = Math.round(Number(values.price) * 100);
        const file = form.querySelector('[name="image"]').files[0];
        attributes.image_url = this.state.record?.image_url || '';
        if (file) {
          if (file.size > maxImage) throw new Error('Choose an image smaller than 5 MB.');
          const encoded = await new Promise((resolve, reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read the image.')); reader.readAsDataURL(file); });
          const uploaded = await this.http.request('POST', '/uploads', { data: { data: encoded }, signal });
          attributes.image_url = uploaded.image_url;
        }
        if (!attributes.image_url) throw new Error('Choose a product image.');
        const result = this.state.record ? await this.api.update({ id: this.state.record.id, data: attributes, signal }) : await this.api.create({ data: attributes, signal });
        if (!signal?.aborted) { const record = result[config.singular] || result; this.router.navigate(`/items/${record.id}`); }
      });
    },
    askDelete() { this.setState({ confirmDelete: true }); },
    cancelDelete() { this.setState({ confirmDelete: false }); },
    remove() { return this.mutate(async signal => { await this.api.delete({ id: this.state.record.id, signal }); if (!signal?.aborted) this.router.navigate('/'); }); },
    // Signature moment: a successful add swings the header bag (bagBump alternates the keyframe class so it restarts).
    addToCart(event, button) {
      const product = [this.state.record, ...this.state.records].find(item => String(item?.id) === button.dataset.id);
      return this.mutate(async signal => {
        await this.http.request('POST', '/cart_items', { data: { product_id: Number(button.dataset.id), quantity: 1 }, signal });
        await this.refreshCart(signal);
        if (!signal?.aborted) this.setState({ notice: `Added ${product?.name || 'item'} to your bag.`, bagBump: this.state.bagBump + 1 });
      });
    },
    quantity(event, form) { const values = data(form); return this.mutate(async signal => { await this.http.request('PATCH', `/cart_items/${values.id}`, { data: { quantity: Number(values.quantity) }, signal }); await this.refreshCart(signal); if (!signal?.aborted) this.setState({ notice: 'Quantity updated.' }); }); },
    removeCart(event, button) { return this.mutate(async signal => { await this.http.request('DELETE', `/cart_items/${button.dataset.id}`, { signal }); await this.refreshCart(signal); if (!signal?.aborted) { this.setState({ notice: `Removed ${button.dataset.name || 'item'} from your bag.` }); this.focusOn('main h1'); } }); },
  };
}
