import { useEffect, useRef, useState } from 'react'
import { Outlet, useLocation } from 'react-router-dom'
import { PublicHeader } from './PublicHeader'
import { PublicFooter } from './PublicFooter'
import { AccessibilityDialog } from '../accessibility/AccessibilityDialog'
import { EnvironmentNotice } from '../../features/content/EnvironmentNotice'
import { LocationAlertCenter } from '../../features/notifications/LocationAlertCenter'
import { ConnectionNotice } from '../shared/ConnectionNotice'
import { MotionPage } from '../motion/MotionComponents'
export function PublicLayout() {
  const [accessibilityOpen, setAccessibilityOpen] = useState(false)
  const { pathname } = useLocation()
  const previousPath = useRef(pathname)
  const main = useRef<HTMLElement>(null)
  useEffect(() => {
    if (previousPath.current !== pathname) {
      previousPath.current = pathname
      main.current?.focus({ preventScroll: true })
      window.scrollTo(0, 0)
    }
  }, [pathname])
  return (
    <div className="public-shell">
      <a className="skip-link" href="#main-content">Lewati ke konten</a>
      <PublicHeader onAccessibility={() => setAccessibilityOpen(true)}/>
      <LocationAlertCenter/>
      <main ref={main} id="main-content" tabIndex={-1} className="container main-content"><ConnectionNotice/><EnvironmentNotice/><MotionPage routeKey={pathname}><Outlet/></MotionPage></main>
      <PublicFooter/>
      <AccessibilityDialog open={accessibilityOpen} onClose={() => setAccessibilityOpen(false)}/>
    </div>
  )
}
