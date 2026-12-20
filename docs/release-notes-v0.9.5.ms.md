# Luyu (旅语) v0.9.5

Diterbitkan: 2026-12-20 · Versi `0.9.5+41` (Android versionCode 41) · Skema data/kandungan kekal 1

Keluaran ini membuat dua perkara: pembantu terapung Ayou kini mempunyai lalai yang lebih tenang dan tidak lagi menutup teks kiri bawah, serta kesemua empat modul kursus dibuka sebagai halaman modul berasingan, dengan satu halaman pelayar dialog senario penuh yang direka semula. Tiada kandungan kursus, audio atau gambar ditambah atau diubah, dan struktur rekod pembelajaran kekal sama.

## 1. Pembantu terapung Ayou: sorotan tutup secara lalai, berlabuh kanan bawah

- **Lalai tenang**: pemasangan baharu, stor kosong, medan hilang atau nilai tidak sah memberi `floatHighlight=false`. Lalai mengekalkan garis luar aksen emas suria, kontur luar neutral 1px dan lencana nama legap, tanpa halo atau cahaya berwarna. Kontur dan label kekal jelas dalam tema cerah dan gelap.
- **Migrasi sekali untuk stor lama**: versi stor pembantu menjadi 2. Stor v1 sudah menulis lalai lama `true`; naik taraf menukarnya kepada tutup sekali (versi lama tidak dapat membezakan tulisan lalai daripada pilihan pengguna). Migrasi mengekalkan sembang, senyap, saiz, kelegapan dan palet; pilihan hidup yang dibuat kemudian disimpan dalam v2 dan kekal selepas mula semula. `resetFloatAppearance()` juga menetapkan sorotan tutup.
- **Teks tetapan selari dengan tingkah laku**: pengenalan, ringkasan pratonton langsung (kini menunjukkan Sorotan tutup / buka) dan penerangan suis sorotan menerangkan lalai sebenar. Bahasa Inggeris dan Melayu dikemas kini; dakwaan lama tentang lencana pejal / cahaya lalai dibuang.
- **Jangkar lalai dipindah ke kanan bawah**: tanpa seretan, kedudukan ternormal ialah `(1.0, 1.0)`. Pada desktop `1280×800`, segi empat lalai ialah `(1208,714)–(1272,788)`, jauh daripada nota bawah dan slogan bar sisi; pada shell sempit ia berada 12px di atas navigasi bawah.
- **Inset dan halangan**: tinggi sebenar navigasi bawah ialah 63px; safe area mendatar, elakan papan kekunci, ruang atas 96px untuk bar kembali dan pengapitan semula selepas skala kekal. Bar Retry / Done tetap pada halaman keputusan peringkat didaftarkan sebagai halangan bawah 76px supaya dok tidak menutup tindakan utama.
- **Kedudukan pengguna dikekalkan**: hanya seretan atau kekunci anak panah menulis semula ke stor akademi; koordinat berpasangan yang tersimpan terus berfungsi, koordinat separa atau rosak kembali ke lalai, dan `clearAll()` kembali ke kanan bawah.
- **Ruang bawah tatal**: `AppLayout.assistantDockClearance = 121` digunakan oleh `AppScrollView`, halaman akademi, gambaran Kursus dan pelayar senario supaya item terakhir atau footer boleh ditatal jelas daripada dok.

## 2. Reka bentuk semula Kursus: keempat-empat langkah membuka halaman modul berasingan

- **Gambaran Kursus lebih ringan**: `CoursesPage` kini hanya mengandungi laluan belajar empat langkah dan sehingga enam kad cadangan satu senario. Carian, penapis, senarai senario, tatalan jangkar dan pintu masuk lama Semua pelajaran senario / Senario kerja dibuang.
- **Satu kontrak navigasi**: Ungkapan Harian, Naratif Pemandu, Dialog Situasi dan Latihan Lisan semuanya memanggil `Routes.openBoard`, menolak halaman modul sendiri dengan bar kembali, dan kembali pada kedudukan tatal gambaran yang sama. `Routes.openBoard` ialah satu-satunya penghantar.
- **Baris laluan seragam**: setiap langkah mempunyai jubin nombor 44×44, label langkah, nama modul, kicker / jumlah / kemajuan, bar kemajuan pil 3px dan chevron yang sama. Seluruh baris ialah satu butang semantik dengan hover 1.008 / tekan .994; modul siap masih boleh dibuka.
- **Langkah seterusnya dikongsi**: `CourseNextStepCard` menghasilkan satu gelung: Ungkapan → Panduan → Dialog Situasi → Latihan Lisan → Ungkapan. Pelaksanaan langkah seterusnya yang pendua dibuang.

## 3. Halaman tunggal Dialog Situasi: `ScenarioBrowserPage`

- **Halaman bebas pada rangka modul dikongsi**: ia menggunakan semula `CourseModuleHero`, `courseModulePurpose` dan `CourseNextStepCard`; kiraan hero dikira langsung daripada bundle kandungan (28 set / 264 baris, 48 skrip / 258 ayat, 24 senario / 120 pusingan, 126 tugasan dalam 3 jenis latihan), membetulkan teks lama sembilan set / dua puluh empat skrip / dua belas senario.
- **Satu pelayar, dua paparan**: Semua senario menyusun 24 senario Umum → Peranan saya → Peranan lain → Lain-lain → susunan asal. Ikut peranan menggunakan semula `ScenarioGroupedList` dalam halaman sama dan menapis hasil yang sama di bawah Pemandu / Ketua pelancong, Hotel / Homestay, Restoran / Runcit serta Kecemasan / keperluan harian; kumpulan kosong disembunyikan dan tiada halaman kedua.
- **Tiga penapis dimensi yang jelas**: label Topik / Khalayak / Tahap kelihatan, serta Semua topik dan Semua tahap. Carian sepadan dengan tajuk dan nama topik Cina, Inggeris dan Melayu, tanpa mengira huruf besar atau ruang hujung; butang kosongkan carian ialah IconButton 44px dengan tooltip.
- **Gabungan dan pengosongan**: carian dan ketiga-tiga penapis bergabung sebagai AND; setiap dimensi boleh dinyahpilih kembali ke Semua; menukar paparan mengekalkan pertanyaan dan penapis. Kiraan hasil ialah live region. Hasil kosong memaparkan keadaan kosong dikongsi; Kosongkan penapis mengosongkan carian dan penapis tetapi mengekalkan paparan Semua senario / Ikut peranan.
- **Kad senario direka semula**: tinggi mengikut kandungan dan bukan potongan tetap 124px; kad menunjukkan topik, tahap, status dipelajari, tajuk sehingga dua baris, khalayak, pusingan dan petunjuk audio, mengekalkan foto sebenar dan pembesaran hover, serta mengekalkan pertanyaan / penapis / mod / tatal selepas kembali daripada butiran. Keluar modul memulakan sesi baharu pada lawatan seterusnya.
- **Paparan lama ditutup**: `BoardPage` hanya memaparkan Ungkapan, Panduan dan Latihan Lisan; jika kod lama membinanya dengan `dialogue`, ia mengubah hala secara pertahanan ke `ScenarioBrowserPage`. `ScenarioPage` lama dipadam, dan `Routes.openScenarios` mengubah hala ke Ikut peranan dalam pelayar bersatu, jadi tiada senarai senario kedua.
- **Kawalan dan kebolehcapaian**: `AppChoiceChip` kini mempunyai kawasan sentuh sekurang-kurangnya 44px serta semantik button + selected + label. Suis mod, kosongkan carian, panduan tahap, kosongkan penapis dan kad ialah kawalan fokus yang jelas.

## 4. Keserasian, keluaran dan pengesahan

- Versi: `pubspec.yaml` ialah `0.9.5+41`, `AppMeta.version = 0.9.5`, Android `versionCode = 41`. Skema kandungan, audio, gambar dan rekod pembelajaran kekal; kemajuan v0.9.4 boleh digunakan terus.
- CI keluaran memuat naik aset berversi (`luyu-android-0.9.5.apk`, `luyu-web-0.9.5.zip`, `luyu-windows-0.9.5.zip`, `luyu-windows-setup-0.9.5.exe`) serta alias keserasian `luyu-windows-setup.exe`; nota keluaran menggabungkan English → 简体中文 → Bahasa Melayu secara automatik.
- `flutter analyze --no-pub --no-fatal-infos`: Tiada isu ditemui.
- `flutter test --no-pub`: **543 lulus / 1 dilangkau / 0 gagal** (ujian yang dilangkau ialah ujian langsung model dalam talian yang perlu diaktifkan). Ditambah ujian untuk migrasi / rupa lalai pembantu, dok kanan bawah, safe area, skala, elakan bar bawah dan koordinat separa; ditambah `scenario_browser_test.dart` untuk susunan 24 senario, carian tiga bahasa, tiga penapis, pertukaran paparan, pengosongan keadaan kosong, keadaan pergi-balik butiran dan ubah hala lama; dikemas kini ujian gambaran Kursus / navigasi empat langkah / gelung langkah seterusnya / potongan hover / responsif / panduan tahap.
- `flutter build web --release` berjaya; artifak Windows dan Android dibina serta disahkan oleh CI tag, dengan rasa akhir peranti disahkan pada perkakasan sebenar.
