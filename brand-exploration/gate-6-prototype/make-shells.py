from pathlib import Path
root=Path(__file__).parent/'dist'
for filename,page,title in [('index.html','hub','Galeri'),('public.html','public','Website Publik'),('admin.html','admin','Dashboard Admin'),('android.html','android','Android'),('components.html','components','Komponen')]:
    (root/filename).write_text(f'''<!doctype html>
<html lang="id" data-theme="light">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex,nofollow">
<meta name="description" content="Prototype lokal Gate 6 RekanSiaga. Data contoh, tanpa koneksi API atau perubahan aplikasi.">
<link rel="icon" href="data:,">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'none'; object-src 'none'; base-uri 'none'; form-action 'none'">
<title>{title} · RekanSiaga Gate 6</title>
<link rel="stylesheet" href="styles.css">
<script src="icons.js" defer></script>
<script src="prototype.js" defer></script>
</head>
<body data-page="{page}">
<a class="skip" href="#main">Lewati ke konten utama</a>
<div id="app"></div>
<noscript><p>Aktifkan JavaScript untuk menjelajahi prototype lokal. Preview tidak terhubung ke API. Lihat folder screenshots untuk gambar statis.</p></noscript>
</body>
</html>''',encoding='utf-8')
print('Created 5 local prototype entry pages.')
