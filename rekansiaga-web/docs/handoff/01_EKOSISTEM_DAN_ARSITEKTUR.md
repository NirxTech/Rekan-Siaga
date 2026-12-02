# Ekosistem dan arsitektur

## Produk dan batas demonstrasi

Nama produk: RekanSiaga v2 — Multi-Hazard Intelligence & Evidence-to-Action Sentinel. Ruang penggunaan yang disetujui pemilik adalah presentasi akademik melalui localhost dengan Supabase Development. Ini bukan sistem resmi BMKG/BPBD/BNPB/PVMBG, bukan layanan publik operasional, tidak menjanjikan jaminan keselamatan, real-time 24/7, dispatch bantuan, atau kesiapan lapangan.

Wilayah penelitian yang diusulkan adalah Sumatera Barat; pilot teknis memakai Kota Padang. Kuranji adalah wilayah kandidat demo, ADM4 `13.71.09.1007`. Dataset wilayah nasional tetap dipertahankan, tetapi keberadaan data nasional bukan klaim coverage layanan.

## Pengguna dan pembagian platform

| Pengguna | Platform | Kebutuhan | Batas |
|---|---|---|---|
| Warga | Web publik dan RekanSiaga Mobile Android | Artikel/panduan, informasi sumber, peta, laporan anonim, tracking, kontak darurat | Tidak ada akun wajib untuk laporan MVP; tidak ada klaim aman hanya dari data kosong/stale. |
| Operator/admin/staf | Dashboard Admin Web | Memantau sumber/laporan, melakukan review sesuai role, mengelola konten dan alur internal yang diizinkan | Semua pekerjaan internal hanya pada Web; role tidak boleh disimpulkan dari label tampilan. |
| Operator/dev penguji kamera | Aplikasi RekanVision Station terpisah (keputusan arsitektur) dan laptop PoC | Capture terawasi, telemetri, kalibrasi, OpenCV dan TEST ingest | Station APK terpisah belum terverifikasi ada; jangan mengubah aplikasi masyarakat menjadi dashboard/station permanen. |

Route Flutter saat ini hanya memiliki route publik inti dan mengalihkan `/admin`, `/staff-*`, `/profile`, `/report-detail`, serta `/rekanvision-lab` ke `/`. Ini bukan bukti semua layar Android berjalan pada perangkat.

## Komponen

```text
BMKG official feeds ──> bmkg-official-data Edge Function ──> Web public/Admin + Flutter public
Public Web React ──────┐
Admin Web React ───────┼── Supabase Development: Postgres/PostGIS, Auth, RLS, Storage, RPC, Edge Functions
Flutter Android ──────┤
Vision TEST tools ─────┘
Android Station (separate, planned) ──> local capture/stream ──> Python/OpenCV ──> Sentinel TEST ingest
```

Canonical ownership:

- Web React/TypeScript/Vite: `rekansiaga-web` (Git `main`, HEAD `dd8e2ef` saat snapshot; remote terdaftar di manifest).
- Android masyarakat Flutter/Dart: `rekansiaga-mobile-shared` (Git `main`, HEAD `dd8e2ef` saat snapshot; source repository terpisah di folder canonical).
- CV controlled PoC: `rekanvision-poc` (Python/OpenCV; folder ini tidak memiliki `.git` pada snapshot).
- Pedoman: `Alur RekanSiaga/` di workspace.
- Workspace root `D:\Rekan Siaga` bukan Git repository.

Web dan Flutter mengakses Supabase Development bersama. Public keys boleh berada di client; service-role, Management API token, device credential, tracking secret dan private evidence tidak. Operasi perubahan Cloud, migration, deployment dan credential rotation memerlukan persetujuan scope yang eksplisit.

## Kelas dan arah data

| Kelas | Makna/asal | Aturan |
|---|---|---|
| OFFICIAL | Feed resmi, contoh BMKG | Identitas penerbit, URL, waktu, scope, expiry dan pesan asli dijaga; aplikasi tidak mengubah severity. |
| OBSERVATION | Capture/sensor | Bukan kepastian bencana; quality dan calibration harus menyertai. |
| ANALYSIS | Hasil algoritma | Method/version/input dicatat; bukan peringatan resmi. |
| USER_REPORT | Pengiriman publik anonim | Status laporan berbeda dari pengiriman bantuan dan bukan validasi kejadian. |
| OPERATOR_DECISION | Keputusan staf terautentikasi | Role, alasan, waktu dan audit diperlukan. |
| TEST | Latihan/PoC | Dibatasi backend/internal; tidak pernah menghasilkan public hazard alert. |

`UNKNOWN`, `STALE`, `OFFLINE`, `INVALID` bukan nilai `SAFE`. CAP nasional tidak otomatis relevan untuk Kuranji; gempa nasional tidak otomatis terjadi di Padang. Marker kejadian hanya layak bila koordinat/wilayah benar-benar tersedia dan privasi terjaga.

## Visi produk versus bukti

BRD v2 mengusulkan satu reader informasi resmi dan satu alur internal pengamatan → review → tindak lanjut. TDD/roadmap menjelaskan target, bukan keadaan implementasi. Beberapa source Sentinel dan Edge Function kini ada serta pemilik melaporkan migrasi/deploy; yang belum dibuktikan adalah acceptance Cloud lengkap, role API, operator review/audit runtime lintas klien, Station APK, serta kamera/ground truth. Detail per modul ada di [02](02_INVENTARIS_FITUR_DAN_CHECKLIST.md) dan [03](03_TEKNIS_CODEBASE_API_DATA.md).

## Empat dokumen pedoman

Semua file v2 yang diminta ada di `D:\Rekan Siaga\Alur RekanSiaga\`, bertanggal 6 November 2026. BRD adalah kebutuhan bisnis; TRD menetapkan FR/NFR/test; TDD adalah **DESIGN ONLY**; roadmap adalah **READ-ONLY PLAN**. Belum ditemukan di lokasi itu salinan BRD v1, arsitektur kolaborasi awal, atau Full R&D Audit 6 Nov; dokumen silang menyebutnya tetapi salinan lengkapnya ditandai MISSING INPUT untuk handoff ini. Dokumen lain di repository dapat memberi snapshot historis dan tidak menggantikan empat pedoman.
