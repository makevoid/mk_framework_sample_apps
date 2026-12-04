import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([p, url]) => [p.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
const dayString = d => d.toISOString().slice(0,10);
const reduced = () => window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
const glide = () => (reduced() ? 'auto' : 'smooth');
const longDate = id => new Date(id + 'T12:00:00Z').toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long', timeZone: 'UTC' });
const shortDate = id => new Date(id + 'T12:00:00Z').toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'UTC' });
// A jar is full at 1 kg, 1 l or 12 pieces (base units), so stock levels read the same everywhere.
const JAR = { g: 1000, kg: 1, ml: 1000, l: 1, tsp: 200, tbsp: 66.667, piece: 12 };
const level = e => Math.max(0.04, Math.min(1, Number(e.quantity) / (JAR[e.unit] || 1)));
const levelWord = v => v >= 0.66 ? 'Well stocked' : v >= 0.25 ? 'Some left' : 'Running low';
const blank = () => ({ title: '', description: '', servings: 4, prep_minutes: 30, image_url: 'orzo', tags: [], ingredients: [{ key: 1, ingredient_id: '', quantity: 100, unit: 'g' }], steps: [{ key: 1, instruction: '' }] });
export default class App extends MkFrame.Component {
  constructor() {
    super({ template, state: { view: 'browse', loading: true, busy: false, user: null, error: '', notice: '', recipes: [], total: 0, offset: 0, filters: {}, catalog: { ingredients: [], units: [], tags: [], meals: [] }, recipe: null, draft: blank(), version: 0, registering: false, week: '', planned_meals: [], pantry: [], items: [], conversions: '', planDraft: null, checked: {}, loadFailed: false, canRetry: false } });
    this.baseURL = import.meta.env.VITE_SAMPLE_APP15_API_BASE_URL || '/api/backend15'; this.api = new API({ baseURL: this.baseURL });
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false, loadFailed: false, canRetry: false, error: '' }) }); this.router.onError = e => this.fail(e, true);
    this.router.route('/', c => this.browse(c)); this.router.route('/recipes/:id', c => this.detail(c)); this.router.route('/edit/:id', c => this.editor(c)); this.router.route('/login', c => this.loginPage(c)); this.router.route('/planner', c => this.planner(c)); this.router.route('/pantry', c => this.pantryPage(c)); this.router.route('/shopping', c => this.shopping(c));
  }
  onMount() { this.router.start(); } onUnmount() { this.router.stop(); }
  locals() { const days = this.state.week ? Array.from({ length: 7 }, (_, i) => { const d = new Date(this.state.week + 'T12:00:00Z'); d.setUTCDate(d.getUTCDate() + i); return { id: dayString(d), label: d.toLocaleDateString('en-GB', { weekday: 'short', timeZone: 'UTC' }), day: d.getUTCDate(), long: longDate(dayString(d)), today: dayString(d) === this.state.catalog.today }; }) : [];
    const section = { browse: 'recipes', detail: 'recipes', editor: 'recipes', planner: 'planner', pantry: 'pantry', shopping: 'shopping' }[this.state.view] || ''; return { ...super.locals(), art, days, section, longDate, shortDate, level, levelWord, folio: n => 'No. ' + String(n).padStart(3, '0'), image: k => k?.startsWith('/uploads/') ? this.baseURL + k : art[k] || art.orzo, label: s => s.replaceAll('-', ' ').replace(/^./, c => c.toUpperCase()), qty: n => new Intl.NumberFormat('en-GB', { maximumFractionDigits: 3 }).format(n), mealFor: (date, meal) => this.state.planned_meals.find(p => p.date === date && p.meal === meal), editable: r => this.state.user && (r.user_id === this.state.user.id || this.state.user.role === 'admin'), buyCount: this.state.items.filter(i => i.to_buy > 0).length }; }
  request(method, path, data, signal) { return this.api.request(method, path, { data, signal }); }
  fail(e, load = false) {
    if (e.name === 'AbortError') return;
    if (!load) this.flash = '';
    if (e.status === 401) { this.setState({ view: 'login', user: null, registering: false, loading: false, loadFailed: false, canRetry: false, error: load ? '' : e.message }); return; }
    // A failed route load must not leave the previous route's view (or the blank
    // first-load browse page) on screen; Retry is offered only for loads so a failed
    // save never re-runs the route and wipes what the user typed.
    this.setState({ loading: false, error: e.message, canRetry: load, loadFailed: load || this.state.loadFailed });
    if (!load) this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest', behavior: glide() });
  }
  async setup(signal) {
    // Keep the current view mounted while the next route loads. Replacing it with
    // the loading placeholder made every menu change visibly flash.
    this.root.querySelector('main')?.setAttribute('aria-busy', 'true');
    const [session, catalog] = await Promise.all([
      this.request('GET', '/sessions', undefined, signal),
      this.request('GET', '/catalog', undefined, signal),
    ]);
    return { user: session.user, catalog };
  }
  show(view, context, result = {}) {
    const moved = this.shown && (view !== this.state.view || this.state.loadFailed);
    this.setState({ ...context, ...result, view, loading: false, error: '', notice: this.flash || '', planDraft: null, loadFailed: false, canRetry: false });
    this.flash = '';
    // Hash routes keep the old scroll position; start each new view at the top.
    if (moved) { window.scrollTo(0, 0); this.root.querySelector('main')?.focus({ preventScroll: true }); }
    this.shown = true;
  }
  allowed(context) {
    if (context.user) return true;
    this.show('login', context, { registering: false });
    return false;
  }
  async browse({ signal, query }) {
    const context = await this.setup(signal);
    const filters = Object.fromEntries(query);
    const result = await this.api.request('GET', '/recipes', { signal, query: { ...filters, limit: 12 } });
    if (!signal.aborted) this.show('browse', context, { ...result, filters, offset: Number(filters.offset) || 0 });
  }
  async detail({ signal, params, query }) {
    const context = await this.setup(signal);
    const result = await this.api.request('GET', '/recipes/' + params.id, { signal, query: Object.fromEntries(query) });
    if (!signal.aborted) this.show('detail', context, result);
  }
  async editor({ signal, params }) {
    const context = await this.setup(signal);
    if (signal.aborted || !this.allowed(context)) return;
    let draft = blank();
    if (params.id !== 'new') {
      const { recipe } = await this.request('GET', '/recipes/' + params.id, undefined, signal);
      draft = { ...recipe, ingredients: recipe.ingredients.map(x => ({ ...x, key: x.id })), steps: recipe.steps.map(x => ({ ...x, key: x.id })) };
    }
    if (!signal.aborted) this.show('editor', context, { draft, version: this.state.version + 1 });
  }
  async loginPage({ signal }) {
    const context = await this.setup(signal);
    if (!signal.aborted) this.show('login', context, { registering: false });
  }
  async allRecipes(signal) { const recipes = []; let offset = 0; do { const result = await this.api.request('GET', '/recipes', { signal, query: { limit: 100, offset } }); recipes.push(...result.recipes); if (recipes.length >= result.total) break; offset += 100; } while (!signal.aborted); return recipes; }
  async planner({ signal, query }) {
    const context = await this.setup(signal);
    if (signal.aborted || !this.allowed(context)) return;
    const [result, recipes] = await Promise.all([
      this.api.request('GET', '/planned_meals', { signal, query: Object.fromEntries(query) }),
      this.allRecipes(signal),
    ]);
    if (!signal.aborted) this.show('planner', context, { ...result, recipes });
  }
  async pantryPage({ signal }) {
    const context = await this.setup(signal);
    if (signal.aborted || !this.allowed(context)) return;
    const result = await this.request('GET', '/pantry', undefined, signal);
    if (!signal.aborted) this.show('pantry', context, { ...result, version: this.state.version + 1 });
  }
  async shopping({ signal, query }) {
    const context = await this.setup(signal);
    if (signal.aborted || !this.allowed(context)) return;
    const result = await this.api.request('GET', '/shopping', { signal, query: Object.fromEntries(query) });
    if (!signal.aborted) this.show('shopping', context, { ...result, checked: {} });
  }
  async mutate(fn) { if (this.state.busy) return; const signal = this.router.abort.signal; this.setState({ busy: true, error: '', notice: '' }); try { await fn(signal); } catch (e) { if (!signal.aborted) this.fail(e); } finally { if (this.root) this.setState({ busy: false }); } }
  draftFrom(form) { if (!form) return this.state.draft; const fd = new FormData(form); const data = Object.fromEntries(fd); const ingredients = [...form.querySelectorAll('.ingredient-row')].map(row => ({ key: Number(row.dataset.key), ingredient_id: Number(row.querySelector('[data-field=ingredient]').value), quantity: Number(row.querySelector('[data-field=quantity]').value), unit: row.querySelector('[data-field=unit]').value })); const steps = [...form.querySelectorAll('.step-row')].map(row => ({ key: Number(row.dataset.key), instruction: row.querySelector('textarea').value })); return { ...this.state.draft, title: data.title, description: data.description, servings: Number(data.servings), prep_minutes: Number(data.prep_minutes), image_url: data.image_url, tags: fd.getAll('tags'), ingredients, steps }; }
  actions = {
    skip(e) { e.preventDefault(); this.root.querySelector('main').focus(); }, explore() { const el = this.root.querySelector('#recipes'); el?.scrollIntoView({ behavior: glide() }); el?.querySelector('input')?.focus({ preventScroll: true }); }, retry() { this.setState({ error: '', canRetry: false }); this.router.handleNavigation(); }, dismiss() { this.setState({ error: '' }); },
    filter(e, form) { this.router.navigate('/?' + new URLSearchParams(new FormData(form))); }, next() { this.router.navigate('/?' + new URLSearchParams({ ...this.state.filters, offset: this.state.offset + 12 })); }, previous() { this.router.navigate('/?' + new URLSearchParams({ ...this.state.filters, offset: Math.max(0, this.state.offset - 12) })); },
    scale(e, form) { this.router.navigate('/recipes/' + this.state.recipe.id + '?' + new URLSearchParams(new FormData(form))); },
    toggleRegister() { this.setState({ registering: !this.state.registering, error: '' }); }, login(e, form) { const data = Object.fromEntries(new FormData(form)); form.elements.password.value = ''; return this.mutate(async signal => { const result = await this.request('POST', this.state.registering ? '/accounts' : '/sessions', data, signal); if (!signal.aborted) { this.setState({ user: result.user }); if (/^#\/(planner|pantry|shopping|edit\/)/.test(location.hash)) this.router.handleNavigation(); else this.router.navigate('/planner'); } }); },
    logout() { return this.mutate(async signal => { await this.request('DELETE', '/sessions/current', {}, signal); if (!signal.aborted) { this.setState({ view: 'browse', loading: true, user: null, planned_meals: [], pantry: [], items: [] }); this.router.navigate('/'); } }); },
    addIngredient(e, button) { const draft = this.draftFrom(button.form); const key = Math.max(0,...draft.ingredients.map(x => x.key)) + 1; this.setState({ draft: { ...draft, ingredients: [...draft.ingredients, { key, ingredient_id: this.state.catalog.ingredients[0]?.id || '', quantity: 100, unit: 'g' }] }, version: this.state.version + 1 }); },
    addStep(e, button) { const draft = this.draftFrom(button.form); const key = Math.max(0,...draft.steps.map(x => x.key)) + 1; this.setState({ draft: { ...draft, steps: [...draft.steps, { key, instruction: '' }] }, version: this.state.version + 1 }); },
    removeRow(e, button) { const draft = this.draftFrom(button.form); const kind = button.dataset.kind; draft[kind] = draft[kind].filter(x => x.key !== Number(button.dataset.key)); this.setState({ draft, version: this.state.version + 1 }); },
    moveRow(e, button) { const draft = this.draftFrom(button.form); const kind = button.dataset.kind; const index = draft[kind].findIndex(x => x.key === Number(button.dataset.key)); if (index < 1) return; [draft[kind][index-1],draft[kind][index]] = [draft[kind][index],draft[kind][index-1]]; this.setState({ draft, version: this.state.version + 1 }); },
    saveRecipe(e, form) { const draft = this.draftFrom(form); return this.mutate(async signal => { const result = await this.request(draft.id ? 'PATCH' : 'POST', '/recipes' + (draft.id ? '/' + draft.id : ''), { ...draft, steps: draft.steps.map(x => x.instruction) }, signal); if (!signal.aborted) this.router.navigate('/recipes/' + result.recipe.id); }); },
    deleteRecipe() { if (!window.confirm('Delete “' + this.state.recipe.title + '” from the recipe box?')) return; this.flash = 'Recipe deleted.'; return this.mutate(async signal => { await this.request('DELETE', '/recipes/' + this.state.recipe.id, {}, signal); if (!signal.aborted) this.router.navigate('/'); }); },
    catalogIngredient(e, form) { const draft = this.root.querySelector('form.editor') ? this.draftFrom(this.root.querySelector('form.editor')) : this.state.draft; const data = Object.fromEntries(new FormData(form)); return this.mutate(async signal => { await this.request('POST', '/ingredients', data, signal); const catalog = await this.request('GET', '/catalog', undefined, signal); if (!signal.aborted) { this.setState({ catalog, draft, version: this.state.version + 1, notice: 'Ingredient added to the catalog.' }); form.reset(); } }); },
    upload(e, input) { const file = input.files[0]; if (!file) return; const draft = this.draftFrom(input.form); return this.mutate(async signal => { if (file.size > 5_000_000) throw new Error('Choose a photo under 5 MB.'); const data = await new Promise((resolve,reject) => { const reader = new FileReader(); reader.onload = () => resolve(reader.result); reader.onerror = () => reject(new Error('Could not read image')); reader.readAsDataURL(file); }); const result = await this.request('POST', '/uploads', { data }, signal); if (!signal.aborted) this.setState({ draft: { ...draft, image_url: result.image_url }, version: this.state.version + 1 }); }); },
    week(e, button) { const date = new Date(this.state.week + 'T12:00:00Z'); date.setUTCDate(date.getUTCDate() + Number(button.dataset.delta)); this.router.navigate('/' + this.state.view + '?week=' + dayString(date)); },
    weekDate(e, input) { if (input.value) this.router.navigate('/' + this.state.view + '?week=' + input.value); },
    planSlot(e, button) { const old = this.state.planned_meals.find(x => x.id === Number(button.dataset.id)); this.setState({ planDraft: old ? { ...old } : { date: button.dataset.date, meal: button.dataset.meal, recipe_id: this.state.recipes[0]?.id || '', servings: 2 }, version: this.state.version + 1 }); const form = this.root.querySelector('form.plan-form'); form?.scrollIntoView({ behavior: glide(), block: 'center' }); form?.elements.recipe_id?.focus({ preventScroll: true }); },
    closePlan() { this.setState({ planDraft: null }); },
    savePlan(e, form) { const data = Object.fromEntries(new FormData(form)); data.recipe_id = Number(data.recipe_id); data.servings = Number(data.servings); const id = this.state.planDraft.id; return this.mutate(async signal => { await this.request(id ? 'PATCH' : 'POST', '/planned_meals' + (id ? '/' + id : ''), data, signal); if (!signal.aborted) { this.flash = id ? 'Plan updated.' : 'Added to the plan.'; this.router.handleNavigation(); } }); },
    unplan(e, button) { return this.mutate(async signal => { await this.request('DELETE', '/planned_meals/' + button.dataset.id, {}, signal); if (!signal.aborted) { this.flash = 'Meal removed from the plan.'; this.router.handleNavigation(); } }); },
    stock(e, form) { const data = Object.fromEntries(new FormData(form)); data.ingredient_id = Number(data.ingredient_id); data.quantity = Number(data.quantity); return this.mutate(async signal => { await this.request('POST', '/pantry', data, signal); if (!signal.aborted) { this.flash = 'Pantry updated.'; this.router.handleNavigation(); } }); },
    editStock(e, button) { const row = this.state.pantry.find(x => x.id === Number(button.dataset.id)); const form = this.root.querySelector('form.stock-form'); form.elements.ingredient_id.value = row.ingredient_id; form.elements.quantity.value = row.quantity; form.elements.unit.value = row.unit; form.scrollIntoView({ behavior: glide(), block: 'center' }); form.elements.quantity.focus({ preventScroll: true }); },
    removeStock(e, button) { return this.mutate(async signal => { await this.request('DELETE', '/pantry/' + button.dataset.id, {}, signal); if (!signal.aborted) { this.flash = 'Removed from the pantry.'; this.router.handleNavigation(); } }); },
    check(e, input) { this.setState({ checked: { ...this.state.checked, [input.dataset.key]: input.checked } }); }, print() { window.print(); }
  };
}
