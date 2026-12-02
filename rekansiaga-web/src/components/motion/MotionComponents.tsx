import type { ReactNode } from 'react'
import { AnimatePresence, useReducedMotion } from 'motion/react'
import * as m from 'motion/react-m'
import { useAccessibilityStore } from '../../stores/accessibilityStore'

const easing = [0.2, 0.7, 0.2, 1] as const
const timing = {
  micro: { duration: 0.16, ease: easing },
  panel: { duration: 0.24, ease: easing },
  page: { duration: 0.32, ease: easing },
}

function useMotionReduced() {
  const systemReduced = useReducedMotion()
  const siteReduced = useAccessibilityStore(state => state.reducedMotion)
  return systemReduced === true || siteReduced
}

export function MotionPage({ routeKey, children }: { routeKey: string; children: ReactNode }) {
  const reduced = useMotionReduced()
  const transition = reduced ? { duration: 0 } : timing.page
  return <div className="rs-motion-page-frame">
    <AnimatePresence initial={false} mode="popLayout">
      <m.div
        key={routeKey}
        className="rs-motion-page"
        initial={reduced ? false : { opacity: 0, y: 5 }}
        animate={{ opacity: 1, y: 0 }}
        exit={reduced ? { opacity: 0 } : { opacity: 0, y: -2 }}
        transition={transition}
      >{children}</m.div>
    </AnimatePresence>
  </div>
}

export function MotionReveal({ children, className = '' }: { children: ReactNode; className?: string }) {
  const reduced = useMotionReduced()
  return <m.div
    className={className}
    initial={reduced ? false : { opacity: 0, y: 6 }}
    animate={{ opacity: 1, y: 0 }}
    transition={reduced ? { duration: 0 } : timing.panel}
  >{children}</m.div>
}

export function MotionState({ state, children }: { state: string; children: ReactNode }) {
  const reduced = useMotionReduced()
  const transition = reduced ? { duration: 0 } : timing.micro
  return <AnimatePresence initial={false} mode="wait">
    <m.div
      key={state}
      className="rs-motion-state"
      initial={reduced ? false : { opacity: 0 }}
      animate={{ opacity: 1 }}
      exit={{ opacity: 0 }}
      transition={transition}
    >{children}</m.div>
  </AnimatePresence>
}

export function MotionCollapse({ open, children, className = '' }: { open: boolean; children: ReactNode; className?: string }) {
  const reduced = useMotionReduced()
  return <m.div
    className={`rs-motion-collapse ${className}`.trim()}
    initial={false}
    animate={open ? { height: 'auto', opacity: 1 } : { height: 0, opacity: 0 }}
    transition={reduced ? { duration: 0 } : timing.panel}
    aria-hidden={!open}
    inert={!open}
  >{children}</m.div>
}

export function MotionList({ children, className = '' }: { children: ReactNode; className?: string }) {
  return <div className={className}><AnimatePresence initial={false}>{children}</AnimatePresence></div>
}

export function MotionListItem({ itemKey, children, className = '' }: { itemKey: string; children: ReactNode; className?: string }) {
  const reduced = useMotionReduced()
  return <m.div
    key={itemKey}
    className={className}
    initial={reduced ? false : { opacity: 0, y: 4 }}
    animate={{ opacity: 1, y: 0 }}
    exit={reduced ? { opacity: 0 } : { opacity: 0, y: -3 }}
    transition={reduced ? { duration: 0 } : timing.micro}
  >{children}</m.div>
}

export function MotionModalContent({ open, children, className = '' }: { open: boolean; children: ReactNode; className?: string }) {
  const reduced = useMotionReduced()
  return <m.div
    className={className}
    initial={false}
    animate={open ? { opacity: 1, y: 0 } : { opacity: 0, y: 3 }}
    transition={reduced ? { duration: 0 } : timing.panel}
  >{children}</m.div>
}
