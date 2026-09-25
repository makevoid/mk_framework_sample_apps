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
const formData = form => Object.fromEntries(new FormData(form));

export default class Board extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: {
      view: 'board', columns: emptyColumns(), archived: [], card: null, comments: [],
      filters: {}, loading: true, busy: false, connected: false, error: '', details: '', notice: '',
      total: 0, archiveOffset: 0, archiveMore: false, commentMore: false,
      commentOffset: 0, commentVersion: 0, editingComment: null, confirmDelete: '',
    } });
    retainViewWhileLoading(this);
    const apiOptions = { baseURL: import.meta.env.VITE_KANBAN_API_BASE_URL || import.meta.env.VITE_API_BASE_URL || '/api/backend7' };
    this.boardApi = new BoardApi(apiOptions);
    this.cardsApi = new CardApi(apiOptions);
    this.commentsApi = new CommentApi(apiOptions);
    this.onError = error => this.fail(error);
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = this.onError;
    this.router
      .route('/', context => this.index(context))
      .route('/archive', context => this.index(context, true))
      .route('/new', ({ query }) => this.setState({ view: 'editor', loading: false, card: null, error: '', details: '', notice: '', newStatus: statuses.includes(query.get('status')) ? query.get('status') : 'Todo' }))
      .route('/cards/:id/edit', context => this.show(context, 'editor'))
      .route('/cards/:id', context => this.show(context));
  }

  locals() {
    const state = this.state;
    return { ...super.locals(), statuses, priorities, studioArt, footerArt, brandArt, spriteArt,
      apiLabel: import.meta.env.VITE_MOCK_APIS === '1' ? 'mock API' : 'SampleApp7',
      draft: state.card || { title: '', description: '', status: state.newStatus || 'Todo', priority: 'normal', assignee: '', due_date: '' },
      canDrag: state.view === 'board' && !state.busy && !state.loading && !Object.keys(state.filters).length && state.columns.every(column => column.cards.length === column.total),
      laneClass: status => ['todo', 'progress', 'done'][statuses.indexOf(status)],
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
    this.setState({ error: error.message, details, loading: false, connected: error.status ? this.state.connected : false });
  }

  async index({ query, signal }, archive = false) {
    const filters = Object.fromEntries(['q', 'status', 'priority', 'assignee', 'overdue'].filter(key => query.get(key)).map(key => [key, query.get(key)]));
    this.setState({ view: archive ? 'archive' : 'board', loading: true, error: '', details: '', notice: '', card: null, filters, columns: emptyColumns(), total: 0, archived: [], confirmDelete: '' });
    const options = { signal, query: { ...filters, limit: pageSize, offset: 0 } };
    const result = archive
      ? await this.cardsApi.index({ ...options, query: { ...options.query, archived: true } })
      : await this.boardApi.index(options);
    if (signal.aborted) return;
    this.setState(archive
      ? { archived: result, archiveOffset: 0, archiveMore: result.length === pageSize, loading: false, connected: true }
      : { columns: result.columns, total: result.total, loading: false, connected: true });
  }

  async show({ params, signal }, view = 'detail') {
    this.setState({ view, loading: true, card: null, comments: [], error: '', details: '', notice: '', newStatus: null, confirmDelete: '', editingComment: null });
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
    if (event.type === 'dragend') { this.dragged = null; this.clearDrop(); return; }
    if (!this.locals().canDrag) return;
    const tile = event.target.closest('[data-card-id]');
    const lane = event.target.closest('[data-lane]');
    if (event.type === 'dragstart') {
      if (!tile) return;
      this.dragged = this.state.columns.flatMap(column => column.cards).find(card => String(card.id) === tile.dataset.cardId);
      event.dataTransfer.effectAllowed = 'move';
      event.dataTransfer.setData('text/plain', tile.dataset.cardId);
    } else if (this.dragged && lane) {
      event.preventDefault();
      if (event.type === 'dragover') {
        event.dataTransfer.dropEffect = 'move';
        this.clearDrop();
        (tile || lane).classList.add('drop-target');
      } else if (event.type === 'drop') {
        const source = this.dragged;
        this.dragged = null;
        this.clearDrop();
        if (tile?.dataset.cardId === String(source.id)) return;
        const column = this.state.columns.find(item => item.status === lane.dataset.lane);
        const target = column.cards.find(card => String(card.id) === tile?.dataset.cardId);
        let position = target ? target.position : column.total;
        if (source.status === column.status && source.position < position) position -= 1;
        return this.mutate(async signal => {
          await this.cardsApi.move({ id: source.id, data: { status: column.status, position } });
          if (!signal.aborted) await this.router.handleNavigation();
        });
      }
    }
  }

  clearDrop() { this.root.querySelectorAll('.drop-target').forEach(element => element.classList.remove('drop-target')); }

  actions = {
    skipMain(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { return this.router.dispatch(); },
    filter(event, form) {
      const query = new URLSearchParams(Object.entries(formData(form)).filter(([, value]) => value.trim() !== ''));
      this.router.navigate(`${this.state.view === 'archive' ? '/archive' : '/'}?${query}`);
    },
    clearFilters() { this.router.navigate(this.state.view === 'archive' ? '/archive' : '/'); },
    loadColumn(event, button) {
      return this.mutate(async signal => {
        const column = this.state.columns.find(item => item.status === button.dataset.status);
        const cards = await this.cardsApi.index({ signal, query: { ...this.state.filters, status: column.status, limit: pageSize, offset: column.cards.length } });
        if (!signal.aborted) this.setState({ columns: this.state.columns.map(item => item === column ? { ...item, cards: [...item.cards, ...cards], total: cards.length < pageSize ? item.cards.length + cards.length : item.total } : item) });
      });
    },
    archivePage(event, button) {
      return this.mutate(async signal => {
        const offset = Math.max(0, this.state.archiveOffset + Number(button.dataset.direction) * pageSize);
        const cards = await this.cardsApi.index({ signal, query: { ...this.state.filters, archived: true, limit: pageSize, offset } });
        if (!signal.aborted) this.setState({ archived: cards, archiveOffset: offset, archiveMore: cards.length === pageSize });
      });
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
    moveCard(event, form) {
      const data = formData(form);
      if (data.position === '') delete data.position;
      else data.position = Number(data.position);
      return this.mutate(async signal => {
        await this.cardsApi.move({ id: this.state.card.id, data });
        if (!signal.aborted) await this.router.handleNavigation();
      });
    },
    archiveCard() {
      return this.mutate(async signal => {
        await this.cardsApi.update({ id: this.state.card.id, data: { archived: !this.state.card.archived } });
        if (!signal.aborted) await this.router.handleNavigation();
      });
    },
    confirmDelete(event, button) { this.setState({ confirmDelete: button.dataset.target }); },
    cancelDelete() { this.setState({ confirmDelete: '' }); },
    deleteCard() {
      return this.mutate(async signal => {
        const archived = this.state.card.archived;
        await this.cardsApi.delete({ id: this.state.card.id });
        if (!signal.aborted) this.router.navigate(archived ? '/archive' : '/');
      });
    },
    editComment(event, button) {
      this.setState({ editingComment: Number(button.dataset.commentId), confirmDelete: '' });
    },
    cancelComment() { this.setState({ editingComment: null }); },
    saveComment(event, form) {
      const data = formData(form);
      const id = form.dataset.commentId;
      const cardId = this.state.card.id;
      return this.mutate(async signal => {
        if (id) await this.commentsApi.update({ card_id: cardId, id, data });
        else await this.commentsApi.create({ card_id: cardId, data });
        if (signal.aborted) return;
        this.setState({ editingComment: null, commentVersion: this.state.commentVersion + 1, commentOffset: id ? this.state.commentOffset : 0, notice: id ? 'Comment updated.' : 'Comment posted. Comments are shown oldest first.' });
        await this.refreshComments(signal);
      });
    },
    deleteComment(event, button) {
      return this.mutate(async signal => {
        await this.commentsApi.delete({ card_id: this.state.card.id, id: button.dataset.commentId });
        if (signal.aborted) return;
        this.setState({ confirmDelete: '', commentOffset: this.state.comments.length === 1 ? Math.max(0, this.state.commentOffset - pageSize) : this.state.commentOffset });
        await this.refreshComments(signal);
      });
    },
    commentPage(event, button) {
      return this.mutate(async signal => {
        const offset = Math.max(0, this.state.commentOffset + Number(button.dataset.direction) * pageSize);
        const comments = await this.commentsApi.index({ card_id: this.state.card.id, signal, query: { limit: pageSize, offset } });
        if (!signal.aborted) this.setState({ comments, commentOffset: offset, commentMore: comments.length === pageSize, editingComment: null });
      });
    },
  };
}
