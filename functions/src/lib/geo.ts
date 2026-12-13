// Communes and wilayas, from the app's own file (copied by scripts/copy_geo.mjs).
// « Autre commune » ids are 100000 + the wilaya code, at the wilaya's centre
// (same as the former SQL seed).
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

export interface Place {
  id: number;
  wilaya: number;
  lat: number;
  lng: number;
}

type Raw = {
  wilayas: [number, string, string, number, number][];
  communes: [number, number, string, string, number, number][];
};

let places: Map<number, Place> | null = null;
let wilayaRows: Raw['wilayas'] = [];

function load(): Map<number, Place> {
  if (places) return places;
  const raw = JSON.parse(
    readFileSync(join(__dirname, '../../../data/communes.json'), 'utf8'),
  ) as Raw;
  wilayaRows = raw.wilayas;
  const m = new Map<number, Place>();
  for (const [id, wilaya, , , lat, lng] of raw.communes) m.set(id, { id, wilaya, lat, lng });
  for (const [code, , , lat, lng] of raw.wilayas) {
    m.set(100000 + code, { id: 100000 + code, wilaya: code, lat, lng });
  }
  places = m;
  return m;
}

export const OTHER_BASE = 100000;

export function commune(id: unknown): Place | undefined {
  return typeof id === 'number' ? load().get(id) : undefined;
}

export function allCommunes(): Place[] {
  return [...load().values()];
}

export function wilayas(): { code: number; name_fr: string; name_ar: string; lat: number; lng: number }[] {
  load();
  return wilayaRows.map(([code, name_fr, name_ar, lat, lng]) => ({ code, name_fr, name_ar, lat, lng }));
}

const rad = (d: number) => (d * Math.PI) / 180;

/** Great-circle distance in km (private.km). */
export function km(aLat: number, aLng: number, bLat: number, bLng: number): number {
  return (
    2 * 6371 *
    Math.asin(
      Math.sqrt(
        Math.sin(rad(bLat - aLat) / 2) ** 2 +
          Math.cos(rad(aLat)) * Math.cos(rad(bLat)) * Math.sin(rad(bLng - aLng) / 2) ** 2,
      ),
    )
  );
}

export function kmBetween(a: number, b: number): number | null {
  const pa = commune(a);
  const pb = commune(b);
  return pa && pb ? km(pa.lat, pa.lng, pb.lat, pb.lng) : null;
}
