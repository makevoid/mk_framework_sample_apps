import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import NightjarAPI from '../api.js';
import nightjar from '../assets/nightjar.webp';
import tawnyOwl from '../assets/tawny-owl.webp';
import barnOwl from '../assets/barn-owl.webp';
import reedWarbler from '../assets/reed-warbler.webp';
import fox from '../assets/fox.webp';
import deer from '../assets/deer.webp';
import flight from '../assets/nightjar-flight.webp';
import reeds from '../assets/reed-detail.webp';
import marsh from '../assets/marsh.webp';
import woodland from '../assets/woodland.webp';
import meadow from '../assets/meadow.webp';
import lakeside from '../assets/lakeside.webp';
import fieldMap from '../assets/field-map.webp';
import dawn from '../assets/dawn.webp';
const art = { nightjar, 'tawny-owl': tawnyOwl, 'barn-owl': barnOwl, 'reed-warbler': reedWarbler, fox, deer, 'nightjar-flight': flight, 'reed-detail': reeds, marsh, woodland, meadow, lakeside, fieldMap, dawn };
const field = (name, label, type = 'text', required = true) => ({ name, label, type, required });
const number = (name, label, min, max) => ({ ...field(name, label, 'number'), min, max });
const note = (name, label) => field(name, label, 'textarea', false);
const select = (name, label, rows, blank = false) => ({ ...field(name, label, 'select'), options: [...(blank ? [{ id: '', name: 'None' }] : []), ...rows.map(r => ({ id: r.id, name: r.name || r.title || r.common_name }))] });
const choices = values => values.map(v => ({ id: v, name: v.replaceAll('_', ' ') }));
const check = (name, label, rows) => ({ ...select(name, label, rows), type: 'checks' });
const clock = minutes => `${String(Math.floor(minutes / 60)).padStart(2,'0')}:${String(minutes % 60).padStart(2,'0')}`;
const numeric = /(^id$|_id$|^version$|^project_version$|^x$|^y$|^active_minutes$|^observer_count$|^distance_m$|^count$|^year$)/;
const nullable = ['site_id','route_id','protocol_id','proposal_id','count'];
const typed = data => Object.fromEntries(Object.entries(data).filter(([k])=> !k.startsWith('check_') && k !== 'photo_file').map(([k,v]) => [k, nullable.includes(k) && (v === '' || v === null) ? null : /_minute$/.test(k) && typeof v === 'string' && v.includes(':') ? v.split(':').reduce((h,m)=>Number(h)*60+Number(m)) : numeric.test(k) ? Number(v) : v]));
const format = value => value === null || value === undefined ? 'Unknown' : new Intl.NumberFormat('en').format(value);
export default class Nightjar extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { view: 'atlas', d: { projects: [] }, loading: true, busy: false, error: '', notice: '', editor: null, draft: {}, epoch: 0, siteId: null, zoom: false, loadFailed: false } });
    this.api = new NightjarAPI();
    try { this.query = JSON.parse(sessionStorage.getItem('nightjar-context') || '{}'); } catch { this.query = {}; }
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = error => this.fail(error, true); this.onError = this.router.onError;
    for (const view of ['atlas','encounter','visits','places','summaries']) this.router.route(view === 'atlas' ? '/' : `/${view}`, ctx => this.open(view, ctx));
    this.router.route('/encounter/:id', ctx=>this.open('encounter',ctx,'encounters'));
    this.router.route('/visit/:id', ctx=>this.open('visits',ctx,'visits'));
    this.router.route('/summary/:id', ctx=>this.open('summaries',ctx,'summary_snapshots'));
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
    this.root.addEventListener('keydown',this.keys); this.router.start();
  }
  onUnmount() { this.root.removeEventListener('keydown',this.keys); this.router.stop(); }
  render() { super.render(); this.root?.querySelectorAll('header, nav, footer, main > :not(.modal)').forEach(el=>{ el.inert=Boolean(this.state.editor); }); }
  async open(view, ctx = {}, resource) {
    this.setState({ view, loading: true, error: '', loadFailed: false, notice: this.flash || '', editor: null }); this.flash = '';
    if (this.opened) this.toTop(); this.opened = true;
    if (ctx.params?.id) {
      const { record } = await this.api.request('GET',`/${resource}/${ctx.params.id}`,{signal:ctx.signal});
      if(resource==='encounters'){const v=await this.api.request('GET',`/visits/${record.visit_id}`,{signal:ctx.signal});this.query={project_id:v.record.project_id,visit_id:record.visit_id,encounter_id:record.id};}
      else this.query={project_id:record.project_id,[resource==='visits'?'visit_id':'snapshot_id']:record.id};
    }
    await this.load(ctx.signal);
  }
  async load(signal) {
    this.setState({loading:true});
    const d=await this.api.atlas(this.query,signal); if(signal?.aborted)return;
    this.query.project_id=d.project?.id;
    sessionStorage.setItem('nightjar-context',JSON.stringify(this.query));
    this.setState({d,loading:false});
  }
  fail(error, loadError = false) { if(error.name==='AbortError')return;this.setState({error:error.message||'Something went wrong.',loading:false,busy:false,loadFailed:loadError||this.state.loadFailed});if(!loadError)requestAnimationFrame(()=>this.root?.querySelector('.error-box, .editor-error')?.scrollIntoView({block:'nearest'})); }
  toTop() { window.scrollTo(0,0); requestAnimationFrame(()=>this.root?.querySelector('main')?.focus({preventScroll:true})); }
  async mutate(task) { if(this.state.busy)return;this.setState({busy:true,error:'',notice:''});try{await task();}catch(error){this.fail(error,false);}finally{this.setState({busy:false});} }
  timeline(visit,encounters) {
    const start=visit.start_minute,end=visit.end_minute,span=Math.max(1,end-start),step=span<=60?10:span<=180?30:60,at=m=>((m-start)/span*100).toFixed(2);
    const ticks=[];for(let m=Math.ceil(start/step)*step;m<=end;m+=step)ticks.push({m,pct:at(m),label:clock(m%1440)});
    const sorted=[...encounters].sort((a,b)=>a.occurred_minute-b.occurred_minute);
    const marks=sorted.map((e,i)=>({id:e.id,n:encounters.indexOf(e)+1,pct:at(e.occurred_minute),row:i%3,time:clock(e.occurred_minute),title:e.title,state:e.omitted?'linked':e.identification.taxon?'accepted':'open'}));
    const list=marks.map(m=>`${m.time} ${m.title}${m.state==='linked'?' (linked duplicate)':m.state==='open'?' (identification open)':''}`).join('; ');
    return {ticks,marks,start:clock(start),end:clock(end),summary:`Visit timeline from ${clock(start)} to ${clock(end)}, ${span} minutes. ${marks.length?`${marks.length} encounter${marks.length===1?'':'s'}: ${list}.`:'No encounters recorded yet.'}`};
  }
  photoURL(photo) { return photo?.source_type==='upload'?`${this.api.baseURL}/photo_files/${photo.id}`:art[photo?.asset_key] || art['reed-detail']; }
  editorFor(kind,id) {
    const d=this.state.d, v=d.visit, e=d.encounter, vd=d.visit_data;
    const resources={project:'projects',site:'sites',route:'route_definitions',protocol:'survey_protocols',visit:'visits',effort:'effort_records',encounter:'encounters',taxon:'taxon_labels',proposal:'identification_proposals',photo:'photos'};
    const rows={project:d.projects,site:d.sites,route:d.routes,protocol:d.protocols,visit:d.visits,effort:vd?.effort?[vd.effort]:[],encounter:vd?.encounters,taxon:d.taxa};
    const old=(rows[kind]||[]).find(r=>r.id===id);
    const defaults={project_id:d.project?.id,visit_id:v?.id,encounter_id:e?.id,description:'',notes:'',version:old?.version,...old};
    const visitFields=[field('title','Visit title'),field('date','Date','date'),select('season','Season label',choices(['spring','summer','autumn','winter'])),field('start_minute','Arrival time','time'),field('end_minute','Departure time','time'),note('notes','Field notes')];
    const configs={
      project:{title:old?'About this field group.':'Every atlas begins outside.',help:'A private local workspace. Use fictional locations for the demonstration.',fields:[field('name','Field group name'),note('description','About this project')]},
      site:{title:old?'A place worth returning to.':'Put a place on the map.',help:'Coordinates position a marker within this fictional local map, from 5 to 95. Existing visits retain their original place details.',fields:[field('name','Site name'),select('habitat','Habitat',choices(['marsh','woodland','meadow','lakeside'])),number('x','Across the map / 5–95',5,95),number('y','Down the map / 5–95',5,95),note('description','Place notes')]},
      route:{title:old?'Revise the next walk.':'A line through the landscape.',help:'Choose 2–12 sites. The route follows their listed order. Existing visits preserve the route they used.',fields:[field('name','Route name'),check('site_ids','Sites on this route',d.sites||[]),note('description','Route notes')]},
      protocol:{title:'A repeatable way of looking.',help:'Protocols are permanent identities. Compare summaries using the exact same protocol; create a new one when the method changes.',fields:[field('name','Protocol name'),select('survey_method','Survey method',choices(['fixed','route'])),select('target_group','Target group',choices(['birds','mammals','all'])),note('description','Method and instructions')]},
      visit:{title:old?'Correct the visit record.':'Return with fresh eyes.',help:'Choose exactly one fixed site or route. Survey visits require a matching protocol; casual visits have none. Times share a calendar day and span at most 12 hours.',fields:[...(!old?[select('kind','Visit kind',choices(['survey','casual'])),select('protocol_id','Survey protocol',d.protocols||[],true),select('site_id','Fixed site',d.sites||[],true),select('route_id','Walking route',d.routes||[],true)]:[]),...visitFields]},
      effort:{title:old?'Correct what went into the visit.':'Record the time spent looking.',help:'Active minutes exclude breaks. Record the observers and only the sites actually covered. Fixed-point visits have zero route distance. Saved summaries retain earlier effort.',fields:[number('active_minutes','Active observation / minutes',1,720),number('observer_count','Observers',1,20),number('distance_m','Route distance / meters',0,100000),check('covered_sites','Sites actually surveyed',vd?.locations||[]),select('weather','Weather',choices(['clear','overcast','rain'])),note('notes','Effort notes')]},
      encounter:{title:old?'Keep the source record precise.':'Something caught your attention.',help:'Record what you observed. Leave count empty when it was not recorded; enter 0 only for an explicit zero. Changes make an earlier identification need review.',fields:[field('title','Encounter title'),select('site_id','Observed at',vd?.locations||[]),field('occurred_minute','Time within this visit','time'),{...field('count','Observed count / blank means unknown','number',false),min:0,max:100000},note('notes','What did you notice?')]},
      taxon:{title:'A name for the reference shelf.',help:'Labels are maintained by the field group. Illustrations help navigate this demo and do not identify observations automatically.',fields:[field('common_name','Common name'),field('latin_name','Scientific name / optional','text',false),select('group','Group',choices(['birds','mammals'])),select('asset_key','Reference illustration',choices(['nightjar','tawny-owl','barn-owl','reed-warbler','fox','deer'])),note('notes','Reference notes')]},
      proposal:{title:'Keep another possibility open.',help:'Add a candidate without replacing previous suggestions. A separate review decides the current identification.',fields:[select('taxon_id','Candidate identification',d.taxa||[]),select('confidence','Confidence',choices(['possible','likely'])),note('rationale','Why this candidate?')]},
      decide:{title:'Make the uncertainty explicit.',action:'decide',help:'Review the field note, all photos and competing candidates. Your decision is retained. New or changed evidence requires another review.',fields:[select('outcome','Review outcome',[{id:'accept',name:'Accept a candidate'},{id:'unresolved',name:'Leave unresolved'}]),select('proposal_id','Candidate to accept',(d.detail?.proposals||[]).map(p=>({id:p.id,name:d.taxa.find(t=>t.id===p.taxon_id)?.common_name||'Candidate'})),true),field('reviewer','Reviewer'),note('rationale','Review reasoning')]},
      combine:{title:'Two reports. One encounter.',action:'combine',help:'Select 2–20 reports from this visit and name the canonical source. Its identification and count contribute once. Every original note and photo stays available. This decision can be reversed.',fields:[check('members','Source reports',vd?.encounters||[]),select('canonical_encounter_id','Canonical source',vd?.encounters||[]),note('reason','Why are these the same encounter?')]},
      photo:{title:'Keep the evidence with the note.',help:'Upload a PNG, JPEG or WebP up to 5 MB. Earlier photographs stay in the record; a new photo makes any earlier identification need review.',fields:[field('caption','Photo caption'),field('photo_file','Choose photograph','file')]},
      summarize:{title:'Preserve this season’s field record.',action:'summarize',help:'Freeze survey effort, source notes, current identifications and duplicate decisions. Only matching survey visits enter the summary. Unknown counts stay unknown; casual sightings remain separate.',fields:[field('title','Summary title'),select('protocol_id','Exact survey protocol',d.protocols||[]),number('year','Year',2000,2100),select('season','Season',choices(['spring','summer','autumn','winter']))]},
    };
    if(kind==='site'&&!old)Object.assign(defaults,{habitat:'marsh',x:50,y:50});
    if(kind==='route'&&!old)defaults.site_ids='[]';
    if(kind==='protocol')Object.assign(defaults,{survey_method:'fixed',target_group:'birds'});
    if(kind==='visit'&&!old)Object.assign(defaults,{kind:'survey',protocol_id:d.protocols?.[0]?.id||null,site_id:d.sites?.[0]?.id||null,route_id:null,date:'2026-09-19',season:'autumn',start_minute:360,end_minute:420});
    if(kind==='effort'&&!old)Object.assign(defaults,{active_minutes:Math.min(30,v.end_minute-v.start_minute),observer_count:1,distance_m:0,covered_sites:JSON.stringify(v.site_id?[v.site_id]:[]),weather:'clear'});
    if(kind==='encounter'&&!old)Object.assign(defaults,{site_id:vd?.locations[0]?.id,occurred_minute:v.start_minute,count:null});
    if(kind==='taxon')Object.assign(defaults,{latin_name:'',group:'birds',asset_key:'nightjar'});
    if(kind==='proposal')Object.assign(defaults,{confidence:'possible',taxon_id:d.taxa?.[0]?.id});
    if(kind==='decide')Object.assign(defaults,{id:e.id,version:e.version,project_version:d.project.version,evidence_fingerprint:d.detail.fingerprint,outcome:'accept',proposal_id:d.detail.proposals[0]?.id||null,reviewer:'',rationale:''});
    if(kind==='combine')Object.assign(defaults,{id:v.id,version:v.version,project_version:d.project.version,members:'[]',canonical_encounter_id:vd.encounters[0]?.id});
    if(kind==='summarize')Object.assign(defaults,{id:d.project.id,version:d.project.version,protocol_id:v?.protocol_id||d.protocols?.[0]?.id,year:Number(v?.date?.slice(0,4)||2026),season:v?.season||'autumn'});
    for(const k of ['start_minute','end_minute','occurred_minute'])if(typeof defaults[k]==='number')defaults[k]=clock(defaults[k]);
    return {...configs[kind],resource:resources[kind],kind,id:old?.id,defaults};
  }
  locals() {
    const {d,editor,siteId}=this.state,vd=d.visit_data,detail=d.detail;
    const site=(d.sites||[]).find(s=>s.id===siteId)||(d.sites||[]).find(s=>s.id===d.visit?.site_id)||d.sites?.[0];
    const encounters=(vd?.encounters||[]).map(e=>({...e,image:this.photoURL(e.identification.photos[0]),omitted:vd.excluded.includes(e.id)}));
    const snapshot=d.snapshot||d.snapshots?.at(-1),saved=snapshot?JSON.parse(snapshot.manifest):null;
    const compareOptions=(d.snapshots||[]).filter(s=>s.id!==snapshot?.id&&s.protocol_id===snapshot?.protocol_id);
    const form=editor?{...editor.defaults,...this.state.draft}:{};
    const timeline=d.visit?this.timeline(d.visit,encounters):null;
    return {...super.locals(),art,format,clock,site,vd,detail,encounters,snapshot,saved,compareOptions,form,timeline,loadFailed:this.state.loadFailed,
      photoURL:p=>this.photoURL(p),taxon:id=>d.taxa?.find(t=>t.id===id),protocol:id=>d.protocols?.find(p=>p.id===id),
      siteName:id=>vd?.locations.find(s=>s.id===id)?.name||d.sites?.find(s=>s.id===id)?.name||'Preserved site',
      checked:(name,id)=>{try{return JSON.parse(form[name]||'[]').includes(id);}catch{return false;}},
      routePoints:(r)=>JSON.parse(r.site_ids).map(id=>d.sites.find(s=>s.id===id)).filter(Boolean).map(s=>`${s.x*10},${s.y*6.5}`).join(' '),
      currentPhotos:detail?.photos||[],candidates:detail?.proposals||[],reviews:detail?.decisions||[],
    };
  }
  actions={
    skip(event){event.preventDefault();this.root.querySelector('main').focus();},
    retry(){return this.router.handleNavigation();},
    reset(){this.query={};return this.open('atlas');},
    project(event,input){this.query={project_id:Number(input.value)};this.setState({siteId:null});return this.open(this.state.view);},
    visit(event,input){this.query.visit_id=Number(input.value);delete this.query.encounter_id;return this.load();},
    site(event,button){this.setState({siteId:Number(button.dataset.id)});},
    zoom(){this.setState({zoom:!this.state.zoom});},
    snapshot(event,input){this.query.snapshot_id=Number(input.value);delete this.query.compare_id;return this.load();},
    compare(event,input){this.query.snapshot_id=this.state.d.snapshot?.id||this.state.d.snapshots.at(-1).id;this.query.compare_id=Number(input.value);return this.load();},
    edit(event,button){this.trigger=button;this.setState({editor:this.editorFor(button.dataset.kind,Number(button.dataset.id)||null),draft:{},error:'',epoch:this.state.epoch+1});requestAnimationFrame(()=>this.root.querySelector('.editor input, .editor select, .editor textarea')?.focus());},
    close(){this.setState({editor:null,draft:{},error:''});if(this.trigger?.isConnected)this.trigger.focus();},
    remember(event,input){const form=input.closest('form');const draft=Object.fromEntries(new FormData(form));for(const f of this.state.editor.fields.filter(f=>f.type==='checks'))draft[f.name]=JSON.stringify([...form.querySelectorAll(`[data-group="${f.name}"]:checked`)].map(i=>Number(i.value)));delete draft.photo_file;this.state.draft={...this.state.draft,...draft};},
    async file(event,input){const file=input.files[0];if(!file)return;this.actions.remember.call(this,event,input);if(file.size>5_000_000){this.setState({error:'Choose an image no larger than 5 MB.'});return;}const data=await new Promise((resolve,reject)=>{const r=new FileReader();r.onload=()=>resolve(r.result);r.onerror=()=>reject(new Error('Could not read this file.'));r.readAsDataURL(file);});this.state.draft.data=data;this.setState({error:''});},
    save(event,form){this.actions.remember.call(this,event,form);const e=this.state.editor;return this.mutate(async()=>{const data=typed({...e.defaults,...this.state.draft});if(e.kind==='decide'&&data.outcome==='unresolved')data.proposal_id=null;const result=e.action?await this.api.act(e.action,data):await this.api.save(e.resource,e.id,data);
      if(e.kind==='project'&&!e.id)this.query={project_id:result.id};
      if(e.kind==='visit'&&!e.id)this.query={project_id:this.state.d.project.id,visit_id:result.id};
      if(e.kind==='encounter'&&!e.id)this.query.encounter_id=result.id;
      if(e.kind==='summarize'){this.query.snapshot_id=result.record.id;delete this.query.compare_id;}
      await this.load();const notice=e.kind==='summarize'?'Saved as a permanent field summary.':'Saved to the field record.';this.setState({editor:null,draft:{},notice});
      const next=e.id?null:{project:'/places',visit:'/visits',encounter:'/encounter'}[e.kind]||(e.kind==='summarize'?'/summaries':null);
      if(next&&location.hash!=='#'+next){this.flash=notice;this.router.navigate(next);}else this.trigger?.isConnected&&this.trigger.focus();
    });},
    reverse(event,button){return this.mutate(async()=>{await this.api.act('reverse',{id:Number(button.dataset.id),version:Number(button.dataset.version)});await this.load();this.setState({notice:'Duplicate decision reversed. Both sources contribute independently.'});});},
    remove(event,button){if(!window.confirm(`${button.getAttribute('aria-label')||button.textContent.trim()}? This cannot be undone.`))return;return this.mutate(async()=>{const resource=button.dataset.resource;await this.api.request('DELETE',`/${resource}/${button.dataset.id}`,{data:{version:Number(button.dataset.version)}});if(resource==='projects')this.query={};if(resource==='visits'){delete this.query.visit_id;delete this.query.encounter_id;}if(resource==='encounters')delete this.query.encounter_id;await this.load();this.setState({notice:'Removed from the field record.'});});},
  };
}
