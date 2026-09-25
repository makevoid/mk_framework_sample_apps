import MkFrame from 'mkframe';
export default class PlaytestAPI extends MkFrame.API.Resource {
  constructor() { super({ baseURL: import.meta.env.VITE_SAMPLE_APP26_API_BASE_URL || '/api/backend26' }); }
  workbench(gameId, signal) { return this.request('GET', '/workbench', { query: gameId ? { game_id: gameId } : {}, signal }); }
  save(resource, id, data) { return this.request(id ? 'PATCH' : 'POST', `/${resource}${id ? `/${id}` : ''}`, { data }); }
  act(action, data) { return this.request('POST', '/actions', { data: { ...data, action } }); }
}
