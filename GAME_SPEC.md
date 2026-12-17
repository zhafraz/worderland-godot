# GAME SPECIFICATION: WORDERLAND (Godot 4)

## 1. Gambaran Umum
- **Judul Game:** Worderland — Educational Vocabulary RPG (Bahasa Inggris - Indonesia).
- **Engine:** Godot 4.x (GDScript 2.0, gunakan static typing).
- **Genre & Sudut Pandang:** 2D 3/4 Top-Down Exploration & Vocabulary Quiz.
- **Target Visual:** Cozy pastel anime/chibi, garis tepi tebal cokelat tua (`#5C3D36`), tombol bergaya glossy beveled cushion pastel, bersih dan ramah anak.
- **Resolusi Target:** 1280x720 (Stretch Mode: `canvas_items`, Aspect: `keep`).

## 2. Kondisi Proyek Saat Ini (JANGAN DIRUSAK)
- Karakter utama **Mahira** sudah memiliki scene `res://mahira.tscn` dan skrip `res://scripts/mahira.gd` (CharacterBody2D dengan 4-way movement + idle animation + Camera2D).
- Aset sudah tersedia di dalam `res://assets/` (`character/`, `environment/`, `props/`, `ui/`, serta audio jika ada).
- **ATURAN WAJIB AGENT:**
  1. Selalu scan isi `res://assets/` dan `project.godot` terlebih dahulu sebelum menulis path resource. Jangan mengarang nama file aset.
  2. Jangan menimpa atau menghapus animasi di `mahira.tscn`. Jika perlu menambah fitur pada Mahira (misalnya freeze gerak saat pop-up terbuka atau dukungan D-Pad), edit `mahira.gd` secara aman tanpa menghilangkan kalibrasi animasi yang sudah ada.
  3. Gunakan arsitektur scene modular dan Autoload (`GameManager.gd`).
  4. Untuk depth karakter vs furnitur, wajib aktifkan `y_sort_enabled = true` pada node penampung karakter dan furnitur.

## 3. Alur Lengkap Game (Flow)
1. **Main Menu (`res://scenes/MainMenu.tscn`)**
   - Latar ilustrasi kamar pastel + judul `WORDERLAND` + karakter Mahira.
   - Tombol: `MULAI BERMAIN` (langsung masuk ke peta rumah 4 ruangan), `KAMUSKU` (buka layar kamus lengkap), `KELUAR`. (Tombol `PILIH RUANGAN` boleh disiapkan opsional / disabled "Segera Hadir" untuk ekspansi map masa depan seperti Museum).
   - Pojok kanan atas: tombol Mute/Unmute Audio dan tombol Pengaturan.
2. **Menu Kamusku Awal (`res://scenes/KamuskuMenu.tscn`)**
   - Diakses dari Main Menu. Menampilkan **seluruh 12 benda** langsung terbuka (gambar benda, kata Inggris, arti Indonesia, tag ruangan, dan tombol speaker untuk memutar pengucapan bahasa Inggris).
   - Tombol `KEMBALI` ke Main Menu.
3. **Gameplay Utama (`res://scenes/HouseWorld.tscn`)**
   - **Satu peta rumah utuh** berisi 4 ruangan yang terhubung lewat celah pintu: **Kamar Tidur**, **Ruang Tamu**, **Dapur**, dan **Kamar Mandi**.
   - **Pop-up Intro Awal:** Otomatis muncul sekali saat masuk `HouseWorld.tscn` ("Petualangan Kosa Kata", sapaan Mahira, info kontrol `WASD / Panah: Jalan`, `SPASI / Klik Benda: Belajar`, tombol `Mulai Bermain!`). Saat pop-up aktif, gerak Mahira dikunci.
   - **Deteksi Ruangan Otomatis:** Gunakan `Area2D` di masing-masing ruangan agar label ruangan di HUD kanan atas otomatis berubah sesuai posisi Mahira.
   - **Interaksi 12 Benda Kuis:**
     - Setiap benda interaktif memiliki penanda ikon bintang kuning (belum selesai) yang berubah menjadi centang hijau setelah dijawab benar.
     - Mendekati benda memunculkan prompt interaksi (atau mengaktifkan tombol `BELAJAR` di kanan bawah) dan benda juga bisa diklik langsung saat dekat.
     - Menekan `Spasi` / `E` / tombol `BELAJAR` membuka **Pop-up Kuis Kosa Kata**.
4. **Pop-up Kuis Kosa Kata (`res://scenes/ui/QuizPopup.tscn`)**
   - Header nama ruangan (`Kamar Tidur • Kuis Kosa Kata`) + tombol tutup `X`.
   - Portrait Mahira (berubah ekspresi: normal / senang saat benar / bingung ramah saat salah) + balon dialog feedback.
   - Kartu benda di kiri (ilustrasi benda + nama bahasa Indonesia).
   - 3 tombol pilihan jawaban bahasa Inggris di kanan (warna pastel hijau, kuning, biru). Tidak ada Game Over; jika salah, pemain bisa langsung mencoba lagi.
   - Jika benar: skor bintang +1, tanda bintang benda berubah jadi centang hijau, kata terbuka di `Koleksi Kartu Kata`, muncul tombol `Lanjut Jelajah ->`.
   - Tombol `Dengar Pengucapan` untuk memutar audio pelafalan bahasa Inggris.
5. **HUD In-Game (`res://scenes/ui/GameHUD.tscn` - CanvasLayer)**
   - Kiri atas: Badge bintang (`0 / 12`) + tombol `KAMUSKU` (membuka **Pop-up Koleksi Kartu Kata**).
   - Kanan atas: Pill nama ruangan aktif + tombol Audio + tombol Pengaturan/Pause (dengan opsi kembali ke Menu Utama).
   - Kiri bawah: D-Pad 4 arah yang benar-benar berfungsi saat ditekan/tahan (mouse & touch).
   - Kanan bawah: Tombol bulat `BELAJAR` (interaksi dengan benda terdekat).
6. **Pop-up Koleksi Kartu Kata In-Game (`res://scenes/ui/WordCollectionPopup.tscn`)**
   - Berbeda dengan Kamusku di Main Menu: di dalam game, kartu benda yang **belum ditemukan/dijawab** tampil tertutup bertanda `?` / `???` beserta nama ruangannya.
   - Kartu yang sudah dijawab benar tampil terbuka (gambar + Inggris + Indonesia + klik untuk dengar audio).
7. **Pop-up Kemenangan (`res://scenes/ui/VictoryPopup.tscn`)**
   - Otomatis muncul setelah skor mencapai `12 / 12` dan pemain menutup kuis terakhir.
   - Menampilkan 3 bintang emas, teks `SELAMAT!`, Mahira merayakan, ringkasan `12 / 12 Bintang Terkumpul` & `12 Kosa Kata Dikuasai`, serta 3 tombol: `MAIN LAGI` (reset progres & mulai ulang), `KAMUSKU` (lihat koleksi), dan `MENU UTAMA`.

## 4. Data 12 Kosakata Default (Data-Driven di `GameManager.gd`)
1. `bed` — Kamar Tidur — Bed / Kasur (pengecoh: Sofa, Table)
2. `pillow` — Kamar Tidur — Pillow / Bantal (pengecoh: Blanket, Bed)
3. `bookshelf` — Kamar Tidur — Bookshelf / Rak Buku (pengecoh: Wardrobe, Desk)
4. `toy_box` — Kamar Tidur — Toy Box / Kotak Mainan (pengecoh: Pillow, Carpet)
5. `sofa` — Ruang Tamu — Sofa / Sofa (pengecoh: Chair, Bed)
6. `table` — Ruang Tamu — Table / Meja Tamu (pengecoh: Television, Clock)
7. `television` — Ruang Tamu — Television / Televisi (pengecoh: Lamp, Mirror)
8. `clock` — Ruang Tamu — Clock / Jam Dinding (pengecoh: Window, Picture)
9. `dining_table` — Dapur — Dining Table / Meja Makan (pengecoh: Stove, Sink)
10. `refrigerator` — Dapur — Refrigerator / Kulkas (pengecoh: Oven, Cupboard)
11. `bathtub` — Kamar Mandi — Bathtub / Bak Mandi (pengecoh: Sink, Shower)
12. `sink` — Kamar Mandi — Sink / Wastafel (pengecoh: Bathtub, Mirror)

*(Sesuaikan daftar 12 benda di atas dengan aset prop yang benar-benar ada di `res://assets/props/` saat tahap audit).*

## 5. Standar UI Godot (`Theme` & `StyleBoxFlat`)
- Jika tombol memakai aset gambar, gunakan `TextureButton`. Jika memakai UI native Godot agar teks dinamis, buat `Theme` terpusat (`res://assets/ui/worderland_theme.tres`) dengan:
  - Border/outline `#5C3D36` ketebalan `3-4 px`.
  - Sudut membulat (`corner_radius = 16-24 px`), drop shadow halus di bawah untuk efek bevel.
  - Palet tombol: Mint (`#B8E6C9`), Kuning (`#FDE696`), Pink/Lavender (`#F5B8D1`), Biru Langit (`#CBE6FA`), Krem Panel (`#FFFBF0`).
