import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import PlaytestAPI from '../api.js';
import moss from '../assets/mosskeeper-v2.webp';
import fox from '../assets/lantern-fox.webp';
import moth from '../assets/moon-moth.webp';
import river from '../assets/river-spirit.webp';
import tabletop from '../assets/tabletop.webp';
import box from '../assets/prototype-box.webp';
const art = { mosskeeper: moss, 'lantern-fox': fox, 'moon-moth': moth, 'river-spirit': river, tabletop, 'prototype-box': box };
const values = form => Object.fromEntries(new FormData(form));
const field = (name, label, type = 'text', options = [], min = null, max = null) => ({ name, label, type, options, min, max });
const typed = data => Object.fromEntries(Object.entries(data).map(([key, value]) => [key, key === 'required' ? value === true || value === 'true' : /(^id$|_id$|^version$|^scenario_version$|^score$|^score_min$|^score_max$|^seat_count$)/.test(key) ? Number(value) : value]));

export default class Playtest extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'workbench', loading: true, busy: false, error: '', loadFailed: false, notice: '', d: { games: [] }, prototypeId: null, sessionId: null, editor: null, draft: {}, epoch: 0, query: '' } });
    this.api = new PlaytestAPI(); this.gameId = Number(sessionStorage.getItem('playtest-game')) || null;
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error, true); this.onError = this.router.onError;
    for (const view of ['workbench', 'library', 'scenarios', 'sessions', 'compare']) this.router.route(view === 'workbench' ? '/' : `/${view}`, ctx => this.open(view, ctx));
    this.router.route('/session/:id', ctx => this.open('session', ctx));
  }
  onMount() {
    this.keys = event => {
      if (!this.state.editor) return;
      if (event.key === 'Escape' && !this.state.busy) { event.preventDefault(); this.actions.close.call(this); }
      if (event.key !== 'Tab') return;
      const controls = [...this.root.querySelectorAll('.editor button:not(:disabled), .editor input, .editor select, .editor textarea')], first = controls[0], last = controls.at(-1);
      if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last?.focus(); }
      if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first?.focus(); }
    };
    this.root.addEventListener('keydown', this.keys); this.router.start();
  }
  onUnmount() { this.root.removeEventListener('keydown', this.keys); this.router.stop(); }
  render() { super.render(); this.root?.querySelectorAll('.masthead, .project-nav, footer, main > :not(.modal)').forEach(el => { el.inert = Boolean(this.state.editor); }); }
  async open(view, ctx = {}) {
    const changed = this.shown && this.shown !== view + (ctx.params?.id || ''); this.shown = view + (ctx.params?.id || '');
    const notice = this.flash || ''; this.flash = '';
    this.setState({ view, loading: true, error: '', loadFailed: false, notice, editor: null });
    if (changed) { scrollTo(0, 0); requestAnimationFrame(() => this.root?.querySelector('main')?.focus({ preventScroll: true })); }
    if (view === 'session') {
      let record;
      try { ({ record } = await this.api.request('GET', `/sessions/${ctx.params.id}`, { signal: ctx.signal })); }
      catch (error) { if (error.status === 404) return this.setState({ view: 'missing', loading: false }); throw error; }
      const { record: prototype } = await this.api.request('GET', `/prototype_manifests/${record.prototype_id}`, { signal: ctx.signal });
      this.gameId = prototype.game_id; this.setState({ sessionId: record.id });
    }
    await this.load(ctx.signal);
  }
  async load(signal) {
    let d;
    try { d = await this.api.workbench(this.gameId, signal); }
    catch (error) { if (error.status !== 404 || !this.gameId) throw error; this.gameId = null; d = await this.api.workbench(null, signal); }
    if (signal?.aborted) return;
    this.gameId = d.game?.id;
    if (this.gameId) sessionStorage.setItem('playtest-game', this.gameId); else sessionStorage.removeItem('playtest-game');
    this.setState({ d, loading: false, epoch: this.state.epoch + 1 });
  }
  fail(error, loadFailed = false) {
    if (error.name === 'AbortError') return;
    const detail = Object.entries(error.data?.details || {}).map(([k, v]) => `${k}: ${[].concat(v).join(', ')}`).join(' · ');
    this.setState({ error: [error.message, detail].filter(Boolean).join(' — '), loading: false, loadFailed: loadFailed || this.state.loadFailed });
    if (!loadFailed) requestAnimationFrame(() => this.root?.querySelector('.editor-error, .alert')?.scrollIntoView({ block: 'nearest' }));
  }
  async mutate(callback) {
    if (this.state.busy) return;
    this.setState({ busy: true, error: '', notice: '' });
    try { await callback(); } catch (error) { this.fail(error); } finally { this.setState({ busy: false }); }
  }
  selectedPrototype() { return (this.state.d.prototypes || []).find(p => p.id === this.state.prototypeId) || this.state.d.prototypes?.at(-1); }
  editorFor(kind, id, button) {
    const d = this.state.d, session = (d.sessions || []).find(s => s.id === this.state.sessionId), record = d.records?.[session?.id];
    const note = (name, label) => field(name, label, 'textarea');
    const choose = (name, label, list) => field(name, label, 'select', list.map(item => ({ id: item.id, name: item.title || item.name || item.prompt })));
    const number = (name, label, min, max) => field(name, label, 'number', [], min, max);
    const resource = { game: 'games', definition: 'component_definitions', rule: 'ruleset_revisions', revision: 'component_revisions', scenario: 'scenarios', question: 'test_questions' }[kind];
    const dataKey = { games: 'games', component_definitions: 'definitions', ruleset_revisions: 'rules', component_revisions: 'revisions', scenarios: 'scenarios', test_questions: 'questions' }[resource];
    const old = ['game', 'definition', 'scenario', 'question'].includes(kind) && id ? d[dataKey]?.find(r => r.id === id) : null;
    const defaults = { game_id: this.gameId, required: 'true', kind: 'character card', score_min: 0, score_max: 50, asset_key: 'mosskeeper', seat_count: 2,
      ruleset_revision_id: d.rules?.at(-1)?.id, prototype_id: this.selectedPrototype()?.id, scenario_id: d.scenarios?.[0]?.id, ...old };
    if (kind === 'revision') defaults.definition_id = id || d.definitions?.[0]?.id;
    if (session && ['turn', 'score', 'observation', 'amend', 'close-session'].includes(kind)) Object.assign(defaults, { id: session.id, version: session.version });
    if (kind === 'score') defaults.seat_id = id || record?.seats.find(s => !record.scores.some(x => x.seat_id === s.id))?.id;
    if (kind === 'observation') defaults.question_id = id;
    if (kind === 'amend') {
      defaults.kind = button.dataset.amend; defaults.record_id = id;
      const collection = { score: 'scores', observation: 'observations', turn: 'turns' }[defaults.kind];
      defaults.value = record[collection].find(r => r.id === id).effective;
    }
    if (kind === 'prototype') for (const def of d.definitions || []) { defaults[`revision_${def.id}`] = d.revisions.filter(r => r.definition_id === def.id).at(-1)?.id; defaults[`quantity_${def.id}`] = defaults[`revision_${def.id}`] ? 6 : 0; }
    if (kind === 'scenario') { for (const def of d.definitions || []) defaults[`quantity_${def.id}`] = 0; for (const item of old ? JSON.parse(old.requirements) : []) defaults[`quantity_${item.definition_id}`] = item.quantity; }
    const configs = {
      game: { title: old ? 'The question behind the game' : 'Begin with an idea', fields: [field('name', 'Game name'), note('description', 'What are you exploring?')] },
      definition: { title: old ? 'Component identity' : 'Add a component', fields: [field('name', 'Component name'), field('kind', 'Component type')] },
      rule: { title: 'A new rules revision', help: 'Existing prototypes keep their original rules and scoring. This revision becomes available for a new prototype.', fields: [field('title', 'Revision title'), field('scoring_label', 'Score unit / scoring system'), number('score_min', 'Minimum player score', -10000, 10000), number('score_max', 'Maximum player score', -10000, 10000), note('text', 'Complete rules and scoring instructions')] },
      revision: { title: 'Make a new card proof', help: 'Old card proofs remain frozen in the prototypes that used them.', fields: [choose('definition_id', 'Component', d.definitions || []), field('title', 'Proof title'), choose('asset_key', 'Illustrative preview', Object.keys(art).map(id => ({ id, name: id }))), note('text', 'Card rules / component notes')] },
      prototype: { title: 'Put a prototype on the table', action: 'freeze_prototype', help: 'Choose an exact rules revision and card proof for each component. Quantities of zero leave that component out. The resulting manifest is immutable.', fields: [field('title', 'Prototype name'), choose('ruleset_revision_id', 'Rules revision', d.rules || [])] },
      scenario: { title: old ? 'Revise the next setup' : 'Design a test setup', help: 'Quantities are the total shared supply required for one session. Existing sessions keep their previous setup.', fields: [field('title', 'Scenario title'), number('seat_count', 'Number of players', 2, 6), note('description', 'Setup and test instructions')] },
      question: { title: old ? 'Refine a test question' : 'Ask a better question', help: 'Questions are frozen when a session starts. Changes apply to future sessions.', fields: [note('prompt', 'Question for the table'), choose('required', 'Required before closure?', [{ id: 'true', name: 'Required' }, { id: 'false', name: 'Optional' }])] },
      start: { title: 'Pull up a chair', action: 'start_session', help: 'The selected setup must fit the prototype’s frozen supply. Players and questions are preserved with the session.', fields: [field('title', 'Session title'), choose('prototype_id', 'Exact prototype', d.prototypes || []), choose('scenario_id', 'Test scenario', d.scenarios || [])] },
      turn: { title: 'Record a move', action: 'turn', fields: [choose('seat_id', 'Player', record?.seats || []), field('move', 'What happened?'), note('notes', 'Choice, timing and context')] },
      score: { title: 'Record a final score', action: 'score', help: 'Use the scoring system frozen in this prototype. Corrections become amendments.', fields: [choose('seat_id', 'Player', (record?.seats || []).filter(s => !record.scores.some(x => x.seat_id === s.id))), number('score', 'Integer score', -10000, 10000), note('notes', 'How was this counted?')] },
      observation: { title: 'What did the table reveal?', action: 'observe', fields: [choose('question_id', 'Frozen test question', session ? JSON.parse(session.setup).questions.filter(q => !record.observations.some(o => o.question_id === q.id)) : []), note('text', 'Observation, not a conclusion')] },
      amend: { title: 'Keep the record. Correct the reading.', action: 'amend', help: 'An amendment preserves the original entry and any closure snapshot. Comparisons use the latest corrected scores and show the amendment history.', fields: [note('value', defaults.kind === 'score' ? 'Corrected integer score' : 'Corrected observation / turn note'), field('author', 'Recorded by'), note('reason', 'Why is this correction needed?')] },
      'close-session': { title: 'Close this playtest', action: 'close', help: 'Every seat needs a score, all required questions need an observation, and at least one turn must be recorded. The complete result is frozen at closure.', fields: [] },
    };
    return { ...configs[kind], kind, resource, id: old?.id, defaults };
  }
  locals() {
    const { d, editor, sessionId, query } = this.state, prototype = this.selectedPrototype();
    const session = d.sessions?.find(s => s.id === sessionId), record = d.records?.[sessionId], sessionPrototype = d.prototypes?.find(p => p.id === session?.prototype_id);
    const form = editor ? { ...editor.defaults, ...this.state.draft } : {};
    const setupScenario = d.scenarios?.find(s => s.id === Number(form.scenario_id));
    const prototypeName = id => d.prototypes?.find(p => p.id === id)?.title || '';
    return { ...super.locals(), art, prototype, manifest: prototype ? JSON.parse(prototype.manifest) : null, session, record,
      sessionPrototype, sessionManifest: sessionPrototype ? JSON.parse(sessionPrototype.manifest) : null,
      setup: session ? JSON.parse(session.setup) : null, form, setupScenario,
      image: key => art[key] || moss, prototypeName, count: n => String(n).padStart(2, '0'),
      filteredSessions: (d.sessions || []).filter(s => s.title.toLowerCase().includes(query.toLowerCase())),
      seatName: id => record?.seats.find(s => s.id === id)?.name || '',
      revisionOptions: id => (d.revisions || []).filter(r => r.definition_id === id),
      quantities: scenario => JSON.parse(scenario.requirements).map(e => `${e.quantity} × ${d.definitions.find(x => x.id === e.definition_id)?.name || e.definition_id}`).join(' · '),
      date: value => new Date(value).toLocaleDateString('en-GB', { day: 'numeric', month: 'short' }),
      sessionsFor: id => (d.sessions || []).filter(s => s.prototype_id === id),
      pieces: m => m.components.reduce((sum, c) => sum + c.quantity, 0),
      progress: s => { const r = d.records[s.id], questions = JSON.parse(s.setup).questions.filter(q => q.required); return `${r.turns.length} ${r.turns.length === 1 ? "move" : "moves"} · ${r.scores.length}/${r.seats.length} scores · ${r.observations.filter(o => questions.some(q => q.id === o.question_id)).length}/${questions.length} required notes`; },
      players: Array.from({ length: setupScenario?.seat_count || 2 }, (_, i) => i),
    };
  }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { return this.router.handleNavigation(); },
    game(event, input) { this.gameId = Number(input.value); this.setState({ prototypeId: null }); if (this.state.view !== 'workbench') this.router.navigate('/'); else return this.open('workbench'); },
    prototype(event, button) { this.setState({ prototypeId: Number(button.dataset.id) }); },
    edit(event, button) { this.trigger = button; const editor = this.editorFor(button.dataset.kind, Number(button.dataset.id) || null, button); this.setState({ editor, draft: {}, error: '', epoch: this.state.epoch + 1 }); requestAnimationFrame(() => this.root.querySelector('.editor input, .editor select, .editor textarea, .editor button[type=submit]')?.focus()); },
    close() { if (this.state.busy) return; this.setState({ editor: null, draft: {}, error: '' }); if (this.trigger?.isConnected) this.trigger.focus(); },
    remember(event, input) { this.state.draft = values(input.closest('form')); if (input.name === 'scenario_id') this.setState({ epoch: this.state.epoch + 1 }); },
    save(event, form) {
      this.state.draft = values(form); const editor = this.state.editor, data = typed({ ...editor.defaults, ...this.state.draft });
      if (['prototype', 'scenario'].includes(editor.kind)) {
        const components = (this.state.d.definitions || []).map(def => ({ [editor.kind === 'prototype' ? 'revision_id' : 'definition_id']: editor.kind === 'prototype' ? Number(data[`revision_${def.id}`]) : def.id, quantity: Number(data[`quantity_${def.id}`]) })).filter(c => c.quantity > 0);
        data[editor.kind === 'prototype' ? 'components' : 'requirements'] = JSON.stringify(components);
      }
      if (editor.kind === 'start') {
        const scenario = this.state.d.scenarios.find(s => s.id === data.scenario_id);
        data.scenario_version = scenario.version; data.names = JSON.stringify(Array.from({ length: scenario.seat_count }, (_, i) => data[`player_${i}`]));
      }
      return this.mutate(async () => {
        const result = editor.action ? await this.api.act(editor.action, data) : await this.api.save(editor.resource, editor.id, data);
        if (editor.kind === 'game') this.gameId = result.id;
        if (editor.kind === 'prototype') this.setState({ prototypeId: result.record.id });
        await this.load(); this.setState({ editor: null, draft: {}, notice: 'Saved to the test record.' });
        if (editor.kind === 'start') { this.flash = 'Session started. The seats and questions are frozen.'; this.router.navigate(`/session/${result.record.id}`); }
      });
    },
    search(event, form) { this.setState({ query: values(form).q.trim() }); },
    clearSearch() { const input = this.root.querySelector('#session-search'); if (input) { input.value = ''; input.focus(); } this.setState({ query: '' }); },
    dismiss() { this.setState({ error: '' }); },
    remove(event, button) { return this.mutate(async () => { await this.api.request('DELETE', `/${button.dataset.resource}/${button.dataset.id}`, { data: { version: Number(button.dataset.version) } }); if (button.dataset.resource === 'games') this.gameId = null; await this.load(); this.setState({ notice: 'Unused record removed.' }); }); },
  };
}
