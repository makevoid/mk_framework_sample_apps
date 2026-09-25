import MkFrame from 'mkframe';
export default class HexworldAPI extends MkFrame.API.Resource {
  constructor() { super({ baseURL: import.meta.env.VITE_SAMPLE_APP30_API_BASE_URL || '/api/backend30' }); }
  atlas(world, draft, signal) { return this.request('GET', '/atlas', { query: { ...(world ? { world_id: world } : {}), ...(draft ? { draft_id: draft } : {}) }, signal }); }
  save(resource, id, data) { return this.request(id ? 'PATCH' : 'POST', `/${resource}${id ? `/${id}` : ''}`, { data }); }
  act(action, data) { return this.request('POST', '/actions', { data: { ...data, action } }); }
}
