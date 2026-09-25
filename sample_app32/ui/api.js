import MkFrame from 'mkframe';
export default class NightjarAPI extends MkFrame.API.Resource {
  constructor() { super({ baseURL: import.meta.env.VITE_SAMPLE_APP32_API_BASE_URL || '/api/backend32' }); }
  atlas(query, signal) { return this.request('GET', '/field_atlas', { query, signal }); }
  save(resource, id, data) { return this.request(id ? 'PATCH' : 'POST', `/${resource}${id ? `/${id}` : ''}`, { data }); }
  act(action, data) { return this.request('POST', '/actions', { data: { ...data, action } }); }
}
