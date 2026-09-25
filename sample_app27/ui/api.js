import MkFrame from 'mkframe';
export default class CommonGroundAPI extends MkFrame.API.Resource {
  constructor() { super({ baseURL: import.meta.env.VITE_SAMPLE_APP27_API_BASE_URL || '/api/backend27' }); }
  board(roundId, signal) { return this.request('GET', '/board', { query: roundId ? { round_id: roundId } : {}, signal }); }
  save(resource, id, data) { return this.request(id ? 'PATCH' : 'POST', `/${resource}${id ? `/${id}` : ''}`, { data }); }
  act(action, data) { return this.request('POST', '/actions', { data: { ...data, action } }); }
}
