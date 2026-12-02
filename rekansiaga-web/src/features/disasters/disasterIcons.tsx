import { disasterIconMarkup, type DisasterIconName } from './disasterIconData'

export function DisasterSymbol({ icon, size = 24, className }: { icon: DisasterIconName; size?: 16 | 20 | 24 | 28 | 32; className?: string }) {
  const markup = disasterIconMarkup(icon, size)
  return <span className={className} aria-hidden="true" dangerouslySetInnerHTML={{ __html: markup }} />
}
