import { API } from 'mkframe';

export class BoardApi extends API.Resource {
  static path = '/board';
}

export class CardApi extends API.Resource {
  static path = '/cards';

  move({ id, data, signal }) {
    return this.request('PATCH', `${this.path({ id }, true)}/move`, { data, signal });
  }
}

export class CommentApi extends API.Resource {
  static path = '/cards/:card_id/comments';

  path(params = {}, member = false) {
    if (member && params.card_id == null) {
      if (params.id == null || params.id === '') throw new TypeError('Missing route parameter: id');
      return `/comments/${encodeURIComponent(params.id)}`;
    }
    return super.path(params, member);
  }
}
