# RekanSiaga — Iconography Prototype Refinement v2

Buka **index.html** dengan klik dua kali di Chrome/Edge. Tidak perlu npm, server, akun, atau internet. Galeri memiliki pencarian, tema, kontras, papan monokrom, motion selektif, dan tautan prototype sebelum/sesudah.

- **prototype-after/public.html**: publik, pemantauan, peta/legenda, laporan, notifikasi.
- **prototype-after/admin.html**: sidebar, ringkasan, tabel/filter, status, review/dialog.
- **prototype-after/android.html**: referensi mobile dalam browser, bukan Flutter/APK.
- **prototype-before/**: salinan pembanding dari Gate 6; baseline asli tetap utuh.
- **prototype-gallery.html**: 17 pasang screenshot nyata + tiga state motion.
- **pages/**: delapan pasang salinan preview layout React Gate 7, v1 → v2.
- **assets/custom/**: enam SVG reusable; lima disempurnakan, geometri gunung api dipertahankan.
- **REVISED-CATALOG.csv**, **CUSTOM-SVG-SPECIFICATION.csv**: pemetaan, makna, status, asal dan aturan lintas platform.
- **MOTION-SPECIFICATION.md**, **REFINEMENT-REPORT.md**, **EVALUATION-WORKSHEET.md**: motion, validasi, dan evaluasi pemilik.

Data selalu demonstrasi. Tidak ada API, Supabase, autentikasi, RBAC/RLS, database, pengiriman, geolokasi, pembayaran atau backend yang dijalankan oleh prototype. Logo final byte-identik. Tidak ada dependency aplikasi dipasang, source aplikasi/Flutter diubah, commit atau deployment.

Sumber terisolasi ada di **src/**; **tools/build-refinement.py** membangun artefak dari sumber Gate 6 dan katalog v1 yang telah diperiksa. **tools/finalize-refinement.py** menyusun dokumen/galeri. Tidak menganggap dist sebagai source aplikasi: pemilihan runtime Gate 6 yang tersedia dijelaskan di laporan.

Tahap tetap Final Iconography Catalog & Visual Preview. Menunggu ACC pemilik sebelum tahap berikutnya. P0 Flutter status Aman 68%/Risiko rendah/zona aman masih terbuka dan menghalangi penggunaan mobile publik.
