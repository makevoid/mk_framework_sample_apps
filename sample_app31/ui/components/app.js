import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import AqueductAPI from '../api.js';
import spring from '../assets/spring.webp';
import cistern from '../assets/cistern.webp';
import junction from '../assets/junction.webp';
import orchard from '../assets/orchard.webp';
import terrace from '../assets/terrace.webp';
import canal from '../assets/canal.webp';
import valley from '../assets/valley.webp';
import wet from '../assets/wet.webp';
import dry from '../assets/dry.webp';
const art = { spring, cistern, junction, orchard, terrace, canal, valley, wet, dry };
const field = (name, label, type = 'text', options = []) => ({ name, label, type, options });
const number = (name, label, min = 0, max = 1000000) => ({ ...field(name, label, 'number'), min, max });
const note = (name, label) => field(name, label, 'textarea');
const choose = (name, label, rows) => field(name, label, 'select', rows.map(r => ({ id: r.id, name: r.name || r.title })));
const numeric = /(^id$|_id$|^version$|^x$|^y$|^capacity$|^initial_units$|^units$|^priority$|^loss_pct$)/;
const typed = data => Object.fromEntries(Object.entries(data).map(([k, v]) => [k, numeric.test(k) ? Number(v) : v]));
const format = value => new Intl.NumberFormat('en').format(value || 0);
export default class Aqueduct extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'network', d: { networks: [] }, loading: true, loadFailed: false, busy: false, error: '', notice: '', editor: null, draft: {}, epoch: 0, nodeId: null, zoom: false } });
    this.api = new AqueductAPI();
    try { this.query = JSON.parse(sessionStorage.getItem('aqueduct-context') || '{}'); } catch { this.query = {}; }
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error, true); this.onError = this.router.onError;
    for (const view of ['network', 'places', 'channels', 'experiments', 'ledger', 'compare']) this.router.route(view === 'network' ? '/' : `/${view}`, ctx => this.open(view, ctx));
    this.router.route('/run/:id', ctx => this.open('network', ctx));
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
  render() { super.render(); this.root?.querySelectorAll('header, nav, footer, main > :not(.modal)').forEach(el => { el.inert = Boolean(this.state.editor); }); }
  async open(view, ctx = {}) {
    const changed = this.visited && view !== this.state.view;
    this.visited = true;
    this.setState({ view, loading: true, loadFailed: false, editor: null, error: '', notice: '' });
    if (ctx.params?.id) {
      let record;
      try { ({ record } = await this.api.request('GET', `/simulation_runs/${ctx.params.id}`, { signal: ctx.signal })); }
      catch (error) { if (error.status === 404) return this.setState({ view: 'missing', loading: false }); throw error; }
      this.query = { network_id: record.network_id, run_id: record.id };
    }
    await this.load(ctx.signal);
    if (changed && !ctx.signal?.aborted) { scrollTo(0, 0); this.root.querySelector('main')?.focus({ preventScroll: true }); }
  }
  async load(signal) {
    this.setState({ loading: true });
    let d;
    try { d = await this.api.desk(this.query, signal); }
    catch (error) { if (![404, 409].includes(error.status)) throw error; this.query = {}; d = await this.api.desk({}, signal); }
    if (signal?.aborted) return;
    this.query.network_id = d.network?.id;
    if (d.revision) this.query.revision_id = d.revision.id;
    sessionStorage.setItem('aqueduct-context', JSON.stringify(this.query));
    this.setState({ d, loading: false, epoch: this.state.epoch + 1 });
  }
  fail(error, loadFailed = false) { if (error.name === 'AbortError') return; const detail = Object.entries(error.data?.details || {}).map(([k,v]) => `${k}: ${[].concat(v).join(', ')}`).join(' · '); this.setState({ error: [error.message, detail].filter(Boolean).join(' — '), loading: false, loadFailed }); if (!loadFailed && !this.state.editor) this.root?.querySelector('.action-alert')?.scrollIntoView({ block: 'nearest' }); }
  async mutate(callback) { if (this.state.busy) return; this.setState({ busy: true, error: '', notice: '' }); try { await callback(); } catch (error) { this.fail(error); } finally { this.setState({ busy: false }); } }
  editorFor(kind, id) {
    const d = this.state.d, m = d.map, node = m?.nodes.find(n => n.id === (id || this.state.nodeId)) || m?.nodes[0];
    const resources = { network: 'networks', revision: 'scenario_revisions', node: 'water_nodes', channel: 'channels', reservoir: 'reservoirs', demand: 'demand_profiles', allocation: 'allocation_rules' };
    const lists = { node: m?.nodes, channel: m?.channels, reservoir: m?.reservoirs, demand: m?.demands, allocation: m?.allocations };
    const old = kind === 'network' && id ? d.network : kind === 'revision' && id ? d.revision : lists[kind]?.find(r => r.id === id);
    const defaults = { network_id: d.network?.id, revision_id: d.revision?.id, node_id: node?.id, kind: 'junction', x: 50, y: 50, capacity: 20, initial_units: 0, loss_pct: 0, units: 6, priority: 50, from_node_id: m?.nodes.find(n => n.kind !== 'consumer')?.id, to_node_id: m?.nodes.find(n => n.kind !== 'source')?.id, channel_id: m?.channels[0]?.id, ...old };
    const nodeChoices = (m?.nodes || []).map(n => ({ id: n.id, name: `${n.name} / ${n.kind}` }));
    const configs = {
      network: { title: old ? 'Give this place a name.' : 'A new little world.', fields: [field('name', 'Network name'), note('description', 'About this fictional place')] },
      revision: { title: old ? 'Name this possibility.' : 'Begin a fresh network plan.', help: 'A blank scenario starts without nodes. Branch a saved run to copy its exact original network and starting storage.', fields: [field('title', 'Scenario title'), note('description', 'What would you like to explore?')] },
      node: { title: old ? 'A place in the network.' : 'Put a place on the map.', help: 'Position uses a 5–95 percent canvas. Sources supply water, reservoirs hold it, junctions distribute it and consumers use it. Node keys and kinds stay fixed for comparison.', fields: [field('name', 'Place name'), ...(!old ? [field('key', 'Stable key / lowercase, no spaces'), choose('kind', 'Kind of place', ['source','reservoir','junction','consumer'].map(id => ({ id, name: id })))] : []), number('x', 'Horizontal position / 5–95', 5, 95), number('y', 'Vertical position / 5–95', 5, 95), note('description', 'A note about this place')] },
      channel: { title: old ? 'Make room for the water.' : 'Connect two places.', help: 'Channels point downstream and cannot form a cycle. Capacity is gross water per turn; loss is rounded down to whole units. Sources have no incoming channels and consumers are terminal.', fields: [field('name', 'Channel name'), choose('from_node_id', 'From', nodeChoices), choose('to_node_id', 'To', nodeChoices), number('capacity', 'Capacity / whole units per turn', 1), number('loss_pct', 'Configured loss / 0–100 percent', 0, 100)] },
      reservoir: { title: 'A little water for later.', help: 'Water leaves through outgoing channels first. What remains fills storage up to capacity; the rest spills. Initial storage starts each new run.', fields: [...(!old ? [choose('node_id', 'Reservoir', nodeChoices.filter(n => m.nodes.find(x => x.id === n.id).kind === 'reservoir'))] : []), number('capacity', 'Storage capacity / units', 1), number('initial_units', 'Starting water / units')] },
      demand: { title: 'What this place needs.', help: 'Demand is constant each turn. Arriving water meets as much as possible; any excess spills at this terminal consumer.', fields: [...(!old ? [choose('node_id', 'Consumer', nodeChoices.filter(n => m.nodes.find(x => x.id === n.id).kind === 'consumer'))] : []), number('units', 'Demand / whole units per turn')] },
      allocation: { title: 'Choose what flows first.', help: 'At each node, channels take water in ascending priority order. Ties use the destination key. Unconfigured channels use priority 50. Allocation fills capacity; it does not optimize downstream demand.', fields: [...(!old ? [choose('channel_id', 'Channel', m?.channels || [])] : []), number('priority', 'Priority / 1 first, 100 last', 1, 100)] },
      start: { title: 'Let this little world flow.', action: 'start', help: 'Freeze the current nodes, channels, starting storage, demand and allocation order. Later edits will not change this run. You provide each source’s inflow one turn at a time.', fields: [field('title', 'Run title')] },
      branch: { title: 'Try another tomorrow.', action: 'branch', help: 'Copy this saved run’s exact original scenario and starting storage. Widen a channel or change an allocation, then run the same inputs to compare.', fields: [field('title', 'New scenario title')] },
      advance: { title: 'What arrives this turn?', action: 'advance', help: 'Enter whole water units for every source, including zero for none. Resolve once: deliveries + losses + spill + closing storage must equal opening storage + inflow.', fields: (m?.nodes || []).filter(n => n.kind === 'source').map(n => number(`source_${n.key}`, `${n.name} / water units`)) },
    };
    if (kind === 'start') Object.assign(defaults, { id: d.revision.id, version: d.revision.version, title: '' });
    if (kind === 'branch') Object.assign(defaults, { id: id || d.run.id, title: '' });
    if (kind === 'advance') { Object.assign(defaults, { id: d.run.id, version: d.run.version }); const previous = JSON.parse(d.turns.at(-1)?.inputs || '{}'); for (const n of m.nodes.filter(n => n.kind === 'source')) defaults[`source_${n.key}`] = previous[n.key] || 0; }
    return { ...configs[kind], resource: resources[kind], kind, id: old?.id, defaults };
  }
  locals() {
    const { d, editor, nodeId } = this.state, m = d.map;
    const nodes = (m?.nodes || []).map(n => { const reservoir = m.reservoirs.find(r => r.node_id === n.id), demand = m.demands.find(r => r.node_id === n.id), ledger = JSON.parse(d.selected_turn?.ledger || '[]').find(r => r.key === n.key), storage = d.storage?.find(r => r.node_key === n.key); return { ...n, reservoir, demand, ledger, level: storage ? storage.closing : reservoir?.initial_units || 0, image: art[n.kind === 'source' ? 'spring' : n.kind === 'reservoir' ? 'cistern' : n.kind === 'junction' ? 'junction' : n.key.includes('orchard') ? 'orchard' : 'terrace'] }; });
    const channels = (m?.channels || []).map(c => { const from = nodes.find(n => n.id === c.from_node_id), to = nodes.find(n => n.id === c.to_node_id), flow = d.flows?.find(f => f.channel_id === c.id), allocation = m.allocations.find(a => a.channel_id === c.id); const x1=from.x*10,y1=from.y*6,x2=to.x*10,y2=to.y*6; return { ...c, from, to, flow, allocation, path: `M${x1},${y1} C${(x1+x2)/2},${y1} ${(x1+x2)/2},${y2} ${x2},${y2}`, mx:(x1+x2)/2, my:(y1+y2)/2, angle: Math.atan2(y2-y1,x2-x1)*180/Math.PI, priority: allocation?.priority || 50 }; });
    const node = nodes.find(n => n.id === nodeId) || nodes.find(n => n.kind === 'reservoir') || nodes[0];
    const flowText = c => c.flow ? `${c.flow.received} of ${c.capacity} units received${c.flow.lost ? `, ${c.flow.lost} lost` : ''}` : `capacity ${c.capacity} per turn`;
    const mapSummary = nodes.length ? `Network diagram with ${nodes.length} places and ${channels.length} channels. ` + channels.map(c => `${c.name}: ${c.from.name} to ${c.to.name}, ${flowText(c)}.`).join(' ') : 'Empty network diagram.';
    const turns = d.turns || [], maxChart = Math.max(1,...turns.map(t => Math.max(t.delivered,t.shortage,t.closing)));
    return { ...super.locals(), art, format, nodes, channels, node, m, editable: !d.run, turns, maxChart, mapSummary,
      context: d.run ? `run:${d.run.id}` : `scenario:${d.revision?.id || ''}`, form: editor ? { ...editor.defaults, ...this.state.draft } : {},
      ledger: JSON.parse(d.selected_turn?.ledger || '[]'),
      totalDemand: m?.demands.reduce((sum,r)=>sum+r.units,0) || 0,
      totalCapacity: m?.reservoirs.reduce((sum,r)=>sum+r.capacity,0) || 0,
      totalStorage: nodes.reduce((sum,n)=>sum+n.level,0),
      nodeName: key => nodes.find(n => n.key === key)?.name || key,
      turnLabel: d.run ? d.selected_turn ? `Turn ${d.selected_turn.number}` : 'Before the first turn' : 'The starting picture',
    };
  }
  actions = {
    skip(event) { event.preventDefault(); this.root.querySelector('main').focus(); },
    retry() { return this.router.handleNavigation(); },
    dismiss() { this.setState({ error: '' }); },
    network(event, select) { this.query = { network_id: Number(select.value) }; this.setState({ nodeId: null }); return this.router.navigate('/'); },
    context(event, select) { const [kind,id] = select.value.split(':'); this.query = { network_id: this.state.d.network.id, [kind === 'run' ? 'run_id' : 'revision_id']: Number(id) }; this.setState({ nodeId: null }); return this.open(this.state.view); },
    node(event, button) { this.setState({ nodeId: Number(button.dataset.id) }); },
    zoom() { this.setState({ zoom: !this.state.zoom }); },
    chartTurn(event, button) { this.query.turn = Number(button.dataset.number); return this.load(); },
    turn(event, input) { this.query.turn = Number(input.value); return this.load(); },
    compare(event, select) { this.query.compare_id = Number(select.value); return this.load(); },
    edit(event, button) { this.trigger=button; const editor=this.editorFor(button.dataset.kind, Number(button.dataset.id) || null); if(button.dataset.node)editor.defaults.node_id=Number(button.dataset.node); if(button.dataset.channel)editor.defaults.channel_id=Number(button.dataset.channel); this.setState({ editor, draft: {}, error: '', epoch: this.state.epoch+1 }); requestAnimationFrame(()=>this.root.querySelector('.editor input, .editor select, .editor textarea')?.focus()); },
    close() { if (this.state.busy) return; this.setState({ editor: null, draft: {}, error: '' }); if(this.trigger?.isConnected)this.trigger.focus(); },
    remember(event, input) { this.state.draft = Object.fromEntries(new FormData(input.closest('form'))); },
    save(event, form) { this.actions.remember.call(this,event,form); const e=this.state.editor; return this.mutate(async()=>{
      const data=typed({...e.defaults,...this.state.draft});
      if(e.kind==='advance') data.inputs=JSON.stringify(Object.fromEntries(this.state.d.map.nodes.filter(n=>n.kind==='source').map(n=>[n.key,Number(data[`source_${n.key}`])])));
      const result=e.action?await this.api.act(e.action,data):await this.api.save(e.resource,e.id,data);
      if(e.kind==='network')this.query={network_id:result.id};
      if(['revision','branch'].includes(e.kind))this.query={network_id:this.state.d.network.id,revision_id:e.kind==='branch'?result.record.id:result.id};
      if(e.kind==='start')this.query={network_id:this.state.d.network.id,run_id:result.record.id};
      if(e.kind==='advance')delete this.query.turn;
      await this.load();this.setState({editor:null,draft:{},notice:e.kind==='advance'?'Every unit accounted for. This turn is saved.':'Saved. Another possibility takes shape.'});
      if(['network','revision','branch','start'].includes(e.kind))this.router.navigate('/');
    }); },
    finish(){ return this.mutate(async()=>{await this.api.act('finish',{id:this.state.d.run.id,version:this.state.d.run.version});await this.load();this.setState({notice:'This run is finished and preserved.'});}); },
    remove(event,button){return this.mutate(async()=>{await this.api.request('DELETE',`/${button.dataset.resource}/${button.dataset.id}`,{data:{version:Number(button.dataset.version)}});if(button.dataset.resource==='networks')this.query={};if(button.dataset.resource==='scenario_revisions')delete this.query.revision_id;await this.load();});},
  };
}
