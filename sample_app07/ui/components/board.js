import retainViewWhileLoading from '../../../frontend/retain-view.js';
import MkFrame from 'mkframe';
import template from '../templates/board.pug';
import { BoardApi, CardApi, CommentApi } from '../api.js';
import footerArt from '../assets/footer.webp';
import brandArt from '../assets/brand.webp';
import spriteArt from '../assets/sprites.webp';
import studioArt from '../assets/hero.webp';

const statuses = ['Todo', 'In Progress', 'Done'];
const priorities = ['low', 'normal', 'high', 'urgent'];
const pageSize = 25;
const emptyColumns = () => statuses.map(status => ({ status, total: 0, cards: [] }));
// Precise crops of the four clay icons in sprites.webp (1536×864, 340px square cells, measured once).
const spriteX = { cards: 4.35, archive: 34.7, calendar: 65.64, comment: 96.32 };
const dayMs = 86400000;
const localISO = date => `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
const plural = (n, word) => `${n} ${word}${n === 1 ? '' : 's'}`;
const formData = form => Object.fromEntries(new FormData(form));

export default class Board extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: {
      view: 'board', columns: emptyColumns(), archived: [], card: null, comments: [],
      filters: {}, loading: true, busy: false, connected: false, error: '', details: '', notice: '', loadFailed: false,
      total: 0, archiveOffset: 0, archiveMore: false, commentMore: false,
      commentOffset: 0, commentVersion: 0, editingComment: null, confirmDelete: '',
      settled: null, settleTick: 0,
    } });
    retainViewWhileLoading(this);
    const apiOptions = { baseURL: import.meta.env.VITE_KANBAN_API_BASE_URL || import.meta.env.VITE_API_BASE_URL || '/api/backend7' };
    this.boardApi = new BoardApi(apiOptions);
    this.cardsApi = new CardApi(apiOptions);
    this.commentsApi = new CommentApi(apiOptions);
    this.onError = error => this.fail(error);
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false, loadFailed: false }) });
    this.router.onError = this.onError;
    this.router
      .route('/', context => this.index(context))
      .route('/archive', context => this.index(context, true))
      .route('/new', ({ query }) => this.setState({ view: 'editor', loading: false, loadFailed: false, card: null, error: '', details: '', notice: '', newStatus: statuses.includes(query.get('status')) ? query.get('status') : 'Todo' }))
      .route('/cards/:id/edit', context => this.show(context, 'editor'))
      .route('/cards/:id', context => this.show(context));
  }

  // Due-date pressure for one card: late (before today, not Done), today, soon (≤ 7 days), later, met (Done) or none.
  due(card) {
    if (!card?.due_date) return { state: 'none', short: '', note: '' };
    const date = new Date(`${card.due_date.slice(0, 10)}T12:00:00`);
    const days = Math.round((date - new Date(`${localISO(new Date())}T12:00:00`)) / dayMs);
    const short = date.toLocaleDateString(undefined, { month: 'short', day: 'numeric' });
    if (card.status === 'Done') return { state: 'met', short, note: 'done', days };
    if (days < 0) return { state: 'late', short, note: `${plural(-days, 'day')} late`, days };
    if (days === 0) return { state: 'today', short, note: 'due today', days };
    if (days <= 7) return { state: 'soon', short, note: `in ${plural(days, 'day')}`, days };
    return { state: 'later', short, note: `in ${plural(days, 'day')}`, days };
  }

  laneStats(column) {
    const cards = column.cards;
    const late = cards.filter(card => this.due(card).state === 'late').length;
    const urgent = cards.filter(card => card.priority === 'urgent').length;
    const flags = [urgent && `${urgent} urgent`, late && `${late} late`].filter(Boolean);
    return {
      // One tick per card (capped), in lane order; cards not loaded yet are hollow.
      ticks: [...cards.map(card => card.priority), ...Array(Math.max(0, column.total - cards.length)).fill('unloaded')].slice(0, 24),
      flags: flags.length ? flags.join(' · ') : column.total ? 'Nothing urgent or late' : 'Empty lane',
      alert: flags.length > 0,
    };
  }

  locals() {
    const state = this.state;
    const cards = state.columns.flatMap(column => column.cards);
    const pressure = cards.map(card => this.due(card).state);
    return { ...super.locals(), statuses, priorities, studioArt, footerArt, brandArt, spriteArt,
      sprite: name => `background-image:url(${spriteArt});background-position:${spriteX[name]}% 50.95%`,
      priorityLevel: priority => priorities.indexOf(priority) + 1,
      label: value => value.charAt(0).toUpperCase() + value.slice(1),
      due: card => this.due(card),
      laneStats: column => this.laneStats(column),
      laneIndex: status => String(statuses.indexOf(status) + 1).padStart(2, '0'),
      boardStats: { urgent: cards.filter(card => card.priority === 'urgent').length, late: pressure.filter(item => item === 'late').length, soon: pressure.filter(item => item === 'today' || item === 'soon').length },
      settleClass: card => state.settled === card.id ? `settle-${state.settleTick % 2 ? 'a' : 'b'}` : '',
      apiLabel: import.meta.env.VITE_MOCK_APIS === '1' ? 'mock API' : 'SampleApp7',
      draft: state.card || { title: '', description: '', status: state.newStatus || 'Todo', priority: 'normal', assignee: '', due_date: '' },
      canDrag: state.view === 'board' && !state.busy && !state.loading && !Object.keys(state.filters).length && state.columns.every(column => column.cards.length === column.total),
      laneClass: status => ['todo', 'progress', 'done'][statuses.indexOf(status)],
      longDate: value => value ? new Date(`${value.slice(0, 10)}T12:00:00`).toLocaleDateString(undefined, { weekday: 'short', month: 'long', day: 'numeric', year: 'numeric' }) : '',
      dateLabel: value => value ? new Date(`${value.slice(0, 10)}T12:00:00`).toLocaleDateString(undefined, { month: 'short', day: 'numeric', year: 'numeric' }) : '',
      timeLabel: value => value ? new Date(value.replace(' ', 'T').replace(/ ([+-]\d{2})(\d{2})$/, '$1:$2')).toLocaleString() : '',
    };
  }

  onMount() {
    this.dragListeners = ['dragstart', 'dragover', 'drop', 'dragend'].map(type => {
      const listener = event => this.drag(event);
      this.root.addEventListener(type, listener);
      return [type, listener];
    });
    this.router.start();
  }

  onUnmount() {
    this.router.stop();
    for (const [type, listener] of this.dragListeners) this.root.removeEventListener(type, listener);
  }

  fail(error) {
    if (error.name === 'AbortError' || !this.root) return;
    const details = Object.entries(error.data?.details || {}).map(([field, messages]) => `${field}: ${[].concat(messages).join(', ')}`).join(' · ');
    const loadFailed = this.state.loading || this.state.loadFailed;
    this.setState({ error: error.message, details, loading: false, loadFailed, connected: error.status ? this.state.connected : false });
    // Save errors render at the top of main, which can be off-screen on small viewports.
    if (!loadFailed) this.root.querySelector('.error-banner')?.scrollIntoView({ block: 'nearest' });
  }

  // Re-rendering can replace or disable the focused control; put keyboard focus back on a sensible target.
  focusIfLost(target) {
    if (!this.root) return;
    const active = document.activeElement;
    if (active && active !== document.body && this.root.contains(active)) return;
    (typeof target === 'string' ? this.root.querySelector(target) : target)?.focus({ preventScroll: true });
  }

  async index({ query, signal }, archive = false) {
    const filters = Object.fromEntries(['q', 'status', 'priority', 'assignee', 'overdue'].filter(key => query.get(key)).map(key => [key, query.get(key)]));
    this.setState({ view: archive ? 'archive' : 'board', loading: true, loadFailed: false, error: '', details: '', notice: '', card: null, filters, columns: emptyColumns(), total: 0, archived: [], confirmDelete: '' });
    const options = { signal, query: { ...filters, limit: pageSize, offset: 0 } };
    const result = archive
      ? await this.cardsApi.index({ ...options, query: { ...options.query, archived: true } })
      : await this.boardApi.index(options);
    if (signal.aborted) return;
    // A card that was just moved (drag-drop here, or the Move form on its detail page) settles into its slot once.
    const settled = archive ? null : this.justMoved ?? null;
    this.justMoved = null;
    this.setState(archive
      ? { archived: result, archiveOffset: 0, archiveMore: result.length === pageSize, loading: false, connected: true, settled: null }
      : { columns: result.columns, total: result.total, loading: false, connected: true, settled, settleTick: this.state.settleTick + (settled == null ? 0 : 1) });
    // Applying or clearing filters re-keys the filter form, which replaces the focused field.
    if (this.pendingFocus) { this.focusIfLost(this.pendingFocus); this.pendingFocus = null; }
  }

  async show({ params, signal }, view = 'detail') {
    this.setState({ view, loading: true, loadFailed: false, card: null, comments: [], error: '', details: '', notice: '', newStatus: null, confirmDelete: '', editingComment: null });
    const result = await this.cardsApi.show({ id: params.id, query: { limit: pageSize, offset: 0 }, signal });
    if (signal.aborted) return;
    this.setState({ card: result.card, comments: result.comments, commentOffset: 0, commentMore: result.comments.length === pageSize, loading: false, connected: true });
  }

  async mutate(callback) {
    if (this.state.busy) return;
    const signal = this.router.abort.signal;
    this.setState({ busy: true, error: '', details: '', notice: '' });
    try { await callback(signal); }
    catch (error) { if (!signal.aborted) this.fail(error); }
    finally { if (this.root) this.setState({ busy: false }); }
  }

  async refreshComments(signal) {
    const comments = await this.commentsApi.index({ card_id: this.state.card.id, query: { limit: pageSize, offset: this.state.commentOffset }, signal });
    if (!signal.aborted) this.setState({ comments, commentMore: comments.length === pageSize });
  }

  drag(event) {
    if (event.type === 'dragend') { this.dragged = null; this.clearDrop(); this.root.querySelector('.dragging')?.classList.remove('dragging'); return; }
    if (!this.locals().canDrag) return;
    const tile = event.target.closest('[data-card-id]');
    const lane = event.target.closest('[data-lane]');
    if (event.type === 'dragstart') {
      if (!tile) return;
      this.dragged = this.state.columns.flatMap(column => column.cards).find(card => String(card.id) === tile.dataset.cardId);
      event.dataTransfer.effectAllowed = 'move';
      event.dataTransfer.setData('text/plain', tile.dataset.cardId);
      tile.classList.add('dragging');
    } else if (this.dragged && lane) {
      event.preventDefault();
      if (event.type === 'dragover') {
        event.dataTransfer.dropEffect = 'move';
        this.clearDrop();
        if (tile) tile.classList.add(this.dropsAfter(event, tile) ? 'drop-after' : 'drop-before');
        else lane.classList.add('drop-target');
      } else if (event.type === 'drop') {
        const source = this.dragged;
        this.dragged = null;
        this.clearDrop();
        if (tile?.dataset.cardId === String(source.id)) return;
        const column = this.state.columns.find(item => item.status === lane.dataset.lane);
        const target = column.cards.find(card => String(card.id) === tile?.dataset.cardId);
        let position = target ? target.position + (this.dropsAfter(event, tile) ? 1 : 0) : column.total;
        if (source.status === column.status && source.position < position) position -= 1;
        if (source.status === column.status && source.position === position) return;
        return this.mutate(async signal => {
          await this.cardsApi.move({ id: source.id, data: { status: column.status, position } });
          this.justMoved = source.id;
          if (!signal.aborted) await this.router.handleNavigation();
        });
      }
    }
  }

  dropsAfter(event, tile) {
    const rect = tile.getBoundingClientRect();
    return event.clientY > rect.top + rect.height / 2;
  }

  clearDrop() { this.root.querySelectorAll('.drop-target, .drop-before, .drop-after').forEach(element => element.classList.remove('drop-target', 'drop-before', 'drop-after')); }

  actions = {
    skipMain(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { return this.router.dispatch(); },
    // Narrow screens scroll the lanes sideways; the lane bar jumps to one and moves focus to its heading.
    jumpLane(event, button) {
      const heading = this.root.querySelector(`[data-lane="${button.dataset.lane}"] h2`);
      if (!heading) return;
      const smooth = window.matchMedia('(prefers-reduced-motion: no-preference)').matches;
      heading.closest('.lane').scrollIntoView({ behavior: smooth ? 'smooth' : 'auto', block: 'nearest', inline: 'start' });
      heading.focus({ preventScroll: true });
    },
    filter(event, form) {
      const name = document.activeElement?.name;
      this.pendingFocus = name ? `.filters [name="${name}"]` : '.filters button[type="submit"]';
      const query = new URLSearchParams(Object.entries(formData(form)).filter(([, value]) => value.trim() !== ''));
      this.router.navigate(`${this.state.view === 'archive' ? '/archive' : '/'}?${query}`);
    },
    clearFilters() {
      this.pendingFocus = '.filters [name="q"]';
      this.router.navigate(this.state.view === 'archive' ? '/archive' : '/');
    },
    async loadColumn(event, button) {
      const status = button.dataset.status;
      const shown = this.state.columns.find(item => item.status === status).cards.length;
      await this.mutate(async signal => {
        const column = this.state.columns.find(item => item.status === status);
        const cards = await this.cardsApi.index({ signal, query: { ...this.state.filters, status: column.status, limit: pageSize, offset: column.cards.length } });
        if (!signal.aborted) this.setState({ columns: this.state.columns.map(item => item === column ? { ...item, cards: [...item.cards, ...cards], total: cards.length < pageSize ? item.cards.length + cards.length : item.total } : item) });
      });
      // When the last page arrives the button disappears; continue from the first newly loaded card.
      this.focusIfLost(this.root?.querySelectorAll(`[data-lane="${status}"] .task-card h3 a`)[shown]);
    },
    async archivePage(event, button) {
      await this.mutate(async signal => {
        const offset = Math.max(0, this.state.archiveOffset + Number(button.dataset.direction) * pageSize);
        const cards = await this.cardsApi.index({ signal, query: { ...this.state.filters, archived: true, limit: pageSize, offset } });
        if (!signal.aborted) this.setState({ archived: cards, archiveOffset: offset, archiveMore: cards.length === pageSize });
      });
      this.focusIfLost('.archive-list a, .archive-list h2');
    },
    saveCard(event, form) {
      const data = formData(form);
      for (const field of ['description', 'assignee', 'due_date']) data[field] = data[field] || null;
      const id = this.state.card?.id;
      return this.mutate(async signal => {
        const result = id == null ? await this.cardsApi.create({ data }) : await this.cardsApi.update({ id, data });
        if (!signal.aborted) this.router.navigate(`/cards/${result.card.id}`);
      });
    },
    async moveCard(event, form) {
      const data = formData(form);
      // The form counts positions from 1 (as the Details list does); the API counts from 0.
      if (data.position === '') delete data.position;
      else data.position = Number(data.position) - 1;
      await this.mutate(async signal => {
        await this.cardsApi.move({ id: this.state.card.id, data });
        this.justMoved = this.state.card.id;
        if (signal.aborted) return;
        await this.router.handleNavigation();
        const card = this.state.card;
        if (card && !this.state.error) this.setState({ notice: `Moved to ${card.status}, position ${card.position + 1}.` });
      });
      this.focusIfLost('.move-form button[type="submit"]');
    },
    async archiveCard() {
      await this.mutate(async signal => {
        await this.cardsApi.update({ id: this.state.card.id, data: { archived: !this.state.card.archived } });
        if (signal.aborted) return;
        await this.router.handleNavigation();
        const card = this.state.card;
        if (card && !this.state.error) this.setState({ notice: card.archived ? 'Card archived.' : `Card restored to ${card.status}.` });
      });
      this.focusIfLost('[data-click="archiveCard"]');
    },
    confirmDelete(event, button) {
      if (!this.state.busy) this.setState({ confirmDelete: button.dataset.target });
    },
    cancelDelete(event, button) {
      const target = this.state.confirmDelete;
      if (this.state.busy) return;
      this.setState({ confirmDelete: '' });
      this.focusIfLost(`[data-click="confirmDelete"][data-target="${target}"]`);
    },
    deleteCard() {
      return this.mutate(async signal => {
        const archived = this.state.card.archived;
        await this.cardsApi.delete({ id: this.state.card.id });
        if (!signal.aborted) this.router.navigate(archived ? '/archive' : '/');
      });
    },
    editComment(event, button) {
      if (this.state.busy) return;
      this.setState({ editingComment: Number(button.dataset.commentId), confirmDelete: '' });
      this.focusIfLost(`form[data-comment-id="${button.dataset.commentId}"] textarea`);
    },
    cancelComment(event, button) {
      const id = button.closest('form').dataset.commentId;
      this.setState({ editingComment: null });
      this.focusIfLost(`[data-click="editComment"][data-comment-id="${id}"]`);
    },
    async saveComment(event, form) {
      const data = formData(form);
      const id = form.dataset.commentId;
      const cardId = this.state.card.id;
      await this.mutate(async signal => {
        if (id) await this.commentsApi.update({ card_id: cardId, id, data });
        else await this.commentsApi.create({ card_id: cardId, data });
        if (signal.aborted) return;
        this.setState({ editingComment: null, commentVersion: this.state.commentVersion + 1, commentOffset: id ? this.state.commentOffset : 0, notice: id ? 'Comment updated.' : 'Comment posted. Comments are shown oldest first.' });
        await this.refreshComments(signal);
      });
      this.focusIfLost(id ? `[data-click="editComment"][data-comment-id="${id}"]` : '.new-comment textarea');
    },
    async deleteComment(event, button) {
      await this.mutate(async signal => {
        await this.commentsApi.delete({ card_id: this.state.card.id, id: button.dataset.commentId });
        if (signal.aborted) return;
        this.setState({ confirmDelete: '', notice: 'Comment deleted.', commentOffset: this.state.comments.length === 1 ? Math.max(0, this.state.commentOffset - pageSize) : this.state.commentOffset });
        await this.refreshComments(signal);
      });
      this.focusIfLost('#conversation-heading');
    },
    async commentPage(event, button) {
      await this.mutate(async signal => {
        const offset = Math.max(0, this.state.commentOffset + Number(button.dataset.direction) * pageSize);
        const comments = await this.commentsApi.index({ card_id: this.state.card.id, signal, query: { limit: pageSize, offset } });
        if (!signal.aborted) this.setState({ comments, commentOffset: offset, commentMore: comments.length === pageSize, editingComment: null });
      });
      this.focusIfLost('#conversation-heading');
    },
  };
}
