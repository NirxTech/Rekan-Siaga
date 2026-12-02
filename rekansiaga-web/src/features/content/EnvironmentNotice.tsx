import { usePublicConfig } from './usePublicConfig'
import { Alert } from '../../components/ui/Alert'
export function EnvironmentNotice() {
  const config = usePublicConfig()
  const notice = config.data?.public_notice?.trim()
  if (!notice) return null
  return <Alert tone="primary"><p>{notice}</p></Alert>
}
