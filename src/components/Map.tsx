'use client';

import { useEffect, useRef, useState } from 'react';
import maplibregl from 'maplibre-gl';
import 'maplibre-gl/dist/maplibre-gl.css';

interface MapProps {
  center?: [number, number];
  zoom?: number;
  markers?: Array<{
    id: string;
    lat: number;
    lng: number;
    title: string;
    onClick?: () => void;
  }>;
  className?: string;
}

export function Map({
  center = [-97.7431, 30.2672], // Austin, TX
  zoom = 10,
  markers = [],
  className = 'h-96 w-full',
}: MapProps) {
  const mapContainer = useRef<HTMLDivElement>(null);
  const map = useRef<maplibregl.Map | null>(null);
  const [isLoaded, setIsLoaded] = useState(false);

  useEffect(() => {
    if (!mapContainer.current || map.current) return;

    const tileStyleUrl = process.env.NEXT_PUBLIC_TILE_STYLE_URL || {
      version: 8,
      sources: {
        osm: {
          type: 'raster',
          tiles: ['https://tile.openstreetmap.org/{z}/{x}/{y}.png'],
          tileSize: 256,
          attribution: '© OpenStreetMap contributors',
        },
      },
      layers: [
        {
          id: 'osm',
          type: 'raster',
          source: 'osm',
        },
      ],
    };

    map.current = new maplibregl.Map({
      container: mapContainer.current,
      style: tileStyleUrl,
      center,
      zoom,
      attributionControl: true,
    });

    map.current.on('load', () => {
      setIsLoaded(true);
    });

    return () => {
      if (map.current) {
        map.current.remove();
        map.current = null;
      }
    };
  }, [center, zoom]);

  useEffect(() => {
    if (!map.current || !isLoaded) return;

    // Clear existing markers
    const existingMarkers = document.querySelectorAll('.map-marker');
    existingMarkers.forEach((marker) => marker.remove());

    // Add new markers
    markers.forEach(({ lat, lng, title, onClick }) => {
      const markerElement = document.createElement('div');
      markerElement.className = 'map-marker cursor-pointer';
      markerElement.innerHTML = `
        <div class="bg-primary text-primary-foreground rounded-full w-8 h-8 flex items-center justify-center text-sm font-medium shadow-lg">
          ${title.charAt(0).toUpperCase()}
        </div>
      `;

      if (onClick) {
        markerElement.addEventListener('click', onClick);
      }

      new maplibregl.Marker(markerElement)
        .setLngLat([lng, lat])
        .addTo(map.current!);
    });
  }, [markers, isLoaded]);

  return (
    <div className={className}>
      <div ref={mapContainer} className="h-full w-full rounded-lg" />
    </div>
  );
}
