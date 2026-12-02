import { Link } from 'react-router-dom'
import { usePublicConfig } from '../../features/content/usePublicConfig'
export function Brand({ onNavigate, to = '/', context, className }: { onNavigate?: () => void; to?: string; context?: string; className?: string }) {
  const config = usePublicConfig()
  const name = config.data?.site_name ?? 'RekanSiaga'
  return (
    <Link className={className ? `brand ${className}` : 'brand'} to={to} onClick={onNavigate} aria-label={`${name} - ${context ?? 'Beranda'}`}>
      <img className="brand__logo" src="/brand/logo-RekanSiaga.png" alt="" width={84} height={56} decoding="sync" fetchPriority="high"/>
      <span><span className="brand__name">{name}</span>{context && <small>{context}</small>}</span>
    </Link>
  )
}
