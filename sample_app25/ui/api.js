import MkFrame from 'mkframe';
export default class KinshipAPI extends MkFrame.API.Resource {
  constructor() { super({ baseURL: import.meta.env.VITE_SAMPLE_APP25_API_BASE_URL || '/api/backend25' }); }
  atlas(treeId, signal) { return this.request('GET', '/atlas', { query: treeId ? { tree_id: treeId } : {}, signal }); }
  save(resource, id, data) { return this.request(id ? 'PATCH' : 'POST', `/${resource}${id ? `/${id}` : ''}`, { data }); }
  act(action, data) { return this.request('POST', '/actions', { data: { ...data, action } }); }
}
