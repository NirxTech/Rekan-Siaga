import { useSyncExternalStore } from 'react'
import { Moon, Sun } from 'lucide-react'
import { useAccessibilityStore } from '../../stores/accessibilityStore'
import { Button } from '../ui/Button'

function subscribe(callback: () => void) {
  const query = window.matchMedia('(prefers-color-scheme: dark)')
  query.addEventListener('change', callback)
  return () => query.removeEventListener('change', callback)
}
const prefersDark = () => window.matchMedia('(prefers-color-scheme: dark)').matches

export function ThemeToggle() {
  const theme = useAccessibilityStore(state => state.theme)
  const update = useAccessibilityStore(state => state.update)
  const systemDark = useSyncExternalStore(subscribe, prefersDark, () => false)
  const dark = theme === 'dark' || (theme !== 'light' && systemDark)
  return <Button variant="secondary" size="icon" aria-label={dark ? 'Gunakan tema terang' : 'Gunakan tema gelap'} aria-pressed={dark} onClick={() => update({ theme: dark ? 'light' : 'dark' })}>{dark ? <Sun size={20} aria-hidden="true"/> : <Moon size={20} aria-hidden="true"/>}</Button>
}
