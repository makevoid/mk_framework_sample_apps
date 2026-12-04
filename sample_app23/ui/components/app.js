import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import ground from '../assets/floodlit-ground.webp';
import ball from '../assets/match-ball.webp';
import cup from '../assets/cup-night.webp';
const dataOf = form => Object.fromEntries(new FormData(form));
const typed = values => Object.fromEntries(Object.entries(values).filter(([, v]) => v !== '').map(([k, v]) => [k, /(^id$|_id$|^version$|_score$|_points$|shirt_number)/.test(k) ? Number(v) : /_at$/.test(k) ? `${v.replace(/Z$/, '')}${v.length === 16 ? ':00' : ''}Z` : v]));
const labels = { competitions: 'competition', teams: 'team', players: 'player', memberships: 'roster place', venues: 'venue', availability_windows: 'availability window', stages: 'stage' };
const definitions = {
  competitions: [['name', 'Competition name'], ['season', 'Season'], ['win_points', 'Points for a win', 'number'], ['draw_points', 'Points for a draw', 'number']],
  teams: [['name', 'Club name'], ['code', 'Short code (2–4 uppercase letters)'], ['color', 'Club colour', 'color'], ['home', 'Neighbourhood']],
  players: [['name', 'Player name'], ['position', 'Position']],
  memberships: [['team_id', 'Team', 'teams'], ['player_id', 'Player', 'players'], ['shirt_number', 'Shirt number', 'number']],
  venues: [['name', 'Ground name'], ['address', 'Location'], ['surface', 'Playing surface']],
  availability_windows: [['venue_id', 'Ground', 'venues'], ['starts_at', 'Available from (UTC)', 'datetime-local'], ['ends_at', 'Available until (UTC)', 'datetime-local']],
  stages: [['name', 'Stage name'], ['kind', 'Format', 'kinds']],
};
export default class Matchday extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'home', loading: true, busy: false, error: '', notice: '', board: { competitions: [], teams: [], fixtures: [], standings: [] }, dossier: null, editor: null, resource: 'competitions', round: 'all', status: 'all', query: '', teamId: '', epoch: 0, confirmDelete: false, loadFailed: false, canRetry: false } });
    this.api = new MkFrame.API.Resource({ baseURL: import.meta.env.VITE_SAMPLE_APP23_API_BASE_URL || '/api/backend23' });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error, true); this.onError = this.router.onError;
    this.router.route('/', ctx => this.open('home', ctx));
    ['fixtures', 'standings', 'bracket', 'teams', 'venues', 'operations'].forEach(view => this.router.route(`/${view}`, ctx => this.open(view, ctx)));
    this.router.route('/match/:id', ctx => this.open('match', ctx));
    this.router.route('/team/:id', ctx => this.open('team', ctx));
    this.router.route('/new/:resource', ctx => this.open('edit', ctx));
    this.router.route('/edit/:resource/:id', ctx => this.open('edit', ctx));
  }
  onMount() { this.router.start(); }
  onUnmount() { this.router.stop(); }
  async open(view, ctx = {}) {
    this.context = ctx;
    const previous = this.state.view, firstLoad = !this.loadedOnce;
    this.setState({ view, loading: true, error: '', notice: '', confirmDelete: false, loadFailed: false, canRetry: false });
    const { signal, params = {} } = ctx;
    let board = await this.api.request('GET', '/matchday', { signal, query: this.competitionId ? { competition_id: this.competitionId } : {} });
    const next = { dossier: null, editor: null, resource: params.resource || 'competitions', teamId: params.id || '' };
    if (view === 'match') {
      next.dossier = await this.api.request('GET', `/dossiers/${params.id}`, { signal });
      if (next.dossier.fixture.competition_id !== board.competition?.id) board = await this.api.request('GET', '/matchday', { signal, query: { competition_id: next.dossier.fixture.competition_id } });
    }
    if (view === 'team' && !board.teams.some(t => t.id === Number(params.id))) {
      const { record } = await this.api.request('GET', `/teams/${params.id}`, { signal });
      board = await this.api.request('GET', '/matchday', { signal, query: { competition_id: record.competition_id } });
    }
    if (view === 'edit') {
      if (!definitions[next.resource]) throw new Error('Unknown record type.');
      if (params.id) {
        next.editor = (await this.api.request('GET', `/${next.resource}/${params.id}`, { signal })).record;
        const compId = next.resource === 'competitions' ? next.editor.id : next.editor.competition_id;
        if (compId !== board.competition?.id) board = await this.api.request('GET', '/matchday', { signal, query: { competition_id: compId } });
      }
    }
    if (signal?.aborted) return;
    this.competitionId = board.competition?.id;
    this.setState({ ...next, board, loading: false, epoch: this.state.epoch + 1 });
    this.loadedOnce = true;
    if (!firstLoad && (previous !== view || ctx.params?.id)) {
      window.scrollTo(0, 0);
      this.root?.querySelector('main')?.focus({ preventScroll: true });
    }
  }
  // Load failures block the view (no stale or misleading empty state) and offer Retry.
  // Save failures keep the form as typed; only a stale-version 409 offers a reload.
  fail(error, isLoad = false) {
    if (error.name === 'AbortError') return;
    const details = Object.entries(error.data?.details || {}).map(([key, value]) => `${key}: ${[].concat(value).join(', ')}`).join(' · ');
    this.setState({ loading: false, loadFailed: isLoad || this.state.loadFailed, canRetry: isLoad || error.status === 409, error: [error.message, details].filter(Boolean).join(' — ') });
    if (!isLoad) this.root?.querySelector('.error-banner')?.scrollIntoView({ block: 'nearest' });
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    try { await callback(this.router.abort?.signal); } catch (error) { this.fail(error, false); }
    finally { this.setState({ busy: false }); }
  }
  async refresh(message) {
    try { await this.open(this.state.view, this.context); } catch (error) { this.fail(error, true); return; }
    this.setState({ notice: message || 'Saved. The competition record is up to date.' }); }
  locals() {
    const { board, dossier, resource, editor, round, status, query, teamId } = this.state;
    const fixtures = board.fixtures || [], teams = board.teams || [], standings = board.standings || [], stages = board.stages || [];
    const selectedTeam = teams.find(t => t.id === Number(teamId));
    const kindOf = f => stages.find(s => s.id === f.stage_id)?.kind || 'league';
    const roundKey = f => `${f.stage_id}-${f.round}`;
    const roundName = f => kindOf(f) === 'knockout' ? (f.round === 1 ? 'Semifinals' : 'The final') : `Matchweek ${String(f.round).padStart(2, '0')}`;
    const statusLabel = f => f.result ? ({ confirmed: 'Full time', pending: 'Awaiting confirmation', disputed: 'Score disputed', superseded: 'Corrected' }[f.result.status]) : ({ draft: 'Draft', scheduled: 'Upcoming', started: 'In play', void: 'Voided' }[f.status] || f.status);
    const rounds = [...new Map([...fixtures].sort((a, b) => a.stage_id - b.stage_id || a.round - b.round).map(f => [roundKey(f), { id: roundKey(f), name: roundName(f), kind: kindOf(f), first: f.starts_at }])).values()];
    const filtered = fixtures.filter(f => (round === 'all' || roundKey(f) === round) && (status === 'all' || (f.result?.status || f.status) === status) && `${f.home.name} ${f.away.name} ${f.venue.name}`.toLowerCase().includes(query.toLowerCase()));
    const upcoming = fixtures.filter(f => ['scheduled', 'started'].includes(f.status));
    const issues = fixtures.filter(f => f.conflicts.length || ['pending', 'disputed'].includes(f.result?.status));
    const defaults = { season: '2026 / 27', win_points: 3, draw_points: 1, color: '#b7eb58', surface: 'Natural grass', position: 'Midfielder', kind: 'league' };
    const fields = (definitions[resource] || []).map(([name, label, type = 'text']) => ({ name, label, type, value: editor?.[name] ?? defaults[name] ?? '', options: type === 'kinds' ? [{ id: 'league', name: 'League' }, { id: 'knockout', name: 'Knockout' }] : board[type] || [] }));
    return { ...super.locals(), ground, ball, cup, c: board.competition, teams, fixtures, standings, stages, venues: board.venues || [], windows: board.windows || [],
      memberships: board.memberships || [], players: board.players || [], slots: board.slots || [], reviews: board.reviews || [], events: board.events || [],
      league: stages.find(s => s.kind === 'league'), knockout: stages.find(s => s.kind === 'knockout'), d: dossier, f: dossier?.fixture, result: dossier?.fixture.result,
      filtered, upcoming, issues, selectedTeam, fields, resourceLabel: labels[resource],
      rounds, groups: rounds.map(r => ({ ...r, fixtures: filtered.filter(f => roundKey(f) === r.id) })).filter(g => g.fixtures.length),
      roundName, fixtureLabel: f => `${roundName(f)}: ${f.home.name} ${f.result ? `${f.result.home_score}–${f.result.away_score}` : 'v'} ${f.away.name}, ${statusLabel(f)}${f.conflicts.length ? ', schedule conflict' : ''}`,
      digits: n => String(n ?? '').split(''), signed: n => n > 0 ? `+${n}` : String(n),
      confirmed: fixtures.filter(f => f.result?.status === 'confirmed').length,
      date: value => value ? new Date(value).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', timeZone: 'UTC' }) : '',
      time: value => value ? new Date(value).toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit', timeZone: 'UTC' }) : '',
      datetime: value => value ? value.slice(0, 16) : '',
      team: id => teams.find(t => t.id === id), player: id => (board.players || []).find(p => p.id === id), fixture: id => fixtures.find(f => f.id === id),
      statusLabel,
      statusKind: f => f.result ? f.result.status : f.status,
      selected: id => (dossier?.lineups || []).some(e => e.membership_id === id),
      locked: stages.some(s => s.status === 'started'),
    };
  }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main')?.focus(); },
    retry() { return this.router.handleNavigation(); },
    choose(event, select) { this.competitionId = Number(select.value); this.setState({ round: 'all', status: 'all', query: '' }); if (this.state.view === 'home') return this.router.handleNavigation(); this.router.navigate('/'); },
    filter(event, element) { this.setState({ [element.name]: element.value }); },
    search(event, form) { this.setState({ query: dataOf(form).query }); },
    operation(event, form) {
      const values = typed(dataOf(form));
      return this.mutate(async signal => {
        const response = await this.api.request('POST', '/actions', { signal, data: { ...values, action: form.dataset.operation } });
        if (!signal?.aborted) await this.refresh(response.record.status === 'pending' && form.dataset.operation === 'correct_result' ? 'Correction held for competition review. Started games remain unchanged.' : undefined);
      });
    },
    save(event, form) {
      const resource = this.state.resource, editor = this.state.editor;
      const data = { ...typed(dataOf(form)), ...(resource !== 'competitions' ? { competition_id: this.competitionId } : {}), ...(editor ? { version: editor.version } : {}) };
      return this.mutate(async signal => {
        const result = await this.api.request(editor ? 'PATCH' : 'POST', `/${resource}${editor ? `/${editor.id}` : ''}`, { signal, data });
        if (signal?.aborted) return;
        if (resource === 'competitions') this.competitionId = result.id;
        this.router.navigate(resource === 'competitions' || resource === 'stages' ? '/operations' : ['venues', 'availability_windows'].includes(resource) ? '/venues' : '/teams');
      });
    },
    askDelete() { this.setState({ confirmDelete: true }); },
    cancelDelete() { this.setState({ confirmDelete: false }); },
    remove() {
      return this.mutate(async signal => {
        await this.api.request('DELETE', `/${this.state.resource}/${this.state.editor.id}`, { signal, data: { version: this.state.editor.version } });
        if (this.state.resource === 'competitions') this.competitionId = null;
        if (!signal?.aborted) this.router.navigate('/operations');
      });
    },
  };
}
