// Point-in-polygon utilities for region assignment

export interface Point {
  lat: number;
  lng: number;
}

export interface Polygon {
  coordinates: Point[];
}

/**
 * Check if a point is inside a polygon using ray casting algorithm
 */
export function isPointInPolygon(point: Point, polygon: Polygon): boolean {
  const { lat, lng } = point;
  const { coordinates } = polygon;

  let inside = false;
  for (let i = 0, j = coordinates.length - 1; i < coordinates.length; j = i++) {
    const { lat: latI, lng: lngI } = coordinates[i]!;
    const { lat: latJ, lng: lngJ } = coordinates[j]!;

    if (
      latI > lat !== latJ > lat &&
      lng < ((lngJ - lngI) * (lat - latI)) / (latJ - latI) + lngI
    ) {
      inside = !inside;
    }
  }

  return inside;
}

/**
 * Calculate distance between two points in meters
 */
export function calculateDistance(point1: Point, point2: Point): number {
  const R = 6371e3; // Earth's radius in meters
  const φ1 = (point1.lat * Math.PI) / 180;
  const φ2 = (point2.lat * Math.PI) / 180;
  const Δφ = ((point2.lat - point1.lat) * Math.PI) / 180;
  const Δλ = ((point2.lng - point1.lng) * Math.PI) / 180;

  const a =
    Math.sin(Δφ / 2) * Math.sin(Δφ / 2) +
    Math.cos(φ1) * Math.cos(φ2) * Math.sin(Δλ / 2) * Math.sin(Δλ / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

  return R * c;
}

/**
 * Find the closest business within a radius
 */
export function findNearbyBusinesses(
  point: Point,
  businesses: Array<{ id: string; lat: number; lng: number }>,
  radiusMeters: number = 150
): Array<{ id: string; distance: number }> {
  return businesses
    .map((business) => ({
      id: business.id,
      distance: calculateDistance(point, {
        lat: business.lat,
        lng: business.lng,
      }),
    }))
    .filter(({ distance }) => distance <= radiusMeters)
    .sort((a, b) => a.distance - b.distance);
}
