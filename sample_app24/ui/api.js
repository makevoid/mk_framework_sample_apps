import MkFrame from 'mkframe';
export default class DigsiteAPI extends MkFrame.API.Resource {
  constructor() { super({ baseURL: import.meta.env.VITE_SAMPLE_APP24_API_BASE_URL || '/api/backend24' }); }
  workspace(siteId, signal) { return this.request('GET', '/workspace', { query: siteId ? { site_id: siteId } : {}, signal }); }
  save(resource, id, data) { return this.request(id ? 'PATCH' : 'POST', `/${resource}${id ? `/${id}` : ''}`, { data }); }
  act(action, data) { return this.request('POST', '/actions', { data: { ...data, action } }); }
}
