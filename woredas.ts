/**
 * woredas.ts — Static list of all 21 woredas (districts) in Jimma Zone, Ethiopia.
 *
 * Coordinates are approximate centroids for each woreda.
 * Elevation is in metres above sea level.
 *
 * coffeeZone = true  → coffee is a primary crop (used for coffee-specific advisories)
 * cornZone   = true  → maize/corn is a primary crop (used for corn-specific advisories)
 *
 * Note: a woreda can be both a coffeeZone and a cornZone — many grow both.
 * mainCrops lists crops in order of importance for that woreda.
 *
 * To add a new woreda, append an entry to this array.
 * The WeatherPage and Advisory tab will automatically pick it up.
 */

import type { Woreda } from "@/types/weather";

export const JIMMA_WOREDAS: Woreda[] = [
  // ── Urban centers ──────────────────────────────────────────────────────
  {
    name: "Jimma Town",
    lat: 7.6715, lon: 36.8344, elevation: 1780,
    coffeeZone: false, cornZone: false,
    mainCrops: ["Urban Center", "Market Hub"],
  },
  {
    name: "Agaro Town",
    lat: 7.85, lon: 36.59, elevation: 1800,
    coffeeZone: false, cornZone: false,
    mainCrops: ["Urban Center", "Coffee Trade"],
  },

  // ── Primary corn zones (maize is #1 crop) ──────────────────────────────
  {
    name: "Kersa Woreda",
    lat: 7.58, lon: 36.88, elevation: 1720,
    coffeeZone: false, cornZone: true,
    mainCrops: ["Maize", "Teff", "Wheat", "Barley"],
  },
  {
    name: "Tiro Afeta",
    lat: 7.62, lon: 36.93, elevation: 1680,
    coffeeZone: false, cornZone: true,
    mainCrops: ["Maize", "Teff", "Sorghum"],
  },
  {
    name: "Omo Nada",
    lat: 7.7, lon: 36.98, elevation: 1730,
    coffeeZone: false, cornZone: true,
    mainCrops: ["Maize", "Sorghum", "Teff"],
  },
  {
    name: "Sokoru Woreda",
    lat: 7.75, lon: 37.05, elevation: 1650,
    coffeeZone: false, cornZone: true,
    mainCrops: ["Maize", "Sorghum", "Teff"],
  },
  {
    name: "Chora Boter",
    lat: 7.45, lon: 36.8, elevation: 1700,
    coffeeZone: false, cornZone: true,
    mainCrops: ["Maize", "Teff", "Sorghum"],
  },
  {
    name: "Manna Woreda",
    lat: 7.78, lon: 36.92, elevation: 1710,
    coffeeZone: false, cornZone: true,
    mainCrops: ["Maize", "Sorghum", "Teff"],
  },
  {
    name: "Jimma Geneti",
    lat: 7.65, lon: 37.1, elevation: 1690,
    coffeeZone: false, cornZone: true,
    mainCrops: ["Maize", "Teff", "Wheat"],
  },

  // ── Mixed zones (corn + coffee both significant) ───────────────────────
  {
    name: "Mana Woreda",
    lat: 7.65, lon: 36.85, elevation: 1850,
    coffeeZone: true, cornZone: true,
    mainCrops: ["Maize", "Coffee", "Sorghum"],
  },
  {
    name: "Gomma Woreda",
    lat: 7.72, lon: 36.78, elevation: 1950,
    coffeeZone: true, cornZone: true,
    mainCrops: ["Maize", "Coffee", "Enset"],
  },
  {
    name: "Seka Chekorsa",
    lat: 7.58, lon: 36.75, elevation: 1820,
    coffeeZone: true, cornZone: true,
    mainCrops: ["Maize", "Coffee", "Enset"],
  },
  {
    name: "Setema Woreda",
    lat: 7.8, lon: 36.6, elevation: 1880,
    coffeeZone: true, cornZone: true,
    mainCrops: ["Maize", "Sorghum", "Coffee"],
  },
  {
    name: "Shebe Sombo",
    lat: 7.85, lon: 36.7, elevation: 1920,
    coffeeZone: true, cornZone: true,
    mainCrops: ["Maize", "Coffee", "Enset"],
  },
  {
    name: "Dedo Woreda",
    lat: 7.5, lon: 36.65, elevation: 1800,
    coffeeZone: true, cornZone: true,
    mainCrops: ["Maize", "Coffee", "Enset"],
  },
  {
    name: "Limu Seka",
    lat: 7.82, lon: 36.45, elevation: 1760,
    coffeeZone: true, cornZone: true,
    mainCrops: ["Maize", "Coffee", "Enset"],
  },
  {
    name: "Nono Benja",
    lat: 7.6, lon: 36.4, elevation: 1850,
    coffeeZone: true, cornZone: true,
    mainCrops: ["Maize", "Coffee", "Enset"],
  },

  // ── Primary coffee zones (coffee dominant, corn secondary) ─────────────
  {
    name: "Gera Woreda",
    lat: 7.55, lon: 36.7, elevation: 2100,
    coffeeZone: true, cornZone: false,
    mainCrops: ["Coffee", "Wheat", "Barley"],
  },
  {
    name: "Limmu Kosa",
    lat: 7.68, lon: 36.5, elevation: 1750,
    coffeeZone: true, cornZone: false,
    mainCrops: ["Coffee", "Maize", "Teff"],
  },
  {
    name: "Sigmo Woreda",
    lat: 7.9, lon: 36.55, elevation: 2050,
    coffeeZone: true, cornZone: false,
    mainCrops: ["Coffee", "Wheat", "Barley"],
  },
  {
    name: "Guma Woreda",
    lat: 7.95, lon: 36.65, elevation: 2000,
    coffeeZone: true, cornZone: false,
    mainCrops: ["Coffee", "Wheat", "Barley"],
  },
];
