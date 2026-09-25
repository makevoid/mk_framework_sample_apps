import MkFrame from 'mkframe';
import template from './templates/root.pug';
import './style.css';

new MkFrame.Component({
  template,
  elements: MkFrame.elements(import.meta.glob('./components/*.js')),
}).mount('#app');
