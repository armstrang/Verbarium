# Widget kaca: dari mana angkanya

Widget latihan di layar utama bisa tampil sebagai kertas (seperti dulu) atau sebagai kaca. Widget Android tidak bisa
memburamkan wallpaper di belakangnya (RemoteViews tidak punya blur), jadi "kaca" di Verbarium adalah lapisan berwarna
yang tembus pandang, dengan tepi tipis dan seberkas cahaya di atasnya. Kontrasnya dijamin dengan kepekatan, bukan
dengan blur.

## Kasus terburuk

Launcher memadukan lapisan di ruang sRGB: warna akhir = alfa × kaca + (1 − alfa) × wallpaper. Kasus terburuk untuk
kaca gelap (tulisan terang) adalah wallpaper putih polos; untuk kaca terang (tulisan gelap), wallpaper hitam polos.
Setiap gaya punya **kepekatan minimum**: kepekatan terendah di mana tulisan utama dan tulisan kedua tetap 4,5:1
terhadap kedua kasus itu, termasuk di atas isian tombol pilihan pada kaca terang (putih 40 %).

| Gaya | Warna kaca | Tulisan / tulisan kedua | Minimum | Awal |
|---|---|---|---|---|
| Kaca Asap | #14120E | #FFFFFF / #ECE6D8 | 66 % | 74 % |
| Kaca Susu | #F5F2EA | #1C1B19 / #36322B | 66 % | 78 % |
| Kaca Lilin | #1E1A14 | #F6ECD2 / #EADFC4 | 70 % | 78 % |
| Kaca Lambang | warna gelar, digelapkan 45 % ke hitam | #FFFFFF / #F4EFE4 | 72 % | 80 % |
| Kaca Adaptif | Susu atau Asap, menurut wallpaper | — | 66 % | 78 % |

Penggeser kepekatan berhenti di minimum dan menulis "batas terbaca". Teks kontras tinggi Android memaksa kaca ke 95 %.

## Kenapa tulisan di kaca satu warna

Warna hijau "benar" dan merah "salah" butuh kaca jauh lebih pekat (sekitar 77–80 %) untuk tetap 4,5:1 di atas
wallpaper putih. Karena itu, di kaca, benar dan salah ditandai ✓ dan ✗ serta kata ("Benar", "Jawabannya"), dalam
warna tulisan kaca itu sendiri. Di kertas, warnanya tetap seperti dulu.

## Di mana angkanya hidup

- `mobile/lib/app/widget_glass.dart`: satu-satunya sumber warna, minimum, dan rumus kontras.
- `mobile/test/contrast_test.dart`: membuktikan tiap gaya (dan tiap warna gelar) di minimum dan di nilai awal.
- Aplikasi mengirim warna dan kepekatan yang sudah jadi ke widget lewat `files/widget/deck.json` (`glass`);
  `Glass.kt` hanya mewarnai. Untuk gaya adaptif, kedua kaca dikirim dan widget memilih menurut wallpaper:
  `HINT_SUPPORTS_DARK_TEXT` dari Android 12, luminans warna utama wallpaper sebelumnya, kaca gelap bila tak tahu.
