import MkFrame from 'mkframe';

class Records extends MkFrame.API.Resource {}
const human = value => String(value ?? '').replaceAll('_', ' ');

// Transport and form behavior shared by the two operations samples.
export default class Operations extends MkFrame.Component {
  constructor(options, config, template, artwork) {
    super({ ...options, template, state: { view: 'dashboard', loading: true, busy: false, error: '', notice: '', records: [], total: 0, catalogs: {}, metrics: [], attention: [], activity: [], resource: '', record: null, action: '', actionRecord: '', query: '', filter: '', page: 0, epoch: 0, confirmDelete: false } });
    this.config = config;
    this.artwork = artwork;
    this.api = new Records({ baseURL: import.meta.env[`VITE_SAMPLE_APP${config.number}_API_BASE_URL`] || `/api/backend${config.number}` });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error);
    this.router.route('/', context => this.loadDashboard(context));
    this.router.route('/records/:resource', context => this.loadRecords(context));
    this.router.route('/records/:resource/new', context => this.editor(context));
    this.router.route('/records/:resource/:id/edit', context => this.editor(context));
    this.router.route('/records/:resource/:id', context => this.show(context));
    this.router.route('/actions/:action/:id', context => this.actionPage(context));
    this.router.route('/actions/:action', context => this.actionPage(context));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  resource(id = this.state.resource) { return this.config.resources.find(item => item.id === id); }
  async catalogs(signal) {
    const result = await this.api.request('GET', '/catalog', { signal });
    if (!signal?.aborted) this.setState({ catalogs: result.catalogs });
  }
  begin(view, values = {}) { this.setState({ view, loading: true, error: '', record: null, confirmDelete: false, ...values }); }
  async loadDashboard({ signal }) {
    this.begin('dashboard');
    const [result] = await Promise.all([this.api.request('GET', '/dashboard', { signal }), this.catalogs(signal)]);
    if (!signal.aborted) this.setState({ ...result, loading: false });
  }
  async loadRecords({ params, signal }, retain = false) {
    if (!this.resource(params.resource)) return this.setState({ view: 'missing', loading: false });
    this.begin('list', { resource: params.resource, ...(retain ? {} : { page: 0, query: '', filter: '' }) });
    const [result] = await Promise.all([this.api.request('GET', `/${params.resource}`, { signal, query: { q: this.state.query, status: this.state.filter, limit: 25, offset: this.state.page * 25 } }), this.catalogs(signal)]);
    if (!signal.aborted) this.setState({ records: result.records, total: result.total, loading: false });
  }
  async show({ params, signal }, view = 'detail') {
    if (!this.resource(params.resource)) return this.setState({ view: 'missing', loading: false });
    this.begin(view, { resource: params.resource });
    const [result] = await Promise.all([this.api.request('GET', `/${params.resource}/${params.id}`, { signal }), this.catalogs(signal)]);
    if (!signal.aborted) this.setState({ record: result.record, loading: false, epoch: this.state.epoch + 1 });
  }
  async editor(context) {
    if (!this.resource(context.params.resource) || this.resource(context.params.resource).readonly) return this.setState({ view: 'missing', loading: false });
    if (context.params.id) return this.show(context, 'editor');
    this.begin('editor', { resource: context.params.resource });
    await this.catalogs(context.signal);
    if (!context.signal.aborted) this.setState({ loading: false, epoch: this.state.epoch + 1 });
  }
  async actionPage({ params, signal }) {
    if (!this.config.actions.find(item => item.id === params.action)) return this.setState({ view: 'missing', loading: false });
    this.begin('action', { action: params.action, actionRecord: params.id || '' });
    await this.catalogs(signal);
    if (!signal.aborted) this.setState({ loading: false, epoch: this.state.epoch + 1 });
  }
  label(resource, id) {
    const record = (this.state.catalogs[resource] || []).find(item => item.id === Number(id));
    if (!record) return `#${id}`;
    let name = record.name || record.description || `#${record.id}`;
    if (resource === 'loans') name = `${this.label('copies', record.copy_id)} · ${this.label('members', record.member_id)}`;
    if (resource === 'operations') name = `${record.name} · ${this.label('work_orders', record.work_order_id)}`;
    if (resource === 'holds') name = `${this.label('titles', record.title_id)} · ${this.label('members', record.member_id)}`;
    if (resource === 'repairs' || resource === 'transfers') name = this.label('copies', record.copy_id);
    if (resource === 'reservations') name = `${this.label('work_orders', record.work_order_id)} · ${record.quantity} reserved`;
    return `${name}${record.status ? ` · ${human(record.status)}` : ''}`;
  }
  display(record, field) { return field.type === 'ref' ? this.label(field.resource, record[field.name]) : human(record[field.name]); }
  related() {
    if (!this.state.record) return [];
    return this.config.resources.flatMap(resource => resource.fields.filter(field => field.resource === this.state.resource).map(field => ({ id: `${resource.id}-${field.name}`, resource: resource.id, label: resource.label, records: (this.state.catalogs[resource.id] || []).filter(item => item[field.name] === this.state.record.id) }))).filter(group => group.records.length);
  }
  relevantActions() {
    const s = this.state;
    const available = this.config.actions.filter(action => action.fields[0]?.resource === s.resource);
    const statuses = { checkout: ['available'], return: ['active'], renew: ['active'], cancel_hold: ['waiting'], transfer: ['available'], receive_transfer: ['in_transit'], inspect: ['inspection'], complete_repair: ['open'], reserve: ['draft'], cancel_order: ['draft', 'reserved'], start_operation: ['pending'], finish_operation: ['running'], quality_check: ['quality', 'blocked'], ship: ['ready'] };
    return available.filter(action => !statuses[action.id] || statuses[action.id].includes(s.record?.status));
  }
  locals() {
    const resource = this.resource();
    const action = this.config.actions.find(item => item.id === this.state.action);
    const fields = this.state.view === 'action' ? action?.fields || [] : resource?.fields.filter(field => !field.protected) || [];
    const draft = this.state.record || Object.fromEntries(fields.map((field, index) => [field.name, this.state.view === 'action' && index === 0 ? this.state.actionRecord : field.default || '']));
    return { ...super.locals(), ...this.artwork, config: this.config, resource, action, fields, draft, human,
      resourceById: id => this.resource(id), label: (table, id) => this.label(table, id), display: (record, field) => this.display(record, field),
      options: field => this.state.catalogs[field.resource] || [], related: this.related(), relevantActions: this.relevantActions(),
      columns: resource?.fields.slice(0, 5) || [], states: [...new Set((this.state.catalogs[this.state.resource] || []).map(item => item.status).filter(Boolean))],
      orders: this.state.catalogs.work_orders || [], titles: (this.state.catalogs.titles || []).slice(0, 4),
      stageCount: status => (this.state.catalogs.work_orders || []).filter(item => item.status === status).length,
      stages: ['draft', 'reserved', 'in_progress', 'quality', 'blocked', 'ready', 'shipped'],
      today: new Date().toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric' }),
    };
  }
  fail(error) {
    if (error.name === 'AbortError') return;
    const details = Object.entries(error.data?.details || {}).map(([key, value]) => `${human(key)}: ${[].concat(value).join(', ')}`).join(' · ');
    this.setState({ error: [error.message, details].filter(Boolean).join(' — '), loading: false });
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    try { await callback(this.router.abort.signal); } catch (error) { this.fail(error); }
    finally { this.setState({ busy: false }); }
  }
  values(form, fields) {
    const values = Object.fromEntries(new FormData(form));
    return Object.fromEntries(fields.map(field => [field.name, ['integer', 'ref'].includes(field.type) ? Number(values[field.name]) : values[field.name] || '']));
  }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { this.router.handleNavigation(); },
    search(event, form) {
      const values = Object.fromEntries(new FormData(form));
      this.setState({ query: values.q || '', filter: values.status || '', page: 0 });
      return this.loadRecords({ params: { resource: this.state.resource }, signal: this.router.abort.signal }, true).catch(error => this.fail(error));
    },
    page(event, button) {
      this.setState({ page: this.state.page + Number(button.dataset.delta) });
      return this.loadRecords({ params: { resource: this.state.resource }, signal: this.router.abort.signal }, true).catch(error => this.fail(error));
    },
    save(event, form) {
      const fields = this.resource().fields.filter(field => !field.protected);
      const values = this.values(form, fields);
      return this.mutate(async signal => {
        const id = this.state.record?.id;
        if (id) values.version = this.state.record.version;
        const result = await this.api.request(id ? 'PATCH' : 'POST', `/${this.state.resource}${id ? `/${id}` : ''}`, { data: values, signal });
        if (!signal.aborted) { this.setState({ notice: 'Record saved.' }); this.router.navigate(`/records/${this.state.resource}/${result.id}`); }
      });
    },
    perform(event, form) {
      const action = this.config.actions.find(item => item.id === this.state.action);
      const values = this.values(form, action.fields);
      return this.mutate(async signal => {
        const result = await this.api.request('POST', '/actions', { data: { ...values, action: action.id }, signal });
        if (!signal.aborted) { this.setState({ notice: result.message }); this.router.navigate('/'); }
      });
    },
    askDelete() { this.setState({ confirmDelete: true }); },
    cancelDelete() { this.setState({ confirmDelete: false }); },
    remove() {
      return this.mutate(async signal => {
        await this.api.request('DELETE', `/${this.state.resource}/${this.state.record.id}`, { data: {}, signal });
        if (!signal.aborted) { this.setState({ notice: 'Record deleted.' }); this.router.navigate(`/records/${this.state.resource}`); }
      });
    },
  };
}
