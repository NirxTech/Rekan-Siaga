import { useEffect, useRef, useState } from 'react'

export type BrowserLocationResult =
  | { status: 'granted'; latitude: number; longitude: number; accuracyMeters: number | null }
  | { status: 'denied' | 'unavailable' }

export function requestBrowserLocation(geolocation: Geolocation | null | undefined, timeoutMs = 10_000): Promise<BrowserLocationResult> {
  if (!geolocation) return Promise.resolve({ status: 'unavailable' })
  return new Promise(resolve => geolocation.getCurrentPosition(
    position => resolve({
      status: 'granted',
      latitude: position.coords.latitude,
      longitude: position.coords.longitude,
      accuracyMeters: Number.isFinite(position.coords.accuracy) ? position.coords.accuracy : null,
    }),
    error => resolve({ status: error.code === error.PERMISSION_DENIED ? 'denied' : 'unavailable' }),
    { enableHighAccuracy: false, timeout: timeoutMs, maximumAge: 0 },
  ))
}

export function useDeviceLocation() {
  const [busy, setBusy] = useState(false)
  const [message, setMessage] = useState('Lokasi perangkat belum diakses.')
  const requestId = useRef(0)
  useEffect(() => () => { requestId.current += 1 }, [])
  function request(onSuccess: (coordinates: string, accuracyMeters: number | null) => void) {
    const current = ++requestId.current
    setBusy(true); setMessage('Meminta izin lokasi melalui browser...')
    void requestBrowserLocation(navigator.geolocation).then(result => {
      if (current !== requestId.current) return
      setBusy(false)
      if (result.status === 'denied') { setMessage('Izin lokasi ditolak. Pilih wilayah secara manual.'); return }
      if (result.status !== 'granted') { setMessage('Lokasi tidak tersedia. Pilih wilayah secara manual.'); return }
      setMessage(`Lokasi perangkat diperoleh (akurasi ±${result.accuracyMeters == null ? 'tidak diketahui' : Math.round(result.accuracyMeters)} m).`)
      onSuccess(`${result.latitude.toFixed(6)}, ${result.longitude.toFixed(6)}`, result.accuracyMeters)
    })
  }
  return { busy, message, request }
}
