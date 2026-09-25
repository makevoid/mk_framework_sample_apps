import MkFrame from 'mkframe';

class Records extends MkFrame.API.Resource {}
export const formValues = form => Object.fromEntries(new FormData(form));
export const localDate = (date = new Date()) => `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
export const shiftDate = (value, days) => { const date = new Date(`${value}T12:00:00`); date.setDate(date.getDate() + days); return localDate(date); };
export const prettyDate = value => value ? new Date(`${value}T12:00:00`).toLocaleDateString('en-GB', { day: 'numeric', month: 'short' }) : 'Unscheduled';

// Shared transport and editor behavior for the four independent workspaces.
// Domain state, calculations, interactions and templates stay in each sample.
export default class Workspace extends MkFrame.Component {
  constructor(options, config, template, artwork, initial = {}) {
    super({ ...options, template, state: { records: [], record: null, comments: [], view: 'index', loading: true, busy: false, error: '', notice: '', more: false, query: '', filter: '', version: 0, confirmDelete: false, ...initial } });
    this.config = config;
    this.artwork = artwork;
    this.baseURL = import.meta.env[`VITE_SAMPLE_APP${config.number}_API_BASE_URL`] || `/api/backend${config.number}`;
    this.api = new Records({ baseURL: this.baseURL });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.onError = error => this.fail(error);
    this.router.onError = this.onError;
    this.router.route('/', context => this.load(context));
    this.router.route('/new', () => this.setState({ view: 'editor', record: null, loading: false, error: '', notice: '', confirmDelete: false, version: this.state.version + 1 }));
    this.router.route('/items/:id/edit', context => this.show(context, 'editor'));
    this.router.route('/items/:id', context => this.show(context));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  locals() {
    return { ...super.locals(), ...this.artwork, config: this.config, fields: this.config.fields,
      draft: this.state.record || this.defaults(), prettyDate, today: localDate(),
      matches: record => !this.state.query || `${record.title} ${record.description || ''}`.toLowerCase().includes(this.state.query.toLowerCase()),
      iconStyle: index => `background-image:url(${this.artwork.icons});background-position:${index * 100 / 3}% center`,
    };
  }
  defaults() { return {}; }
  fail(error) {
    if (error.name === 'AbortError') return;
    const details = Object.entries(error.data?.details || {}).map(([key, value]) => `${key}: ${[].concat(value).join(', ')}`).join(' · ');
    this.setState({ error: [error.message, details].filter(Boolean).join(' — '), loading: false });
  }
  async load({ signal } = {}, append = false) {
    this.setState({ view: 'index', loading: true, error: '', record: null, confirmDelete: false });
    const result = await this.api.request('GET', `/${this.config.resource}`, { signal, query: { limit: 100, offset: append ? this.state.records.length : 0 } });
    if (signal?.aborted) return;
    const records = Array.isArray(result) ? result : result[this.config.resource];
    this.setState({ records: append ? [...this.state.records, ...records] : records, more: records.length === 100 });
    await this.loadExtra(signal);
    if (!signal?.aborted) this.setState({ loading: false });
  }
  async loadExtra() {}
  async show({ params, signal }, view = 'detail') {
    this.setState({ view, record: null, loading: true, error: '', notice: '', comments: [], confirmDelete: false });
    const result = await this.api.request('GET', `/${this.config.resource}/${params.id}`, { signal });
    if (!signal.aborted) this.setState({ record: result[this.config.singular] || result, comments: result.comments || [], commentMore: (result.comments || []).length === 25, loading: false, version: this.state.version + 1 });
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    const signal = this.router.abort?.signal;
    try { await callback(signal); } catch (error) { if (!signal?.aborted) this.fail(error); }
    finally { if (this.root) this.setState({ busy: false }); }
  }
  async updateRecord(id, attributes, signal) {
    const result = await this.api.request('PATCH', `/${this.config.resource}/${id}`, { data: attributes, signal });
    const record = result[this.config.singular] || result;
    if (!signal?.aborted) this.setState({ records: this.state.records.map(item => item.id === record.id ? record : item), record: this.state.record?.id === record.id ? record : this.state.record });
    return record;
  }
  async refreshComments(signal, append = false) {
    const result = await this.api.request('GET', `/cards/${this.state.record.id}/comments`, { signal, query: { limit: 25, offset: append ? this.state.comments.length : 0 } });
    if (!signal?.aborted) this.setState({ comments: append ? [...this.state.comments, ...result] : result, commentMore: result.length === 25 });
  }
  actions = {
    skipToContent(event) { event.preventDefault(); this.root.querySelector('main')?.focus(); },
    retry() { this.router.handleNavigation(); },
    more() { return this.load({ signal: this.router.abort.signal }, true); },
    search(event, form) { this.setState({ query: formValues(form).q || '' }); },
    filterRecords(event, button) { this.setState({ filter: button.dataset.filter || '' }); },
    save(event, form) {
      const values = formValues(form);
      return this.mutate(async signal => {
        const attributes = Object.fromEntries(this.config.fields.map(field => [field.name, field.type === 'checkbox' ? values[field.name] === 'on' : field.type === 'number' ? Number(values[field.name]) : values[field.name] || '']));
        const id = this.state.record?.id;
        const result = await this.api.request(id ? 'PATCH' : 'POST', `/${this.config.resource}${id ? `/${id}` : ''}`, { data: attributes, signal });
        if (!signal?.aborted) this.router.navigate(`/items/${(result[this.config.singular] || result).id}`);
      });
    },
    toggle(event, button) {
      const record = this.state.records.find(item => String(item.id) === button.dataset.id) || this.state.record;
      return this.mutate(signal => this.updateRecord(record.id, { completed: !record.completed }, signal));
    },
    askDelete() { this.setState({ confirmDelete: true }); },
    cancelDelete() { this.setState({ confirmDelete: false }); },
    remove() {
      return this.mutate(async signal => {
        await this.api.request('DELETE', `/${this.config.resource}/${this.state.record.id}`, { signal });
        if (!signal?.aborted) this.router.navigate('/');
      });
    },
    comment(event, form) { const values = formValues(form); return this.mutate(async signal => { await this.api.request('POST', `/cards/${this.state.record.id}/comments`, { data: values, signal }); await this.refreshComments(signal); if (!signal?.aborted) this.setState({ version: this.state.version + 1 }); }); },
    editComment(event, form) { const values = formValues(form); return this.mutate(async signal => { await this.api.request('PATCH', `/cards/${this.state.record.id}/comments/${values.id}`, { data: { author: values.author, content: values.content }, signal }); await this.refreshComments(signal); }); },
    deleteComment(event, button) { return this.mutate(async signal => { await this.api.request('DELETE', `/cards/${this.state.record.id}/comments/${button.dataset.id}`, { signal }); await this.refreshComments(signal); }); },
    moreComments() { return this.mutate(signal => this.refreshComments(signal, true)); },
  };
}
