import Workspace, { localDate, shiftDate, prettyDate } from '../../../frontend/workspace.js';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/tend-v2-hero.webp';
import paper from '../assets/tend-v2-paper.webp';
import icons from '../assets/tend-v2-icons.webp';
const monday = () => shiftDate(localDate(), -((new Date().getDay() + 6) % 7));
// The icon sheet is 2048×1024 with four painted tiles (seed, sprout, leaf, bloom) centred at
// x = 257, 768, 1278, 1789 and y = 506. Crop a 470px square from each so the tile fills the box.
const PLANT_X = [1.43, 33.81, 66.13, 98.51];
const plant = stage => `background-image:url(${icons});background-size:435.74% 217.87%;background-position:${PLANT_X[stage] ?? 0}% 49.01%`;
const stageNames = ['Seed', 'Sprout', 'Leafing', 'In bloom'];
export default class App extends Workspace {
  constructor(options = {}) { super(options, config, template, { hero, paper, icons }, { week: monday(), checkins: [], lastCheck: null, pulse: 0 }); }
  defaults() { return { weekly_goal: 3, cue: '' }; }
  // Fetch the whole week before swapping it in, so the label and counts never disagree.
  async loadExtra(signal, week = this.state.week) {
    let checkins = [], batch;
    do {
      const result = await this.api.request('GET', '/checkins', { signal, query: { from: week, to: shiftDate(week, 6), limit: 100, offset: checkins.length } });
      batch = result.checkins; checkins.push(...batch);
    } while (batch.length === 100 && checkins.length <= 10000 && !signal?.aborted);
    if (!signal?.aborted) this.setState({ week, checkins });
  }
  locals() {
    const base = super.locals(), s = this.state;
    const rituals = s.records.filter(base.matches).filter(r => s.filter === 'paused' ? r.completed : !r.completed);
    const days = Array.from({ length: 7 }, (_, i) => { const day = shiftDate(s.week, i); return { id: day, label: ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i], date: day.slice(-2), future: day > localDate() }; });
    const count = record => s.checkins.filter(c => c.todo_id === record.id).length;
    // Sprite cells: 0 seed, 1 sprout, 2 leaf, 3 flower. Any check-in sprouts; meeting the goal blooms.
    const stage = record => { const done = count(record), goal = Math.max(1, record.weekly_goal || 1); return done === 0 ? 0 : done >= goal ? 3 : Math.min(2, 1 + Math.floor(2 * done / goal)); };
    // The card already reads "After I …", so drop a typed-in prefix to avoid "After I After I".
    const cue = record => (record.cue || '').replace(/^\s*after i(?:\s*(?:…|\.{3})\s*|\s+|$)/i, '').trim();
    return { ...base, rituals, days, count, stage, cue, plant, stageNames,
      weekLabel: `${prettyDate(s.week)} — ${prettyDate(shiftDate(s.week, 6))}`,
      isCurrentWeek: s.week === monday(),
      checkin: (record, day) => s.checkins.find(c => c.todo_id === record.id && c.day === day),
      // Only the circle that was just filled (and its card) animate, never a whole re-render.
      justChecked: (record, day) => s.lastCheck?.id === record.id && s.lastCheck.day === day,
      tended: record => s.lastCheck?.id === record.id ? `tended-${s.pulse % 2}` : '',
      growing: s.records.filter(r => !r.completed).length,
      resting: s.records.filter(r => r.completed).length,
      goalsMet: s.records.filter(r => !r.completed && count(r) >= r.weekly_goal).length,
      weeklyCount: s.checkins.filter(c => s.records.some(r => r.id === c.todo_id && !r.completed)).length,
    };
  }
  actions = { ...this.actions,
    changeWeek(event, button) { return this.mutate(signal => this.loadExtra(signal, shiftDate(this.state.week, Number(button.dataset.days)))); },
    thisWeek() { return this.mutate(signal => this.loadExtra(signal, monday())); },
    checkIn(event, button) { return this.mutate(async signal => {
      const todo_id = Number(button.dataset.id), day = button.dataset.day;
      const existing = this.state.checkins.find(c => c.todo_id === todo_id && c.day === day);
      await this.api.request(existing ? 'DELETE' : 'POST', `/checkins${existing ? `/${existing.id}` : ''}`, { signal, ...(existing ? {} : { data: { todo_id, day } }) });
      if (!signal?.aborted) this.setState(existing ? { lastCheck: null } : { lastCheck: { id: todo_id, day }, pulse: this.state.pulse + 1 });
      await this.loadExtra(signal);
    }); },
  };
}
