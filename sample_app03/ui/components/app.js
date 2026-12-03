import Workspace from '../../../frontend/workspace.js';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/forma-v2-hero.webp';
import paper from '../assets/forma-v2-paper.webp';
import icons from '../assets/forma-v2-icons.webp';
const score = r => Math.round(r.impact * r.confidence / r.effort);
const layoutKey = 'forma.layout';
const storedLayout = () => { try { return localStorage.getItem(layoutKey) === 'ranked' ? 'ranked' : 'matrix'; } catch { return 'matrix'; } };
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
    return { ...base, matches, experiments, score, leading: experiments[0],
      activeCount: s.records.filter(r => !r.completed).length,
      testedCount: s.records.filter(r => r.completed).length,
      quadrants: [
        { id: 'quick', name: 'Quick wins', note: 'High impact · small effort', icon: 2, records: experiments.filter(r => r.impact >= 4 && r.effort <= 2) },
        { id: 'bets', name: 'Big bets', note: 'High impact · larger effort', icon: 0, records: experiments.filter(r => r.impact >= 4 && r.effort > 2) },
        { id: 'small', name: 'Small steps', note: 'Lower impact · small effort', icon: 1, records: experiments.filter(r => r.impact < 4 && r.effort <= 2) },
        { id: 'rethink', name: 'Worth a rethink', note: 'Lower impact · larger effort', icon: 3, records: experiments.filter(r => r.impact < 4 && r.effort > 2) },
      ],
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
