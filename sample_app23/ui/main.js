import retainViewWhileLoading from '../../frontend/retain-view.js';
import Matchday from './components/app.js';
import './style.css';
retainViewWhileLoading(new Matchday()).mount('#app');
