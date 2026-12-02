import { useState } from 'react'
import { Accessibility, Menu } from 'lucide-react'
import { ThemeToggle } from '../accessibility/ThemeToggle'
import { AccessibilityDialog } from '../accessibility/AccessibilityDialog'
import { Button } from '../ui/Button'
import { SignOutButton } from '../../features/auth/SignOutButton'
export function AdminHeader({ onMenu, navigationOpen }: { onMenu: () => void; navigationOpen: boolean }) {
  const [accessibilityOpen, setAccessibilityOpen] = useState(false)
  return <><header className="admin-header"><button className="icon-button" aria-label="Buka atau tutup navigasi admin" aria-expanded={navigationOpen} aria-controls="admin-sidebar" onClick={onMenu}><Menu aria-hidden="true"/></button><span>Ruang administrasi</span><div className="admin-header-actions"><ThemeToggle/><Button variant="secondary" size="icon" aria-label="Pengaturan aksesibilitas" onClick={() => setAccessibilityOpen(true)}><Accessibility size={20} aria-hidden="true"/></Button><SignOutButton/></div></header><AccessibilityDialog open={accessibilityOpen} onClose={() => setAccessibilityOpen(false)}/></>
}
