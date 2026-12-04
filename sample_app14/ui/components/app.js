import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([p, url]) => [p.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
const ZONE = 'Europe/Zurich';
const weekdays = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const hm = n => `${String(Math.floor(n / 60)).padStart(2, '0')}:${String(n % 60).padStart(2, '0')}`;
const toMin = x => String(x || '').split(':').reduce((h, m) => Number(h) * 60 + Number(m));
const blank = () => ({ name: '', description: '', kind: 'meeting', capacity: 6, amenities: '', image_url: 'meeting', active: true, opening_hours: [1,2,3,4,5].map(weekday => ({ weekday, opens: 480, closes: 1200 })) });
const reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
// Wall-clock helpers: every venue time is shown in Europe/Zurich, whatever the browser's zone.
const zClock = new Intl.DateTimeFormat('en-GB', { timeZone: ZONE, hour: '2-digit', minute: '2-digit', hourCycle: 'h23' });
const zDay = new Intl.DateTimeFormat('en-CA', { timeZone: ZONE, year: 'numeric', month: '2-digit', day: '2-digit' });
const zMin = t => { const [h, m] = zClock.format(new Date(t)).split(':').map(Number); return h * 60 + m; };
const zDate = t => zDay.format(new Date(t));
const zone = date => new Intl.DateTimeFormat('en-GB', { timeZone: ZONE, timeZoneName: 'short' }).formatToParts(new Date(date + 'T12:00:00Z')).find(p => p.type === 'timeZoneName')?.value || '';
const shiftDate = (date, days) => { const d = new Date(date + 'T12:00:00Z'); d.setUTCDate(d.getUTCDate() + days); return d.toISOString().slice(0, 10); };
const KIND_LABEL = { free: 'Free', booked: 'Booked', maintenance: 'Maintenance', closed: 'Closed', past: 'Past' };
// Classify each quarter hour of `date` (opening, events and the API's own past/free flags), then merge runs.
const quarters = (av, from, to) => {
  if (!av) return [];
  const events = av.events.map(e => ({ kind: e.kind, a: zDate(e.starts_at) < av.date ? 0 : zMin(e.starts_at), b: zDate(e.ends_at) > av.date ? 1440 : zMin(e.ends_at) }));
  const slots = Object.fromEntries((av.slots || []).map(s => [s.id, s]));
  const out = [];
  for (let m = from; m < to; m += 15) {
    const hit = kind => events.some(e => e.kind === kind && e.a < m + 15 && e.b > m);
    const open = av.opening && m >= av.opening.opens && m + 15 <= av.opening.closes;
    const kind = hit('maintenance') ? 'maintenance' : hit('booked') ? 'booked' : !open ? 'closed' : slots[m] && !slots[m].available ? 'past' : 'free';
    out.push({ minute: m, time: hm(m), kind });
  }
  return out;
};
const segments = (av, from, to) => quarters(av, from, to).reduce((list, q) => {
  const last = list[list.length - 1];
  if (last && last.kind === q.kind) last.to = q.minute + 15; else list.push({ kind: q.kind, from: q.minute, to: q.minute + 15, label: KIND_LABEL[q.kind] });
  return list;
}, []);
const axisFor = list => {
  const opens = list.filter(Boolean).map(av => av.opening).filter(Boolean);
  const from = Math.min(480, ...opens.map(o => Math.floor(o.opens / 60) * 60));
  const to = Math.max(1200, ...opens.map(o => Math.ceil(o.closes / 60) * 60));
  return { from, to, hours: Array.from({ length: (to - from) / 60 + 1 }, (_, i) => from + i * 60) };
};

export default class App extends MkFrame.Component {
  constructor() {
    super({ template, state: { view: 'browse', loading: true, busy: false, user: null, error: '', canRetry: false, loadFailed: false, notice: '', resources: [], total: 0, offset: 0, catalog: { kinds: [], resources: [], today: '', timezone: ZONE }, filters: {}, resource: null, date: '', availability: null, boards: {}, bookings: [], blocks: [], draft: blank(), version: 0, registering: false, confirmed: null, pick: null, bookError: '', clash: null } });
    this.baseURL = import.meta.env.VITE_SAMPLE_APP14_API_BASE_URL || '/api/backend14'; this.api = new API({ baseURL: this.baseURL });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false, loadFailed: false, error: '' }) }); this.router.onError = e => this.fail(e, true);
    this.router.route('/', c => this.browse(c)); this.router.route('/resources/:id', c => this.detail(c)); this.router.route('/login', c => this.loginPage(c)); this.router.route('/bookings', c => this.myBookings(c)); this.router.route('/desk', c => this.desk(c)); this.router.route('/edit/:id', c => this.editor(c));
  }
  onMount() { this.router.start(); } onUnmount() { this.router.stop(); }
  locals() {
    const s = this.state;
    const nowDate = zDate(Date.now());
    return { ...super.locals(), art, weekdays, hm, toMin, zone, segments, quarters, axisFor, minuteOf: zMin,
      image: k => k?.startsWith('/uploads/') ? this.baseURL + k : art[k] || art.meeting,
      label: v => ({ meeting: 'Meeting room', podcast: 'Sound room', photo: 'Photo studio', equipment: 'Equipment' }[v] || v),
      dateLabel: d => new Date(d + 'T12:00:00Z').toLocaleDateString('en-GB', { timeZone: 'UTC', weekday: 'long', day: 'numeric', month: 'long' }),
      stamp: t => new Date(t).toLocaleString('en-GB', { timeZone: ZONE, weekday: 'short', day: 'numeric', month: 'short' }),
      clock: t => zClock.format(new Date(t)),
      zoneOf: t => zone(zDate(t)),
      canCancel: b => b.status === 'confirmed' && new Date(b.starts_at) > new Date(),
      nowClock: zClock.format(new Date()),
      // Minute of "now" on the given date in Zurich, or null when the date is not today.
      nowOn: date => date === nowDate ? zMin(Date.now()) : null,
      pos: (m, axis) => Math.max(0, Math.min(1, (m - axis.from) / (axis.to - axis.from))).toFixed(4),
      summary: segs => segs.filter(x => x.kind !== 'closed').map(x => x.label + ' ' + hm(x.from) + '–' + hm(x.to)).join('; ') || 'Closed all day',
      nextFree: segs => { const f = segs.find(x => x.kind === 'free'); return f ? 'Free from ' + hm(f.from) : segs.some(x => x.kind !== 'closed') ? 'No free time left' : 'Closed today'; },
      freeMinutes: segs => segs.filter(x => x.kind === 'free').reduce((n, x) => n + x.to - x.from, 0),
      duration: n => (n >= 60 ? Math.floor(n / 60) + ' h' : '') + (n % 60 ? ' ' + (n % 60) + ' min' : '') || '0 min',
      week: () => { const d = new Date(s.date + 'T12:00:00Z'); const monday = shiftDate(s.date, -((d.getUTCDay() + 6) % 7)); return Array.from({ length: 7 }, (_, i) => { const date = shiftDate(monday, i); const wd = new Date(date + 'T12:00:00Z').getUTCDay(); const h = s.resource?.opening_hours.find(x => x.weekday === wd); return { date, short: weekdays[wd].slice(0, 3), day: Number(date.slice(8)), long: weekdays[wd] + ' ' + new Date(date + 'T12:00:00Z').toLocaleDateString('en-GB', { timeZone: 'UTC', day: 'numeric', month: 'long' }), hours: h ? hm(h.opens) + '–' + hm(h.closes) : 'Closed', open: Boolean(h), today: date === s.catalog.today, selected: date === s.date, past: s.catalog.today && date < s.catalog.today }; }); },
      hoursFor: r => weekdays.map((day, wd) => { const h = r.opening_hours.find(x => x.weekday === wd); return { day, wd, text: h ? hm(h.opens) + '–' + hm(h.closes) : 'Closed', today: s.date && new Date(s.date + 'T12:00:00Z').getUTCDay() === wd }; }),
      pickFrom: () => s.pick?.start_time || hm(s.availability?.opening?.opens ?? 540),
      pickTo: () => s.pick?.end_time || hm(Math.min((s.availability?.opening?.opens ?? 540) + 60, s.availability?.opening?.closes ?? 1200)) };
  }
  request(method, path, data, signal) { return this.api.request(method, path, { data, signal }); }
  // canRetry: only route loads offer Retry; a failed save keeps the form and its typed values.
  fail(e, canRetry = false) {
    if (e.name === 'AbortError') return;
    if (e.status === 401) { this.setState({ view: 'login', user: null, loading: false, loadFailed: false, canRetry: false, error: e.message }); return; }
    if (e.status === 404 && canRetry) { this.setState({ view: 'missing', loading: false, loadFailed: false, error: '' }); return; }
    this.setState({ loading: false, error: e.message, canRetry, loadFailed: canRetry });
    if (!canRetry) this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest' });
  }
  async setup(view, signal) { this.setState({ view, loading: true, error: '', canRetry: false, loadFailed: false, notice: '', confirmed: null, pick: null, bookError: '', clash: null }); const [session, catalog] = await Promise.all([this.request('GET', '/sessions', undefined, signal), this.request('GET', '/catalog', undefined, signal)]); if (!signal.aborted) this.setState({ user: session.user, catalog }); return session.user; }
  allowed(user, admin = false) { if (!user) { this.setState({ view: 'login', loading: false }); return false; } if (admin && user.role !== 'admin') { this.setState({ view: 'missing', loading: false, error: 'The studio desk is for administrators.' }); return false; } return true; }
  async browse({ signal, query }) {
    await this.setup('browse', signal); const filters = Object.fromEntries(query);
    const result = await this.api.request('GET', '/resources', { signal, query: { ...filters, limit: 12 } });
    // Today's board: one availability call per listed resource; a failed row shows as unavailable, not as an error.
    const today = this.state.catalog.today;
    const days = await Promise.all(result.resources.map(r => this.api.request('GET', '/availability', { signal, query: { resource_id: r.id, date: today } }).catch(() => null)));
    if (!signal.aborted) this.setState({ ...result, boards: Object.fromEntries(result.resources.map((r, i) => [r.id, days[i]])), filters, offset: Number(filters.offset) || 0, loading: false });
  }
  async detail({ signal, params, query }) { await this.setup('detail', signal); const date = query.get('date') || this.state.catalog.today; const [result, availability] = await Promise.all([this.request('GET', '/resources/' + params.id, undefined, signal), this.api.request('GET', '/availability', { signal, query: { resource_id: params.id, date } })]); if (!signal.aborted) this.setState({ ...result, availability, date, version: this.state.version + 1, loading: false }); }
  async loginPage({ signal }) { await this.setup('login', signal); if (!signal.aborted) this.setState({ registering: false, loading: false }); }
  async myBookings({ signal, query }) { const user = await this.setup('bookings', signal); if (!this.allowed(user)) return; const filters = Object.fromEntries(query); const result = await this.api.request('GET', '/bookings', { signal, query: { ...filters, limit: 20 } }); if (!signal.aborted) this.setState({ ...result, filters, offset: Number(filters.offset) || 0, loading: false }); }
  async desk({ signal }) { const user = await this.setup('desk', signal); if (!this.allowed(user, true)) return; const result = await this.request('GET', '/blocks', undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }
  async editor({ signal, params }) { const user = await this.setup('editor', signal); if (!this.allowed(user, true)) return; const draft = params.id === 'new' ? blank() : this.state.catalog.resources.find(x => x.id === Number(params.id)); if (!draft) { this.setState({ view: 'missing', loading: false }); return; } if (!signal.aborted) this.setState({ draft, version: this.state.version + 1, loading: false }); }
  async mutate(fn) { if (this.state.busy) return; const signal = this.router.abort.signal; this.setState({ busy: true, error: '', notice: '' }); try { await fn(signal); } catch (e) { if (!signal.aborted) this.fail(e); } finally { if (this.root) this.setState({ busy: false }); } }
  draftFrom(form) { const fd = new FormData(form); const d = Object.fromEntries(fd); const opening_hours = weekdays.flatMap((_, weekday) => { if (!fd.has('day' + weekday)) return []; return [{ weekday, opens: toMin(fd.get('opens' + weekday)), closes: toMin(fd.get('closes' + weekday)) }]; }); return { ...this.state.draft, name: d.name, description: d.description, kind: d.kind, capacity: Number(d.capacity), amenities: d.amenities, active: fd.has('active'), image_url: d.image_url, opening_hours }; }
  pickOf(form) { const d = Object.fromEntries(new FormData(form)); return { start_time: d.start_time, end_time: d.end_time, purpose: d.purpose || '' }; }
  actions = {
    skip(e) { e.preventDefault(); this.root.querySelector('main').focus(); },
    explore() { this.root.querySelector('#spaces')?.scrollIntoView({ behavior: reduced() ? 'auto' : 'smooth' }); },
    retry() { this.router.handleNavigation(); },
    filter(e, form) { this.router.navigate('/?' + new URLSearchParams(new FormData(form))); }, bookingFilter(e, form) { this.router.navigate('/bookings?' + new URLSearchParams(new FormData(form))); },
    next() { const path = this.state.view === 'bookings' ? '/bookings' : '/'; this.router.navigate(path + '?' + new URLSearchParams({ ...this.state.filters, offset: this.state.offset + (path === '/' ? 12 : 20) })); },
    previous() { const path = this.state.view === 'bookings' ? '/bookings' : '/'; this.router.navigate(path + '?' + new URLSearchParams({ ...this.state.filters, offset: Math.max(0, this.state.offset - (path === '/' ? 12 : 20)) })); },
    changeDate(e, input) { if (input.value) this.router.navigate('/resources/' + this.state.resource.id + '?date=' + input.value); },
    day(e, button) { this.router.navigate('/resources/' + this.state.resource.id + '?date=' + shiftDate(this.state.date, Number(button.dataset.delta))); },
    chooseSlot(e, button) {
      const form = this.root.querySelector('form.book-form'); if (!form) return;
      const m = Number(button.dataset.minute);
      this.setState({ pick: { ...this.pickOf(form), start_time: hm(m), end_time: hm(Math.min(m + 60, this.state.availability.opening.closes)) }, bookError: '', clash: null });
      form.elements.start_time.value = this.state.pick.start_time; form.elements.end_time.value = this.state.pick.end_time;
      form.scrollIntoView({ behavior: reduced() ? 'auto' : 'smooth', block: 'nearest' }); form.elements.purpose.focus({ preventScroll: true });
    },
    pickTimes(e, input) { this.setState({ pick: this.pickOf(input.form), bookError: '', clash: null }); },
    book(e, form) {
      const data = { ...Object.fromEntries(new FormData(form)), resource_id: this.state.resource.id, date: this.state.date };
      const pick = this.pickOf(form);
      this.setState({ pick, bookError: '', clash: null });
      return this.mutate(async signal => {
        let result;
        try { result = await this.request('POST', '/resources/' + data.resource_id + '/bookings', data, signal); }
        catch (err) {
          if (err.name === 'AbortError' || signal.aborted || ![400, 409, 422].includes(err.status)) throw err;
          // Conflict or validation: keep the typed values, explain next to the form, and redraw the day so the clash is visible.
          let availability = this.state.availability;
          if (err.status === 409) availability = await this.api.request('GET', '/availability', { signal, query: { resource_id: data.resource_id, date: data.date } }).catch(() => availability);
          if (signal.aborted) return;
          this.setState({ availability, bookError: err.message, clash: err.status === 409 ? { from: toMin(pick.start_time), to: toMin(pick.end_time) } : null });
          this.root.querySelector('#book-error')?.focus({ preventScroll: true });
          this.root.querySelector('.book-form')?.scrollIntoView({ block: 'nearest' });
          return;
        }
        const availability = await this.api.request('GET', '/availability', { signal, query: { resource_id: data.resource_id, date: data.date } }).catch(() => this.state.availability);
        if (!signal.aborted) this.setState({ confirmed: result.booking, availability, pick: null, notice: 'Booked ' + zClock.format(new Date(result.booking.starts_at)) + '–' + zClock.format(new Date(result.booking.ends_at)) + ' Zurich time.' });
        this.root.querySelector('.confirmation')?.focus({ preventScroll: true });
      });
    },
    cancel(e, button) { return this.mutate(async signal => { await this.request('DELETE', '/bookings/' + button.dataset.id, {}, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    toggleRegister() { this.setState({ registering: !this.state.registering, error: '' }); },
    login(e, form) { const data = Object.fromEntries(new FormData(form)); form.elements.password.value = ''; return this.mutate(async signal => { const result = await this.request('POST', this.state.registering ? '/accounts' : '/sessions', data, signal); if (!signal.aborted) { this.setState({ user: result.user }); this.router.navigate('/bookings'); } }); },
    logout() { return this.mutate(async signal => { await this.request('DELETE', '/sessions/current', {}, signal); if (!signal.aborted) { this.setState({ view: 'browse', loading: true, user: null, bookings: [], blocks: [] }); this.router.navigate('/'); } }); },
    saveResource(e, form) { const draft = this.draftFrom(form); this.setState({ draft }); return this.mutate(async signal => { await this.request(draft.id ? 'PATCH' : 'POST', '/manage_resources' + (draft.id ? '/' + draft.id : ''), draft, signal); if (!signal.aborted) this.router.navigate('/desk'); }); },
    block(e, form) { const data = Object.fromEntries(new FormData(form)); data.resource_id = Number(data.resource_id); return this.mutate(async signal => { await this.request('POST', '/blocks', data, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    unblock(e, button) { return this.mutate(async signal => { await this.request('DELETE', '/blocks/' + button.dataset.id, {}, signal); if (!signal.aborted) this.router.handleNavigation(); }); },
    upload(e, input) { const file = input.files[0]; if (!file) return; const draft = this.draftFrom(input.form); return this.mutate(async signal => { if (file.size > 5_000_000) throw new Error('Choose an image under 5 MB.'); const data = await new Promise((resolve,reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read image')); reader.readAsDataURL(file); }); const result = await this.request('POST', '/uploads', { data }, signal); if (!signal.aborted) this.setState({ draft: { ...draft, image_url: result.image_url }, version: this.state.version + 1 }); }); }
  };
}
