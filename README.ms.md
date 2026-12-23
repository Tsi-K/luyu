# Lvyu (旅语)

[简体中文](README.zh-CN.md) | [English](README.md) | **Bahasa Melayu**

> Aplikasi pembelajaran Mandarin vokasional untuk barisan hadapan pelancongan dan hospitaliti Malaysia.

[![Flutter CI](https://github.com/Tsi-K/lvyu/actions/workflows/flutter.yml/badge.svg)](https://github.com/Tsi-K/lvyu/actions/workflows/flutter.yml)
[![GitHub Release](https://img.shields.io/github/v/release/Tsi-K/lvyu?label=release)](https://github.com/Tsi-K/lvyu/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-2F6F66)](LICENSE)

[Cuba dalam talian](https://tsi-k.github.io/lvyu/) · [Halaman muat turun](https://tsi-k.github.io/lvyu/download.html) · [Semua keluaran](https://github.com/Tsi-K/lvyu/releases) · [Sejarah versi](CHANGELOG.md)

![Halaman utama Lvyu di desktop: navigasi sisi, ayat tutur harian dan tiga laluan pembelajaran](web/product-home.png)

## Gambaran keseluruhan

Lvyu membantu pekerja barisan hadapan dalam sektor pelancongan dan hospitaliti di Malaysia berlatih Mandarin yang digunakan di tempat kerja. Kurikulum menghubungkan **pelajari satu ayat → terangkan satu topik → masuki situasi → bertutur dalam cabaran** menjadi satu laluan pertuturan vokasional. Ia merangkumi tujuh peranan: pemandu pelancong / ketua kumpulan, kaunter hadapan hotel, perkhidmatan bilik, tuan rumah homestay, jurubahasa tarikan pelancong, perkhidmatan makanan dan minuman, serta runcit bebas cukai.

Dibina dengan Flutter, Lvyu berjalan di Windows, Android dan Web. Pelajaran, audio demo dan gambar disertakan bersama aplikasi. Tiada akaun diperlukan, dan rekod pembelajaran serta tetapan disimpan pada peranti semasa.

> **Asal projek:** Projek kursus *Bahan Pengajaran dan Sumber Pembelajaran Bahasa Cina* di **Universiti Sains dan Teknologi Huazhong**.

## Ciri utama

### Satu laluan lengkap untuk pertuturan vokasional

- **Ungkapan harian**: 264 ayat kerap guna, daripada sapaan dan frasa perkhidmatan hingga ungkapan khusus peranan. Setiap kumpulan dilabel *Umum / Peranan saya / Peranan lain / Lain-lain* dan disusun **Umum → Peranan saya → Peranan lain → Lain-lain**, dengan penapisan mengikut peranan.
- **Penerangan berpanduan**: 48 skrip dengan 258 ayat tentang tarikan pelancong, makanan, kraf dan perkhidmatan pengangkutan. Setiap skrip menyertakan gambar, pinyin, rujukan bahasa Inggeris dan Melayu, audio demo serta latihan pembentangan.
- **Dialog situasi**: 24 situasi sebenar dan 120 pertukaran, sebahagiannya dengan pilihan jawapan boleh ditukar. Keempat-empat laluan Kursus membuka halaman modul sendiri; langkah 3 ialah **Dialog Situasi** khusus dengan carian, penapis topik / khalayak / tahap dan paparan **Semua senario / Ikut peranan**.
- **Latihan bertutur**: 126 tugasan untuk soal jawab pantas, latihan pembentangan dan perancangan itinerari, dengan rakaman, main semula dan skor rujukan pada peranti berdasarkan isi utama dan rentak.
- **Cabaran**: peta dua laluan dengan 8 stesen pekerjaan dan 5 stesen bandar. Setiap peringkat menambah *pendengaran lanjutan* dan *pertuturan pengukuhan* selepas langkah teras. Main peranan, Titian Budaya, ulang kaji berselang dan kem asas untuk pemula disertakan; antara muka di bawah *Lebih banyak cara berlatih* diterjemah ke Inggeris dan Melayu, manakala bahan sasaran Cina kekal Cina.

### Mendengar, merakam dan bertutur

- **1,239 klip audio demo** merangkumi ungkapan, dialog, penerangan, soalan bertutur dan peringkat akademi, dengan fungsi jeda, sambung dan main semula ayat demi ayat.
- Latihan ikut bacaan, bertutur dan pembentangan: rakaman, main semula dan skor rujukan pada peranti. Pertuturan perlahan tetapi nyata tetap dikira; jika isyarat terlalu lemah, kad menerangkan isu kelantangan, bukan mendakwa tiada suara.
- Model pengecaman luar talian pilihan: Paraformer-small (kira-kira 82 MB) dan SenseVoice (kira-kira 240 MB). Muat turun sekali dan sahkan checksum untuk guna luar talian; tanpa model, anda masih boleh mendengar, merakam, main semula dan menilai diri.
- Audio demo ialah fail MP3 sedia ada, bukan TTS semasa; TTS sistem hanya sandaran jika klip tiada.

### Disesuaikan dengan peranan dan tahap anda

- Panduan kali pertama meminta nama, bandar, peranan dan tahap (CEFR A1–B1); ubah di **Saya**, bersama lapan avatar terbina, foto tempatan anda sendiri, nota, sasaran harian, paparan pinyin, kelajuan audio demo dan peringatan Ayou. Lawatan 11 perhentian dengan **sorotan, anak panah dan kad** memperkenalkan kawasan utama serta Ayou; ia boleh dilangkau dan tidak berulang. **Saya → Tentang** menyimpan ringkasan empat langkah bergambar, ulangan lawatan sorotan dan nota Cina penuh di luar talian.
- Halaman Utama menumpukan pada **ayat tutur hari ini**, **teruskan pelajaran terakhir** dan **Kursus / Cabaran / Kemajuan**.
- Bahagian kursus dan halaman pelajaran menyertakan nota tujuan ringkas supaya pelajar tahu apa yang dilatih dan bila ia digunakan.

### Rakan Ayou dan AI pada peranti

- **Ayou** ialah rakan terapung global untuk petunjuk halaman, tugas harian, ulang kaji kesilapan dan cabaran peringkat. Di desktop lebar (termasuk halaman ditolak) ia berlabuh di kiri bawah di atas nota kecil dan tagline; di skrin sempit ia di atas navigasi bawah. Seretan masih menyimpan kedudukan, dan ia bermula tanpa cahaya; halo sorotan perlu dihidupkan. Gelembung boleh diseret, ditutup atau disenyapkan, dan peringatan aktif boleh dihidupkan semula dalam Tetapan.
- Aktiviti termasuk *Uji saya*, *Latihan situasi*, *Ungkap dengan cara lain* dan *Beri semangat*. Bank soalan terbina dan jawapan peraturan berfungsi tanpa sebarang model.
- Model bahasa kecil pilihan pada peranti (MNN-Pocket 0.3B, kira-kira 192 MB; Qwen2.5 0.5B, kira-kira 491 MB) menyokong soalan terbuka dan petunjuk pengajaran, dan hanya dimuat turun apabila diminta. Soalan kemajuan tepat menggunakan peraturan deterministik; output model hanyalah bantuan tambahan dan mungkin mengandungi kesilapan.
- Tiada pemberat model pengecaman atau bahasa disertakan dalam pemasang—hanya runtime asli yang diperlukan untuk menjalankannya.

### Antara muka tiga bahasa dan bacaan selesa

- Bahasa antara muka: **简体中文 / English / Bahasa Melayu** dengan kandungan Mandarin. Navigasi, butang, petunjuk dan label kebolehcapaian ikut bahasa antara muka; contoh, ayat sasaran, pinyin, serpihan dan skrip kekal Cina. Merangkumi Kem asas, main peranan, Titian Budaya, Ulang kaji, langkah lanjutan dan tetapan; nota keluaran kekal satu bahasa Cina.
- Tema lalai **Jalan-Jalan** menghidupkan suasana pelancongan Malaysia: kertas hangat, hijau jed, motif Songket, lukisan rumah kedai asli dan poskad Menara Petronas berlesen di Utama.
- Tema cerah/gelap/sistem; lapan palet termasuk empat Soda Nanyang berbilang warna, saiz teks & fon luar talian terbina.
- Tukar bahasa antara muka pada bila-bila masa tanpa memulakan semula aplikasi.

### Tempatan dahulu dan peribadi

- Tiada log masuk, akaun pengguna, iklan, analitik atau penyegerakan awan. Profil pembelajaran, kemajuan, kosa kata dan tetapan kekal pada peranti semasa.
- Rakaman dan pengecaman berjalan secara tempatan dan tidak dimuat naik. Muat turun model hanya mengakses hos model awam.
- Model pilihan diambil dan disahkan dengan SHA-256 semasa pertama kali digunakan. Lihat [Komposisi pakej dan model pertuturan](docs/PACKAGE_AND_VOICE.md) untuk butiran.

## Muat turun dan pemasangan

Buka **[halaman muat turun produk](https://tsi-k.github.io/lvyu/download.html)**. Halaman ini mengesan peranti semasa dan memaparkan versi terkini, nama fail serta saiz pakej. Anda juga boleh memilih fail terus daripada [GitHub Releases](https://github.com/Tsi-K/lvyu/releases).

Halaman muat turun tersedia dalam **简体中文 / English / Bahasa Melayu**; gunakan suis bahasa di bahagian atas atau tambah `?lang=zh`, `?lang=en` atau `?lang=ms` pada URL.

| Platform | Cara mendapatkan | Catatan |
| --- | --- | --- |
| **Windows 10 / 11 (64-bit)** | Pilih pemasang atau ZIP mudah alih di [halaman muat turun](https://tsi-k.github.io/lvyu/download.html) | Pemasang memasang di bawah pengguna semasa dan mencipta pintasan Menu Mula; pintasan desktop adalah pilihan. Untuk ZIP mudah alih, ekstrak semuanya dan jalankan `lvyu.exe` bersama `data/` serta DLL di direktori yang sama. |
| **Android** | Muat turun APK dari [halaman muat turun](https://tsi-k.github.io/lvyu/download.html) | Benarkan pemasangan daripada sumber tidak diketahui apabila diminta. |
| **Web** | Buka [aplikasi dalam talian](https://tsi-k.github.io/lvyu/) atau muat turun pek Web luar talian dari Releases | Chrome atau Edge yang terkini disyorkan. Rakaman mikrofon memerlukan HTTPS atau localhost. |

- v0.9.9 hanya menerbitkan aset berversi: `lvyu-android-<versi>.apk`, `lvyu-windows-setup-<versi>.exe`, `lvyu-windows-<versi>.zip` dan `lvyu-web-<versi>.zip`. Alias tanpa versi dibuang; kemas kini terbina memerlukan pemasang berversi tepat dan SHA-256 daripada `Tsi-K/lvyu`, tanpa sandaran repo lama.
- **Data Windows:** pelancaran pertama menggabungkan akaun, kemajuan dan model selamat lama `%APPDATA%\Luyu\Luyu` ke `%APPDATA%\Lvyu\Lvyu`, menyandarkan keutamaan sedia ada, mengarkibkan folder lama dan tidak berulang. Pelancar `luyu.exe` lama tidak diedarkan.
- **Android:** `applicationId` kini `my.lvyu.lvyu`, sepadan dengan jenama dan penandatangan. Ini identiti baharu; ruang peribadi `my.luyu.luyu` tidak boleh berhijrah automatik, jadi simpan data lama penting sebelum memasang.
- Pemasang belum ditandatangani secara komersial. Jika SmartScreen memberi amaran pada pelancaran pertama, pastikan fail datang daripada GitHub Release projek ini sebelum meneruskan.

Untuk mengehos sendiri versi Web, ekstrak arkib Web luar talian ke direktori statik dan hidangkannya melalui HTTP:

```bash
python -m http.server 8080
```

Kemudian buka `http://localhost:8080`. Jangan buka `index.html` melalui `file://`: pelayar mengehadkan aset dan akses mikrofon di situ.

## Kandungan sepintas lalu

| Modul | Saiz | Butiran |
| --- | --- | --- |
| Ungkapan harian | 264 ayat | 19 kumpulan umum, 7 kumpulan peranan (12 ayat setiap satu) dan 2 kumpulan "Lain-lain" |
| Penerangan berpanduan | 48 skrip / 258 ayat | Setiap skrip mempunyai gambar, pinyin, terjemahan dan audio demo |
| Dialog situasi | 24 senario / 120 pertukaran | Foto topik, avatar watak lukisan tangan dan jawapan pilihan |
| Latihan bertutur | 126 tugasan | 80 soal jawab pantas, 40 tugasan pembentangan, 6 tugasan itinerari |
| Kosa kata | 300 perkataan | Buku kosa kata dan ulang kaji berselang |

Empat modul pembelajaran mengandungi 768 item, atau 1,068 termasuk senarai kosa kata. Aplikasi turut menyertakan 1,239 klip audio demo, 72 gambar berlesen dan 13 nod cabaran (99 langkah latihan termasuk latihan tambahan). Kandungan boleh diselenggara melalui `content/source/lvyu_content.xlsx` dan `content/source/v093_*.json`, kemudian dijana ke `assets/content/*.json` dengan `tools/content_build.py`. Lihat [Panduan kandungan](docs/CONTENT.md) untuk medan dan peraturan pengesahan.

## Pembangunan tempatan

Flutter diperlukan. Toolchain yang disahkan ialah **Flutter 3.50.1 / Dart 3.14.0**.

```bash
git clone https://github.com/Tsi-K/lvyu.git
cd lvyu
flutter pub get

# Pilihan: ambil runtime inferens pada peranti untuk binaan asli
python tools/fetch_ai_runtime.py
python tools/fetch_ai_android_runtime.py

flutter run -d chrome     # Web
flutter run -d windows    # Windows desktop
flutter run -d android    # Peranti atau emulator Android
```

- Binaan desktop Windows memerlukan Visual Studio 2022 dengan beban kerja **Pembangunan desktop menggunakan C++**.
- Binaan Android memerlukan Android SDK; CI menggunakan Java 17.
- Selepas mengubah kandungan, jalankan `python tools/content_build.py` untuk bina semula JSON atau `--check` untuk sahkan sahaja (Python 3, `openpyxl`, `pypinyin`).
- Lihat [panduan penerbitan](docs/PUBLISH.md) untuk proses keluaran.

## Seni bina

| Lapisan | Pilihan |
| --- | --- |
| Rangka aplikasi | Flutter / Dart, satu pangkalan kod untuk Windows, Android dan Web |
| Keadaan dan UI | `InheritedNotifier`, `ChangeNotifier` dan widget Material terbina; tiada rangka pengurusan keadaan atau UI pihak ketiga |
| Saluran kandungan | Python menjana JSON daripada sumber terpilih; Dart menghurai, mengesahkan dan memperoleh hubungan antara modul dalam `lib/content/` |
| Audio dan pemarkahan | Main balik dan rakaman asli melalui `audioplayers` dan `record`; Web menggunakan `web/lvyu_audio.js`; skor berdasarkan penjajaran pinyin, liputan isi utama dan isyarat jeda/kelajuan daripada transkripsi pada peranti |
| Pengecaman pertuturan pada peranti | `sherpa_onnx` menjalankan model luar talian Paraformer / SenseVoice secara tempatan; model dimuat turun dan disahkan atas permintaan |
| Model bahasa pada peranti | Ikatan FFI nipis buatan sendiri kepada `llama.cpp` (MIT); runtime CPU disertakan untuk Windows x64 dan Android arm64-v8a, pemberat dimuat turun atas permintaan |
| Kekal data | `shared_preferences`: pilihan tempatan asli, storan tempatan pelayar di Web |
| Kemas kini | API GitHub Releases; muat turun dalam aplikasi diteruskan selepas dialog ditutup, boleh dijeda, disambung semula dan dipulihkan selepas mula semula, kemudian dipasang melalui pemasang sistem Android atau Inno Setup Windows |

Bacaan lanjut: [Reka bentuk](docs/DESIGN.md), [Aset](docs/ASSETS.md), [Pemarkahan](docs/scoring.md), [AI pada peranti](docs/AI.md), [ASR](docs/ASR.md) dan [Seni bina maklumat](docs/INFORMATION_ARCHITECTURE.md).

## Pengujian

```bash
flutter analyze --no-fatal-infos
flutter test --no-pub
python tools/content_build.py --check
```

Keadaan semasa: analisis statik melaporkan tiada isu; keseluruhan suite ujian melaporkan **722 lulus / 1 dilangkau / 0 gagal** (ujian yang dilangkau memerlukan flag model dalam talian yang eksplisit); pengesahan kandungan melaporkan 0 ralat dan 2 amaran istilah mata wang warisan. Ujian meliputi kandungan dan pengesahan, kursus dan cabaran, pemarkahan audio, keadaan model, kemas kini, UI tiga bahasa, susun atur responsif dan interaksi utama.

## Struktur repositori

```text
.
├── lib/                    # Sumber Flutter (audio / content / core / design / features)
├── assets/                 # JSON kursus, audio demo, gambar dan fon luar talian
├── content/                # Sumber kandungan, tambahan dan laporan pengesahan
├── tools/                  # Skrip binaan / semakan kandungan, audio, gambar dan runtime
├── test/                   # Ujian unit, widget, susun atur dan kandungan
├── web/                    # Entri Web, halaman muat turun, jambatan audio dan tangkapan produk
├── android/ · windows/     # Projek platform dan konfigurasi pembungkusan
├── docs/                   # Dokumentasi reka bentuk, kandungan, aset dan penerbitan serta nota keluaran
├── .github/workflows/      # CI, GitHub Pages dan saluran keluaran
├── CHANGELOG.md            # Sejarah versi
└── LICENSE
```

## Sumbangan dan maklum balas

- **Isu kandungan**: sertakan ID kandungan seperti `gd.klcc` atau `dlg.room` dan cadangan pembetulan anda.
- **Isu UI, rakaman atau pemarkahan**: sertakan platform, versi, peranti atau pelayar, langkah untuk menghasilkan semula, hasil dijangka dan hasil sebenar.
- **Kod dan dokumentasi**: fork daripada `main`, dan jalankan analisis, ujian serta pengesahan kandungan sebelum menghantar.

Maklum balas dialu-alukan melalui [GitHub Issues](https://github.com/Tsi-K/lvyu/issues). Untuk sejarah versi, lihat [CHANGELOG](CHANGELOG.md) dan nota keluaran di [docs/](docs/). Proses keluaran diterangkan dalam [panduan penerbitan](docs/PUBLISH.md).

## Lesen dan penghargaan

- Kod sumber diterbitkan di bawah [Lesen MIT](LICENSE).
- 72 gambar kursus berasal daripada Wikimedia Commons (CC0 / CC BY / CC BY-SA). Lihat [Kredit gambar](docs/IMAGE_CREDITS.md) dan [kredit gambar v0.9.3](docs/IMAGE_CREDITS_V093.md).
- Audio demo ialah bahan sintetik untuk demonstrasi; aset dan runtime pihak ketiga kekal di bawah lesen masing-masing.
- **Asal projek:** Projek kursus *Bahan Pengajaran dan Sumber Pembelajaran Bahasa Cina* di **Universiti Sains dan Teknologi Huazhong**.
