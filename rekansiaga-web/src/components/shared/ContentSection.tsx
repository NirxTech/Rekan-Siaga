import type { ReactNode } from 'react'
import type { PublicContentState } from '../../types/publicContent'
import { EmptyState } from '../ui/EmptyState'
import { LoadingState } from '../ui/LoadingState'
import { ErrorState } from '../ui/ErrorState'
import { MotionState } from '../motion/MotionComponents'
export function ContentSection({ state = 'unavailable', empty, children, hasData = false, error = 'Informasi tidak dapat dimuat.', onRetry }: { state?: PublicContentState; empty: string; children?: ReactNode; hasData?: boolean; error?: string; onRetry?: () => void }) {
  if (state === 'loading') return <MotionState state="loading"><LoadingState/></MotionState>
  if (state === 'error') return <MotionState state="error"><ErrorState message={error} onRetry={onRetry}/></MotionState>
  if (state === 'unavailable' || !hasData) return <MotionState state="empty"><EmptyState title={empty} description={state === 'ready' ? 'Permintaan berhasil; tidak ada data publik yang cocok untuk ditampilkan.' : 'Sumber data belum terintegrasi. Tidak ada informasi aktual yang ditampilkan.'}/></MotionState>
  return <MotionState state="ready">{children}</MotionState>
}
