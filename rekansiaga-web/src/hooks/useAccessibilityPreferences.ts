import { useEffect } from 'react'
import { useAccessibilityStore } from '../stores/accessibilityStore'

export function useAccessibilityPreferences() {
  const { textSize, highContrast, reducedMotion, theme } = useAccessibilityStore()

  useEffect(() => {
    document.documentElement.dataset.textSize = textSize
    document.documentElement.dataset.contrast = String(highContrast)
    document.documentElement.dataset.reducedMotion = String(reducedMotion)
  }, [textSize, highContrast, reducedMotion])
  useEffect(() => {
    const preference = window.matchMedia('(prefers-color-scheme: dark)')
    const apply = () => {
      const dark = theme === 'dark' || (theme !== 'light' && preference.matches)
      document.documentElement.dataset.theme = dark ? 'dark' : 'light'
      document.querySelector('meta[name="theme-color"]')?.setAttribute('content', dark ? '#101d24' : '#0f6674')
    }
    apply()
    preference.addEventListener('change', apply)
    return () => preference.removeEventListener('change', apply)
  }, [theme])
}
