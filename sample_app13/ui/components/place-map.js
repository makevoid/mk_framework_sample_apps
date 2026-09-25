import MkFrame from 'mkframe';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';
import template from '../templates/place-map.pug';
export default class PlaceMap extends MkFrame.Component {
  constructor(options = {}) { super({ ...options, template }); }
  // Leaflet owns the map host's children. Parent updates only synchronize map state.
  render() { if (this.map) this.syncMap(); else super.render(); }
  onMount() {
    this.map = L.map(this.root.querySelector('.leaflet-host'), { scrollWheelZoom: false, zoomAnimation: false, fadeAnimation: false, markerZoomAnimation: false }).setView([47.378, 8.534], 14);
    if (this.props.viewport && this.root.clientWidth > 0 && Object.values(this.props.viewport).every(Number.isFinite) && this.props.viewport.north > this.props.viewport.south && this.props.viewport.east !== this.props.viewport.west) {
      const b = this.props.viewport;
      this.map.fitBounds([[b.south, b.west], [b.north, b.east < b.west ? b.east + 360 : b.east]], { animate: false });
    }
    this.markers = L.layerGroup().addTo(this.map);
    const tileURL = import.meta.env.VITE_PINPOINT_TILE_URL || 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    if (tileURL !== 'disabled') {
      this.tiles = L.tileLayer(tileURL, { maxZoom: 19, attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors', keepBuffer: 1 }).addTo(this.map);
      this.tiles.on('tileerror', () => { this.root.querySelector('.map-fallback').hidden = false; });
      this.tiles.on('tileload', () => { this.root.querySelector('.map-fallback').hidden = true; });
    } else this.root.querySelector('.map-fallback').hidden = false;
    this.map.on('moveend', () => { if (!this.map || !this.root?.clientWidth) return; const b = this.map.getBounds(); const wrap = value => ((value + 180) % 360 + 360) % 360 - 180; this.emit('mapMoved', { west: wrap(b.getWest()), south: Math.max(-85, b.getSouth()), east: wrap(b.getEast()), north: Math.min(85, b.getNorth()) }); });
    this.map.on('click', event => { if (this.props.editing) this.emit('pinDropped', { latitude: Number(event.latlng.lat.toFixed(6)), longitude: Number(event.latlng.wrap().lng.toFixed(6)) }); });
    this.resize = new ResizeObserver(() => { if (this.map && this.root?.clientWidth) this.map.invalidateSize({ pan: false, animate: false }); }); this.resize.observe(this.root);
    this.syncMap();
  }
  syncMap() {
    if (!this.map) return;
    this.markers.clearLayers();
    if (this.props.editing) {
      const pin = this.props.pin;
      if (pin && Number.isFinite(pin.latitude) && Number.isFinite(pin.longitude)) {
        const marker = L.marker([pin.latitude, pin.longitude], { icon: L.divIcon({ className: 'place-pin current', html: '+', iconSize: [34, 34], iconAnchor: [17, 17] }), draggable: true, title: 'Suggested place pin' }).addTo(this.markers);
        marker.on('dragend', () => { const pos = marker.getLatLng().wrap(); this.emit('pinDropped', { latitude: Number(pos.lat.toFixed(6)), longitude: Number(pos.lng.toFixed(6)) }); });
        if (!this.centered) { this.map.setView([pin.latitude, pin.longitude], 15); this.centered = true; }
      }
      return;
    }
    (this.props.places || []).forEach((place, index) => {
      const selected = place.id === this.props.selectedId;
      const marker = L.marker([place.latitude, place.longitude], { icon: L.divIcon({ className: 'place-pin' + (selected ? ' current' : ''), html: String(index + 1), iconSize: [32, 32], iconAnchor: [16, 16] }), title: place.name, keyboard: true, autoPanOnFocus: false }).addTo(this.markers);
      marker.on('click', () => this.emit('placeSelected', place.id));
      if (selected && this.lastSelected !== place.id) { this.lastSelected = place.id; this.map.panTo([place.latitude, place.longitude], { animate: false }); }
    });
    if (!this.centered && this.props.places?.length === 1) { const p = this.props.places[0]; this.map.setView([p.latitude, p.longitude], 15); this.centered = true; }
  }
  onUnmount() { this.resize?.disconnect(); this.map?.off(); this.map?.remove(); this.map = null; }
}
