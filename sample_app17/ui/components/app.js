import MkFrame from 'mkframe';
import template from '../templates/app.pug';
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([p,url]) => [p.split('/').pop().replace('.webp',''),url]));
class API extends MkFrame.API.Resource {}
// Local calendar date (toISOString would give tomorrow west of UTC in the evening).
const today = () => { const d = new Date(); return [d.getFullYear(), String(d.getMonth()+1).padStart(2,'0'), String(d.getDate()).padStart(2,'0')].join('-'); };
const blankGroup = () => ({ name: '', description: '', currency: 'CHF', image_url: 'coast', participants: 'Alex\nJamie' });
// Decimal string → integer cents without floating-point multiplication. null when not a valid amount.
const parseCents = value => { const text = String(value ?? '').trim(); if (!/^\d{1,7}(\.\d{1,2})?$/.test(text)) return null; const [whole,fraction=''] = text.split('.'); return Number(whole)*100+Number(fraction.padEnd(2,'0')); };
const cents = (value, { zero = false } = {}) => { const n = parseCents(value); if (n === null || n > 100000000 || (!zero && n < 1)) throw new Error('Enter an amount between 0.01 and 1,000,000.00 with at most two decimal places.'); return n; };
const reducedMotion = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
const glyphs = { food:'◒', stay:'⌂', transport:'↗', activities:'✳', supplies:'◇', other:'○' };
export default class App extends MkFrame.Component {
  constructor() {
    super({ template, state: { view: 'home', loading: true, busy: false, user: null, error: '', errorWhere: 'page', loadFailed: false, notice: '', groups: [], total: 0, offset: 0, group: null, participants: [], expenses: [], reimbursements: [], balances: [], suggestions: [], categories: [], total_cents: 0, catalog: {currencies:[],categories:[]}, draft: blankGroup(), expenseDraft: null, split: null, paymentDraft: null, version: 0, registering: false, tab: 'ledger', pendingDelete: null } });
    this.baseURL=import.meta.env.VITE_SAMPLE_APP17_API_BASE_URL || '/api/backend17';this.api=new API({baseURL:this.baseURL});
    this.router=new MkFrame.Router({notFound:()=>this.setState({view:'missing',loading:false,loadFailed:false,error:''})});this.router.onError=e=>this.fail(e,true);
    this.router.route('/',c=>this.home(c));this.router.route('/login',c=>this.loginPage(c));this.router.route('/groups/:id',c=>this.detail(c));this.router.route('/edit/:id',c=>this.editor(c));
  }
  onMount() { this.router.start(); } onUnmount() { this.router.stop(); }
  money(n,currency) { return new Intl.NumberFormat('en-GB',{style:'currency',currency:currency||this.state.group?.currency||'CHF'}).format(n/100); }
  // Live split summary for the open expense form: per-person cents, assigned total and a plain-language status.
  splitView(draft = this.state.split || this.state.expenseDraft) {
    const amounts = {};
    if (!draft) return { amounts, total: null, assigned: 0, state: 'idle', message: '' };
    const total = parseCents(draft.amount); const ids = draft.shares.map(s=>s.participant_id).sort((a,b)=>a-b);
    let assigned = 0, invalid = false;
    if (draft.split_mode === 'custom') {
      for (const s of draft.shares) { const v = String(s.amount??'').trim()===''?0:parseCents(s.amount); if (v===null) invalid=true; else { amounts[s.participant_id]=v; assigned+=v; } }
    } else if (ids.length) {
      const base = total===null?0:Math.floor(total/ids.length), spare = total===null?0:total%ids.length;
      ids.forEach((id,i)=>{ amounts[id]=base+(i<spare?1:0); assigned+=amounts[id]; });
    }
    if (!ids.length) return { amounts, total, assigned, state: 'warn', message: 'Tick at least one person to share it.' };
    if (invalid) return { amounts, total, assigned, state: 'warn', message: 'Use amounts like 12.50, with at most two decimals.' };
    if (total===null) return { amounts, total, assigned, state: 'idle', message: 'Enter the expense amount to see the split.' };
    const gap = total - assigned;
    if (gap===0) return { amounts, total, assigned, state: 'ok', message: draft.split_mode==='custom'?'Adds up exactly.':ids.length+(ids.length===1?' person pays it all.':' people, split to the cent.') };
    return { amounts, total, assigned, state: 'warn', message: gap>0?this.money(gap)+' left to assign.':this.money(-gap)+' too much assigned.' };
  }
  locals() { const s=this.state; return { ...super.locals(), art, today:today(), image:k=>k?.startsWith('/uploads/')?this.baseURL+k:art[k]||art.coast, label:t=>t.replace(/^./,c=>c.toUpperCase()), money:(n,c)=>this.money(n,c), signed:n=>(n>0?'+':n<0?'−':'')+this.money(Math.abs(n)), decimal:n=>(n/100).toFixed(2), person:id=>s.participants.find(p=>p.id===id)?.name||'Participant', date:t=>new Date(t+'T12:00:00Z').toLocaleDateString('en-GB',{day:'numeric',month:'short'}), day:t=>String(Number(t.slice(8,10))), month:t=>new Date(t+'T12:00:00Z').toLocaleDateString('en-GB',{month:'short',timeZone:'UTC'}), color:c=>({food:'#a4523f',stay:'#4e6b80',transport:'#8a6a2e',activities:'#566b4c',supplies:'#7a5470',other:'#6b6357'}[c]||'#6b6357'), glyph:c=>glyphs[c]||'○', selected:p=>s.expenseDraft?.shares.find(x=>x.participant_id===p.id), initials:t=>t.split(' ').map(x=>x[0]).slice(0,2).join(''), maxBalance:Math.max(1,...s.balances.map(b=>Math.abs(b.balance_cents))), splitView:this.splitView() }; }
  request(method,path,data,signal) { return this.api.request(method,path,{data,signal}); }
  // canRetry: route loads only. Save failures keep the form (and what was typed) and show the error inside it.
  fail(e,canRetry=false) {
    if(e.name==='AbortError')return;
    if(e.status===401){this.setState({view:'login',user:null,loading:false,loadFailed:false,error:canRetry?'':e.message,errorWhere:'page'});return;}
    if(canRetry&&e.status===404){this.setState({view:'missing',loading:false,loadFailed:false,error:''});return;}
    const where=!canRetry&&(this.state.expenseDraft||this.state.paymentDraft)?'form':'page';
    this.setState({loading:false,error:e.message||'Something went wrong.',errorWhere:where,loadFailed:canRetry});
    this.root?.querySelector(where==='form'?'.form-error':'.alert')?.scrollIntoView({block:'nearest',behavior:reducedMotion()?'auto':'smooth'});
  }
  reveal(selector) { const el=this.root?.querySelector(selector);if(!el)return;el.scrollIntoView({behavior:reducedMotion()?'auto':'smooth',block:'start'});el.querySelector('input:not([type=hidden]),select')?.focus({preventScroll:true}); }
  async setup(view,signal) {
    const notice=this.flash||'';this.flash='';const changed=view!==this.state.view;
    this.setState({view,loading:true,error:'',loadFailed:false,notice,expenseDraft:null,split:null,paymentDraft:null,pendingDelete:null,group:null,groups:[],participants:[],expenses:[],reimbursements:[],balances:[],suggestions:[]});
    if(changed&&this.routed)scrollTo(0,0);this.routed=true;
    const [session,catalog]=await Promise.all([this.request('GET','/sessions',undefined,signal),this.request('GET','/catalog',undefined,signal)]);if(!signal.aborted)this.setState({user:session.user,catalog});return session.user;
  }
  allowed(user) { if(user)return true;this.setState({view:'login',loading:false});return false; }
  async home({signal,query}) { const user=await this.setup('home',signal);const offset=Math.max(0,Number(query.get('offset'))||0);const result=user?await this.api.request('GET','/groups',{signal,query:{limit:12,offset}}):{groups:[],total:0};if(!signal.aborted)this.setState({...result,offset,loading:false}); }
  async detail({signal,params,query}) { if(!this.allowed(await this.setup('detail',signal)))return;const result=await this.request('GET','/groups/'+params.id,undefined,signal);if(!signal.aborted)this.setState({...result,tab:['ledger','balances','people'].includes(query.get('tab'))?query.get('tab'):'ledger',loading:false}); }
  async editor({signal,params}) { if(!this.allowed(await this.setup('editor',signal)))return;const result=params.id==='new'?{group:null}:await this.request('GET','/groups/'+params.id,undefined,signal);if(!signal.aborted)this.setState({...result,draft:result.group?{...result.group}:blankGroup(),version:this.state.version+1,loading:false}); }
  async loginPage({signal}) { await this.setup('login',signal);if(!signal.aborted)this.setState({registering:false,loading:false}); }
  async mutate(fn) { if(this.state.busy)return;const signal=this.router.abort.signal;this.setState({busy:true,error:'',notice:''});try{await fn(signal);}catch(e){if(!signal.aborted)this.fail(e);}finally{if(this.root)this.setState({busy:false});} }
  expenseFrom(form) { const fd=new FormData(form);const data=Object.fromEntries(fd);const shares=[...form.querySelectorAll('.share-row')].filter(row=>row.querySelector('[data-field=selected]').checked).map(row=>({participant_id:Number(row.dataset.person),amount:row.querySelector('[data-field=amount]')?.value??this.state.expenseDraft?.shares.find(s=>s.participant_id===Number(row.dataset.person))?.amount??''}));return {...this.state.expenseDraft,...data,payer_id:Number(data.payer_id),shares}; }
  done(message) { this.flash=message;this.router.handleNavigation(); }
  actions = {
    skip(e){e.preventDefault();this.root.querySelector('main').focus();},retry(){this.router.handleNavigation();},explore(){this.router.navigate(this.state.user?'/edit/new':'/login');},
    toggleRegister(){this.setState({registering:!this.state.registering,error:''});},login(e,form){const data=Object.fromEntries(new FormData(form));form.elements.password.value='';return this.mutate(async signal=>{const result=await this.request('POST',this.state.registering?'/accounts':'/sessions',data,signal);if(!signal.aborted){this.setState({user:result.user});this.router.navigate('/');}});},logout(){return this.mutate(async signal=>{await this.request('DELETE','/sessions/current',{},signal);if(!signal.aborted){this.setState({user:null,group:null,groups:[],participants:[],expenses:[],reimbursements:[],balances:[],suggestions:[]});this.router.navigate('/');}});},
    page(e,b){if(this.state.loading)return;this.router.navigate('/?offset='+Math.max(0,this.state.offset+Number(b.dataset.delta)));},
    saveGroup(e,form){const data={...this.state.draft,...Object.fromEntries(new FormData(form))};if(!data.id)data.participants=data.participants.split('\n').map(s=>s.trim()).filter(Boolean);return this.mutate(async signal=>{const result=await this.request(data.id?'PATCH':'POST','/groups'+(data.id?'/'+data.id:''),data,signal);if(!signal.aborted){this.flash=data.id?'Group details saved.':'Group created.';this.router.navigate('/groups/'+result.group.id);}});},
    tab(e,b){this.router.navigate('/groups/'+this.state.group.id+'?tab='+b.dataset.tab);},
    newExpense(){const draft={description:'',date:today(),amount:'',category:'food',payer_id:this.state.participants[0]?.id,split_mode:'equal',receipt_url:'',shares:this.state.participants.map(p=>({participant_id:p.id,amount:''}))};this.setState({expenseDraft:draft,split:draft,paymentDraft:null,error:'',version:this.state.version+1});this.reveal('.expense-form');},
    editExpense(e,b){const row=this.state.expenses.find(x=>x.id===Number(b.dataset.id));const draft={...row,amount:(row.amount_cents/100).toFixed(2),shares:row.shares.map(s=>({...s,amount:(s.amount_cents/100).toFixed(2)}))};this.setState({expenseDraft:draft,split:draft,paymentDraft:null,error:'',version:this.state.version+1});this.reveal('.expense-form');},
    draftInput(e,form){if(e.target.type==='file')return;this.setState({split:this.expenseFrom(form)});},
    splitMode(e,input){const draft=this.expenseFrom(input.form);if(draft.split_mode==='custom'){const view=this.splitView({...draft,split_mode:'equal'});draft.shares=draft.shares.map(s=>({...s,amount:s.amount||(view.total!==null&&view.amounts[s.participant_id]!==undefined?(view.amounts[s.participant_id]/100).toFixed(2):'')}));}this.setState({expenseDraft:draft,split:draft,version:this.state.version+1});this.root.querySelector(`.split-editor input[value=${draft.split_mode}]`)?.focus();},
    closeExpense(){this.setState({expenseDraft:null,split:null,error:''});},
    saveExpense(e,form){return this.mutate(async signal=>{const draft=this.expenseFrom(form);const amount=cents(draft.amount);if(!draft.shares.length)throw new Error('Tick at least one person to share this expense.');let shares=[];if(draft.split_mode==='custom'){shares=draft.shares.map(s=>({participant_id:s.participant_id,amount_cents:String(s.amount).trim()===''?0:cents(s.amount,{zero:true})}));const sum=shares.reduce((t,s)=>t+s.amount_cents,0);if(sum!==amount)throw new Error(`Exact amounts add up to ${this.money(sum)}, but the expense is ${this.money(amount)}. ${sum<amount?this.money(amount-sum)+' still needs a home.':'Remove '+this.money(sum-amount)+'.'}`);}const data={...draft,group_id:this.state.group.id,amount_cents:amount,participant_ids:draft.shares.map(s=>s.participant_id),shares};await this.request(draft.id?'PATCH':'POST',draft.id?'/expenses/'+draft.id:'/groups/'+this.state.group.id+'/expenses',data,signal);if(!signal.aborted)this.done(draft.id?'Expense updated.':'Expense added to the book.');});},
    upload(e,input){const file=input.files[0];if(!file)return;const draft=this.expenseFrom(input.form);return this.mutate(async signal=>{if(file.size>5000000)throw new Error('Choose a receipt image under 5 MB.');const data=await new Promise((resolve,reject)=>{const reader=new FileReader();reader.onload=()=>resolve(reader.result);reader.onerror=()=>reject(new Error('Could not read receipt'));reader.readAsDataURL(file);});const result=await this.request('POST','/uploads',{data},signal);if(!signal.aborted)this.setState({expenseDraft:{...draft,receipt_url:result.image_url},split:draft,notice:'Receipt attached.',version:this.state.version+1});});},
    removeReceipt(e,b){const draft=this.expenseFrom(b.form);this.setState({expenseDraft:{...draft,receipt_url:''},version:this.state.version+1});},
    askDelete(e,b){this.setState({pendingDelete:{type:b.dataset.type,id:Number(b.dataset.id)},error:''});this.returnFocus=b;const confirm=this.root.querySelector('.confirmation');confirm?.scrollIntoView({block:'nearest',behavior:reducedMotion()?'auto':'smooth'});confirm?.querySelector('button')?.focus({preventScroll:true});},
    closeDelete(){this.setState({pendingDelete:null});if(this.returnFocus?.isConnected)this.returnFocus.focus();},
    confirmDelete(){const target=this.state.pendingDelete;if(!target)return;return this.mutate(async signal=>{await this.request('DELETE','/'+target.type+'/'+target.id,{},signal);if(!signal.aborted){if(target.type==='groups'){this.flash='Group deleted.';this.router.navigate('/');}else this.done('Removed. Balances recalculated.');}});},
    newPayment(e,b){const from=Number(b.dataset.from)||this.state.participants[0]?.id;const to=Number(b.dataset.to)||this.state.participants[1]?.id;this.setState({paymentDraft:{from_id:from,to_id:to,amount:b.dataset.amount?(Number(b.dataset.amount)/100).toFixed(2):'',date:today(),note:''},expenseDraft:null,split:null,error:'',version:this.state.version+1});this.reveal('.payment-form');},closePayment(){this.setState({paymentDraft:null,error:''});},
    savePayment(e,form){return this.mutate(async signal=>{const data=Object.fromEntries(new FormData(form));Object.assign(data,{from_id:Number(data.from_id),to_id:Number(data.to_id),amount_cents:cents(data.amount)});if(data.from_id===data.to_id)throw new Error('Choose two different people.');await this.request('POST','/groups/'+this.state.group.id+'/reimbursements',data,signal);if(!signal.aborted)this.done('Reimbursement recorded.');});},
    addPerson(e,form){const data=Object.fromEntries(new FormData(form));return this.mutate(async signal=>{await this.request('POST','/groups/'+this.state.group.id+'/participants',data,signal);if(!signal.aborted)this.done(data.name.trim()+' joined the group.');});}
  };
}
