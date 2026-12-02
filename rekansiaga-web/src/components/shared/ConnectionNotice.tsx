import { useSyncExternalStore } from 'react'
import { WifiOff } from 'lucide-react'
import { Alert } from '../ui/Alert'

function subscribe(callback: () => void) {
  window.addEventListener('online', callback)
  window.addEventListener('offline', callback)
  return () => {
    window.removeEventListener('online', callback)
    window.removeEventListener('offline', callback)
  }
}
export function ConnectionNotice() {
  const online = useSyncExternalStore(subscribe, () => navigator.onLine, () => true)
  if (online) return null
  return <Alert tone="warning" heading="Koneksi terputus" icon={<WifiOff size={20}/>}><p>Pembaruan dan hasil pengiriman belum dapat dipastikan. Periksa status sebelum mencoba mengirim ulang. Kegagalan data tidak menyatakan wilayah aman.</p></Alert>
}
