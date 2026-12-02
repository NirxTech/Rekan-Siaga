import { useEffect } from 'react'
import { useRouteError } from 'react-router-dom'
import { ErrorState } from '../../components/shared/PageElements'

function errorDetail(error: unknown): string {
  if (error instanceof Error) return `${error.name}: ${error.message}`
  if (typeof error === 'string') return error
  return 'Detail error tidak tersedia.'
}

export function AdminSentinelRouteError() {
  const error = useRouteError()
  useEffect(() => {
    if (import.meta.env.DEV) console.error('[admin/sentinel] Route render failed', error)
  }, [error])

  return (
    <section aria-labelledby="sentinel-route-error-title">
      <h1 id="sentinel-route-error-title">Evidence-to-Action Sentinel</h1>
      <ErrorState
        message="Panel Sentinel tidak dapat dirender. Muat ulang halaman; bila berulang, periksa detail teknis di bawah atau Console browser."
        onRetry={() => window.location.reload()}
      />
      {import.meta.env.DEV && (
        <details>
          <summary>Detail teknis untuk diagnosis lokal</summary>
          <pre style={{ whiteSpace: 'pre-wrap', overflowWrap: 'anywhere' }}>{errorDetail(error)}</pre>
        </details>
      )}
    </section>
  )
}
