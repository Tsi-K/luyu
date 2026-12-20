# Luyu (旅语) v0.9.6

Diterbitkan: 2026-12-20 · Versi `0.9.6+42` (Android versionCode 42) · Skema data/kandungan kekal 1

Keluaran ini membaiki tiga isu pengalaman: sebab bercanggah “tiada pertuturan dikesan” selepas pertuturan sudah ditranskripsi, semakan kemas kini yang memaparkan Markdown mentah daripada halaman Release tanpa tatalan, dan halaman Saya yang direka semula dengan avatar, nota peribadi, sasaran harian serta lebih banyak pilihan pembelajaran serta-merta. Kandungan kursus, audio, gambar dan struktur rekod pembelajaran tidak berubah.

## 1. Pertuturan ditranskripsi tetapi “tiada markah”: punca dan pembaikan

### Cara pengesanan suara sebelum ini

1. Rakaman dinyahkod kepada PCM mono 16 kHz dan dibahagikan kepada bingkai tetingkap Hann 25 ms setiap 10 ms.
2. **Pelaksanaan lama** menggunakan pra-penekanan (`current - 0.97 × previous`) sebelum RMS, kemudian mengambil log natural tenaga terpra-penekanan.
3. Bingkai dikira bersuara hanya jika RMS log melebihi **-5.0** (nisbah skala penuh mentah kira-kira 0.0067, sekitar -43 dBFS), dan sekurang-kurangnya **5 bingkai (50 ms)** diperlukan untuk `hasSpeech=true`. Jika tidak, pemarkah mengembalikan `silent` (“hampir tiada suara dikesan”), tidak dapat menganggar jeda atau rentak, lalu tiada markah.
4. Walau bagaimanapun, ASR pada peranti (`AsrAudio.trimSilence`) menggunakan pagar **puncak PCM mentah ≥ 0.016** (sekitar -36 dBFS) dan nilai mutlak purata, **tanpa pra-penekanan**. Pra-penekanan melemahkan frekuensi rendah dengan kuat (hanya kira-kira 4% kekal pada 100 Hz), jadi pertuturan sebenar yang lebih perlahan atau rendah nadanya boleh lulus ASR dan ditranskripsi tetapi ditolak oleh pagar pemarkahan sebagai senyap. Inilah percanggahan antara “teks dikenali” dan “hampir tiada suara dikesan”.

### Perubahan

- `SpeechEnergy.logFrames` kini memberi tetingkap kepada **PCM mentah** dan mengira RMS terus tanpa pra-penekanan, menyelaraskan bukti aktiviti suara dengan pagar ASR. Pertuturan perlahan tetapi nyata kini masuk analisis jeda/rentak dan boleh dimarkahkan; regresi menggunakan nada perlahan (puncak sekitar 0.02) yang ditolak oleh logik pra-penekanan lama.
- Ditambah `ScoreStatus.unverifiedSpeech`: apabila ASR memang mengenali teks tetapi tenaga mentah masih terlalu rendah untuk menganggar jeda, hasilnya tidak sekali-kali dilabel `silent`. Kad kini menyatakan “**Teks dikesan, tetapi rakaman terlalu perlahan atau audio bersuara terlalu pendek untuk menganalisis jeda dan rentak dengan yakin, jadi tiada markah diberikan**”, dengan nasihat mendekatkan mikrofon dan merakam semula pada kelantangan biasa.
- `silent` hanya untuk rakaman benar-benar senyap tanpa transkripsi berguna. Kedua-dua status mempunyai penjelasan tiga bahasa, fakta rakaman dan panduan cuba semula yang berasingan dalam kad keputusan bertutur, ikut sebut dan cabaran suara; tiada markah sifar palsu.

## 2. Semakan kemas kini: panel nota keluaran tiga bahasa

### Masalah

Badan Release ialah Markdown tiga bahasa yang digabungkan oleh `tools/build_release_notes.py`. Dialog lama memaparkan `info.notes` sebagai teks biasa dalam `Text` lima baris, mendedahkan `**Language / 语言 / Bahasa:**`, `[English](#english)`, `<a id="english"></a>`, `#` dan penanda senarai, sambil memotong nota panjang dan menghalang tatalan.

### `ReleaseNotesView` baharu

- **Memilih bahagian mengikut bahasa aktif** daripada `## English`, `## 简体中文`, `## Bahasa Melayu` dan sauh bersebelahan. Keluaran lama satu bahasa dan badan pendek biasa tanpa tajuk bahagian kembali kepada teks penuh.
- **Pertukaran pratonton tiga bahasa serta-merta**: tab `中文 / EN / BM` hanya menukar bahasa pratonton nota, bukan bahasa aplikasi atau status kemas kini; tab awal mengikut bahasa antara muka semasa.
- **Paparan Markdown ringan**: tajuk, perenggan, senarai tidak tersusun dan bernombor, tebal, kod sebaris, blok kod, petikan, baris jadual dan pautan luar menjadi widget natif. Tag sauh dan garis mendatar disembunyikan, dan sintaks mentah `**`, backtick serta `[label](url)` tidak lagi terdedah. Pautan boleh diketuk melalui callback luaran `openUrl` sedia ada.
- **Tatalan sebenar**: nota diletakkan dalam panel maksimum terbatas (kira-kira 40% tinggi skrin, 180–320 px) dengan bar tatal, jadi nota panjang boleh ditatal tanpa pemotongan. Aliran muat turun, pengesahan, pemasangan dan pembatalan Android / Windows kekal sama.
- Ditambah empat ujian: pemisahan dan pembersihan tiga bahasa, paparan / pertukaran tab, lalai Melayu serta fallback teks lama, dan tatalan dalaman tanpa limpahan pada 420×640.

## 3. Perekaan semula pemperibadian di Saya

### Kad identiti dan avatar

- Ditambah `ProfileAvatar` / `ProfileAvatarPicker` dengan **lapan** pratetap menggunakan ikon Material dan gradien CoverPalette sedia ada sahaja: Peneroka (kompas), Pemandu (bendera), Rehat kopi, Pencinta buku, Petutur (mikrofon), Pelajar tenang, Perancang dan Hati penyayang. Tiada muat naik atau kebergantungan gambar baharu; avatar huruf awal lama kembali kepada Peneroka.
- Ketik avatar identiti atau pilih dalam **Sunting profil** untuk menukarnya serta-merta. Pilihan disimpan sebagai `LocalAccount.avatarId` dan dipaparkan di Saya serta **avatar kanan atas Utama**; tabiat, tema dan peranan sedia ada tidak diubah.
- Kad identiti kini turut memaparkan nota peribadi (maksimum 40 aksara), hari sejak menyertai dan label sasaran harian, dengan butang sunting untuk membuka helaian profil. Akaun lama tanpa `avatarId` / `bio` kembali kepada `compass` dan rentetan kosong.

### Tambahan Sunting profil

- Grid avatar, medan nota peribadi dan pilihan sasaran harian (5 / 10 / 15 / 20 / 30 minit), semuanya disimpan bersama medan profil sedia ada dan disahkan oleh mesej simpan.
- **Pemasangan sulung kekal ringkas**: peningkatan pilihan hanya muncul di Saya → Sunting profil, menjadikan persediaan awal pendek.

### Pilihan pembelajaran langsung

Kad **Pilihan pembelajaran** baharu di Saya berkuat kuasa serta-merta dan kekal disimpan:

- **Sasaran belajar harian**: 5 / 10 / 15 / 20 / 30 / 45 minit, dipaparkan pada kad identiti dan baris pilihan; ditambah `SettingsController.setDailyGoalMinutes`.
- **Tunjukkan pinyin**: mengawal `settings.showPinyin`, menjejaskan bantuan pinyin dalam skrip, dialog dan ungkapan.
- **Kelajuan audio demo**: 0.8× ikut sebut perlahan, 0.9× rentak standard atau 1.0× rentak semula jadi, disimpan dalam `speechRate` dan digunakan oleh main balik demo.
- **Peringatan aktif Ayou**: menggunakan semula keadaan `muted` pengawal pembantu, kekal selari dengan tetapan rupa Ayou; sembang manual masih berfungsi apabila disenyapkan.
- Pilihan tipografi, bahasa dan tema / palet sedia ada kekal dalam Tetapan pilihan, dan ikon gear masih membuka Tetapan penuh. Ruang bawah tatal kini menggunakan `AppLayout.assistantDockClearance` supaya penghujung halaman tidak terlindung di belakang dok kanan bawah.

## 4. Versi, keserasian dan pengesahan

- `pubspec.yaml` ialah `0.9.6+42`, `AppMeta.version = 0.9.6`, Android `versionCode = 42`. Skema kandungan, audio, gambar dan rekod pembelajaran tidak berubah; simpanan v0.9.5 dan pilihan pengguna diwarisi.
- `flutter analyze --no-pub --no-fatal-infos`: Tiada isu ditemui.
- `flutter test --no-pub`: **558 lulus / 1 dilangkau / 0 gagal** (ujian yang dilangkau ialah ujian langsung model dalam talian yang perlu diaktifkan). Liputan ditambah / dikemas kini untuk tenaga PCM mentah dan pemarkahan / kad keputusan `unverifiedSpeech`, penghuraian / paparan / pertukaran tiga bahasa / tatalan dalaman nota kemas kini, penyuntingan avatar dan profil / kekalan pilihan / label tiga bahasa, serta tatalan pintu masuk buku perkataan.
- `flutter build web --release` berjaya; pakej Windows / Android dibina dan disahkan oleh CI tag, dengan rasa akhir peranti disahkan pada perkakasan sebenar.
- Badan GitHub Release terus menggabungkan tiga bahagian bahasa secara automatik; CI tag memuat naik aset berversi serta alias keserasian `luyu-windows-setup.exe`.
