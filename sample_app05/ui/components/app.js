import Workspace, { localDate } from '../../../frontend/workspace.js';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/current-v2-hero.webp';
import paper from '../assets/current-v2-paper.webp';
import icons from '../assets/current-v2-icons.webp';
// The API treats a whitespace-only blocker as empty, so the UI does too.
const blocked = r => Boolean(r.blocker?.trim());
const readiness = r => [r.brief_ready, r.proof_ready, r.approved].filter(Boolean).length;
const ready = r => readiness(r) === 3 && !blocked(r);
const filterLabels = { blocked: 'Waiting on something', ready: 'Ready to go', overdue: 'Past due', delivered: 'Delivered archive' };
const longDate = value => value ? new Date(`${value}T12:00:00`).toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'long', year: 'numeric' }) : 'Unscheduled';
const COMMENT_PAGE = 25;
const DELIVERED = 'Delivered. A little room for the next thing.';
const pad = n => String(n).padStart(2, '0');
const jobNo = id => `CUR—${String(id).padStart(3, '0')}`;
// The icon sheet (2048×1024) has four ruled cells at x 19/523/1030/1536, y 211–792.
// Crop a 480px square from each cell centre: size = 2048/480, 1024/480; x = (cx/480 − .5)/(2048/480 − 1).
// 0 binder clip (brief) · 1 ink roller (on press) · 2 rubber stamp (approval) · 3 folded proof (proof)
const ICON_X = [1.626, 33.865, 66.167, 98.406];
const iconCrop = n => `background-image:url(${icons});background-size:426.667% 213.333%;background-position:${ICON_X[n]}% 48.07%`;
// The delivery date is the hero datum on every ticket: a dated tab plus a relative label and a tone.
const dueInfo = (r, today) => {
  if (!r.due_on) return { tone: 'none', day: '––', mon: 'No date', rel: 'Unscheduled' };
  const date = new Date(`${r.due_on}T12:00:00`);
  const diff = Math.round((date - new Date(`${today}T12:00:00`)) / 864e5);
  const day = pad(date.getDate()), mon = date.toLocaleDateString('en-GB', { month: 'short' });
  if (r.status === 'Done') return { tone: 'done', day, mon, rel: 'Delivered' };
  if (diff < 0) return { tone: 'late', day, mon, rel: `${-diff} day${diff === -1 ? '' : 's'} late` };
  if (diff === 0) return { tone: 'today', day, mon, rel: 'Due today' };
  if (diff <= 3) return { tone: 'soon', day, mon, rel: diff === 1 ? 'Tomorrow' : `In ${diff} days` };
  return { tone: 'later', day, mon, rel: `In ${diff} days` };
};
const lanePlan = [
  { id: 'queue', title: 'Queued', kicker: 'Briefing · not started', icon: 0, test: r => r.status === 'Todo' && !ready(r), empty: 'Nothing waiting to start.' },
  { id: 'press', title: 'On press', kicker: 'In production', icon: 1, test: r => r.status !== 'Todo' && r.status !== 'Done' && !ready(r), empty: 'Nothing in production.' },
  { id: 'ready', title: 'Ready to go', kicker: 'All checks clear', icon: 2, test: r => r.status !== 'Done' && ready(r), empty: 'Nothing cleared to deliver yet.' },
];
const laneNames = { Todo: 'Queued', 'In Progress': 'On press', Done: 'Delivered' };
const noteDate = value => value ? new Date(value).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) : '';
export default class App extends Workspace {
  constructor(options = {}) { super(options, config, template, { hero, paper, icons }, { commentNotice: '', stampId: null }); }
  defaults() { return { status: 'Todo', deliverable: 'Design', due_on: '', blocker: '' }; }
  fail(error) {
    super.fail(error);
    // Save errors render at the top of main, which is off-screen on mobile.
    if (error.name !== 'AbortError') this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest' });
  }
  // Note confirmations live beside the notes, so they belong to one card only.
  show(context, view) { if (this.state.commentNotice || this.state.stampId) this.setState({ commentNotice: '', stampId: null }); return super.show(context, view); }
  locals() {
    const base = super.locals(), s = this.state, query = s.query.toLowerCase();
    // Tickets show discipline and blocker on the card, so search those too.
    const matches = r => !query || `${r.title} ${r.description || ''} ${r.deliverable || ''} ${r.blocker || ''}`.toLowerCase().includes(query);
    const open = s.records.filter(r => r.status !== 'Done');
    const overdue = r => r.due_on && r.due_on < localDate() && r.status !== 'Done';
    const tickets = s.records.filter(matches).filter(r => s.filter === 'blocked' ? r.status !== 'Done' && blocked(r) : s.filter === 'ready' ? r.status !== 'Done' && ready(r) : s.filter === 'overdue' ? overdue(r) : s.filter === 'delivered' ? r.status === 'Done' : r.status !== 'Done').sort((a, b) => (a.due_on || '9999').localeCompare(b.due_on || '9999') || a.id - b.id);
    const today = base.today, due = r => dueInfo(r, today);
    const lanes = s.filter === 'delivered'
      ? [{ id: 'done', title: 'Out the door', kicker: 'Delivered archive', icon: 3, items: tickets, empty: '' }]
      : lanePlan.map(lane => ({ ...lane, items: tickets.filter(lane.test) })).filter(lane => !s.filter || lane.items.length);
    const nextUp = open.filter(r => r.due_on).sort((a, b) => a.due_on.localeCompare(b.due_on) || a.id - b.id)[0];
    const laneOf = r => r.status === 'Done' ? 'Delivered' : ready(r) ? 'Ready to go' : laneNames[r.status] || r.status;
    return { ...base, matches, tickets, readiness, ready, blocked, overdue, longDate, openCount: open.length,
      lanes, due, nextUp, laneOf, pad, jobNo, noteDate, iconStyle: iconCrop, icon: iconCrop,
      disc: name => 'disc-' + String(name || 'design').toLowerCase(),
      initial: name => (name || '').trim().charAt(0).toUpperCase() || '·',
      deliveredNotice: s.notice === DELIVERED,
      overdueCount: open.filter(overdue).length,
      todayLabel: new Date(`${today}T12:00:00`).toLocaleDateString('en-GB', { weekday: 'short', day: '2-digit', month: 'short', year: 'numeric' }).replace(',', '').toUpperCase(),
      loadFailed: Boolean(s.error) && !s.records.length,
      filterLabel: filterLabels[s.filter] || 'All open jobs',
      blockedCount: open.filter(blocked).length, readyCount: open.filter(ready).length,
      deliveredCount: s.records.filter(r => r.status === 'Done').length,
      checks: [{ id: 'brief_ready', label: 'Brief', icon: 0 }, { id: 'proof_ready', label: 'Proof', icon: 3 }, { id: 'approved', label: 'Approval', icon: 2 }],
    };
  }
  // Keep the notes the reader has already loaded (and the one just added) after a write,
  // instead of resetting to the first page. The API caps limit at 100.
  async refreshComments(signal, append = false) {
    const limit = append ? COMMENT_PAGE : Math.min(100, Math.max(COMMENT_PAGE, this.state.comments.length + 1));
    const result = await this.api.request('GET', `/cards/${this.state.record.id}/comments`, { signal, query: { limit, offset: append ? this.state.comments.length : 0 } });
    if (!signal?.aborted) this.setState({ comments: append ? [...this.state.comments, ...result] : result, commentMore: result.length === limit });
  }
  actions = { ...this.actions,
    readinessCheck(event, button) { const record = this.state.records.find(r => String(r.id) === button.dataset.id) || this.state.record; return this.mutate(signal => this.updateRecord(record.id, { [button.dataset.field]: !record[button.dataset.field] }, signal)); },
    deliver(event, button) { return this.mutate(async signal => { const result = await this.api.request('POST', `/deliveries`, { data: { card_id: Number(button.dataset.id) }, signal }); const record = result.card; if (!signal?.aborted) this.setState({ records: this.state.records.map(r => r.id === record.id ? record : r), record: this.state.record?.id === record.id ? record : this.state.record, notice: DELIVERED, stampId: record.id }); }); },
    returnToQueue(event, button) { return this.mutate(signal => this.updateRecord(Number(button.dataset.id), { status: 'Todo' }, signal)); },
    startProduction(event, button) { return this.mutate(signal => this.updateRecord(Number(button.dataset.id), { status: 'In Progress' }, signal)); },
    clearSearch() {
      // The search field is uncontrolled, so reset its live value before rendering.
      const input = this.root.querySelector('.search input[name=q]');
      if (input) { input.value = ''; input.focus(); }
      this.setState({ query: '' });
    },
    comment(event, form) {
      const values = Object.fromEntries(new FormData(form));
      return this.mutate(async signal => {
        this.setState({ commentNotice: '' });
        await this.api.request('POST', `/cards/${this.state.record.id}/comments`, { data: values, signal });
        await this.refreshComments(signal);
        if (!signal?.aborted) this.setState({ version: this.state.version + 1, commentNotice: 'Note added to the paper trail.' });
      });
    },
    editComment(event, form) {
      const values = Object.fromEntries(new FormData(form));
      return this.mutate(async signal => {
        this.setState({ commentNotice: '' });
        await this.api.request('PATCH', `/cards/${this.state.record.id}/comments/${values.id}`, { data: { author: values.author, content: values.content }, signal });
        await this.refreshComments(signal);
        if (!signal?.aborted) this.setState({ commentNotice: 'Note saved.' });
      });
    },
    deleteComment(event, button) {
      return this.mutate(async signal => {
        this.setState({ commentNotice: '' });
        await this.api.request('DELETE', `/cards/${this.state.record.id}/comments/${button.dataset.id}`, { signal });
        await this.refreshComments(signal);
        if (!signal?.aborted) this.setState({ commentNotice: 'Note removed.' });
      });
    },
  };
}
