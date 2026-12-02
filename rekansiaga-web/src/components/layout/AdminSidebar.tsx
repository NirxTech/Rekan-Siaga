import { NavLink, Link } from 'react-router-dom'
import { LayoutDashboard, ClipboardList, TriangleAlert, Newspaper, BookOpen, Phone, Users, Bell, Database, Settings, Siren, ArrowUpRight, MapPinned, ShieldCheck, RadioTower, type LucideIcon } from 'lucide-react'
import { useStaffAccess } from '../../features/auth/StaffAccessContext'
import { canAccessAdminPath } from '../../features/auth/permissions'
import { adminNavigation } from '../../app/router/navigation'
import { sosAdminEnabled } from '../../features/emergency/sosRelay'
import { Brand } from './Brand'
const icons = {
  '/admin': LayoutDashboard,
  '/admin/laporan': ClipboardList,
  '/admin/kejadian': TriangleAlert,
  '/admin/artikel': Newspaper,
  '/admin/sos': Siren,
  '/admin/panduan': BookOpen,
  '/admin/kontak-darurat': Phone,
  '/admin/lokasi-bantuan': MapPinned,
  '/admin/audit': ShieldCheck,
  '/admin/staf': Users,
  '/admin/notifikasi': Bell,
  '/admin/sumber-data': Database,
  '/admin/sentinel': RadioTower,
  '/admin/pengaturan': Settings,
} satisfies Record<(typeof adminNavigation)[number]['to'], LucideIcon>
export function AdminSidebar({ onNavigate }: { onNavigate: () => void }) {
  const access = useStaffAccess()
  return <aside id="admin-sidebar" className="admin-sidebar"><Brand to="/admin" className="admin-brand" context="Ruang administrasi" onNavigate={onNavigate}/><p className="eyebrow">MENU UTAMA</p><nav aria-label="Navigasi administrasi">{adminNavigation.map(item => { const Icon = icons[item.to]; if (!access || !canAccessAdminPath(access.roles, item.to) || (item.to === '/admin/sos' && !sosAdminEnabled)) return null; return <NavLink key={item.to} to={item.to} end={item.to === '/admin'} onClick={onNavigate}><Icon size={18} aria-hidden="true"/>{item.label}</NavLink> })}</nav><div className="admin-sidebar-footer"><Link to="/" onClick={onNavigate}>Buka situs publik <ArrowUpRight size={16} aria-hidden="true"/></Link><p className="muted">Informasi tepercaya.<br/>Kesiapsiagaan bersama.</p></div></aside>
}
