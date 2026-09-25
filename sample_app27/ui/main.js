import retainViewWhileLoading from '../../frontend/retain-view.js';
import App from './components/app.js';
import './style.css';
retainViewWhileLoading(new App()).mount('#app');
