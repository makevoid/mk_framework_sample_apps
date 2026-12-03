import MkFrame from 'mkframe';
import template from '../templates/app.pug';
import config from '../config.json';
import hero from '../assets/hero.webp';
import footerArt from '../assets/footer.webp';
import brand from '../assets/brand.webp';
import sprites from '../assets/sprites.webp';

// Elsewhere is weather-only (config.mode 'weather'). Since the pass-2 redesign this file is no
// longer shared with apps 04 and 08; the blog/shop/cars/todo/kanban branches were removed.
class Places extends MkFrame.API.Resource { static path = `/${config.resource}`; }
const pageSize = 24;
const minute = 60_000;
const cacheMinutes = 60;
const reduceMotion = () => typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches;

// Sprite sheet (1536×864): sun, cloud, drop, wind. Each cell is a 330px square crop centred on the
// icon's measured bounding box; positions use (c/crop − .5) / (img/crop − 1).
const spriteCells = [[3.44, 46.44], [35.32, 48.69], [66.09, 48.88], [97.26, 49.26]];
// Map from the forecast condition, never the list position. Mist, haze, dust and squalls use the wind icon.
const conditionSprite = { Clear: 0, Clouds: 1, Rain: 2, Drizzle: 2, Thunderstorm: 2, Snow: 2 };
const skies = { Clear: 'clear', Clouds: 'clouds', Rain: 'wet', Drizzle: 'wet', Thunderstorm: 'storm', Snow: 'snow' };
const compass = ['N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE', 'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW'];
const legend = [['Clear', 'Clear'], ['Clouds', 'Clouds'], ['Rain', 'Rain, drizzle, snow'], ['Mist', 'Mist, haze, wind']];

const clamp = (value, low, high) => Math.min(high, Math.max(low, value));
const round = value => Math.round(Number(value));
const fixed = value => Number(value.toFixed(1));
const spriteStyle = main => { const [x, y] = spriteCells[conditionSprite[main] ?? 3]; return `background-image:url(${sprites});background-position:${x}% ${y}%`; };
const timeOf = value => new Date(value).toLocaleTimeString(undefined, { hour: '2-digit', minute: '2-digit' });
const dayOf = value => new Date(value).toLocaleDateString(undefined, { weekday: 'short' });

// Catmull-Rom → cubic Bézier, so the 3-hourly readings join as one smooth temperature line.
const smoothPath = points => points.map((point, index) => {
  if (!index) return `M${point[0]},${point[1]}`;
  const p0 = points[index - 2] || points[index - 1], p1 = points[index - 1], p3 = points[index + 1] || point;
  const c1 = [fixed(p1[0] + (point[0] - p0[0]) / 6), fixed(p1[1] + (point[1] - p0[1]) / 6)];
  const c2 = [fixed(point[0] - (p3[0] - p1[0]) / 6), fixed(point[1] - (p3[1] - p1[1]) / 6)];
  return `C${c1} ${c2} ${point}`;
}).join(' ');

// Plot geometry for an 8 × 3-hour forecast: an 800×200 viewBox, columns centred on each period.
function forecastChart(forecast = []) {
  const width = 800, height = 200, top = 46, bottom = 26;
  const temps = forecast.map(period => Number(period.temperature));
  const feels = forecast.map(period => Number(period.feels_like));
  const all = [...temps, ...feels];
  const low = Math.min(...all), high = Math.max(...all);
  const span = Math.max(high - low, 6);
  const floor = low - (span - (high - low)) / 2;
  const x = index => fixed((index + .5) / forecast.length * width);
  const y = value => fixed(top + (1 - (value - floor) / span) * (height - top - bottom));
  const line = temps.map((value, index) => [x(index), y(value)]);
  const feelsLine = feels.map((value, index) => [x(index), y(value)]);
  const path = smoothPath(line);
  const hiIndex = temps.indexOf(Math.max(...temps)), loIndex = temps.indexOf(Math.min(...temps));
  const label = index => `${dayOf(forecast[index].time)} ${timeOf(forecast[index].time)}`;
  return {
    width, height, path, feelsPath: smoothPath(feelsLine),
    area: `${path} L${line.at(-1)[0]},${height} L${line[0][0]},${height} Z`,
    zero: floor < 0 && floor + span > 0 ? fixed(y(0) / height * 100) : null,
    points: forecast.map((period, index) => ({ left: (index + .5) / forecast.length * 100, top: line[index][1] / height * 100, high: index === hiIndex, low: index === loIndex })),
    summary: forecast.length ? `Temperature chart for the next 24 hours: ${round(temps[0])}°C at ${label(0)}, ${round(temps.at(-1))}°C at ${label(temps.length - 1)}. High ${round(temps[hiIndex])}°C at ${label(hiIndex)}, low ${round(temps[loIndex])}°C at ${label(loIndex)}. The dashed line shows the feels-like temperature.` : '',
  };
}

// A compact summary kept per place, so index cards can show a reading once one is known.
function summarise(record) {
  const forecast = record.forecast || [];
  if (!forecast.length) return null;
  const temps = forecast.map(period => Number(period.temperature));
  const now = forecast[0];
  const low = Math.min(...temps), high = Math.max(...temps), span = Math.max(high - low, 4);
  const spark = smoothPath(temps.map((value, index) => [fixed(index / (temps.length - 1) * 120), fixed(4 + (1 - (value - low) / span) * 28)]));
  return { temperature: now.temperature, feels: now.feels_like, main: now.weather?.main, description: now.weather?.description, low, high, spark, fetched_at: record.fetched_at };
}

export default class App extends MkFrame.Component {
  constructor(options = {}) {
    super({ ...options, template, state: { records: [], record: null, previews: {}, view: 'index', loading: true, error: '', errorStatus: 0, retry: false, more: false, query: '', lookup: '', tick: 0 } });
    this.baseURL = import.meta.env[`VITE_SAMPLE_APP${config.number}_API_BASE_URL`] || `/api/backend${config.number}`;
    this.api = new Places({ baseURL: this.baseURL });
    this.onError = error => this.fail(error);
    this.router = new MkFrame.Router({ notFound: () => this.setState({ view: 'missing', loading: false }) });
    this.router.onError = this.onError;
    this.router.route('/', context => this.load(context));
    this.router.route('/items/:id', context => this.show(context));
  }
  onMount() {
    this.router.start();
    // Freshness is time-based: re-render every 30 s so "minutes left" and the cache rings stay honest.
    this.clock = setInterval(() => { if (!this.state.loading) this.setState({ tick: this.state.tick + 1 }); }, 30_000);
  }
  onUnmount() { this.router.stop(); clearInterval(this.clock); }
  locals() {
    const s = this.state;
    const now = Date.now();
    const query = s.query.trim().toLowerCase();
    const visible = s.records.filter(record => !query || record.location.toLowerCase().includes(query));
    const freshness = record => {
      const left = Math.round((Date.parse(record.cache_expires_at) - now) / minute);
      const age = Math.max(0, Math.round((now - Date.parse(record.fetched_at)) / minute));
      const cached = record.is_cached !== false && left > -1;
      const state = !cached ? 'expired' : left <= 0 ? 'due' : left <= 15 ? 'ageing' : 'fresh';
      return {
        state, left: Math.max(0, left), fraction: cached ? clamp(left / cacheMinutes, 0, 1) : 0,
        label: { fresh: 'Fresh', ageing: 'Ageing', due: 'Due for refresh', expired: 'Expired' }[state],
        detail: cached ? (left > 0 ? `${left} min left in the one-hour cache` : 'The one-hour cache is about to lapse') : 'Opening it requests a fresh forecast',
        ago: age < 1 ? 'just now' : age < 60 ? `${age} min ago` : `${Math.floor(age / 60)} h ${age % 60} min ago`,
      };
    };
    const counts = s.records.reduce((sum, record) => { sum[freshness(record).state === 'expired' ? 'expired' : 'fresh'] += 1; return sum; }, { fresh: 0, expired: 0 });
    const forecast = s.record?.forecast || [];
    const temps = forecast.map(period => Number(period.temperature));
    const range = temps.length ? { low: Math.min(...temps), high: Math.max(...temps) } : null;
    if (range) range.position = range.high === range.low ? 50 : (temps[0] - range.low) / (range.high - range.low) * 100;
    return { ...super.locals(), config, hero, footerArt, brand, sprites, visible, counts, legend, range,
      chart: forecast.length ? forecastChart(forecast) : null,
      filtering: Boolean(query), freshness, spriteStyle,
      sky: main => skies[main] || (main ? 'haze' : 'unknown'),
      temp: value => `${round(value)}°`, round,
      time: value => value ? timeOf(value) : '',
      day: value => value ? dayOf(value) : '',
      date: value => value ? new Date(value).toLocaleString(undefined, { dateStyle: 'medium', timeStyle: 'short' }) : '',
      longDate: value => value ? new Date(value).toLocaleString(undefined, { weekday: 'long', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }) : '',
      bearing: degrees => compass[Math.round(((Number(degrees) % 360) + 360) % 360 / 22.5) % 16],
      zone: Intl.DateTimeFormat().resolvedOptions().timeZone || 'your time zone',
    };
  }
  // Route loads can be retried; the status code picks the explanation (503 no key, 404 unknown, 502 upstream).
  fail(error, retry = true) {
    if (error.name === 'AbortError') return;
    const details = Object.entries(error.data?.details || {}).map(([key, value]) => `${key}: ${[].concat(value).join(', ')}`).join(' · ');
    this.setState({ error: [error.message, details].filter(Boolean).join(' — '), errorStatus: error.status || 0, loading: false, retry });
    this.root?.querySelector('.alert')?.scrollIntoView({ block: 'nearest' });
  }
  async load({ signal } = {}, append = false) {
    this.setState({ view: 'index', loading: true, error: '', errorStatus: 0, record: null, lookup: '' });
    const result = await this.api.index({ signal, query: { limit: pageSize, offset: append ? this.state.records.length : 0 } });
    if (signal?.aborted) return;
    const records = Array.isArray(result) ? result : result[config.resource];
    this.setState({ records: append ? [...this.state.records, ...records] : records, loading: false, more: records.length === pageSize });
    this.preview(records, signal);
  }
  // Card readings: only places the index reports as cached, so a preview never triggers an upstream
  // lookup. Failures are silent; the card keeps its freshness-only face.
  preview(records, signal) {
    const wanted = records.filter(record => record.is_cached && !this.state.previews[record.location]);
    return Promise.allSettled(wanted.map(async record => {
      const result = await this.api.show({ id: record.location, signal });
      const summary = summarise(result);
      if (!signal?.aborted && this.root && summary) this.setState({ previews: { ...this.state.previews, [record.location]: summary } });
    }));
  }
  async show({ params, signal }) {
    this.setState({ view: 'detail', lookup: params.id, record: null, loading: true, error: '', errorStatus: 0 });
    const result = await this.api.show({ id: params.id, signal });
    if (signal.aborted) return;
    const record = result[config.singular] || result;
    const summary = summarise(record);
    this.setState({ record, loading: false, previews: summary ? { ...this.state.previews, [record.location]: summary } : this.state.previews });
  }
  actions = {
    skipToContent(event) { event.preventDefault(); this.root.querySelector('main')?.focus(); },
    explore() {
      const target = this.root.querySelector('#location-search input');
      target?.scrollIntoView({ behavior: reduceMotion() ? 'auto' : 'smooth', block: 'center' });
      target?.focus({ preventScroll: true });
    },
    retry() { this.router.handleNavigation(); },
    dismiss() { this.setState({ error: '' }); },
    more() { return this.load({ signal: this.router.abort.signal }, true); },
    filter(event, input) { if (input.value.trim() !== this.state.query) this.setState({ query: input.value.trim() }); },
    clearSearch() {
      const input = this.root.querySelector('#location-search input');
      if (input) { input.value = ''; input.focus(); }
      this.setState({ query: '' });
    },
    weather(event, form) { const location = String(new FormData(form).get('location') || '').trim(); if (location) this.router.navigate(`/items/${encodeURIComponent(location)}`); },
  };
}
