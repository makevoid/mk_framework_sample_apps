import Workspace, { localDate } from '../../../frontend/workspace.js';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/current-v2-hero.webp';
import paper from '../assets/current-v2-paper.webp';
import icons from '../assets/current-v2-icons.webp';
const readiness = r => [r.brief_ready, r.proof_ready, r.approved].filter(Boolean).length;
const ready = r => readiness(r) === 3 && !r.blocker.trim();
export default class App extends Workspace {
  constructor(options = {}) { super(options, config, template, { hero, paper, icons }); }
  defaults() { return { status: 'Todo', deliverable: 'Design', due_on: '', blocker: '' }; }
  locals() {
    const base = super.locals(), s = this.state;
    const open = s.records.filter(r => r.status !== 'Done');
    const overdue = r => r.due_on && r.due_on < localDate() && r.status !== 'Done';
    const tickets = s.records.filter(base.matches).filter(r => s.filter === 'blocked' ? r.status !== 'Done' && r.blocker.trim() : s.filter === 'ready' ? r.status !== 'Done' && ready(r) : s.filter === 'overdue' ? overdue(r) : s.filter === 'delivered' ? r.status === 'Done' : r.status !== 'Done').sort((a, b) => (a.due_on || '9999').localeCompare(b.due_on || '9999') || a.id - b.id);
    return { ...base, tickets, readiness, ready, overdue, openCount: open.length,
      blockedCount: open.filter(r => r.blocker.trim()).length, readyCount: open.filter(ready).length,
      deliveredCount: s.records.filter(r => r.status === 'Done').length,
      checks: [{ id: 'brief_ready', label: 'Brief' }, { id: 'proof_ready', label: 'Proof' }, { id: 'approved', label: 'Approval' }],
    };
  }
  actions = { ...this.actions,
    readinessCheck(event, button) { const record = this.state.records.find(r => String(r.id) === button.dataset.id) || this.state.record; return this.mutate(signal => this.updateRecord(record.id, { [button.dataset.field]: !record[button.dataset.field] }, signal)); },
    deliver(event, button) { return this.mutate(async signal => { const result = await this.api.request('POST', `/deliveries`, { data: { card_id: Number(button.dataset.id) }, signal }); const record = result.card; if (!signal?.aborted) this.setState({ records: this.state.records.map(r => r.id === record.id ? record : r), record: this.state.record?.id === record.id ? record : this.state.record, notice: 'Delivered. A little room for the next thing.' }); }); },
    returnToQueue(event, button) { return this.mutate(signal => this.updateRecord(Number(button.dataset.id), { status: 'Todo' }, signal)); },
    startProduction(event, button) { return this.mutate(signal => this.updateRecord(Number(button.dataset.id), { status: 'In Progress' }, signal)); },
  };
}
