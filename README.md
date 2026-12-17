# Worderland — Educational Vocabulary RPG

**Worderland** adalah game edukasi 2D bergaya *top-down 3/4* yang mengajak pemain menjelajahi rumah bersama **Mahira** untuk belajar kosakata Bahasa Inggris–Indonesia secara interaktif. Game ini dibangun menggunakan **Godot Engine 4.7.2** (GDScript 2.0) dengan nuansa visual pastel *cozy*, garis tepi cokelat tua (`#5C3D36`), dan antarmuka ramah anak.

---

## Fitur Utama

- **Eksplorasi Rumah 4 Ruangan:** Jelajahi **Kamar Tidur**, **Ruang Tamu**, **Dapur**, dan **Kamar Mandi** dalam satu peta rumah utuh dengan deteksi ruangan otomatis (`Area2D`) dan kedalaman karakter-furnitur berbasis `y_sort_enabled`.
- **12 Benda Interaktif & Kuis Kosakata:** Setiap benda menampilkan kuis 3 pilihan acak lengkap dengan ilustrasi, arti Bahasa Indonesia, dan ekspresi portrait Mahira (`normal`, `senang`, `bingung`, `bangga`). Tidak ada *Game Over*—jika salah, pemain dapat langsung mencoba pilihan lain.
- **Penguncian Progres & Koleksi Kartu Kata:** Benda yang sudah dijawab benar berubah ikonnya menjadi centang, terkunci permanen dari interaksi ulang, dan terbuka di **Koleksi Kartu Kata** (`KAMUSKU` in-game).
- **Penghitung Kesalahan & Rating 1–3 Bintang:** HUD mencatat jumlah jawaban salah (`Salah: X`) yang menentukan perolehan bintang saat menamatkan `12 / 12` kosakata di **Victory Popup**:
  - `0 – 2` salah → **3 Bintang**
  - `3 – 5` salah → **2 Bintang**
  - `≥ 6` salah → **1 Bintang**
- **Menu Utama & Pemilihan Tempat:** Dilengkapi `MainMenu` dan `RoomSelectMenu` yang menampilkan area **Rumah** (`TERSEDIA`) serta pratinjau area mendatang **Museum** dan **Sekolah** (`SEGERA HADIR`).
- **Sistem Audio Terpusat:** Musik latar (`bgm_worderland.mp3`) diputar kontinu lintas scene dengan *ducking* saat fanfare kemenangan, efek suara klik/benar/salah/menang, serta kontrol Mute/Unmute yang sinkron di semua layar.

---

## Kontrol Bermain

| Aksi | Input |
| :--- | :--- |
| Gerak 4 Arah | `W` `A` `S` `D`, Tombol Panah (`Arrow Keys`), atau D-Pad di layar |
| Belajar / Interaksi Benda | `Spasi`, `E`, atau `Klik Kiri` langsung pada benda |

---

## Daftar 12 Kosakata

| Ruangan | ID | Bahasa Inggris | Bahasa Indonesia |
| :--- | :--- | :--- | :--- |
| **Kamar Tidur** | `bed` | Bed | Kasur |
| **Kamar Tidur** | `pillow` | Pillow | Bantal |
| **Kamar Tidur** | `bookshelf` | Bookshelf | Rak Buku |
| **Kamar Tidur** | `toy_box` | Toy Box | Kotak Mainan |
| **Ruang Tamu** | `sofa` | Sofa | Sofa |
| **Ruang Tamu** | `table` | Table | Meja Tamu |
| **Ruang Tamu** | `television` | Television | Televisi |
| **Ruang Tamu** | `clock` | Clock | Jam Dinding |
| **Dapur** | `dining_table` | Dining Table | Meja Makan |
| **Dapur** | `refrigerator` | Refrigerator | Kulkas |
| **Kamar Mandi** | `bathtub` | Bathtub | Bak Mandi |
| **Kamar Mandi** | `sink` | Sink | Wastafel |

---

## Struktur Proyek

```text
worderland/
├── project.godot                   # Konfigurasi proyek (1280x720, canvas_items, keep, Autoload)
├── mahira.tscn                     # Scene karakter utama Mahira (CharacterBody2D + 4-way anim)
├── GAME_SPEC.md                    # Dokumen spesifikasi desain game
├── assets/
│   ├── audio/
│   │   ├── bgm/                    # bgm_worderland.mp3
│   │   └── sfx/                    # benar.mp3, salah.mp3, menang.mp3, klik.mp3
│   ├── character/                  # Spritesheet idle & jalan 4 arah Mahira
│   ├── environment/                # main_menu_bg.png, house_floor_empty.png
│   ├── fonts/                      # Fredoka-Bold.ttf, Nunito-Bold.ttf
│   ├── icons/                      # Ikon HUD, bintang 1-3, gembok, speaker, tombol arah, dll.
│   ├── portraits/                  # 4 portrait ekspresi Mahira
│   ├── props/                      # 12 ilustrasi benda kosakata
│   └── ui/                         # Aset menu, thumbnail lokasi, & worderland_theme.tres
├── scenes/
│   ├── MainMenu.tscn               # Menu utama (Main Scene)
│   ├── RoomSelectMenu.tscn         # Pemilihan lokasi (Rumah, Museum, Sekolah)
│   ├── HouseWorld.tscn             # Dunia rumah 4 ruangan + collider + YSortContainer
│   ├── objects/
│   │   └── InteractiveProp.tscn    # Prefab benda interaktif reusable
│   └── ui/
│       ├── GameHUD.tscn            # HUD in-game & mini menu pengaturan/pause
│       ├── IntroPopup.tscn         # Pop-up sapaan awal Mahira
│       ├── QuizPopup.tscn          # Pop-up kuis 3 pilihan kosakata
│       ├── WordCollectionPopup.tscn# Grid koleksi 12 kartu kata in-game
│       └── VictoryPopup.tscn       # Pop-up kemenangan & rating bintang
└── scripts/
    ├── autoload/
    │   └── GameManager.gd          # Autoload: data kosakata, progres, rating, sinyal, audio
    ├── mahira.gd                   # Gerak 4 arah, freeze saat pop-up, & dukungan D-Pad
    ├── main_menu.gd
    ├── room_select_menu.gd
    ├── house_world.gd
    ├── interactive_prop.gd
    └── ui/                         # Skrip HUD & 4 pop-up gameplay
```

---

## Cara Menjalankan

1. Pastikan **Godot Engine 4.7.2** (atau versi Godot 4.x yang kompatibel) sudah terpasang.
2. Clone repository ini:
   ```bash
   git clone https://github.com/zhafraz/worderland-godot.git
   ```
3. Buka **Godot Project Manager** → klik **Import** → pilih file `project.godot` di folder proyek.
4. Jalankan proyek dengan menekan **F5** (scene awal otomatis mengarah ke `res://scenes/MainMenu.tscn`).

---

## Tim & Versi

- **Tim:** YOKS IKI REKS
- **Versi:** `v1.0`
