import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/hero.webp';
import footerArt from '../assets/footer.webp';
import brand from '../assets/brand.webp';
const art = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const images = Object.fromEntries(Object.entries(art).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
// Fieldnotes is a journal only (config.mode 'blog'); it no longer shares this scaffold with apps 06 and 08.
class Records extends MkFrame.API.Resource { static path = `/${config.resource}`; }
class Requests extends MkFrame.API.Resource {}
const data = form => Object.fromEntries(new FormData(form));
const pageSize = 24;
const commentPage = 25;
const reduceMotion = () => typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches;
const searchText = record => [record.title, record.description].filter(Boolean).join(' ').toLowerCase();
const words = text => String(text || '').trim().split(/\s+/).filter(Boolean).length;
const stamp = record => Date.parse(record.created_at) || 0;
// Blank lines start a new paragraph; single line breaks stay inside a paragraph (white-space: pre-line).
const paragraphs = text => String(text || '').split(/\n\s*\n/).map(part => part.trim()).filter(Boolean);
// A pull quote repeats one sentence from the middle of a longer entry. It is decorative (aria-hidden).
const pullQuote = text => {
  const parts = paragraphs(text);
  if (parts.length < 2 || words(text) < 70) return '';
  // Prefer a sentence from the third paragraph on, so the quote doesn't sit right above its own source.
  const pick = list => list.join(' ').split(/(?<=[.!?…])\s+/).map(sentence => sentence.trim())
    .find(sentence => sentence.length >= 50 && sentence.length <= 180 && new Set(sentence.toLowerCase().split(/\s+/)).size > 6);
  return pick(parts.slice(2)) || pick(parts.slice(1)) || '';
};
const toneOf = name => [...String(name || 'Anonymous')].reduce((sum, char) => sum + char.charCodeAt(0), 0) % 4;
export default class App extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { records: [], record: null, comments: [], view: 'index', busy: false, loading: true, error: '', notice: '', more: false, query: '', version: 0, confirmDelete: false, commentMore: false, editing: false, retry: false, editingComment: null } });
    this.baseURL = import.meta.env[`VITE_SAMPLE_APP${config.number}_API_BASE_URL`] || `/api/backend${config.number}`;
    this.api = new Records({ baseURL: this.baseURL });
    this.http = new Requests({ baseURL: this.baseURL });
    this.onError = error => this.fail(error);
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = this.onError;
    this.router.route('/', context => this.load(context));
    this.router.route('/new', () => this.setState({ view: 'editor', record: null, editing: false, loading: false, error: '', notice: '', version: this.state.version + 1 }));
    this.router.route('/items/:id/edit', context => this.show(context, 'editor'));
    this.router.route('/items/:id', context => this.show(context));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  locals() {
    const s = this.state;
    const query = s.query.trim().toLowerCase();
    const visible = s.records.filter(record => !query || searchText(record).includes(query));
    // The newest loaded entry leads the contents page; while searching every match is listed equally.
    const lead = !query && visible.length ? visible.reduce((latest, record) => stamp(record) > stamp(latest) ? record : latest) : null;
    const entries = lead ? visible.filter(record => record !== lead) : visible;
    const now = new Date();
    return { ...super.locals(), config, hero, footerArt, brand, images, visible, lead, entries,
      draft: s.record || {}, title: record => record.title || 'Untitled',
      image: record => images[record.image_url] || images[record.id % 2 ? 'journal-studio' : 'journal-light'] || hero,
      date: value => value ? new Date(value).toLocaleString(undefined, { dateStyle: 'medium', timeStyle: 'short' }) : '',
      day: value => value ? new Date(value).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' }) : '',
      longDay: value => value ? new Date(value).toLocaleDateString(undefined, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }) : '',
      folio: value => String(value ?? '').padStart(2, '0'),
      readingTime: record => `${Math.max(1, Math.round(words(`${record.title} ${record.description}`) / 200))} min read`,
      paragraphs, pullQuote, tone: toneOf,
      initial: name => (String(name || '').trim()[0] || 'A').toUpperCase(),
      plural: (count, one, many) => `${count} ${count === 1 ? one : many}`,
      edition: now.toLocaleDateString(undefined, { month: 'long', year: 'numeric' }),
      filtering: Boolean(query), fields: config.fields || [],
    };
  }
  // Route loads can be retried; a failed save keeps the form as typed and offers Dismiss instead.
  fail(error, retry = true) {
    if (error.name === 'AbortError') return;
    const details = Object.entries(error.data?.details || {}).map(([key, value]) => `${key}: ${[].concat(value).join(', ')}`).join(' · ');
    this.setState({ error: [error.message, details].filter(Boolean).join(' — '), loading: false, retry });
    this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest' });
  }
  async load({ signal } = {}, append = false) {
    this.setState({ view: 'index', loading: true, error: '', record: null, confirmDelete: false });
    const result = await this.api.index({ signal, query: { limit: pageSize, offset: append ? this.state.records.length : 0 } });
    if (signal?.aborted) return;
    const records = Array.isArray(result) ? result : result[config.resource];
    this.setState({ records: append ? [...this.state.records, ...records] : records, loading: false, more: records.length === pageSize });
  }
  async show({ params, signal }, view = 'detail') {
    this.setState({ view, editing: view === 'editor', record: null, loading: true, error: '', notice: '', comments: [], confirmDelete: false, editingComment: null });
    const result = await this.api.show({ id: params.id, signal });
    if (signal.aborted) return;
    this.setState({ record: result[config.singular] || result, comments: result.comments || [], loading: false, version: this.state.version + 1, commentMore: (result.comments || []).length === commentPage });
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    const signal = this.router.abort?.signal;
    try { await callback(signal); } catch (error) { if (!signal?.aborted) this.fail(error, false); }
    finally { if (this.root) this.setState({ busy: false }); }
  }
  // A reload keeps every comment already shown (plus one), so a new comment past the first page still appears.
  async comments(signal, append = false) {
    const limit = append ? commentPage : Math.min(100, Math.max(commentPage, this.state.comments.length + 1));
    const result = await this.http.request('GET', `/${config.resource}/${this.state.record.id}/comments`, { signal, query: { limit, offset: append ? this.state.comments.length : 0 } });
    if (!signal?.aborted) this.setState({ comments: append ? [...this.state.comments, ...result] : result, commentMore: result.length === limit });
  }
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
    clearSearch() {
      const input = this.root.querySelector('input[name="q"]');
      if (input) { input.value = ''; input.focus(); }
      this.setState({ query: '' });
    },
    more() { return this.load({ signal: this.router.abort.signal }, true); },
    search(event, form) { this.setState({ query: (data(form).q || '').trim() }); },
    save(event, form) {
      const values = data(form);
      return this.mutate(async signal => {
        const attributes = {};
        for (const field of config.fields) attributes[field.name] = values[field.name];
        const result = this.state.record ? await this.api.update({ id: this.state.record.id, data: attributes, signal }) : await this.api.create({ data: attributes, signal });
        if (!signal?.aborted) { const record = result[config.singular] || result; this.router.navigate(`/items/${record.id}`); }
      });
    },
    askDelete() { this.setState({ confirmDelete: true }); },
    cancelDelete() { this.setState({ confirmDelete: false }); this.focusOn('[data-click="askDelete"]'); },
    remove() { return this.mutate(async signal => { await this.api.delete({ id: this.state.record.id, signal }); if (!signal?.aborted) this.router.navigate('/'); }); },
    comment(event, form) { const values = data(form); return this.mutate(async signal => { await this.http.request('POST', `/${config.resource}/${this.state.record.id}/comments`, { data: values, signal }); await this.comments(signal); if (!signal?.aborted) this.setState({ version: this.state.version + 1, notice: 'Comment added.' }); }); },
    openComment(event, button) {
      const id = Number(button.dataset.id);
      if (this.state.editingComment === id) return this.actions.closeComment.call(this, event, button);
      this.setState({ editingComment: id });
      this.focusOn(`#comment-edit-${id} textarea`);
    },
    closeComment(event, button) {
      const id = button.dataset.id;
      this.setState({ editingComment: null });
      this.focusOn(`[data-click="openComment"][data-id="${id}"]`);
    },
    editComment(event, form) {
      const values = data(form);
      return this.mutate(async signal => {
        await this.http.request('PATCH', `/${config.resource}/${this.state.record.id}/comments/${values.id}`, { data: { content: values.content, author: values.author }, signal });
        await this.comments(signal);
        if (!signal?.aborted) { this.setState({ notice: 'Comment saved.', editingComment: null }); this.focusOn(`[data-click="openComment"][data-id="${values.id}"]`); }
      });
    },
    deleteComment(event, button) { return this.mutate(async signal => { await this.http.request('DELETE', `/${config.resource}/${this.state.record.id}/comments/${button.dataset.id}`, { signal }); await this.comments(signal); if (!signal?.aborted) { this.setState({ notice: 'Comment deleted.', editingComment: null }); this.focusOn('#conversation'); } }); },
    moreComments() { return this.comments(this.router.abort.signal, true); },
  };
}
