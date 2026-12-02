# RekanSiaga v2: register persyaratan dan status implementasi

Register ini dibuat dari empat DOCX lengkap:

- `01_BRD_RekanSiaga_v2.docx`
- `02_TRD_RekanSiaga_v2.docx`
- `03_TDD_RekanSiaga_v2.docx`
- `04_ROADMAP_RekanSiaga_v2.docx`

Pada sesi ini, keempat file ditemukan di `D:\Rekan Siaga\Alur RekanSiaga`. Path yang disebut dalam pesan terakhir, `D:\Alur RekanSiaga`, tidak ada pada filesystem sesi ini. Jika ada salinan berbeda di path tersebut, register perlu diregenerasi dari salinan itu sebelum dijadikan baseline. Generator ada di [`tools/requirements/build_v2_traceability.py`](../../../tools/requirements/build_v2_traceability.py); ia membaca DOCX, tidak mengakses Cloud.

## Register

- [`master-feature-traceability.csv`](master-feature-traceability.csv) mencatat 156 entri: 7 OBJ, 14 BR, 28 FR, 16 NFR, 11 TEST, fase P0–P8, 15 status fitur existing, dan seluruh 56 nominasi. Setiap baris menyertakan status, bukti, gap, dependency, kriteria penerimaan, dan relasi traceability.
- [`innovation-registry.csv`](innovation-registry.csv) mencatat N01–N26 dan R01–R30 secara terpisah, dengan hubungan requirement yang diusulkan, peluang penggabungan, dependency, risiko/validasi, kompleksitas, dan status persetujuan.
- [`30-day-delivery-plan.md`](30-day-delivery-plan.md) memetakan scope pilot satu bulan dan dependency yang dapat menghentikan pekerjaan.

`MUST`, `SHOULD`, dan `LATER` mempertahankan makna dokumen sumber. Semua nominasi tetap `NOMINATED/R&D`; hubungan ke modul tidak mengubah statusnya menjadi persetujuan implementasi.

## Rekonsiliasi singkat saat ini

- **Core existing:** laporan anonim/tracking, artikel, peta, panduan, Auth/RBAC, Location Alerts, dan kontrak mobile memiliki implementasi nyata; bukti tidak seragam. Beberapa acceptance Cloud, CAPTCHA, RBAC/RLS, push delivery, dan Android runtime masih terbatas atau terblokir. Donasi tetap simulasi.
- **Security:** Phase 4A tetap `BLOCKED` pada baseline audit. Jangan menambah jalur write baru, role, RLS, migration atau aktivasi Cloud sebelum hasil review/approval keamanan yang dipersyaratkan.
- **Official sources:** source lokal kini memiliki read-only BMKG Edge adapter untuk prakiraan, gempa, RSS/CAP, cache per worker, batas fetch, attribution, UI Pemantauan publik, health card Admin, dan repository/pembaca Flutter dari direktori wilayah existing. Flutter analyze PASS, 8 tes kontrak reader + 48 tes regresi PASS, dan APK debug berhasil dibangun. **Belum deployed/live**; cache lintas worker, source acceptance, nilai ADM4 pilot, runtime pada perangkat Android, persistence, dan integrasi notifikasi belum dibuktikan.
- **RekanVision:** belum ada pipeline OpenCV, dataset, ground truth, atau metrik. Python 3.10 tersedia di sesi ini, tetapi `cv2` belum terpasang. Tidak memasang dependency dan tidak memakai kamera/peristiwa nyata.
- **Sentinel:** belum ditemukan schema V2 yang terverifikasi maupun station/device/observation/evidence/case/review workflow. Perubahan Cloud memerlukan inspeksi schema terbaru dan persetujuan terpisah.

Status berarti:

- `IMPLEMENTED & VERIFIED`: acceptance untuk scope tersebut memiliki bukti yang relevan.
- `IMPLEMENTED BUT UNVERIFIED`: implementasi ditemukan, tetapi bukti uji/lingkungan belum memadai.
- `PARTIALLY IMPLEMENTED`: ada bagian yang dapat digunakan ulang; keseluruhan requirement belum terpenuhi.
- `UI ONLY`: kontrol/tampilan tidak mempunyai implementasi data/authorization yang dibuktikan.
- `NOT IMPLEMENTED`: implementasi target tidak ditemukan.
- `BLOCKED`: prasyarat keamanan, akses, lingkungan, atau persetujuan mencegah penyelesaian.
- `NOMINATED/R&D`: tetap kandidat penelitian, belum menjadi fitur produksi.
- `DEFERRED BY DOCUMENT`: sengaja ditunda dalam BRD/Roadmap.

Status pada CSV adalah snapshot kerja lokal, bukan hasil pemeriksaan live Cloud. Catatan lama dan laporan operator tetap diberi label sesuai sumber buktinya.

## Checkpoint implementasi lokal terbaru

Edge handler dan React reader diuji dengan fixture sintetis; tes BMKG 15/15 PASS. Flutter memakai kontrak Edge yang sama dan hirarki `regions`; 8 tes kontrak reader PASS, `flutter analyze --no-pub` PASS, suite Flutter 56/56 PASS, dan `flutter build apk --debug --no-pub` PASS. Tes lokal membuktikan parsing, validasi, mapping, cache/error boundary pada adapter, serta kompilasi Android—bukan request internet, deployment Supabase, atau runtime perangkat pada sesi ini. Cakupan source dan batas: [`kontrak data resmi`](../../official-data-contract.md). Phase 4A tetap BLOCKED; tidak ada migrasi, data write, atau deploy.

