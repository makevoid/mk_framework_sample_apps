import Workspace, { localDate, shiftDate, prettyDate } from '../../../frontend/workspace.js';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/tend-v2-hero.webp';
import paper from '../assets/tend-v2-paper.webp';
import icons from '../assets/tend-v2-icons.webp';
const monday = () => shiftDate(localDate(), -((new Date().getDay() + 6) % 7));
export default class App extends Workspace {
  constructor(options = {}) { super(options, config, template, { hero, paper, icons }, { week: monday(), checkins: [] }); }
  defaults() { return { weekly_goal: 3, cue: '' }; }
  async loadExtra(signal) {
    let checkins = [], batch;
    do {
      const result = await this.api.request('GET', '/checkins', { signal, query: { from: this.state.week, to: shiftDate(this.state.week, 6), limit: 100, offset: checkins.length } });
      batch = result.checkins; checkins.push(...batch);
    } while (batch.length === 100 && checkins.length <= 10000 && !signal?.aborted);
    if (!signal?.aborted) this.setState({ checkins });
  }
  locals() {
    const base = super.locals(), s = this.state;
    const rituals = s.records.filter(base.matches).filter(r => s.filter === 'paused' ? r.completed : !r.completed);
    const days = Array.from({ length: 7 }, (_, i) => { const day = shiftDate(s.week, i); return { id: day, label: ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i], date: day.slice(-2), future: day > localDate() }; });
    const count = record => s.checkins.filter(c => c.todo_id === record.id).length;
    return { ...base, rituals, days, count,
      weekLabel: `${prettyDate(s.week)} — ${prettyDate(shiftDate(s.week, 6))}`,
      isCurrentWeek: s.week === monday(),
      checkin: (record, day) => s.checkins.find(c => c.todo_id === record.id && c.day === day),
      growing: s.records.filter(r => !r.completed).length,
      goalsMet: s.records.filter(r => !r.completed && count(r) >= r.weekly_goal).length,
      weeklyCount: s.checkins.filter(c => s.records.some(r => r.id === c.todo_id && !r.completed)).length,
    };
  }
  actions = { ...this.actions,
    changeWeek(event, button) { return this.mutate(async signal => { this.setState({ week: shiftDate(this.state.week, Number(button.dataset.days)) }); await this.loadExtra(signal); }); },
    thisWeek() { return this.mutate(async signal => { this.setState({ week: monday() }); await this.loadExtra(signal); }); },
    checkIn(event, button) { return this.mutate(async signal => {
      const todo_id = Number(button.dataset.id), day = button.dataset.day;
      const existing = this.state.checkins.find(c => c.todo_id === todo_id && c.day === day);
      await this.api.request(existing ? 'DELETE' : 'POST', `/checkins${existing ? `/${existing.id}` : ''}`, { signal, ...(existing ? {} : { data: { todo_id, day } }) });
      await this.loadExtra(signal);
    }); },
  };
}
