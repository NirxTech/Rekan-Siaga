import flood from '../../assets/disaster-icons/rs-flood.svg?raw'
import earthquake from '../../assets/disaster-icons/rs-earthquake.svg?raw'
import tsunami from '../../assets/disaster-icons/rs-tsunami.svg?raw'
import debrisFlow from '../../assets/disaster-icons/rs-debris-flow.svg?raw'
import landslide from '../../assets/disaster-icons/rs-landslide.svg?raw'
import volcano from '../../assets/disaster-icons/rs-volcano.svg?raw'
import fire from '../../assets/disaster-icons/Flame.svg?raw'
import tornado from '../../assets/disaster-icons/Tornado.svg?raw'
import unknown from '../../assets/disaster-icons/TriangleAlert.svg?raw'
import relief from '../../assets/disaster-icons/Building2.svg?raw'

const iconSources = {
  flood,
  earthquake,
  tsunami,
  debrisFlow,
  landslide,
  volcano,
  fire,
  tornado,
  unknown,
  relief,
} as const

export type DisasterIconName = keyof typeof iconSources

const iconPaths = Object.fromEntries(Object.entries(iconSources).map(([name, source]) => {
  const match = source.match(/^<svg\b[^>]*>([\s\S]*)<\/svg>\s*$/)
  if (!match || /<(?:script|image|foreignObject|filter|style)\b|\bon[a-z]+\s*=|\b(?:href|src)\s*=/i.test(match[1])) {
    throw new Error(`Unsafe local disaster icon asset: ${name}`)
  }
  const tags = [...match[1].matchAll(/<\/?([a-z][a-z0-9]*)\b/gi)].map((match) => match[1].toLowerCase())
  if (tags.some(tag => !['path', 'circle', 'line', 'polyline', 'rect', 'ellipse', 'polygon'].includes(tag))) {
    throw new Error(`Unexpected SVG element in local disaster icon asset: ${name}`)
  }
  return [name, match[1]]
})) as Record<DisasterIconName, string>

export const disasterIconMarkup = (name: DisasterIconName, size: number) =>
  `<svg xmlns="http://www.w3.org/2000/svg" class="rs-disaster-symbol" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false">${iconPaths[name]}</svg>`

export type DisasterCategory = {
  label: string
  icon: DisasterIconName
  colorToken: `--map-${string}`
}

const categories = {
  earthquake: { label: 'Gempa bumi', icon: 'earthquake', colorToken: '--map-earthquake' },
  tsunami: { label: 'Tsunami', icon: 'tsunami', colorToken: '--map-other' },
  flood: { label: 'Banjir', icon: 'flood', colorToken: '--map-flood' },
  debrisFlow: { label: 'Galodo / banjir bandang', icon: 'debrisFlow', colorToken: '--map-other' },
  landslide: { label: 'Tanah longsor', icon: 'landslide', colorToken: '--map-landslide' },
  volcano: { label: 'Gunung api / erupsi', icon: 'volcano', colorToken: '--map-volcano' },
  fire: { label: 'Kebakaran / karhutla', icon: 'fire', colorToken: '--map-fire' },
  tornado: { label: 'Angin puting beliung', icon: 'tornado', colorToken: '--map-other' },
  unknown: { label: 'Lainnya / belum diklasifikasi', icon: 'unknown', colorToken: '--map-other' },
  relief: { label: 'Lokasi bantuan', icon: 'relief', colorToken: '--map-help' },
} as const satisfies Record<string, DisasterCategory>

export const disasterLegend = Object.values(categories)

function normalizeKind(value: string) {
  return value.toLocaleLowerCase('id').normalize('NFKD').replace(/[\u0300-\u036f]/g, '').replace(/[-_]+/g, ' ').replace(/\s+/g, ' ').trim()
}

/** Presentation mapping only. Unknown and lahar labels keep a neutral fallback. */
export function disasterCategoryFor(value: string): DisasterCategory {
  const kind = normalizeKind(value)
  if (kind.includes('lokasi bantuan') || kind.includes('posko') || kind.includes('tempat evakuasi')) return categories.relief
  if (kind.includes('tsunami')) return categories.tsunami
  if (kind.includes('lahar')) return categories.unknown
  if (kind.includes('galodo') || kind.includes('banjir bandang') || kind.includes('debris flow')) return categories.debrisFlow
  if (kind.includes('longsor') || kind.includes('landslide')) return categories.landslide
  if (kind.includes('gempa') || kind.includes('earthquake')) return categories.earthquake
  if (kind.includes('gunung api') || kind.includes('gunungapi') || kind.includes('gunung berapi') || kind.includes('erupsi') || kind.includes('vulkanik') || kind.includes('volcanic')) return categories.volcano
  if (kind.includes('banjir') || kind.includes('flood')) return categories.flood
  if (kind.includes('kebakaran') || kind.includes('karhutla') || kind.includes('wildfire')) return categories.fire
  if (kind.includes('puting beliung') || kind.includes('tornado') || kind.includes('angin beliung')) return categories.tornado
  return categories.unknown
}

