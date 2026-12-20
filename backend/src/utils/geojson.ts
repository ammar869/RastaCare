export interface GeoJsonPoint {
  type: 'Point';
  coordinates: [number, number];
}

export interface GeoJsonFeature<P = Record<string, unknown>> {
  type: 'Feature';
  id?: string;
  geometry: GeoJsonPoint;
  properties: P;
}

export interface GeoJsonFeatureCollection<P = Record<string, unknown>> {
  type: 'FeatureCollection';
  features: Array<GeoJsonFeature<P>>;
}

export function buildPointFeature<P>(
  lng: number,
  lat: number,
  properties: P,
  id?: string
): GeoJsonFeature<P> {
  return {
    type: 'Feature',
    ...(id !== undefined ? { id } : {}),
    geometry: {
      type: 'Point',
      coordinates: [lng, lat],
    },
    properties,
  };
}

export function buildFeatureCollection<P>(
  features: Array<GeoJsonFeature<P>>
): GeoJsonFeatureCollection<P> {
  return {
    type: 'FeatureCollection',
    features,
  };
}
