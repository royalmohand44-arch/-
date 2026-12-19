import { Coordinates, Qibla } from "adhan";

const KAABA_LAT = 21.422487;
const KAABA_LNG = 39.826206;

function toRad(deg: number) {
  return (deg * Math.PI) / 180;
}

export const QiblaService = {
  getBearing(lat: number, lng: number): number {
    return Qibla(new Coordinates(lat, lng));
  },

  /** Great-circle Haversine distance to the Kaaba in kilometers */
  getDistanceKm(lat: number, lng: number): number {
    const R = 6371;
    const dLat = toRad(KAABA_LAT - lat);
    const dLng = toRad(KAABA_LNG - lng);
    const a =
      Math.sin(dLat / 2) ** 2 +
      Math.cos(toRad(lat)) * Math.cos(toRad(KAABA_LAT)) * Math.sin(dLng / 2) ** 2;
    return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  },

  getCompassDirectionAr(angle: number): string {
    const dirs = [
      "الشمال",
      "الشمال الشرقي",
      "الشرق",
      "الجنوب الشرقي",
      "الجنوب",
      "الجنوب الغربي",
      "الغرب",
      "الشمال الغربي",
    ];
    return dirs[Math.round(((angle % 360) + 360) % 360 / 45) % 8];
  },
};
