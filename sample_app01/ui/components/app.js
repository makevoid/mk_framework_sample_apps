import Workspace, { localDate, shiftDate } from '../../../frontend/workspace.js';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/daybook-v2-hero.webp';
import paper from '../assets/daybook-v2-paper.webp';
import icons from '../assets/daybook-v2-icons.webp';
// Sprite cells, left to right: rising sun, clock, notebook, crescent moon.
const DAYPART_ICONS = { Morning: 0, Afternoon: 1, Anytime: 2, Evening: 3 };
const DAYPART_HINTS = { Morning: 'Before noon', Afternoon: 'Midday to five', Evening: 'After five', Anytime: 'Whenever it fits' };
const clock = seconds => `${String(Math.floor(seconds / 60)).padStart(2, '0')}:${String(seconds % 60).padStart(2, '0')}`;
const dateText = (day, options) => new Date(`${day}T12:00:00`).toLocaleDateString('en-GB', options);
export default class App extends Workspace {
  constructor(options = {}) { super(options, config, template, { hero, paper, icons }, { selectedDay: localDate(), focusId: null, remaining: 1500, ticking: false }); }
  defaults() { return { scheduled_on: this.state.filter === 'inbox' ? '' : this.state.selectedDay, daypart: 'Anytime', minutes: 25 }; }
  onMount() { super.onMount(); this.clock = setInterval(() => this.tick(), 1000); }
  onUnmount() { clearInterval(this.clock); super.onUnmount(); }
  tick() {
    if (!this.deadline) return;
    const remaining = Math.max(0, Math.ceil((this.deadline - Date.now()) / 1000));
    if (!remaining) { this.deadline = null; this.setState({ remaining, ticking: false, notice: 'Focus session complete. Take a little breather.' }); return; }
    if (remaining === this.state.remaining) return;
    // A full render resets a controlled date field mid-edit, so only update the clock text then.
    const active = document.activeElement;
    if (active?.hasAttribute('data-controlled') && this.root.contains(active)) {
      this.state = { ...this.state, remaining };
      const timer = this.root.querySelector('.timer');
      if (timer) timer.textContent = clock(remaining);
      return;
    }
    this.setState({ remaining });
  }
  locals() {
    const base = super.locals(), s = this.state;
    const scheduled = s.records.filter(r => r.scheduled_on === s.selectedDay);
    const inbox = s.records.filter(r => !r.scheduled_on);
    const plans = (s.filter === 'inbox' ? inbox : scheduled).filter(base.matches);
    const minutes = scheduled.filter(r => !r.completed).reduce((sum, r) => sum + r.minutes, 0);
    const finished = scheduled.filter(r => r.completed).length;
    const focus = s.records.find(r => r.id === s.focusId);
    const total = Math.max((focus?.minutes || 25) * 60, s.remaining, 1);
    return { ...base, plans, inbox, scheduled, minutes, finished, focus,
      // Presentation-only values for the meter, focus ring, date stamp and detail facts.
      progress: scheduled.length ? Math.round(finished / scheduled.length * 100) : 0,
      elapsed: Math.round((1 - s.remaining / total) * 1000) / 10,
      stamp: { weekday: dateText(s.selectedDay, { weekday: 'long' }), rest: dateText(s.selectedDay, { day: 'numeric', month: 'long' }), day: dateText(s.selectedDay, { day: 'numeric' }), month: dateText(s.selectedDay, { month: 'short' }) },
      daypartIcon: name => DAYPART_ICONS[name] ?? 2,
      longDate: day => dateText(day, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }),
      loadFailed: Boolean(s.error) && !s.records.length,
      dayLabel: dateText(s.selectedDay, { weekday: 'long', day: 'numeric', month: 'long' }),
      days: Array.from({ length: 7 }, (_, index) => { const day = shiftDate(s.selectedDay, index - 3); return { id: day, number: day.slice(-2), label: dateText(day, { weekday: 'short' }), full: dateText(day, { weekday: 'long', day: 'numeric', month: 'long' }), isToday: day === base.today, isWeekend: [0, 6].includes(new Date(`${day}T12:00:00`).getDay()) }; }),
      groups: (s.filter === 'inbox' ? ['Anytime', 'Morning', 'Afternoon', 'Evening'] : ['Morning', 'Afternoon', 'Evening', 'Anytime']).map(name => ({ id: name, name, icon: DAYPART_ICONS[name], hint: DAYPART_HINTS[name], records: plans.filter(r => r.daypart === name) })),
      clockText: clock(s.remaining),
    };
  }
  actions = { ...this.actions,
    chooseDay(event, button) { this.setState({ selectedDay: button.dataset.day, filter: '' }); },
    dateChange(event, input) { if (input.value) this.setState({ selectedDay: input.value, filter: '' }); },
    today() { this.setState({ selectedDay: localDate(), filter: '' }); },
    schedule(event, button) { return this.mutate(signal => this.updateRecord(Number(button.dataset.id), { scheduled_on: this.state.selectedDay }, signal)); },
    focusOn(event, button) {
      const record = this.state.records.find(r => String(r.id) === button.dataset.id);
      this.deadline = null;
      this.setState({ focusId: record.id, remaining: record.minutes * 60, ticking: false });
      const card = this.root.querySelector('.focus-card');
      card?.querySelector('.timer-actions .button')?.focus({ preventScroll: true });
      card?.scrollIntoView({ behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth', block: 'center' });
    },
    timer() { if (this.state.ticking) { this.deadline = null; this.setState({ ticking: false }); } else { const remaining = this.state.remaining || (this.state.records.find(r => r.id === this.state.focusId)?.minutes || 25) * 60; this.deadline = Date.now() + remaining * 1000; this.setState({ ticking: true, remaining, notice: '' }); } },
    resetTimer() { this.deadline = null; this.setState({ ticking: false, remaining: (this.state.records.find(r => r.id === this.state.focusId)?.minutes || 25) * 60 }); },
  };
}
