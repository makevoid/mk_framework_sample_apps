import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import { marked } from 'marked';
import DOMPurify from 'dompurify';
import hljs from 'highlight.js/lib/common';
// Code tokens use the app's own AA-checked console theme in style.css (replaces github-dark.css).
const files = import.meta.glob('../assets/*.webp', { eager: true, query: '?url', import: 'default' });
const art = Object.fromEntries(Object.entries(files).map(([path, url]) => [path.split('/').pop().replace('.webp', ''), url]));
class API extends MkFrame.API.Resource {}
const blank = () => ({title:'',slug:'',summary:'',body:'',kind:'article',status:'draft',cover:'hero',featured:false,series:'',source_url:'',demo_url:'',tags:[],images:[],related_ids:[]});
function markdown(source) {
  const renderer = new marked.Renderer();
  renderer.code = ({ text, lang }) => {
    const code = lang && hljs.getLanguage(lang) ? hljs.highlight(text, {language:lang}).value : hljs.highlightAuto(text).value;
    return `<pre><code class="hljs">${code}</code></pre>`;
  };
  return DOMPurify.sanitize(marked.parse(source || '', { renderer }), { USE_PROFILES: { html: true }, FORBID_TAGS: ['style','form','input','button','iframe'], FORBID_ATTR: ['style','id','name'] });
}
export default class App extends MkFrame.Component {
  constructor() {
    super({template, state:{view:'home',loading:true,busy:false,error:'',canRetry:false,notice:'',entries:[],catalog:{tags:[],series:[],articles:0,projects:0},total:0,offset:0,query:'',tag:'',series:'',kind:'',authenticated:false,entry:null,draft:blank(),choices:[],version:0,preview:false,confirmDelete:false}});
    this.baseURL = import.meta.env.VITE_SAMPLE_APP10_API_BASE_URL || '/api/backend10';
    this.api = new API({baseURL:this.baseURL});
    this.router = new MkFrame.Router({notFound:()=>{this.setState({view:'missing',loading:false,error:'',notice:''});this.arrived();}});
    // Errors thrown while a route loads can be retried; save errors keep the form instead.
    this.router.onError = error => {this.fail(error,true);this.arrived();};
    this.router.route('/', this.settled(c=>this.list(c)));
    this.router.route('/journal', this.settled(c=>this.list(c,'article')));
    this.router.route('/projects', this.settled(c=>this.list(c,'project')));
    this.router.route('/entry/:slug', this.settled(c=>this.show(c)));
    this.router.route('/admin', this.settled(c=>this.admin(c)));
    this.router.route('/write/:id', this.settled(c=>this.editor(c)));
  }
  // Runs a route and, once its view is on screen, resets scroll and focus for the new page.
  settled(handler){return async context=>{await handler(context);if(!context.signal.aborted)this.arrived();};}
  arrived(){const {path,query}=this.router.location(),route={path,offset:query.get('offset')||'0'},previous=this.lastRoute;this.lastRoute=route;if(!previous||!this.root)return;const main=this.root.querySelector('main');if(previous.path!==route.path){window.scrollTo(0,0);main?.focus({preventScroll:true});}else if(previous.offset!==route.offset){this.root.querySelector('.collection,.workspace')?.scrollIntoView({block:'start'});main?.focus({preventScroll:true});}}
  // navigate() to the current hash re-dispatches without the router's error handler.
  go(path){if(location.hash==='#'+path)return this.router.handleNavigation();this.router.navigate(path);}
  listPath(kind=this.state.kind){return kind==='project'?'/projects':kind==='article'?'/journal':'/';}
  onMount(){this.router.start();}
  onUnmount(){clearTimeout(this.previewTimer);this.router.stop();}
  locals(){
    const entries=this.state.entries||[],count=test=>entries.filter(test).length;
    return {...super.locals(),art,markdown,image:key=>key?.startsWith('/uploads/')?this.baseURL+key:art[key]||art.hero,date:value=>value?new Date(value).toLocaleDateString('en-GB',{day:'numeric',month:'short',year:'numeric'}):'Unpublished',url:e=>'#/entry/'+e.slug,listPath:kind=>'#'+this.listPath(kind),
      // Design helpers: home splits the page into a project showcase and a journal log.
      longDate:value=>value?new Date(value).toLocaleDateString('en-GB',{weekday:'long',day:'numeric',month:'long',year:'numeric'}):'Not yet published',
      projectCards:entries.filter(e=>e.kind==='project'),articleRows:entries.filter(e=>e.kind!=='project'),
      latest:entries.reduce((last,e)=>e.published_at&&(!last||e.published_at>last)?e.published_at:last,null),
      counts:{published:count(e=>e.status==='published'),draft:count(e=>e.status!=='published'),project:count(e=>e.kind==='project'),featured:count(e=>e.featured)},
      logId:e=>'#'+String(e.id).padStart(4,'0'),
      host:value=>{try{const u=new URL(value);return (u.host+u.pathname).replace(/\/$/,'');}catch{return value;}},
      plural:(n,one,many)=>n+' '+(n===1?one:many)};
  }
  fail(error,canRetry=false){if(error.name==='AbortError')return;const details=Object.entries(error.data?.details||{}).map(([k,v])=>k.replace(/_/g,' ')+': '+[].concat(v).join(', ')).join(' · ');this.setState({loading:false,canRetry,error:[error.message,details].filter(Boolean).join(' — ')});if(!canRetry)this.root?.querySelector('main .alert')?.scrollIntoView({block:'nearest'});}
  async request(method,path,data,signal){return this.api.request(method,path,{data,signal});}
  async list({signal,query},kind=''){
    const q=query.get('q')||'',tag=query.get('tag')||'',series=query.get('series')||'',offset=Math.max(0,Number(query.get('offset'))||0);
    this.setState({view:kind?'list':'home',kind,loading:true,error:'',notice:'',entries:[],total:0,query:q,tag,series,offset});
    const [result,catalog]=await Promise.all([this.api.request('GET','/entries',{signal,query:{q,tag,series,kind,limit:12,offset}}),this.request('GET','/catalog',undefined,signal)]);
    if(signal.aborted)return;
    this.setState({...result,catalog,loading:false});
    const form=this.root?.querySelector('form.filters');
    if(form){form.elements.q.value=q;form.elements.tag.value=tag;form.elements.series.value=series;}
  }
  async show({params,signal}){this.setState({view:'detail',entry:null,loading:true,error:'',notice:''});let result;try{result=await this.request('GET','/entries/'+encodeURIComponent(params.slug),undefined,signal);}catch(e){if(e.status!==404)throw e;if(!signal.aborted)this.setState({view:'missing',loading:false});return;}if(!signal.aborted)this.setState({...result,loading:false});}
  async authorize(signal){try{await this.request('GET','/admin_sessions',undefined,signal);if(!signal.aborted)this.setState({authenticated:true});return true;}catch(e){if(e.status!==401)throw e;if(!signal.aborted)this.setState({view:'login',authenticated:false,loading:false,entries:[],entry:null,draft:blank(),choices:[]});return false;}}
  async admin({signal,query}){this.setState({view:'admin',loading:true,error:'',notice:'',entries:[],total:0,offset:0});if(!await this.authorize(signal))return;const offset=Math.max(0,Number(query.get('offset'))||0);const result=await this.api.request('GET','/admin_entries',{signal,query:{limit:12,offset}});if(!signal.aborted)this.setState({...result,offset,loading:false});}
  async editor({params,signal}){const notice=this.flash||'';this.flash='';this.setState({view:'editor',draft:null,loading:true,error:'',notice,preview:false,confirmDelete:false});if(!await this.authorize(signal))return;let entry=blank();if(params.id!=='new'){try{entry=(await this.request('GET','/admin_entries/'+encodeURIComponent(params.id),undefined,signal)).entry;}catch(e){if(e.status!==404)throw e;if(!signal.aborted)this.setState({view:'missing',loading:false});return;}}let choices=[],offset=0;while(true){const page=await this.api.request('GET','/admin_entries',{signal,query:{limit:100,offset}});choices.push(...page.entries);if(choices.length>=page.total)break;offset+=100;}if(!signal.aborted)this.setState({draft:entry,choices:choices.filter(e=>e.id!==entry.id),loading:false,version:this.state.version+1});}
  async mutate(callback){if(this.state.busy)return;this.setState({busy:true,error:'',notice:''});const signal=this.router.abort.signal;try{await callback(signal);}catch(e){if(!signal.aborted){if(e.status===401){this.setState({view:'login',authenticated:false,entries:[],draft:blank(),entry:null});}this.fail(e,false);}}finally{if(this.root)this.setState({busy:false});}}
  formDraft(form){const f=new FormData(form);return {...this.state.draft,...Object.fromEntries(f),featured:f.get('featured')==='on',tags:String(f.get('tags')||'').split(',').map(t=>t.trim()).filter(Boolean),related_ids:f.getAll('related_ids').map(Number),images:this.state.draft.images,cover:this.state.draft.cover};}
  async upload(file,signal){if(file.size>5_000_000)throw new Error('Images must be smaller than 5 MB.');const data=await new Promise((resolve,reject)=>{const reader=new FileReader();reader.onload=()=>resolve(reader.result);reader.onerror=()=>reject(new Error('Could not read image.'));reader.readAsDataURL(file);});return (await this.request('POST','/uploads',{data},signal)).image_url;}
  page(offset){if(this.state.loading)return;if(this.state.view==='admin')this.go('/admin?offset='+offset);else{const q=new URLSearchParams({q:this.state.query,tag:this.state.tag,series:this.state.series,offset});this.go(this.listPath()+'?'+q);}}
  actions={
    skipToContent(event) { event.preventDefault(); this.root.querySelector('main')?.focus(); },
    retry(){this.router.handleNavigation();},
    search(event,form){const q=new URLSearchParams(new FormData(form));this.go(this.listPath()+'?'+q);},
    next(){this.page(this.state.offset+12);},previous(){this.page(Math.max(0,this.state.offset-12));},
    // The sign-in form is shown on the protected route itself, so reload that route afterwards.
    async login(event,form){const password=new FormData(form).get('password');form.reset();let signedIn=false;await this.mutate(async signal=>{await this.request('POST','/admin_sessions',{password},signal);signedIn=!signal.aborted;});if(signedIn)this.router.handleNavigation();else this.root?.querySelector('input[name=password]')?.focus();},
    logout(){return this.mutate(async signal=>{await this.request('DELETE','/admin_sessions/current',{},signal);if(!signal.aborted){this.setState({authenticated:false,draft:blank(),entries:[],entry:null,choices:[]});this.go('/');}});},
    save(event,form){const draft=this.formDraft(form);return this.mutate(async signal=>{const result=await this.request(draft.id?'PATCH':'POST','/admin_entries'+(draft.id?'/'+draft.id:''),draft,signal);if(!signal.aborted){this.setState({draft:result.entry,notice:'Saved '+result.entry.status+'.',version:this.state.version+1});if(!draft.id){this.flash=this.state.notice;this.go('/write/'+result.entry.id);}}});},
    preview(event,button){clearTimeout(this.previewTimer);const form=button.closest('form');this.setState({draft:this.formDraft(form),preview:!this.state.preview});},
    // While the preview pane is open it follows the title and body as you type (fields stay uncontrolled).
    livePreview(event,field){if(!this.state.preview)return;clearTimeout(this.previewTimer);const form=field.form;this.previewTimer=setTimeout(()=>{if(this.root&&this.state.preview&&this.state.view==='editor'&&form.isConnected)this.setState({draft:this.formDraft(form)});},180);},
    cover(event,input){const file=input.files[0];if(!file)return;return this.mutate(async signal=>{const cover=await this.upload(file,signal);if(!signal.aborted)this.setState({draft:{...this.state.draft,cover}});});},
    gallery(event,input){const files=[...input.files];return this.mutate(async signal=>{if(files.length+this.state.draft.images.length>12)throw new Error('Use up to 12 screenshots.');const images=[...this.state.draft.images];for(const file of files)images.push({url:await this.upload(file,signal),caption:file.name.slice(0,160)});if(!signal.aborted)this.setState({draft:{...this.state.draft,images}});});},
    removeImage(event,button){this.setState({draft:{...this.state.draft,images:this.state.draft.images.filter((_,i)=>i!==Number(button.dataset.index))}});},
    askDelete(){this.setState({confirmDelete:true});this.root.querySelector('[data-click=cancelDelete]')?.focus();},
    cancelDelete(){this.setState({confirmDelete:false});this.root.querySelector('[data-click=askDelete]')?.focus();},
    delete(){return this.mutate(async signal=>{await this.request('DELETE','/admin_entries/'+this.state.draft.id,{},signal);if(!signal.aborted)this.go('/admin');});}
  };
}
