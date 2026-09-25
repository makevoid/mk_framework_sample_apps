import Workspace from '../../../frontend/workspace.js';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/forma-v2-hero.webp';
import paper from '../assets/forma-v2-paper.webp';
import icons from '../assets/forma-v2-icons.webp';
const score = r => Math.round(r.impact * r.confidence / r.effort);
export default class App extends Workspace {
  constructor(options = {}) { super(options, config, template, { hero, paper, icons }, { layout: 'matrix' }); }
  defaults() { return { impact: 3, effort: 3, confidence: 50, hypothesis: '' }; }
  locals() {
    const base = super.locals(), s = this.state;
    const experiments = s.records.filter(base.matches).filter(r => s.filter === 'concluded' ? r.completed : !r.completed).sort((a, b) => score(b) - score(a) || a.id - b.id);
    return { ...base, experiments, score, leading: experiments[0],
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
  actions = { ...this.actions, layoutView(event, button) { this.setState({ layout: button.dataset.layout }); } };
}
