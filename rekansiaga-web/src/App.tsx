import { RouterProvider } from 'react-router-dom'
import { LazyMotion, MotionConfig, domAnimation } from 'motion/react'
import { AppProviders } from './app/providers/AppProviders'
import { router } from './app/router/router'
import { useAccessibilityStore } from './stores/accessibilityStore'
export default function App() {
  const reducedMotion = useAccessibilityStore(state => state.reducedMotion)
  return <MotionConfig reducedMotion={reducedMotion ? 'always' : 'user'}>
    <LazyMotion features={domAnimation}>
      <AppProviders><RouterProvider router={router}/></AppProviders>
    </LazyMotion>
  </MotionConfig>
}
