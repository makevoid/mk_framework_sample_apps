import MkFrame from 'mkframe';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';
import template from '../templates/place-map.pug';
const pinLabel = (place, index, selected) => 'Pin ' + (index + 1) + ': ' + place.name + (selected ? ' (selected)' : '');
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
    L.control.scale({ imperial: false, maxWidth: 110 }).addTo(this.map);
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
    if (this.props.editing) {
      this.markers.clearLayers(); this.signature = null;
      const pin = this.props.pin;
      if (pin && Number.isFinite(pin.latitude) && Number.isFinite(pin.longitude)) {
        // The coordinate fields are the keyboard route for moving this pin, so it stays out of the tab order.
        const marker = L.marker([pin.latitude, pin.longitude], { icon: L.divIcon({ className: 'place-pin current', html: '<span aria-hidden="true">+</span>', iconSize: [36, 36], iconAnchor: [18, 18] }), draggable: true, keyboard: false, title: 'Suggested place pin' }).addTo(this.markers);
        marker.on('dragend', () => { const pos = marker.getLatLng().wrap(); this.emit('pinDropped', { latitude: Number(pos.lat.toFixed(6)), longitude: Number(pos.lng.toFixed(6)) }); });
        if (!this.centered) { this.map.setView([pin.latitude, pin.longitude], 15); this.centered = true; }
      }
      return;
    }
    const places = this.props.places || [];
    const signature = places.map(p => p.id + '@' + p.latitude + ',' + p.longitude).join('|');
    if (signature === this.signature) {
      // Same pins: update selection in place so a focused marker keeps keyboard focus.
      places.forEach((place, index) => {
        const selected = place.id === this.props.selectedId, el = this.byId.get(place.id)?.getElement();
        if (!el) return;
        el.classList.toggle('current', selected); el.setAttribute('aria-label', pinLabel(place, index, selected));
        this.byId.get(place.id).setZIndexOffset(selected ? 1000 : 0);
      });
    } else {
      const hadFocus = this.root.contains(document.activeElement) && document.activeElement.classList.contains('place-pin');
      this.markers.clearLayers(); this.byId = new Map(); this.signature = signature;
      places.forEach((place, index) => {
        const selected = place.id === this.props.selectedId;
        const marker = L.marker([place.latitude, place.longitude], { icon: L.divIcon({ className: 'place-pin' + (selected ? ' current' : ''), html: '<span aria-hidden="true">' + (index + 1) + '</span>', iconSize: [34, 34], iconAnchor: [17, 17] }), keyboard: true, autoPanOnFocus: false, zIndexOffset: selected ? 1000 : 0 }).addTo(this.markers);
        marker.bindTooltip(place.name.replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c])), { direction: 'top', offset: [0, -18], className: 'pin-tip' });
        marker.on('click', () => this.emit('placeSelected', place.id));
        const el = marker.getElement();
        el.setAttribute('aria-label', pinLabel(place, index, selected));
        el.addEventListener('keydown', event => { if (event.key === ' ') { event.preventDefault(); this.emit('placeSelected', place.id); } });
        this.byId.set(place.id, marker);
      });
      if (hadFocus) this.byId.get(this.props.selectedId)?.getElement()?.focus({ preventScroll: true });
    }
    const chosen = places.find(p => p.id === this.props.selectedId);
    if (chosen && this.lastSelected !== chosen.id) { this.lastSelected = chosen.id; this.map.panTo([chosen.latitude, chosen.longitude], { animate: false }); }
    if (!this.centered && places.length === 1) { const p = places[0]; this.map.setView([p.latitude, p.longitude], 15); this.centered = true; }
  }
  onUnmount() { this.resize?.disconnect(); this.map?.off(); this.map?.remove(); this.map = null; }
}
