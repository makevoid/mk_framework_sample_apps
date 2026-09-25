import Operations from '../../../frontend/operations.js';
import config from '../config.json';
import template from '../templates/app.pug';
import hero from '../assets/workspace-hero.webp';
import detail from '../assets/workspace-detail.webp';
export default class App extends Operations {
  constructor(options = {}) { super(options, config, template, { hero, detail }); }
}
