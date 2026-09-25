import MkFrame from 'mkframe';
export default class GridlightAPI extends MkFrame.API.Resource {
  constructor() { super({ baseURL: import.meta.env.VITE_SAMPLE_APP33_API_BASE_URL || '/api/backend33' }); }
  desk(query, signal) { return this.request('GET', '/energy_desk', { query, signal }); }
  save(resource, id, data) { return this.request(id ? 'PATCH' : 'POST', `/${resource}${id ? `/${id}` : ''}`, { data }); }
  act(action, data) { return this.request('POST', '/actions', { data: { ...data, action } }); }
}
