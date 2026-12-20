# Luyu (旅语) v0.9.4

Diterbitkan: 2026-12-20 · Versi `0.9.4+40` (Android versionCode 40) · Skema data/kandungan kekal 1

Keluaran ini memfokuskan empat pembaikan pengalaman: liputan antara muka Inggeris dan Melayu untuk Lebih banyak cara berlatih serta paparan senario kerja, sempadan kad yang terpotong semasa pembesaran hover, susunan kandungan mengikut peranan dalam Kursus, dan penggabungan pintu masuk dialog senario yang berulang. Tiada kandungan kursus, audio atau gambar ditambah atau diubah, dan rekod pembelajaran sedia ada tidak terjejas.

## 1. Lebih banyak cara berlatih kini menyokong antara muka Inggeris / Melayu

- Kesemua empat modul di bawah **Cabaran → Lebih banyak cara berlatih** kini mempunyai teks antara muka Inggeris dan Melayu: tajuk halaman, penerangan, penapis, status kad, butang, tajuk maklum balas, keadaan kosong dan nota.
- **Tetamu tiba · Main peranan**: jenis pelawat, kejadian, tag senario, tajuk dan ringkasan misi, nama tetamu serta label pusingan diterjemah. Senarai, penapis, tiga pusingan jawapan, panel keputusan, lima dimensi pemarkahan, butang **Salin kad frasa** dan pengesahan salinan mengikut bahasa semasa. Frasa latihan Cina yang disalin dikekalkan sebagai bahan pembelajaran; pengepala kad dan metadata diterjemah.
- **Titian budaya**: lima tag topik, tiga tag jenis soalan, penapis **Semua topik**, tajuk betul / fikir semula, frasa rujukan dan nota ulang kaji telah diterjemah.
- **Ulang kaji**: pengepala, peraturan, jumlah perlu diulang / dalam senarai, kategori paling lemah, perhentian berkaitan, butang penapis, nombor soalan, tag selang, maklum balas dan butang pusingan seterusnya mengikut bahasa aktif; tarikh ulang kaji seterusnya mengikut susunan tarikh bahasa tersebut.
- **Kem asas**: pengepala kem, kemajuan, mesej tamat, butang dengar contoh / ulang dengar, teruskan / semak / batal / susun semula / tamat, tajuk maklum balas dan nota rakaman adalah tiga bahasa.
- **Senario kerja / Ikut peranan**: nama empat kumpulan peranan, penerangan, nota pengenalan dan label antara muka diterjemah; tajuk senario mengikut bahasa antara muka dan menggunakan terjemahan yang tersedia sebagai sandaran.
- **Bahan pembelajaran Cina kekal Cina**: ayat sasaran, pinyin, jawapan dialog, senario budaya, penjelasan dan isi pelajaran kekal dalam bahasa asal dan tidak diganti dalam mod Inggeris atau Melayu.
- `AppTag` kini membalut label Inggeris / Melayu yang panjang sehingga dua baris dengan elipsis dalam bekas berlebar terhad, menghapuskan limpahan di tepi kanan pada skrin sempit sambil kekal satu baris apabila lebar tidak terhad.

## 2. Kad yang dibesarkan semasa hover mengekalkan sempadan di dalam viewport

- Punca: `AppHoverScale` hanya mengubah lukisan, bukan susun atur. Apabila viewport tatal memotong kad tepat di tepinya, sempadan yang dibesarkan sedikit melintasi garis potongan dan hilang.
- **Senarai senario menegak dalam Kursus**: jidar halaman 20 px di kiri dan kanan kini berada di dalam viewport `ListView`, memberi ruang secukupnya supaya pembesaran hover 1.2% kekal sepenuhnya dalam segi empat potongan.
- **Senarai mendatar cadangan senario**: `Clip.hardEdge` dikekalkan supaya kad tidak melukis ke bahagian jiran, manakala penimbal dalaman 4 px ditambah pada keempat-empat sisi dan tinggi dinaikkan kepada 256 px supaya tajuk Inggeris / Melayu dua baris muat pada saiz teks sangat besar.
- **Senarai berkumpulan mengikut peranan**: baris di dalam kad bersudut bulat yang dipotong tidak lagi menyusun pembesaran kedua; ia menggunakan isian hover / riak bersudut bulat sahaja, mengelakkan pemotongan tepi.
- Regresi geometri baharu: tetikus sebenar melayang pada kad senario menegak dan kad cadangan mendatar, mengesahkan segi empat yang dibesarkan kekal sepenuhnya di dalam viewport tatal.

## 3. Kursus disusun Umum → Peranan saya → Peranan lain → Lain-lain

- `contentAudienceRank` kini **Umum (0) → Peranan saya (1) → Peranan lain (2) → Lain-lain (3)**.
- Senarai **Semua senario** dan **Pelajaran senario disyorkan** menggunakan susunan ini, kemudian topik biasa / susunan asal dalam setiap kumpulan; kumpulan ungkapan dan halaman lain yang berkongsi fungsi pangkat turut dikemas kini.
- Label penapis dan teks bantuan kini **Semua / Umum / Peranan saya / Lain-lain / Lanjutan** dengan penerangan susunan baharu. Pengguna tanpa peranan masih melihat semua kandungan dan digalakkan melengkapkan profil; tiada kandungan disembunyikan.

## 4. Pintu masuk dialog senario yang berulang digabungkan

- Tajuk berulang **Semua pelajaran senario** dan kad berasingan **Senario kerja** dibuang. Kursus mengekalkan satu pintu masuk senario: langkah 3, **Dialog Situasi**, dalam laluan pembelajaran.
- Mengetik langkah 3 tidak lagi membuka halaman bahagian lain yang mengumpulkan semula 24 senario yang sama; ia menatal ke satu pelayar senario di bawah halaman Kursus yang sama, jadi tiada lapisan navigasi berulang.
- Pelayar mengekalkan carian, topik, khalayak dan penapis tahap serta menambah suis **Semua senario / Ikut peranan**. Paparan peranan berkongsi `ScenarioGroupedList` dengan halaman senario lama dan memaparkan dialog yang sama di bawah pemandu, hotel, restoran serta kecemasan / keperluan harian dalam halaman yang sama.
- Kemajuan, audio, halaman butiran dan sumber kandungan kekal satu salinan; tiada data kursus diduplikasi.

## 5. Keserasian dan keluaran

- Versi: `pubspec.yaml` ialah `0.9.4+40`, `AppMeta.version = 0.9.4`, Android `versionCode = 40`.
- Skema kandungan, audio, gambar dan rekod pembelajaran tidak berubah; kemajuan daripada `0.9.3` boleh digunakan terus.
- Bermula v0.9.4 aliran kerja keluaran memuat naik aset berversi: `luyu-android-0.9.4.apk`, `luyu-web-0.9.4.zip`, `luyu-windows-0.9.4.zip`, `luyu-windows-setup-0.9.4.exe`, serta alias keserasian `luyu-windows-setup.exe` yang dibaca oleh pengemas kini dalam aplikasi Windows v0.9.3 dan lebih awal.
- Badan GitHub Release masih digabungkan oleh `tools/build_release_notes.py` dalam urutan English → 简体中文 → Bahasa Melayu dengan pautan bahasa di bahagian atas.

## 6. Pengesahan

- `flutter analyze --no-pub --no-fatal-infos`: Tiada isu ditemui.
- `flutter test --no-pub`: **532 lulus / 1 dilangkau / 0 gagal** (ujian yang dilangkau ialah ujian langsung model dalam talian yang perlu diaktifkan).
- Ditambah `practice_i18n_test.dart`: meliputi senarai dan misi main peranan, Titian budaya, Ulang kaji dan maklum balas, serta Kem asas dalam Inggeris dan Melayu, termasuk bahan pembelajaran Cina yang dikekalkan dan label taksonomi yang diterjemah.
- Ditambah `course_experience_test.dart`: meliputi susunan pangkat, susunan paparan sebenar kesemua 24 senario, satu pintu masuk dengan tatalan dalam halaman / suis peranan, dan sempadan pembesaran hover bagi kad menegak dan mendatar.
- `scenario_page_test.dart` dikemas kini: pengumpulan peranan kini disahkan dalam satu pelayar Kursus.
- `flutter build web --release` disahkan oleh CI utama dan tag; artifak Windows / Android dibina dan disahkan oleh CI tag, dengan rasa akhir peranti disahkan pada perkakasan sebenar.
