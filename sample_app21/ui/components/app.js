import Operations from '../../../frontend/operations.js';
import config from '../config.json';
import template from '../templates/app.pug';
import hero from '../assets/workspace-hero.webp';
import detail from '../assets/workspace-detail.webp';

const human = value => String(value ?? '').replaceAll('_', ' ');
// Status chips always carry a glyph and the word, never colour alone.
const TONES = {
  draft: ['idle', '○'], pending: ['idle', '○'], cancelled: ['off', '⊘'], released: ['off', '⊘'],
  reserved: ['info', '◐'], in_progress: ['live', '▶'], running: ['live', '▶'],
  quality: ['gate', '◆'], blocked: ['stop', '✕'], fail: ['stop', '✕'],
  ready: ['go', '✓'], pass: ['go', '✓'], completed: ['done', '✓'], consumed: ['done', '✓'], shipped: ['done', '⇪'],
};
const ROUTE = [
  ['draft', 'Planned'], ['reserved', 'Materials reserved'], ['in_progress', 'In production'],
  ['quality', 'Quality gate'], ['ready', 'Cleared to ship'], ['shipped', 'Dispatched'],
];
const MIN_ZERO = ['lead_days', 'reorder_point', 'reserved'];

export default class App extends Operations {
  constructor(options = {}) {
    super(options, config, template, { hero, detail });
    this.state = { ...this.state, loadFailed: false, editId: '' };
    const shared = this.actions;
    this.actions = {
      ...shared,
      // Paging buttons stay enabled while the retained view is on screen; ignore repeat clicks.
      page(event, button) { if (this.state.loading || this.state.busy) return; return shared.page.call(this, event, button); },
      clearSearch() {
        const input = this.root.querySelector('input[name=q]');
        if (input) input.value = '';
        const select = this.root.querySelector('select[name=status]');
        if (select) select.value = '';
        this.setState({ query: '', filter: '', page: 0 });
        return this.loadRecords({ params: { resource: this.state.resource }, signal: this.router.abort.signal }, true).catch(error => this.fail(error));
      },
    };
  }

  // Each navigation starts clean: drop stale notices (unless a mutation just set one), failures and scroll position.
  begin(view, values = {}) {
    const notice = this.keepNotice ? this.state.notice : '';
    this.keepNotice = false;
    const moved = this.lastRoute !== undefined && this.lastRoute !== location.hash;
    this.lastRoute = location.hash;
    super.begin(view, { notice, loadFailed: false, editId: '', ...values });
    if (moved) window.scrollTo(0, 0);
  }

  async editor(context) {
    if (context.params.id) this.state.editId = context.params.id;
    await super.editor(context);
    if (context.params.id) this.setState({ editId: context.params.id });
  }

  // A failed load shows a failure panel (with Reload) instead of the previous route's data or a fake 404.
  // A failed save keeps the form and what was typed: no reload offered.
  fail(error) {
    if (error.name === 'AbortError') return;
    const loadFailed = this.state.loading;
    if (loadFailed && error.status === 404) return this.setState({ view: 'missing', loading: false, error: '' });
    super.fail(error);
    this.setState({ loadFailed });
    if (!loadFailed) this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest' });
  }

  async mutate(callback) {
    this.keepNotice = true;
    return super.mutate(callback);
  }

  locals() {
    const base = super.locals();
    const s = this.state;
    const catalogs = s.catalogs;
    const tone = value => (TONES[value] || ['idle', '•'])[0];
    const glyph = value => (TONES[value] || ['idle', '•'])[1];
    let traveller = null;
    if (s.view === 'detail' && s.resource === 'work_orders' && s.record) {
      const order = s.record;
      const at = order.status === 'blocked' ? 3 : ROUTE.findIndex(([id]) => id === order.status);
      const steps = ROUTE.map(([id, label], index) => ({
        id, label, index: index + 1,
        state: order.status === 'cancelled' ? 'off' : index < at || order.status === 'shipped' ? 'done' : index === at ? (order.status === 'blocked' ? 'stop' : 'now') : 'todo',
      }));
      const operations = (catalogs.operations || []).filter(item => item.work_order_id === order.id).sort((a, b) => a.position - b.position);
      const firstOpen = operations.find(item => item.status !== 'completed');
      const checks = (catalogs.quality_checks || []).filter(item => item.work_order_id === order.id).sort((a, b) => b.id - a.id);
      traveller = {
        steps, checks, cancelled: order.status === 'cancelled',
        operations: operations.map(item => ({
          ...item,
          station: this.label('workstations', item.workstation_id).replace(/ · [^·]+$/, ''),
          next: item.status === 'running' ? { id: 'finish_operation', label: 'Finish step' }
            : item === firstOpen && item.status === 'pending' && ['reserved', 'in_progress'].includes(order.status) ? { id: 'start_operation', label: 'Start step' } : null,
        })),
      };
    }
    const orders = (catalogs.work_orders || []).filter(item => !['shipped', 'cancelled'].includes(item.status)).slice(0, 8);
    return {
      ...base, human, tone, glyph, traveller, orders,
      chipField: field => ['status', 'result'].includes(field.name),
      ref: id => 'WO-' + String(id).padStart(3, '0'),
      pad: id => '#' + String(id).padStart(3, '0'),
      minFor: field => (MIN_ZERO.includes(field.name) ? '0' : '1'),
      stamp: value => String(value || '').replace('T', ' ').slice(0, 16),
      waitingEdit: s.view === 'editor' && s.editId && !s.record,
    };
  }
}
