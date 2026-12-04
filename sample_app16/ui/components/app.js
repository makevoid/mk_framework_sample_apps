import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([p, url]) => [p.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
const eventDraft = () => ({ title: '', description: '', venue: '', image_url: 'code', status: 'draft', tags: [], speakers: [] });
const sessionDraft = () => ({ title: '', agenda: '', starts_at: '', ends_at: '', capacity: 12, speaker_id: '' });
const reducedMotion = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
const UTC = { timeZone: 'UTC' };
// Path part of the current hash route, without the query.
const routePath = () => location.hash.slice(1).split('?')[0] || '/';
export default class App extends MkFrame.Component {
  constructor() {
    super({ template, state: { view: 'browse', loading: true, loadFailed: false, notFound: false, busy: false, user: null, error: '', canRetry: false, notice: '', events: [], total: 0, filters: {}, tags: [], event: null, registrations: [], attendees: [], report: {}, draft: eventDraft(), sessionDraft: sessionDraft(), version: 0, registering: false, lastCheck: null } });
    this.baseURL = import.meta.env.VITE_SAMPLE_APP16_API_BASE_URL || '/api/backend16'; this.api = new API({ baseURL: this.baseURL });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false, loadFailed: false, notFound: false, error: '' }) }); this.router.onError = e => this.fail(e, true);
    this.router.route('/', c => this.browse(c)); this.router.route('/events/:id', c => this.detail(c)); this.router.route('/login', c => this.loginPage(c)); this.router.route('/registrations', c => this.registrations(c)); this.router.route('/organizer', c => this.organizer(c)); this.router.route('/edit/:id', c => this.editor(c)); this.router.route('/attendees/:id', c => this.attendees(c));
    // Reset scroll and focus on a real page change (not on query-only filter/paging changes or re-runs).
    this.lastPath = routePath();
    this.onHash = () => { const path = routePath(); if (path === this.lastPath) return; this.lastPath = path; scrollTo(0, 0); this.root?.querySelector('main')?.focus({ preventScroll: true }); };
  }
  onMount() { addEventListener('hashchange', this.onHash); this.router.start(); } onUnmount() { removeEventListener('hashchange', this.onHash); this.router.stop(); }
  // Re-dispatch the route even when the hash is already current (navigate() would skip onError there).
  go(path) { if (location.hash === '#' + path) return this.router.handleNavigation(); this.router.navigate(path); }
  locals() {
    const { events, filters } = this.state;
    const today = new Date().toISOString().slice(0, 10);
    const days = Array.from({ length: 14 }, (_, i) => { const date = new Date(); date.setUTCDate(date.getUTCDate() + i); const key = date.toISOString().slice(0, 10); return { id: key, number: date.getUTCDate(), today: key === today, label: date.toLocaleDateString('en-GB', { weekday: 'short', ...UTC }), long: date.toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long', ...UTC }), active: events.some(e => (e.workshops || []).some(w => w.starts_at.slice(0, 10) === key)) }; });
    const upcoming = w => new Date(w.starts_at) > new Date();
    // Places across an event's upcoming sessions: taken / capacity, for the listing meter.
    const places = e => { const ws = (e.workshops || []).filter(upcoming); const capacity = ws.reduce((s, w) => s + w.capacity, 0); const taken = ws.reduce((s, w) => s + Math.min(w.confirmed, w.capacity), 0); return { capacity, taken, left: capacity - taken, waiting: ws.reduce((s, w) => s + w.waitlisted, 0), sessions: ws.length }; };
    const filtered = Boolean(filters.q || filters.tag || filters.date);
    return { ...super.locals(), art, days, places, filtered, upcoming,
      image: k => k?.startsWith('/uploads/') ? this.baseURL + k : art[k] || art.code,
      label: s => s ? s.replace(/^./, c => c.toUpperCase()) : '',
      date: s => s ? new Date(s).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', ...UTC }) : 'Unscheduled',
      day: s => s ? new Date(s).getUTCDate() : '–', month: s => s ? new Date(s).toLocaleDateString('en-GB', { month: 'short', ...UTC }) : '',
      weekday: s => s ? new Date(s).toLocaleDateString('en-GB', { weekday: 'short', ...UTC }) : '',
      longDate: s => s ? new Date(s).toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long', ...UTC }) : 'Unscheduled',
      time: s => s ? new Date(s).toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit', ...UTC }) : '',
      prettyDay: key => new Date(key + 'T00:00:00Z').toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long', ...UTC }),
      // Meter ratio (0–1) and segment count (one per seat up to 40).
      ratio: (v, max) => max ? Math.min(1, Math.round(v / max * 1000) / 1000) : 0, segments: n => Math.max(1, Math.min(n, 40)),
      calendar: id => this.baseURL + '/calendar/' + id + '.ics', management: this.state.user && ['organizer', 'admin'].includes(this.state.user.role),
      myRegistration: id => this.state.registrations.find(r => r.workshop_id === id && r.status !== 'cancelled'),
      canCancel: r => r.status !== 'cancelled' && !r.checked_in_at && new Date(r.starts_at) > new Date(),
      canCheckin: r => r.status === 'confirmed' && Date.now() >= new Date(r.starts_at).getTime() - 86400000 && Date.now() <= new Date(r.ends_at).getTime() };
  }
  request(method, path, data, signal) { return this.api.request(method, path, { data, signal }); }
  // canRetry: only load errors offer "Try again" (re-running the route would discard typed form data after a failed save).
  fail(e, canRetry = false) {
    if (e.name === 'AbortError') return;
    if (e.status === 401) { this.next = routePath(); this.setState({ view: 'login', user: null, loading: false, loadFailed: false, error: e.message, canRetry: false }); return; }
    this.setState({ loading: false, error: e.message, canRetry, ...(canRetry ? { loadFailed: true, notFound: e.status === 404 } : {}) });
    if (!canRetry) this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest', behavior: reducedMotion() ? 'auto' : 'smooth' });
  }
  async setup(view, signal) { this.setState({ view, loading: true, loadFailed: false, notFound: false, error: '', canRetry: false, notice: this.flash || '', lastCheck: null, event: null, events: [], registrations: [], attendees: [] }); this.flash = ''; const [session, catalog] = await Promise.all([this.request('GET', '/sessions', undefined, signal), this.request('GET', '/catalog', undefined, signal)]); if (!signal.aborted) this.setState({ user: session.user, tags: catalog.tags }); return session.user; }
  allowed(user) { if (user) return true; this.next = routePath(); this.setState({ view: 'login', loading: false }); return false; }
  async browse({ signal, query }) { await this.setup('browse', signal); const filters = Object.fromEntries(query); const result = await this.api.request('GET', '/events', { signal, query: { ...filters, limit: 12 } }); if (!signal.aborted) this.setState({ ...result, filters, loading: false }); }
  async detail({ signal, params }) { const user = await this.setup('detail', signal); const [result, own] = await Promise.all([this.request('GET', '/events/' + params.id, undefined, signal), user ? this.request('GET', '/registrations', undefined, signal) : Promise.resolve({ registrations: [] })]); if (!signal.aborted) this.setState({ ...result, ...own, loading: false }); }
  async loginPage({ signal }) { await this.setup('login', signal); if (!signal.aborted) this.setState({ registering: false, loading: false }); }
  async registrations({ signal }) { if (!this.allowed(await this.setup('registrations', signal))) return; const result = await this.request('GET', '/registrations', undefined, signal); if (!signal.aborted) this.setState({ ...result, loading: false }); }
  async organizer({ signal, query }) { if (!this.allowed(await this.setup('organizer', signal))) return; const result = await this.api.request('GET', '/manage_events', { signal, query: { ...Object.fromEntries(query), limit: 12 } }); if (!signal.aborted) this.setState({ ...result, filters: Object.fromEntries(query), loading: false }); }
  async editor({ signal, params }) { if (!this.allowed(await this.setup('editor', signal))) return; const result = params.id === 'new' ? { event: null } : await this.request('GET', '/manage_events/' + params.id, undefined, signal); const draft = result.event ? { ...result.event, speakers: result.event.speakers.map(p => ({ ...p, key: p.id })) } : eventDraft(); if (!signal.aborted) this.setState({ ...result, draft, sessionDraft: sessionDraft(), version: this.state.version + 1, loading: false }); }
  async attendees({ signal, params }) { if (!this.allowed(await this.setup('attendees', signal))) return; const [event, result] = await Promise.all([this.request('GET', '/manage_events/' + params.id, undefined, signal), this.api.request('GET', '/attendees', { signal, query: { event_id: params.id } })]); if (!signal.aborted) this.setState({ ...event, ...result, loading: false }); }
  async mutate(fn) { if (this.state.busy) return; const signal = this.router.abort.signal; this.setState({ busy: true, error: '', notice: '' }); try { await fn(signal); } catch (e) { if (!signal.aborted) this.fail(e); } finally { if (this.root) this.setState({ busy: false }); } }
  draftFrom(form) { const fd = new FormData(form); return { ...this.state.draft, ...Object.fromEntries(fd), tags: fd.getAll('tags'), speakers: [...form.querySelectorAll('.speaker-row')].map(row => ({ key: Number(row.dataset.key), ...(row.dataset.id ? { id: Number(row.dataset.id) } : {}), name: row.querySelector('[data-field=name]').value, bio: row.querySelector('[data-field=bio]').value })) }; }
  actions = {
    skip(e) { e.preventDefault(); this.root.querySelector('main').focus(); }, retry() { this.router.handleNavigation(); },
    explore() { const target = this.root.querySelector('.directory'); target?.scrollIntoView({ behavior: reducedMotion() ? 'auto' : 'smooth' }); target?.querySelector('h2')?.focus({ preventScroll: true }); },
    filter(e, form) { this.router.navigate('/?' + new URLSearchParams([...new FormData(form)].filter(([, v]) => v))); }, day(e, button) { this.router.navigate(this.state.filters.date === button.dataset.date ? '/' : '/?date=' + button.dataset.date); }, page(e, b) { const path = this.state.view === 'organizer' ? '/organizer' : '/'; this.router.navigate(path + '?' + new URLSearchParams({ ...this.state.filters, offset: Math.max(0, Number(this.state.filters.offset || 0) + Number(b.dataset.delta)) })); },
    toggleRegister() { this.setState({ registering: !this.state.registering, error: '' }); },
    login(e, form) { const data = Object.fromEntries(new FormData(form)); form.elements.password.value = ''; return this.mutate(async signal => { const result = await this.request('POST', this.state.registering ? '/accounts' : '/sessions', data, signal); if (!signal.aborted) { this.setState({ user: result.user }); const next = this.next && this.next !== '/login' ? this.next : (['organizer', 'admin'].includes(result.user.role) ? '/organizer' : '/registrations'); this.next = ''; this.go(next); } }); },
    logout() { return this.mutate(async signal => { await this.request('DELETE', '/sessions/current', {}, signal); if (!signal.aborted) { this.setState({ user: null, registrations: [], attendees: [], event: null, draft: eventDraft() }); this.router.navigate('/'); } }); },
    register(e, b) { if (!this.state.user) { this.next = routePath(); return this.router.navigate('/login'); } return this.mutate(async signal => { const { registration } = await this.request('POST', '/workshops/' + b.dataset.id + '/registrations', {}, signal); if (!signal.aborted) { this.flash = registration.status === 'confirmed' ? 'You’re on the list for ' + registration.title + '. See you there.' : 'You’re number ' + registration.position + ' on the waitlist for ' + registration.title + '. You move up automatically when a place opens.'; await this.router.handleNavigation(); } }); },
    cancel(e, b) { return this.mutate(async signal => { await this.request('DELETE', '/registrations/' + b.dataset.id, {}, signal); if (!signal.aborted) { this.flash = 'Your place was released. The next person on the waitlist moves up.'; await this.router.handleNavigation(); } }); },
    addSpeaker(e, b) { const draft = this.draftFrom(b.form); draft.speakers.push({ key: Date.now(), name: '', bio: '' }); this.setState({ draft, version: this.state.version + 1 }); }, removeSpeaker(e, b) { const draft = this.draftFrom(b.form); draft.speakers = draft.speakers.filter(x => x.key !== Number(b.dataset.key)); this.setState({ draft, version: this.state.version + 1 }); },
    saveEvent(e, form) { const draft = this.draftFrom(form); return this.mutate(async signal => { const result = await this.request(draft.id ? 'PATCH' : 'POST', '/manage_events' + (draft.id ? '/' + draft.id : ''), draft, signal); if (!signal.aborted) { this.flash = 'Event saved.'; this.go('/edit/' + result.event.id); } }); },
    upload(e, input) { const file = input.files[0]; if (!file) return; const draft = this.draftFrom(input.form); return this.mutate(async signal => { if (file.size > 5000000) throw new Error('Choose an image under 5 MB.'); const data = await new Promise((resolve, reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read image')); reader.readAsDataURL(file); }); const result = await this.request('POST', '/uploads', { data }, signal); if (!signal.aborted) this.setState({ draft: { ...draft, image_url: result.image_url }, version: this.state.version + 1 }); }); },
    editSession(e, b) { const row = this.state.event.workshops.find(w => w.id === Number(b.dataset.id)); this.setState({ sessionDraft: { ...row, starts_at: row.starts_at.slice(0, 16), ends_at: row.ends_at.slice(0, 16) }, version: this.state.version + 1 }); const form = this.root.querySelector('.session-form'); form?.scrollIntoView({ behavior: reducedMotion() ? 'auto' : 'smooth', block: 'center' }); form?.querySelector('input')?.focus({ preventScroll: true }); }, newSession() { this.setState({ sessionDraft: sessionDraft(), version: this.state.version + 1 }); },
    saveSession(e, form) { const data = Object.fromEntries(new FormData(form)); const old = this.state.sessionDraft; Object.assign(data, { event_id: this.state.event.id, capacity: Number(data.capacity), speaker_id: data.speaker_id ? Number(data.speaker_id) : null, starts_at: data.starts_at + ':00Z', ends_at: data.ends_at + ':00Z', version: old.version }); return this.mutate(async signal => { await this.request(old.id ? 'PATCH' : 'POST', '/workshops' + (old.id ? '/' + old.id : ''), data, signal); if (!signal.aborted) { this.flash = 'Session saved.'; await this.router.handleNavigation(); } }); },
    deleteSession(e, b) { return this.mutate(async signal => { await this.request('DELETE', '/workshops/' + b.dataset.id, {}, signal); if (!signal.aborted) await this.router.handleNavigation(); }); },
    checkin(e, b) { const id = Number(b.dataset.id), on = b.dataset.checked !== 'true'; return this.mutate(async signal => { await this.request('PATCH', '/checkins/' + id, { checked_in: on }, signal); if (!signal.aborted) { await this.router.handleNavigation(); this.setState({ lastCheck: on ? id : null }); } }); }
  };
}
