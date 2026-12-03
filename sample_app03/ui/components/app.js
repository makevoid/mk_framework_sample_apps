import Workspace from '../../../frontend/workspace.js';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/forma-v2-hero.webp';
import paper from '../assets/forma-v2-paper.webp';
import icons from '../assets/forma-v2-icons.webp';
const score = r => Math.round(r.impact * r.confidence / r.effort);
const layoutKey = 'forma.layout';
const storedLayout = () => { try { return localStorage.getItem(layoutKey) === 'ranked' ? 'ranked' : 'matrix'; } catch { return 'matrix'; } };
const sectors = [
  { id: 'quick', code: 'Q1', name: 'Quick wins', note: 'High impact · small effort', icon: 2, test: r => r.impact >= 4 && r.effort <= 2 },
  { id: 'bets', code: 'Q2', name: 'Big bets', note: 'High impact · larger effort', icon: 0, test: r => r.impact >= 4 && r.effort > 2 },
  { id: 'small', code: 'Q3', name: 'Small steps', note: 'Lower impact · small effort', icon: 1, test: r => r.impact < 4 && r.effort <= 2 },
  { id: 'rethink', code: 'Q4', name: 'Worth a rethink', note: 'Lower impact · larger effort', icon: 3, test: r => r.impact < 4 && r.effort > 2 },
];
const sectorOf = r => sectors.find(sector => sector.test(r)) || sectors[3];
// Decorative field-map coordinates: one 5×5 cell per impact/effort pair, with
// experiments that share a cell fanned out around its centre.
const fan = [[0, 0], [.26, .18], [-.26, -.18], [-.22, .24], [.22, -.24], [0, .32], [0, -.32], [.34, 0], [-.34, 0]];
// The sprite frames each icon in a ruled cell; these offsets crop just inside
// the cells (paired with background-size 474% 237% in style.css).
const iconX = [2.85, 34.3, 65.7, 97.2];
const clamp = value => Math.min(5, Math.max(1, Number(value) || 1));
const plotPoints = records => {
  const seen = new Map();
  return records.slice(0, 120).map(r => {
    const impact = clamp(r.impact), effort = clamp(r.effort), cell = `${impact}:${effort}`, n = seen.get(cell) || 0;
    seen.set(cell, n + 1);
    const [dx, dy] = fan[n % fan.length];
    return { id: r.id, title: r.title, sector: sectorOf(r).id,
      style: `--x:${((effort - .5 + dx) * 20).toFixed(2)}%;--y:${((impact - .5 + dy) * 20).toFixed(2)}%;--s:${(7 + Math.min(100, Math.max(0, r.confidence)) / 100 * 9).toFixed(1)}px` };
  });
};
export default class App extends Workspace {
  constructor(options = {}) { super(options, config, template, { hero, paper, icons }, { layout: storedLayout() }); }
  defaults() { return { impact: 3, effort: 3, confidence: 50, hypothesis: '' }; }
  fail(error) {
    super.fail(error);
    if (error.name !== 'AbortError') this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest' });
  }
  locals() {
    const base = super.locals(), s = this.state, query = s.query.toLowerCase();
    // The hypothesis is the main content of an experiment, so search it too.
    const matches = r => !query || `${r.title} ${r.description || ''} ${r.hypothesis || ''}`.toLowerCase().includes(query);
    const experiments = s.records.filter(matches).filter(r => s.filter === 'concluded' ? r.completed : !r.completed).sort((a, b) => score(b) - score(a) || a.id - b.id);
    const active = s.records.filter(r => !r.completed);
    const quadrants = sectors.map(({ test, ...sector }) => ({ ...sector, records: experiments.filter(test) }));
    return { ...base, matches, experiments, score, leading: experiments[0], quadrants,
      activeCount: active.length,
      testedCount: s.records.filter(r => r.completed).length,
      // Bars are drawn relative to the strongest experiment in the current view.
      topScore: Math.max(1, ...experiments.map(score)),
      labTop: active.length ? Math.max(...active.map(score)) : '—',
      meanConfidence: active.length ? Math.round(active.reduce((sum, r) => sum + Number(r.confidence || 0), 0) / active.length) + '%' : '—',
      plot: plotPoints(experiments),
      plotSummary: `${experiments.length} ${experiments.length === 1 ? 'experiment' : 'experiments'} plotted by impact and effort: ` + quadrants.map(q => `${q.records.length} in ${q.name.toLowerCase()}`).join(', ') + '.',
      sectorOf, plotPoints,
      iconStyle: index => `background-image:url(${icons});background-position:${iconX[index] ?? 0}% 42.6%`,
      experimentLabel: r => `${r.title}, priority ${score(r)}, impact ${r.impact} of 5, effort ${r.effort} of 5, confidence ${r.confidence}%`,
    };
  }
  actions = { ...this.actions,
    layoutView(event, button) {
      const layout = button.dataset.layout;
      try { localStorage.setItem(layoutKey, layout); } catch {}
      this.setState({ layout });
    },
    clearSearch() {
      // The search field is uncontrolled, so reset its live value before rendering.
      const input = this.root.querySelector('.search input[name=q]');
      if (input) { input.value = ''; input.focus(); }
      this.setState({ query: '' });
    },
  };
}
