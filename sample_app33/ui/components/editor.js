const f = (name, label, type='text', options=[]) => ({ name, label, type, options });
const n = (name,label,min=0,max=1000000) => ({...f(name,label,'number'),min,max});
const note = (name,label) => f(name,label,'textarea');
const choose = (name,label,rows) => f(name,label,'select',rows.map(r => typeof r === 'string' ? {id:r,name:r} : r));
const key = () => ({...f('key','Stable key / lowercase, no spaces'),maxlength:32,pattern:'[a-z][a-z0-9_\\-]{0,31}',hint:'1–32 lowercase letters, digits, _ or -, starting with a letter.'});
const hours = label => f('units',label,'hours');
export const resources = { neighborhood:'neighborhoods',revision:'scenario_revisions',generator:'generators',profile:'supply_profiles',load:'loads',window:'task_windows',battery:'battery_definitions',policy:'dispatch_policies',schedule:'battery_schedules' };
export function editorFor(d,kind,id) {
  const m=d.map, lists={generator:m?.generators,profile:m?.profiles,load:m?.loads,window:m?.windows,battery:m?.battery?[m.battery]:[],policy:m?.dispatch?[m.dispatch]:[],schedule:m?.schedules};
  const old=kind==='neighborhood'&&id?d.neighborhood:kind==='revision'&&id?d.revision:lists[kind]?.find(r=>r.id===id);
  const defaults={neighborhood_id:d.neighborhood?.id,revision_id:d.revision?.id,generator_id:m?.generators[0]?.id,load_id:m?.loads.find(l=>l.kind==='flexible')?.id,kind:kind==='generator'?'solar':'fixed',priority:50,earliest:9,latest:21,scheduled_start:11,energy_units:12,capacity:16,initial_units:4,charge_limit:8,discharge_limit:6,charge_efficiency:80,discharge_efficiency:80,minimum_reserve:0,interval:19,mode:'idle',units:kind==='schedule'?0:JSON.stringify(Array(24).fill(0)),...old};
  const config={
    neighborhood:{title:old?'Name this little place.':'A neighborhood of possibilities.',fields:[f('name','Neighborhood name'),note('description','About this fictional place')]},
    revision:{title:old?'Name this scenario.':'A fresh starting point.',help:'A blank scenario has no equipment. To copy existing inputs, branch a saved run instead.',fields:[f('title','Scenario title'),note('description','What would you like to explore?')]},
    generator:{title:'A little energy from nature.',help:'Stable keys and generator kinds are fixed after creation. Add a 24-hour supply profile next.',fields:[f('name','Generator name'),...(!old?[key(),choose('kind','Energy source',['solar','wind'])]:[])]},
    profile:{title:'Draw a day of generation.',help:'Enter 24 whole, nonnegative abstract energy amounts. Each cell is one hour, 00:00–23:00. These are authored inputs, not a forecast.',fields:[...(!old?[choose('generator_id','Generator',(m?.generators||[]).map(g=>({id:g.id,name:g.name})))]:[]),hours('Supply / units each hour')]},
    load:{title:'What does the neighborhood need?',help:'Lower priority numbers receive energy first; ties use stable keys. Fixed loads use hourly amounts. Flexible loads ignore this grid and need a task window after saving.',fields:[f('name','Load name'),...(!old?[key(),choose('kind','Demand kind',['fixed','flexible'])]:[]),n('priority','Priority / 1 first, 100 last',1,100),note('description','About this demand'),...(!old||old.kind==='fixed'?[hours('Fixed demand / units each hour')]:[])]},
    window:{title:'Find the right moment.',help:'A flexible task can progress across hours from its scheduled start through its deadline. It is only complete when all required energy has been delivered in that window.',fields:[...(!old?[choose('load_id','Flexible load',(m?.loads||[]).filter(l=>l.kind==='flexible').map(l=>({id:l.id,name:l.name})))]:[]),n('earliest','Earliest allowed hour / 0–23',0,23),n('latest','Deadline hour / 0–23, inclusive',0,23),n('scheduled_start','Scheduled start hour / within the window',0,23),n('energy_units','Total energy needed / whole units',1,1000000)]},
    battery:{title:'Save a little sunshine.',help:'Charge limit measures energy entering the battery. Discharge limit measures energy withdrawn from storage. Efficiency losses round down to whole usable units.',fields:[f('name','Battery name'),n('capacity','Storage capacity',1,1000000),n('initial_units','Starting stored energy',0,old?.capacity||1000000),n('charge_limit','Hourly charge input limit'),n('discharge_limit','Hourly storage withdrawal limit'),n('charge_efficiency','Charge efficiency / 1–100%',1,100),n('discharge_efficiency','Discharge efficiency / 1–100%',1,100)]},
    policy:{title:'Keep a little in reserve.',help:'Automatic dispatch serves loads by priority, charges from surplus, then discharges for a shortfall. The reserve is a storage floor for withdrawal, not a guarantee that initial storage is above it.',fields:[n('minimum_reserve','Minimum storage reserve / units',0,m?.battery?.capacity||1000000),note('notes','Notes about this policy')]},
    schedule:{title:'Give this hour a different instruction.',help:'Missing hours use automatic dispatch. Charge means gross input; discharge means storage withdrawn. Idle requires zero. Start checks every override against actual supply, storage and limits for the entire day.',fields:[n('interval','Hour / 0–23',0,23),choose('mode','Battery instruction',['idle','charge','discharge']),n('units','Exact units / zero for idle')]},
    start:{title:'Give this day a name.',action:'start',help:'Freeze all inputs and original storage, then resolve one hour or the whole day. Later configuration edits cannot change this run. Impossible battery overrides are rejected before saving.',fields:[f('title','Run title')]},
    branch:{title:'Same sun. A new possibility.',action:'branch',help:'Copy this run’s original equipment, profiles, task windows and starting storage into an editable scenario. The saved run stays exactly as it was.',fields:[f('title','New scenario title')]},
  };
  if(kind==='start')Object.assign(defaults,{id:d.revision.id,version:d.revision.version,title:''});
  if(kind==='branch')Object.assign(defaults,{id:id||d.run.id,title:''});
  if(['profile','load'].includes(kind))JSON.parse(typeof defaults.units==='string'?defaults.units:'['+Array(24).fill(0).join(',')+']').forEach((v,i)=>defaults[`hour_${i}`]=v);
  return {...config[kind],kind,resource:resources[kind],id:old?.id,defaults};
}
export function payload(editor,draft) {
  const values={...editor.defaults,...draft};
  if(editor.kind==='profile'||editor.kind==='load')values.units=values.kind==='flexible'?null:JSON.stringify(Array.from({length:24},(_,i)=>Number(values[`hour_${i}`])));
  const keys=editor.action?['id','version','title']:['version',...editor.fields.filter(f=>f.type!=='hours').map(f=>f.name),...({revision:['neighborhood_id'],generator:['revision_id'],profile:['generator_id','units'],load:['revision_id','units'],window:['load_id'],battery:['revision_id'],policy:['revision_id'],schedule:['revision_id']}[editor.kind]||[])];
  const numeric=/^(id|version|.*_id|priority|earliest|latest|scheduled_start|energy_units|capacity|initial_units|charge_limit|discharge_limit|charge_efficiency|discharge_efficiency|minimum_reserve|interval)$/;
  return Object.fromEntries([...new Set(keys)].filter(k=>values[k]!==undefined).map(k=>[k,numeric.test(k)||(k==='units'&&editor.kind==='schedule')?Number(values[k]):values[k]]));
}
