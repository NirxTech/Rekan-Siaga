export const publicNavigation = [
  { to: '/', label: 'Beranda' }, { to: '/informasi', label: 'Informasi' },
  { to: '/pemantauan', label: 'Pemantauan' }, { to: '/peta', label: 'Peta' },
  { to: '/laporan', label: 'Laporan' }, { to: '/donasi', label: 'Donasi' }, { to: '/panduan', label: 'Panduan Siaga' },
]
export const adminNavigation = [
  { to: '/admin', label: 'Dashboard' }, { to: '/admin/laporan', label: 'Laporan masyarakat' },
  { to: '/admin/kejadian', label: 'Kejadian bencana' }, { to: '/admin/artikel', label: 'Artikel' },
  { to: '/admin/sos', label: 'Pusat SOS' },
  { to: '/admin/panduan', label: 'Panduan mitigasi' }, { to: '/admin/kontak-darurat', label: 'Kontak darurat' },
  { to: '/admin/lokasi-bantuan', label: 'Lokasi bantuan' }, { to: '/admin/audit', label: 'Audit tindakan' },
  { to: '/admin/staf', label: 'Manajemen staf' }, { to: '/admin/notifikasi', label: 'Notifikasi' },
  { to: '/admin/sumber-data', label: 'Sumber data' }, { to: '/admin/sentinel', label: 'Command Center' }, { to: '/admin/pengaturan', label: 'Pengaturan' },
] as const
