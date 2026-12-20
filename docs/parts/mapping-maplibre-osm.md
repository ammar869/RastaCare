# Part 2: Mapping — MapLibre & OpenStreetMap

## 1. Responsibilities
The mapping layer provides real-time spatial visualization of road defects, road network segments, and field crew assignments without proprietary vendor lock-in.

Key responsibilities:
- Render OpenStreetMap (OSM) base tiles inside Flutter via `maplibre_gl`.
- Render dynamic GeoJSON layers for defect markers, clusters, heatmaps, and road condition segments.
- Support accurate pin placement for defect reporting and spatial filtering by map viewport.
- Comply with OpenStreetMap tile usage and attribution requirements.

## 2. MapLibre Integration Architecture

```mermaid
flowchart LR
    OSM["OpenStreetMap Vector/Raster Tiles"] --> Style["MapLibre Style JSON"]
    GeoAPI["TypeScript API (/api/v1/map/features)"] -->|GeoJSON FeatureCollection| Source["MapLibre GeoJSON Source"]
    Style --> Renderer["MapLibre Native MapView"]
    Source --> Renderer
    Renderer --> Clusters["Cluster Layer (Circles + Counts)"]
    Renderer --> Pins["Unclustered Defect Pins (By Severity)"]
    Renderer --> Segments["Road Segment LineStrings (By Condition Score)"]
```

## 3. OpenStreetMap Data & Tile Strategy

### 3.1 Tile Sourcing Options
1. **Development / Prototype**:
   - Use an OSM-compatible vector tile style (e.g., OpenFreeMap or Protomaps/PMTiles hosted on object storage) or standard OSM raster tiles strictly for low-traffic development.
   - Avoid hammering `tile.openstreetmap.org` in production (OSM's public tile servers prohibit heavy commercial or mobile app distribution traffic).
2. **Production Recommendation**:
   - Self-host **PMTiles** generated from regional OSM extracts on a CDN/Supabase Storage, or use an OSM-based vector tile provider (e.g., MapTiler / Protomaps) with a custom MapLibre `style.json`.
   - Vector tiles keep bandwidth low on mobile networks and allow crisp zooming and custom road styling.

### 3.2 Attribution & Compliance
- Display visible `© OpenStreetMap contributors` attribution in the bottom corner of every MapLibre map view as required by the ODbL license.

## 4. Map Layers & Visual Encoding

| Layer Name | Geometry Type | Source | Styling Rules |
| :--- | :--- | :--- | :--- |
| `osm-base` | Vector / Raster | OSM Style JSON | Clean muted street map so road defects stand out |
| `road-segments` | `LineString` | Backend GeoJSON | Color-coded by Road Condition Index (Green >= 80, Amber 50–79, Red < 50) |
| `reports-cluster` | `Point` (Clustered) | Backend GeoJSON | Circle radius & color scale by point count (`10+`, `50+`, `100+`) |
| `reports-unclustered` | `Point` | Backend GeoJSON | Distinct icon/color by severity (`Critical` Red, `High` Orange, `Medium` Yellow, `Low` Blue) |
| `work-orders-active` | `Point` | Backend GeoJSON | Wrench/cone badge visible to Field Crews and Dispatchers |

## 5. Performance & Viewport Querying
- **Bounding Box (`bbox`) Fetching**: On `onCameraIdle`, Flutter reads the visible `LatLngBounds` (`minLng,minLat,maxLng,maxLat`) and zoom level, debounced by 300 ms, and queries `GET /api/v1/map/reports?bbox=...&zoom=...`.
- **Clustering**:
  - Zoom `< 13`: Backend returns pre-aggregated grid/cluster counts or lightweight points.
  - Zoom `>= 13`: MapLibre client-side GeoJSON clustering (`cluster: true`, `clusterRadius: 50`) handles smooth pin expansion on tap.
- **Road Snapping**: When a user drops a pin, the backend (or OSM Nominatim / Overpass / local OSM road table in PostGIS) snaps the coordinate to the nearest road centerline (`ST_ClosestPoint`) within 30 meters and attaches the road name and segment ID.

## 6. Offline Map Considerations (Phase 3+)
- MapLibre natively supports downloading `OfflineRegion` bounding boxes for field crews operating in rural or underground zones.
- Crew devices can pre-cache a municipal district (zoom levels 10–16) while on Wi-Fi.
