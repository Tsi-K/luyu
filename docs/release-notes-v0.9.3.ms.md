# Luyu (旅语) v0.9.3

Diterbitkan: 2026-12-20 · Versi `0.9.3+39` (Android versionCode 39) · Skema data/kandungan kekal 1

Keluaran ini membaiki label status model dan peringatan muat turun, menjadikan senyap gelembung Ayou boleh dibatalkan, menganimasikan runtuhan bar sisi, menambah visual immersive, menggandakan kandungan kursus, memperkenalkan tag khalayak dan nota tujuan, serta melengkapkan setiap skrip panduan dan topik senario dengan foto berlesen. Butiran penuh komposisi pakej dan model pertuturan ada dalam [Komposisi pakej dan model pertuturan](https://github.com/Tsi-K/luyu/blob/main/docs/PACKAGE_AND_VOICE.md).

## 1. Status model dan peringatan muat turun

- **“Belum dimuat turun tetapi sedang digunakan” ialah pepijat label**: sebelum ini `OnDeviceAsrModelPanel` memaparkan “Sedang digunakan” setiap kali `selectedModelId == spec.id`. Kini **Sedang digunakan** hanya muncul apabila model **telah dipasang dan dipilih**; model yang dipilih tetapi belum dimuat turun menunjukkan **Dipilih · belum dimuat turun**. Model tidak pernah dibundelkan bersama pemasang.
- Panel model kini menerangkan secara kekal bahawa pemberat tidak disertakan bersama pemasang, pilihan hanya menyimpan keutamaan, dan pengecaman bermula hanya selepas muat turun serta pengesahan. Sumber ialah `hf-mirror.com` → `huggingface.co` (`LUYU_ASR_MIRROR` boleh ditetapkan semasa binaan).
- Ditambah `AsrModelReminder`: apabila model terpilih tiada dan pengecaman dihidupkan, latihan ikut bacaan, tugasan bertutur, latihan pembentangan dan peringkat pertuturan akademi memaparkan **“Model pengecaman luar talian belum dimuat turun”**. Ia menerangkan bahawa mendengar, main semula dan penilaian sendiri masih berfungsi tetapi tiada skor rujukan, serta menyediakan butang **Dapatkan model pengecaman**.
- Ditambah halaman **Model pertuturan** (`Routes.openAsrModels`) yang membuka kawalan muat turun, tukar dan padam dalam satu langkah tanpa perlu menatal halaman Tetapan.

## 2. Senyap gelembung Ayou boleh dihidupkan semula

- Data gelembung kini ada `muted`. Selepas memilih **Jangan ingatkan dahulu**, mengetik Ayou secara manual memaparkan loceng **Hidupkan semula peringatan gelembung**; ia bertukar ganti dan bukan sehala.
- **Saya → Tetapan → Rupa terapung Ayou** kini ada suis **Peringatan gelembung aktif**. Mematikannya hanya menyenyapkan gelembung aktif dan tidak menghalang sembang manual. Keadaan kekal disimpan dalam `luyu.assistant.v1`.

## 3. Animasi runtuh / kembang bar sisi

- `AppSideRail` kini menggunakan `TweenAnimationBuilder`: lebar beranimasi antara 232 px dan 76 px, label diperluas pudar keluar sementara rel ikon pudar masuk, setiap susun atur mengekalkan lebar tetap supaya tajuk tidak berubah baris, dan gerakan menghormati tetapan kurangkan gerakan sistem.
- Regresi baharu: 45 ms selepas ketikan, lebar berada di antara kedua-dua hujung; selepas `pumpAndSettle` ia mencapai sasaran tepat.

## 4. Visual immersive dan gambar berlesen

- Dialog senario kini dibuka dengan `DialogueHero`: foto topik (`ScenePhoto`) di bawah gradien dengan topik, tahap CEFR, tag khalayak dan tajuk ditindih.
- Ditambah `CharacterAvatar`, ilustrasi Canvas lukisan tangan: pemandu bertopi jerami (Ayou) dan pelawat bertopi matahari. Kedua-duanya muncul dalam hero dialog dan di sebelah label Soalan / Jawapan setiap gelembung, tanpa kebergantungan gambar rangkaian.
- Sauh kiri/kanan gelembung, pertukaran jawapan alternatif dan main balik kekal sama; avatar berada dalam kepala gelembung dan tidak mengubah geometri gelembung.
- Gambar bertambah daripada 22 kepada **72**: foto berlesen mengisi 14 skrip panduan yang tiada gambar, kesemua 24 skrip baharu dan 12 topik dialog baharu. 50 gambar baharu dalam v0.9.3 berasal daripada Wikimedia Commons; setiap satu merekodkan pengarang, lesen, halaman sumber, saiz dan pemprosesan dalam [IMAGE_CREDITS_V093.md](https://github.com/Tsi-K/luyu/blob/main/docs/IMAGE_CREDITS_V093.md).
- Pemetaan `GuidePhoto` / `ScenePhoto` kini meliputi 48 skrip panduan dan 24 topik senario; ujian menyemak setiap fail yang dipetakan wujud dan tidak kosong.

## 5. Pertumbuhan kandungan kursus dan cabaran

### Kursus (kesemua empat modul berganda daripada 0.9.2)

| Modul | 0.9.2 | 0.9.3 | Perubahan |
| --- | ---: | ---: | --- |
| Ungkapan harian | 132 | **264** | +2 dalam setiap 9 kumpulan umum, +6 dalam setiap 7 kumpulan peranan, 12 kumpulan baharu (telefon, temu janji, bayaran, aduan, bagasi, foto, cuaca, kumpulan, cadangan, perpisahan serta “Lain-lain” slanga tempatan dan pengetahuan budaya) |
| Penerangan berpanduan | 24 skrip / 129 ayat | **48 skrip / 258 ayat** | 24 skrip baharu merangkumi tarikan, makanan, kraf dan perkhidmatan pengangkutan |
| Dialog situasi | 12 senario / 60 pertukaran | **24 senario / 120 pertukaran** | Ditambah simpanan bagasi, tiket, perubahan jadual, kemudahan, dobi, penyelenggaraan, cadangan hidangan, alahan, tawar-menawar, bayaran balik, barang hilang dan cuaca |
| Tugasan bertutur | 63 | **126** | Soal jawab pantas 40→80, latihan pembentangan 20→40, itinerari 3→6; tugasan baharu diterbitkan daripada dialog/skrip baharu serta 3 itinerari baharu |

Kosa kata kekal 300 perkataan (pusingan pertumbuhan ini menyasarkan empat modul pembelajaran dan latihan cabaran, bukan senarai kosa kata).

### Cabaran

- 13 nod mengekalkan 8 stesen pekerjaan + 5 stesen bandar dan susun atur peta asal. Setiap nod menambah dua langkah tambahan: **Pendengaran lanjutan** dan **Pertuturan pengukuhan**.
- Nod pekerjaan bergerak daripada 6→8 langkah dan nod bandar daripada 5→7; jumlah langkah latihan meningkat daripada **73→99**. Penyempurnaan dan pembukaan kunci masih bergantung pada langkah teras asal, jadi latihan tambahan tidak menghalang kemajuan atau mengunci semula simpanan lama; jumlah bintang maksimum meningkat bersama latihan tambahan.
- Ditambah 26 klip audio demo akademi untuk pendengaran / pertuturan tambahan, semuanya dijana dengan Edge TTS dan didaftarkan.

### Teks tiga bahasa, pinyin dan audio

- Semua kandungan baharu mempunyai teks Mandarin, pinyin bertanda nada, bahasa Inggeris dan Melayu. Pinyin dijana oleh skrip binaan menggunakan pypinyin dan melalui pengesahan sedia ada.
- Ditambah 448 klip MP3 (132 ungkapan, 121 baris dialog, 129 ayat panduan, 40 soalan Q&A, 26 klip akademi). `audio` berdaftar bertambah daripada 791 kepada **1,239** klip, dan `assets/audio` daripada 14.87 MB kepada **26.8 MB**. TTS sistem kekal sebagai sandaran apabila tiada MP3 berdaftar atau tersedia.

## 6. Tag khalayak dan nota tujuan

- Model kandungan (kumpulan ungkapan, skrip panduan, dialog, tugasan bertutur) mendapat `audience: general | role | other` dan `roleId` pilihan; JSON lama tanpa medan itu menyimpulkannya daripada peranan.
- `ContentAudienceTag` baharu memaparkan empat keadaan: **Umum**, **Peranan saya** (warna utama + ikon lencana untuk peranan profil), **Peranan lain** (kontras rendah, masih boleh dipilih) dan **Lain-lain** (pasir, bahan lanjutan).
- Halaman Kursus menambah penapis khalayak: **Semua kandungan / Umum dahulu / Peranan saya / Lain-lain / Lanjutan**. Cadangan, semua senario dan senarai pertuturan disusun **Peranan saya → Umum → Peranan lain → Lain-lain** tanpa memadam sebarang kandungan. Jika peranan belum ditetapkan, halaman mencadangkan menambahnya di Saya.
- Tag muncul pada kad kumpulan ungkapan, baris panduan/dialog, baris pertuturan, kad senario cadangan, hero dialog dan halaman tugasan bertutur; kumpulan ungkapan `BoardPage` disusun mengikut kerelevanan.
- `PurposeNote` baharu menerangkan apa yang dilatih oleh sesuatu bahagian dan bila ia berguna:
  - pengepala Utama, Kursus, Cabaran, Kemajuan dan Saya;
  - empat laluan Kursus, senario cadangan dan senario peranan;
  - empat halaman laluan (ungkapan / panduan / dialog / pertuturan);
  - setiap dialog senario dan butiran panduan (`content_purpose.dart` menyediakan teks tujuan tiga bahasa untuk 24 topik, menerbitkan tujuan panduan daripada tajuk dan tujuan pertuturan daripada jenis tugasan).

## 7. Saiz pakej dan soalan model pertuturan

Lihat [Komposisi pakej dan model pertuturan](https://github.com/Tsi-K/luyu/blob/main/docs/PACKAGE_AND_VOICE.md) untuk butiran. Ringkasan:

- Android dan Windows tidak membundelkan pemberat model. APK Android lebih besar kerana membawa runtime enjin Flutter / Dart / sherpa-onnx untuk tiga ABI serta runtime llama.cpp arm64; Windows mempunyai satu set x64.
- Diukur pada v0.9.2, 54.4% APK termampat datang daripada tiga `libflutter.so` (127.8 MB termampat), 14.5% daripada sherpa/onnxruntime tiga ABI dan 11.5% daripada llama/ggml arm64. Item sepadan dalam ZIP Windows ialah 8.9 / 8.8 / 10.7 MB. Peraturan luas `keepDebugSymbols += "**/*.so"` berkemungkinan punca utama enjin Flutter yang luar biasa besar dan patut disempitkan kemudian kepada pustaka runtime AI sahaja.
- Audio demo ialah MP3 yang dijana lebih awal, bukan sintesis model semasa aplikasi berjalan. Model ASR pilihan hanya menukar rakaman pengguna kepada teks untuk skor rujukan; LLM Ayou hanya mengendalikan teks. Pertimbangan untuk TTS masa nyata dan ASR penstriman, termasuk saiz, kependaman, memori dan pelesenan, dibincangkan dalam bahagian 4 dokumen itu; v0.9.3 sengaja tidak menambah model TTS.

## 8. Pengesahan

- `flutter analyze --no-pub --no-fatal-infos`: Tiada isu ditemui.
- `flutter test --no-pub`: **520 lulus / 1 dilangkau / 0 gagal** (ujian yang dilangkau memerlukan flag langsung model dalam talian yang dipilih secara eksplisit).
- `flutter build web --release`: lihat keputusan CI keluaran; kedua-dua CI main dan tag `v0.9.3` mesti lulus kompilasi Windows, binaan APK Android dengan semakan tandatangan/runtime, dan binaan web.
- Liputan regresi baharu termasuk label ASR belum dimuat turun + navigasi peringatan, senyap / pulih Ayou serta suis Tetapan, lebar bar sisi pertengahan, kiraan kandungan / teks tiga bahasa / audio / 72 gambar, kiraan kelas khalayak, hero dialog dan avatar, serta semakan limpahan pada lebar 320 / 390 / 1280.
- Ujian asap akhir untuk output audio Windows sebenar dan animasi hover, serta pemasangan dan pengecaman Android pada peranti, masih memerlukan peranti fizikal; artifak CI bukan pengujian peranti.
