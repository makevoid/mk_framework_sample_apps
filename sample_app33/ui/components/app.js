import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import GridlightAPI from '../api.js';
import {editorFor,payload} from './editor.js';
const art=Object.fromEntries(Object.entries(import.meta.glob('../assets/*.webp',{eager:true,query:'?url',import:'default'})).map(([k,v])=>[k.split('/').pop().replace('.webp',''),v]));
const fmt=v=>new Intl.NumberFormat('en').format(v||0);
const hour=n=>String(n).padStart(2,'0')+':00';
const parse=value=>JSON.parse(value||'['+Array(24).fill(0).join(',')+']');
export default class Gridlight extends MkFrame.Component {
  constructor(options={}) {
    super({...options,template,state:{view:'day',d:{neighborhoods:[]},loading:true,busy:false,error:'',notice:'',editor:null,draft:{},epoch:0,selectedHour:12}});
    this.api=new GridlightAPI();
    try{this.query=JSON.parse(sessionStorage.getItem('gridlight-context')||'{}');}catch{this.query={};}
    this.router=new MkFrame.Router({notFound:()=>this.setState({view:'missing',loading:false})});
    this.router.onError=error=>this.fail(error);this.onError=this.router.onError;
    for(const view of ['day','supply','demand','storage','runs','compare'])this.router.route(view==='day'?'/':`/${view}`,ctx=>this.open(view,ctx));
    this.router.route('/run/:id',ctx=>this.open('day',ctx));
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
    this.setState({ view, loading: true, editor: null, error: '', notice: '' });
    if (ctx.params?.id) { const { record } = await this.api.request('GET', `/simulation_runs/${ctx.params.id}`, { signal: ctx.signal }); this.query = { ...(this.query.run_id === record.id ? this.query : {}), neighborhood_id: record.neighborhood_id, run_id: record.id }; }
    await this.load(ctx.signal);
  }
  async load(signal) {
    this.setState({ loading: true });
    let d;
    try { d = await this.api.desk(this.query, signal); }
    catch (error) { if (![404, 409].includes(error.status)) throw error; this.query = {}; d = await this.api.desk({}, signal); }
    if (signal?.aborted) return;
    this.query.neighborhood_id = d.neighborhood?.id;
    if (d.revision) this.query.revision_id = d.revision.id;
    sessionStorage.setItem('gridlight-context', JSON.stringify(this.query));
    this.setState({ d, loading: false, epoch: this.state.epoch + 1 });
  }
  fail(error) { if (error.name === 'AbortError') return; const detail = Object.entries(error.data?.details || {}).map(([k,v]) => `${k}: ${[].concat(v).join(', ')}`).join(' · '); this.setState({ error: [error.message, detail].filter(Boolean).join(' — '), loading: false }); }
  async mutate(callback) { if (this.state.busy) return; this.setState({ busy: true, error: '', notice: '' }); try { await callback(); } catch (error) { this.fail(error); } finally { this.setState({ busy: false }); } }

  locals(){
    const {d,editor,selectedHour}=this.state,m=d.map, intervals=d.intervals||[],sel=d.selected_interval,selected=d.run?(sel?.number??0):selectedHour;
    const generators=(m?.generators||[]).map(g=>({...g,profile:m.profiles.find(p=>p.generator_id===g.id),image:art[g.kind]}));
    const loads=(m?.loads||[]).map(l=>({...l,window:m.windows.find(w=>w.load_id===l.id),image:art[l.kind==='flexible'?'studio':'homes']}));
    const hours=Array.from({length:24},(_,number)=>{const state=intervals.find(i=>i.number===number),generation=generators.reduce((s,g)=>s+parse(g.profile?.units)[number],0),fixed=loads.filter(l=>l.kind==='fixed').reduce((s,l)=>s+parse(l.units)[number],0);return {id:number,number,label:hour(number),generation,fixed,state};});
    const scale=Math.max(1,...hours.map(h=>Math.max(h.generation,h.state?.requested||h.fixed)));
    const totals=intervals.reduce((s,i)=>{for(const k of Object.keys(s))s[k]+=i[k];return s;},{generation:0,delivered:0,loss:0,curtailment:0,fixed_unmet:0,task_unmet:0});
    const battery=m?.battery,stored=sel?sel.closing:battery?.initial_units||0;
    return {...super.locals(),m,art,fmt,hour,parse,profileHeight:(units,n)=>`height:${Math.max(2,parse(units)[n]/Math.max(1,...parse(units))*100)}%`,generators,loads,hours,scale,selected,sel,totals,stored,battery,editable:!d.run,
      context:d.run?`run:${d.run.id}`:`scenario:${d.revision?.id||''}`,form:editor?{...editor.defaults,...this.state.draft}:{},
      nav:[{id:'day',name:'Day board'},{id:'supply',name:'Supply'},{id:'demand',name:'Demand & timing'},{id:'storage',name:'Battery & dispatch'},{id:'runs',name:'Saved days'},{id:'compare',name:'Compare'}],
      selectedGeneration:hours[selected].generation,selectedFixed:hours[selected].fixed,
      comparisonRows:[{id:'generation',name:'Generated'},{id:'delivered',name:'Delivered'},{id:'loss',name:'Conversion losses'},{id:'curtailment',name:'Curtailed'},{id:'fixed_unmet',name:'Fixed demand unmet'},{id:'task_unmet',name:'Task energy missed at deadline'},{id:'opening',name:'Starting storage'},{id:'closing',name:'Closing storage'},{id:'intervals',name:'Resolved hours'}],
    };
  }
  actions={
    skip(event){event.preventDefault();this.root.querySelector('main').focus();},
    retry(){return this.router.handleNavigation();},
    neighborhood(event,select){this.query={neighborhood_id:Number(select.value)};return this.router.navigate('/');},
    context(event,select){const [kind,id]=select.value.split(':');this.query={neighborhood_id:this.state.d.neighborhood.id,[kind==='run'?'run_id':'revision_id']:Number(id)};return this.open(this.state.view);},
    selectHour(event,button){const n=Number(button.dataset.hour??button.value);if(this.state.d.run){this.query.interval=n;return this.load();}this.setState({selectedHour:n});},
    compare(event,select){this.query.compare_id=Number(select.value);return this.load();},
    edit(event,button){this.trigger=button;const editor=editorFor(this.state.d,button.dataset.kind,Number(button.dataset.id)||null);if(button.dataset.generator)editor.defaults.generator_id=Number(button.dataset.generator);if(button.dataset.load)editor.defaults.load_id=Number(button.dataset.load);this.setState({editor,draft:{},error:'',epoch:this.state.epoch+1});requestAnimationFrame(()=>this.root.querySelector('.editor input,.editor select,.editor textarea')?.focus());},
    close(){this.setState({editor:null,draft:{},error:''});if(this.trigger?.isConnected)this.trigger.focus();},
    remember(event,input){this.state.draft=Object.fromEntries(new FormData(input.closest('form')));},
    save(event,form){this.actions.remember.call(this,event,form);const e=this.state.editor;return this.mutate(async()=>{const data=payload(e,this.state.draft),result=e.action?await this.api.act(e.action,data):await this.api.save(e.resource,e.id,data);if(e.kind==='neighborhood')this.query={neighborhood_id:result.id};if(['revision','branch'].includes(e.kind))this.query={neighborhood_id:this.state.d.neighborhood.id,revision_id:e.kind==='branch'?result.record.id:result.id};if(e.kind==='start')this.query={neighborhood_id:this.state.d.neighborhood.id,run_id:result.record.id};await this.load();this.setState({editor:null,draft:{},notice:'Saved. A little change, a new possibility.'});if(['neighborhood','revision','branch','start'].includes(e.kind))this.router.navigate('/');});},
    advance(event,button){return this.mutate(async()=>{await this.api.act(button.dataset.action,{id:this.state.d.run.id,version:this.state.d.run.version});delete this.query.interval;await this.load();this.setState({notice:'Saved. Every unit accounted for.'});});},
    remove(event,button){return this.mutate(async()=>{await this.api.request('DELETE',`/${button.dataset.resource}/${button.dataset.id}`,{data:{version:Number(button.dataset.version)}});if(button.dataset.resource==='neighborhoods')this.query={};if(button.dataset.resource==='scenario_revisions')delete this.query.revision_id;await this.load();});},
  };
}
