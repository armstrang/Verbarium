# Widget kaca: dari mana angkanya

Widget latihan di layar utama bisa tampil sebagai kertas (seperti dulu) atau sebagai kaca. Widget Android tidak bisa
memburamkan wallpaper di belakangnya (RemoteViews tidak punya blur), jadi "kaca" di Verbarium adalah lapisan berwarna
yang tembus pandang, dibentuk meniru Liquid Glass iOS 27 sejauh yang bisa tanpa blur: sudut 26 dp, kilau di dalam
kaca (putih 10 % di atas, hitam 10 % di bawah, `w_glass_sheen.xml`), tepi tipis, tepi kilau yang paling terang di
kiri atas lalu memudar ke kanan bawah (`w_glass_rim.9.png`, gambar 9-patch yang digambar oleh
`content/tools/make_widget_glass.py`; jangan diedit tangan), dan tombol pilihan berbentuk kapsul kaca tipis.
Kontras dijaga dengan tiga hal: bayangan (halo) di tiap huruf, kepekatan kaca, dan pembacaan warna wallpaper.

## Rumusnya

Launcher memadukan lapisan di ruang sRGB: warna akhir = alfa × kaca + (1 − alfa) × wallpaper. Tulisan diukur dengan
rasio kontras WCAG, minimal 4,5:1, untuk tulisan utama dan tulisan kedua, di atas kaca dan di atas isian kapsul
pilihan (putih 10 % di kaca gelap, 40 % di kaca terang). Kilau di dalam kaca dihitung sebagai selubung 10 % warna
yang melawan tulisan (putih di belakang tulisan terang, hitam di belakang tulisan gelap).

**Halo.** Di kaca, tiap huruf punya bayangan tipis, blur sekitar 1 dp dengan kekuatan 55 %, tanpa geser: hitam di
bawah tulisan terang, putih di bawah tulisan gelap. Sengaja tipis supaya tulisan terasa menyatu dengan kaca (pilihan
Josh, 1 Des 2026). Dalam rumus, halo dihitung sebagai selubung 20 % warna bayangan yang menutup latar tepat di samping
huruf (`WidgetGlass.halo`). Ini model, bukan pengukuran: perkiraan yang ditinggalkan blur 1 dp Android di tepi
goresan huruf 13–18 sp. Bayangan teks hanya bisa dipasang lewat XML, jadi kaca gelap dan kaca terang punya layout
sendiri (`practice_widget_dark.xml`, `practice_widget_light.xml`), dibuat oleh `content/tools/make_widget_layouts.py`
dari `practice_widget.xml`; `widget_layout_test` menolak bila keduanya tertinggal. Kapsul pilihan yang dipilih
dibuat padat dengan tepi tebal, supaya halo tidak mengaburkan tulisannya.

**Wallpaper.** Dari Android 8.1, widget membaca tiga warna utama wallpaper (`WallpaperColors`, tanpa izin). Karena
wallpaper lebih dari tiga warna, tiap warna juga didorong 25 % ke kasus terburuk (ke putih untuk kaca gelap, ke
hitam untuk kaca terang) sebelum dipercaya. Kaca dibuat sepekat yang dibutuhkan warna-warna itu, tidak lebih
(`WidgetGlass.need`, diulang langkah demi langkah di `Glass.kt`). Kaca Adaptif memilih kaca susu atau kaca asap,
mana yang bisa lebih bening di wallpaper itu. Bila wallpaper tidak memberi warna (Android lebih lama, wallpaper
hidup tertentu), kaca memakai kepekatan yang terbaca di putih polos dan hitam polos.

Widget tidak diperbarui berkala, jadi wallpaper baru terlihat pengaruhnya pada jawaban berikutnya di widget atau
saat aplikasi dibuka.

## Angkanya

| Gaya | Warna kaca | Tulisan / tulisan kedua | Tanpa info wallpaper | Awal |
|---|---|---|---|---|
| Kaca Asap | #14120E | #FFFFFF / #ECE6D8 | 66 % | 40 % |
| Kaca Susu | #F5F2EA | #1C1B19 / #36322B | 59 % | 40 % |
| Kaca Lilin | #1E1A14 | #F6ECD2 / #EADFC4 | 71 % | 40 % |
| Kaca Lambang | warna gelar, digelapkan 45 % ke hitam | #FFFFFF / #F4EFE4 | 71 % | 40 % |
| Kaca Adaptif | Susu atau Asap, mana yang lebih bening | — | 66 % | 40 % |

Penggeser kepekatan turun sampai 30 % (`WidgetGlass.least`); di bawah itu bukan kaca lagi, hanya tulisan di atas
wallpaper. Bila pilihannya di bawah angka "tanpa info wallpaper", halaman menulis bahwa kaca akan menebal sendiri di
wallpaper terang. Di wallpaper gelap, kaca asap tetap 30 %. Teks kontras tinggi Android memaksa kaca ke 95 %.

Sebelumnya (tanpa halo, tanpa membaca wallpaper) angkanya 66–72 %. Dengan kilau dan kapsul gaya iOS serta halo yang
dibuat tipis, angka tanpa-info naik ke 59–71 %; di wallpaper gelap kaca tetap bisa 30 %, dan Kaca Adaptif memilih
kaca susu di wallpaper terang sehingga tetap bening di sana.

## Pratinjau di wallpapermu

Halaman Widget di Pengaturan juga menanyakan tiga warna utama wallpaper ke Android (`wallpaperColors` di kanal
native, tanpa izin, tidak disimpan) dan menampilkan widget di atasnya dengan kepekatan yang benar-benar dipakai.
Bila kaca pilihan harus lebih pekat dari 65 % di sana, satu baris menawarkan gaya yang bisa paling bening (minimal
8 poin lebih bening), cukup diketuk.

## Kenapa tulisan di kaca satu warna

Warna hijau "benar" dan merah "salah" butuh kaca jauh lebih pekat untuk tetap 4,5:1 di atas wallpaper putih. Karena
itu, di kaca, benar dan salah ditandai ✓ dan ✗ serta kata ("Benar", "Jawabannya"), dalam warna tulisan kaca itu
sendiri. Di kertas, warnanya tetap seperti dulu.

## Di mana angkanya hidup

- `mobile/lib/app/widget_glass.dart`: warna, angka, dan rumus kontras; satu-satunya sumber.
- `mobile/test/contrast_test.dart`: tiap gaya (dan tiap warna gelar) terbaca di angka tanpa-info pada putih dan hitam
  dan tidak lebih bening dari perlu; untuk 400 wallpaper acak, kepekatan yang dipilih `need` tetap 4,5:1.
- Aplikasi mengirim warna, kepekatan pilihan, dan angka rumus (`least`, `top`, `halo`, `sheen`, `margin`, dan per kaca `fill`, `floor`)
  ke widget lewat `files/widget/deck.json` (`glass`); `Glass.kt` membaca wallpaper dan menghitung kepekatannya.
