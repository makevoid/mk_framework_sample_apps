import MkFrame from 'mkframe';
export default class BiomeAPI extends MkFrame.API.Resource {
  constructor() { super({ baseURL: import.meta.env.VITE_SAMPLE_APP28_API_BASE_URL || '/api/backend28' }); }
  observatory(worldId, runId, signal) { return this.request('GET', '/observatory', { query: { ...(worldId ? { world_id: worldId } : {}), ...(runId ? { run_id: runId } : {}) }, signal }); }
  save(resource, id, data) { return this.request(id ? 'PATCH' : 'POST', `/${resource}${id ? `/${id}` : ''}`, { data }); }
  act(action, data) { return this.request('POST', '/actions', { data: { ...data, action } }); }
}
