import MkFrame from 'mkframe';
export default class PlotshareAPI extends MkFrame.API.Resource {
  constructor() { super({ baseURL: import.meta.env.VITE_SAMPLE_APP29_API_BASE_URL || '/api/backend29' }); }
  desk(garden, season, draft, signal) { return this.request('GET', '/garden_desk', { query: { ...(garden ? { garden_id: garden } : {}), ...(season ? { season_id: season } : {}), ...(draft ? { draft_id: draft } : {}) }, signal }); }
  save(resource, id, data) { return this.request(id ? 'PATCH' : 'POST', `/${resource}${id ? `/${id}` : ''}`, { data }); }
  act(action, data) { return this.request('POST', '/actions', { data: { ...data, action } }); }
}
