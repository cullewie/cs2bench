# Sonuçlar

Ayarlar girdi gecikmesine göre sıralanmıştır. Ortalama FPS yalnızca ek bilgidir.

- **PC gecikmesi:** CS2'nin girdiyi okumasından karenin ekrana gönderilmesine kadar geçen ortalama süre. Düşük değer iyidir. Yazılımla hesaplanır. Fare ve ekran panelinin süresi dahil değildir. Tıklamadan ekrana gecikme ölçülmedi.
- **Kareden kareye fark:** Art arda iki karenin süre farkı. Düşük değer daha akıcıdır.
- **Ölçüm sapması:** Aynı ayarın koşuları arasında PC gecikmesi 0,06 ms'ye kadar değişti. Bundan küçük farklar ayırt edilemez.

Her fark, aynı testteki kontrol koşularına göredir. Farklı testlerin değerleri birbirine eklenemez. Yöntem: [Ölçüm yöntemi](methodology.md).

## CS2 ayarları

Her satır, tek ayar değiştirilerek alınan 2 veya 3 benchmark kaydının ortalamasıdır. **Kontrol (23–24.12)**, o günlerin ayarlarıyla alınan 37 kaydın ortalamasıdır (PC gecikmesi: 35 kayıt). 25.12 testlerinde kontrol, aynı başlık altındaki kalın satırdır. **p99:** Karelerin %99'unda gecikme bu değerin altındadır. Kayıtlar CapFrameX ile alındı.

23–24.12 kontrol kayıtları gün içinde şu aralıklarda değişti: ortalama FPS 996–1017, %1 low 328–342, %0,1 low 268–300, PC gecikmesi 2,50–2,59 ms. Bu aralığın içindeki bir fark, ayarın etkisi olarak görülemez. 25.12 testlerinde Reflex kapalıydı ve ekran kartı ayarı farklıydı. Bu satırları 23–24.12 satırlarıyla karşılaştırmayın.

<p><img src="img/cs2-gecikme-tr.svg" alt="CS2 ayarları: ortalama ve p99 PC gecikmesi" width="900"></p>

<p><img src="img/cs2-fps-tr.svg" alt="CS2 ayarları: ortalama FPS, yüzde 1 low ve yüzde 0,1 low" width="900"></p>

## Windows ayarları

<p><img src="img/windows-gecikme-tr.svg" alt="Windows ayarları: ortalama ve p99 PC gecikmesi" width="900"></p>

<p><img src="img/windows-fps-tr.svg" alt="Windows ayarları: ortalama FPS, yüzde 1 low ve yüzde 0,1 low" width="900"></p>

## NVIDIA ayarları

<p><img src="img/nvidia-gecikme-tr.svg" alt="NVIDIA ayarları: ortalama ve p99 PC gecikmesi" width="900"></p>

<p><img src="img/nvidia-fps-tr.svg" alt="NVIDIA ayarları: ortalama FPS, yüzde 1 low ve yüzde 0,1 low" width="900"></p>

## Ekran kartı hız aşırtma

<p><img src="img/gpu-gecikme-tr.svg" alt="Hız aşırtma ve güç sınırı: ortalama ve p99 PC gecikmesi" width="900"></p>

<p><img src="img/gpu-capframex-fps-tr.svg" alt="Hız aşırtma ve güç sınırı: ortalama FPS, yüzde 1 low ve yüzde 0,1 low" width="900"></p>

25.12 testinde +425 / +3000, PC gecikmesini 0,15 ms kısalttı. Ölçülen en yüksek kart gücü 190 W'tır, güç sınırına ulaşılmadı. 350 W ile 300 W arasında fark ölçülmedi. Ayrıntı: [Ekran kartı](gpu.md#gecikme-ve-güç-sınırı-2512).

## 51 ayarın karşılaştırması

<p><picture>
<source media="(prefers-color-scheme: dark)" srcset="img/ayarlar-tr-dark.svg">
<img src="img/ayarlar-tr-light.svg" alt="51 ayarın kontrol koşularına göre farkı: PC gecikmesi, kareden kareye fark, yüzde 1 low ve ortalama FPS" width="900">
</picture></p>

Gri bant, kontrol koşularının kendi test ortalamasından en büyük sapmasıdır (PC gecikmesi ±0,05 ms, kareden kareye fark ±%3,4, %1 low ±%0,8, FPS ±%0,8). Bir çubuk, ayarın bütün koşuları bandın aynı tarafında dışarıda kaldığında renklidir. MSAA ve ekran kartı satırları 25.12, diğer satırlar 23–24.12 testlerindendir.

## Gecikmeyi değiştirenler

| Ayar | PC gecikmesi | Gecikme p99 | Kareden kareye fark | FPS |
|---|---|---|---|---|
| [Vulkan (`-vulkan`)](windows.md#cs2-ayarları-capframex-testleri) | **+1,08 ms** | +2,01 ms | +%84 | −%6,0 |
| [HAGS kapalı](windows.md#kurulum-ayarları-capframex-testleri) | **+0,25 ms** | +0,23 ms | −%2 | −%2,5 |
| [Gölge kalitesi Yüksek (Düşük yerine)](windows.md#cs2-ayarları-capframex-testleri) | **+0,25 ms** | +0,46 ms | +%3 | −%6,2 |
| [MSAA 2x (kapalı yerine)](windows.md#msaa) | **+0,24 ms** | +0,38 ms | 0 | −%3,9 |
| [İşlemci boşta kalma kapalı ("idle off")](windows.md#güç-planı) | **+0,15 ms** | +0,23 ms | +%28 | −%7,4 |
| [Ekran kartı hız aşırtma +425 / +3000 (stok saat yerine)](gpu.md#gecikme-ve-güç-sınırı-2512) | **−0,15 ms** | −0,26 ms | +%1 | +%1,4 |
| [NVIDIA kare kuyruğu 2 (1 yerine)](windows.md#nvidia-ayarları-tek-tek-capframex) | **+0,08 ms** | +0,16 ms | 0 | −%0,5 |
| [CS2'yi CPU 0 dışında çalıştırma](windows.md#gecikme-ve-akıcılık) | **−0,07 ms** | +0,05 ms | −%11 | +%2,4 |

Vulkan, HAGS, gölge, MSAA, "idle off" ve hız aşırtma farkları ölçüm sapmasından açıkça büyüktür. Son iki satırın farkı sapma sınırına yakındır. Güç planı satırlarında FPS farkı, oturum içi kaymaya göre düzeltildi.

## Gecikmeyi değiştirmeyenler

**Windows ve CS2**

| Ayar | PC gecikmesi | Gecikme p99 | Kareden kareye fark | FPS |
|---|---|---|---|---|
| [Çekirdek park eden güç planı (RapidOS)](windows.md#güç-planı) | +0,04 ms | 0 | +%15 | −%4,9 |
| [Dengeli güç planı (özel plan yerine)](windows.md#güç-planı) | +0,04 ms | −0,04 ms | −%2 | −%0,5 |
| [Yüksek performans güç planı](windows.md#güç-planı) | +0,03 ms | −0,04 ms | −%1 | −%0,6 |
| [Arka plan uygulamaları Idle önceliğinde](windows.md#arka-plan-uygulamalarının-önceliği-process-lasso-benzeri) | −0,02 ms | −0,11 ms | +%1 | −%0,1 |
| [Win32PrioritySeparation 42 (38 yerine)](windows.md#win32priorityseparation) | 0 | 0 | −%2 | +%0,2 |
| [Win32PrioritySeparation 26 (38 yerine)](windows.md#win32priorityseparation) | −0,02 ms | 0 | −%2 | +%0,4 |
| [Win32PrioritySeparation 24 (38 yerine)](windows.md#win32priorityseparation) | 0 | −0,01 ms | −%2 | +%0,1 |
| [Reflex kapalı](windows.md#cs2-ayarları-capframex-testleri) | −0,02 ms | +0,01 ms | −%6 | +%3,4 |
| [Reflex açık + Boost](windows.md#cs2-ayarları-capframex-testleri) | 0 | −0,04 ms | −%3 | +%0,6 |
| [Oyun Modu kapalı](windows.md#cs2-ayarları-capframex-testleri) | 0 | 0 | +%2 | −%0,6 |
| [Legacy Flip (tam ekran iyileştirmeleri kapalı)](windows.md#cs2-ayarları-capframex-testleri) | −0,04 ms | −0,06 ms | +%11 | +%1,1 |
| [CS2 işlem önceliği Yüksek](windows.md#cs2-ayarları-capframex-testleri) | −0,02 ms | −0,04 ms | −%4 | +%0,8 |
| [`-threads 9 -mainthreadpriority 2`](windows.md#cs2-ayarları-capframex-testleri) | +0,04 ms | +0,09 ms | −%2 | +%0,3 |
| [`-nojoy` grubu](windows.md#cs2-ayarları-capframex-testleri) | −0,03 ms | −0,04 ms | +%1 | −%0,3 |
| [`DevicePriority` ve 0,5 ms zamanlayıcı servisi kapalı](windows.md#kurulum-ayarları-capframex-testleri) | +0,01 ms | +0,11 ms | +%2 | −%0,3 |
| [Oyun ayarları varsayılan](windows.md#kurulum-ayarları-capframex-testleri) (MMCSS, `NetworkThrottlingIndex`, `SwapEffectUpgradeEnable`, `DisableDynamicPstate`) | −0,05 ms | 0 | 0 | −%0,4 |

**NVIDIA** ([ayrıntı](windows.md#nvidia-ayarları-tek-tek-capframex))

| Ayar | PC gecikmesi | Gecikme p99 | Kareden kareye fark | FPS |
|---|---|---|---|---|
| NVIDIA profili sürücü varsayılanında | −0,01 ms | −0,02 ms | −%3 | +%1,0 |
| Threaded optimization On | −0,02 ms | −0,06 ms | 0 | −%0,1 |
| Threaded optimization Off | +0,02 ms | +0,05 ms | −%1 | 0 |
| Kare kuyruğu 3 | 0 | +0,01 ms | +%3 | −%0,8 |
| Kare kuyruğu 4 | +0,02 ms | +0,05 ms | −%1 | −%0,1 |
| rBAR kapalı | +0,04 ms | +0,08 ms | +%1 | −%0,3 |
| Doku filtreleme Performans | +0,02 ms | +0,09 ms | +%4 | −%1,2 |
| Anizotropik filtre uygulama kontrollü (akşam) | −0,03 ms | −0,01 ms | −%4 | +%1,3 |
| Anizotropik filtre uygulama kontrollü (gece) | −0,01 ms | −0,01 ms | +%3 | −%0,1 |
| Kenar yumuşatma uygulama kontrollü (akşam) | +0,04 ms | +0,13 ms | −%4 | +%0,6 |
| Kenar yumuşatma uygulama kontrollü (gece) | −0,02 ms | −0,05 ms | −%1 | +%0,5 |
| Güç modu Adaptif | −0,01 ms | +0,02 ms | +%2 | −%0,5 |
| Negatif LOD Allow | −0,04 ms | +0,04 ms | 0 | 0 |
| Sürücü LOD On | −0,01 ms | 0 | −%2 | +%0,6 |
| Trilinear optimizasyonu Off | +0,01 ms | +0,07 ms | +%3 | −%0,6 |
| Anizotropik filtre optimizasyonu On | −0,01 ms | +0,05 ms | 0 | −%0,2 |
| Anizotropik örnek optimizasyonu On | −0,02 ms | 0 | +%1 | −%0,4 |

**Ekran kartı** ([ayrıntı](gpu.md#gecikme-ve-güç-sınırı-2512))

| Ayar | PC gecikmesi | Gecikme p99 | Kareden kareye fark | FPS |
|---|---|---|---|---|
| Güç sınırı 350 W (300 W yerine) | −0,01 ms | −0,02 ms | −%1 | +%0,3 |

- **Win32PrioritySeparation:** 5 ms'den uzun kareler 38 ile daha azdı. Koşu sayısı bunu kanıtlamak için yetersizdir.
- **NVIDIA:** 2x, 4x, 8x, 12x ve Off [Point] anizotropik filtre değerleri de gecikmeyi değiştirmedi. Tek ayar testlerinde blok başına 2 koşu vardır.
- **[Legacy Flip](windows.md#tam-ekran-iyileştirmelerini-kapatma-legacy-flip):** Ekim ölçümünde kare başlangıcından ekrana geçen süre de aynıydı (+0,02 ms). Kareden kareye fark o testte kaydedilmedi.

## Zaman içinde gecikme ve kare süresi

<p><picture>
<source media="(prefers-color-scheme: dark)" srcset="img/gecikme-zaman-tr-dark.svg">
<img src="img/gecikme-zaman-tr-light.svg" alt="Sekiz ayarda PC gecikmesinin 100 saniyelik benchmark boyunca değişimi" width="900">
</picture></p>

<p><picture>
<source media="(prefers-color-scheme: dark)" srcset="img/kare-suresi-tr-dark.svg">
<img src="img/kare-suresi-tr-light.svg" alt="Deathmatch ve benchmark kayıtlarında kare süresinin zamana göre değişimi" width="900">
</picture></p>

| Kayıt | Süre | FPS | %1 low | %0,1 low | 5 ms üstü kare | 8 ms üstü kare |
|---|---|---|---|---|---|---|
| Deathmatch, fare 8000 Hz (`D2`, `D3`, `D6`) | 120 sn | 822, 781, 791 | 373, 342, 347 | 189, 174, 171 | 44, 50, 52 | 5, 9, 12 |
| Deathmatch, fare 1000 Hz (`D1`, `D4`, `D5`) | 120 sn | 840, 769, 774 | 384, 344, 353 | 200, 192, 212 | 42, 37, 25 | 10, 9, 8 |
| Benchmark, fare 8000 Hz (`G51`) | 100 sn | 1014, 1011, 1014 | 337, 334, 335 | 291, 291, 281 | 1, 0, 2 | 0, 0, 2 |

Uzun kareler işlemci tarafındadır, kaynağı bulunamadı. Bu kayıtlarda CapFrameX sensör okuması açıktı. Deathmatch kayıtlarında oyunun akışı her seferinde farklıdır.

<p><picture>
<source media="(prefers-color-scheme: dark)" srcset="img/gun-boyunca-tr-dark.svg">
<img src="img/gun-boyunca-tr-light.svg" alt="Aynı ayarlarla alınan kayıtların saatlere göre değerleri" width="900">
</picture></p>

## Akıcılık

Karşılaştırılan koşula göre fark. Düşük değer daha akıcıdır ([ölçütler](methodology.md#akıcılık-ölçütleri)).

| Ayar | Kareden kareye fark | Animasyon hatası | Saniyenin en uzun karesi |
|---|---|---|---|
| İşlemci boşta kalma kapalı | **+%28** | **+%22** | +%15 |
| Çekirdek park eden güç planı (RapidOS) | **+%15** | **+%11** | +%9 |
| Ekran kartı hız aşırtma +425 / +3000 | +%1 | +%4 | 0 |
| MSAA 2x (kapalı yerine) | 0 | 0 | 0 |
| Arka plan uygulamaları Idle önceliğinde | +%1 | 0 | +%1 |
| Dengeli, Yüksek performans, Atlas veya "En iyi performans" güç modu (özel plan yerine) | −%2 ile 0 | −%1 ile 0 | −%2 ile +%1 |
| CPU 0 dışlama | **−%11** | **−%6** | −%4 |

CapFrameX sensör okuması ve bindirmesi de uzun karelere yol açar. Kapatılınca benchmark'ta 5 ms'den uzun kare kalmadı ([ayrıntı](windows.md#kurulum-ayarları-capframex-testleri)).

## Güç planı ve arka plan

**Ekim–Kasım grafikleri:** CS2 VProf veya PresentMon ile ölçüldü. CS2, sürücü ve gölge ayarı testler arasında değişti. Yalnızca aynı başlık altındaki satırlar karşılaştırılabilir. Kalın satır, o başlığın kontrolüdür. Parantez içindeki sayı koşu sayısıdır. 23.10 tarihli `G1`, `G2` ve `G4` tek koşuları (örnekleyici açık veya ısınma yok) çizilmedi. Oturumlar arası sapma genellikle ±%0,6, bir kez %1,2 oldu. 23.10 ve sonrasındaki testlerde, "tüm çekirdekler" yazan satır ve başlıklar dışında, CS2 CPU 0 hariç çalıştı. **P1 ve P0,1:** Karelerin %99'u ve %99,9'u bu FPS değerinden hızlıdır. CapFrameX'in %1 low değeriyle aynı hesap değildir.

<p><img src="img/guc-plani-gecikme-tr.svg" alt="Güç planı, CPU 0 ve arka plan önceliği: ortalama ve p99 PC gecikmesi" width="900"></p>

<p><img src="img/guc-plani-fps-tr.svg" alt="Güç planı, CPU 0 ve arka plan önceliği: ortalama FPS, P1 ve P0,1 FPS" width="900"></p>

## Gecikmesi ölçülmeyenler

Bu ayarlarda yalnızca FPS ve kare süresi ölçüldü. Girdi gecikmesine etkileri bilinmiyor. **Sapma içinde**, FPS farkının ayırt edilemediğini gösterir.

### BIOS

<p><img src="img/bios-fps-tr.svg" alt="BIOS ayarları: ortalama FPS ve P1 FPS" width="900"></p>

BIOS testlerinde gecikme ölçülmedi. 18.10 ve 19.10 sonuçları birbiriyle karşılaştırılamaz: ilk gün koşular elle, ikinci gün betikle başlatıldı. Aynı BIOS ayarı ilk gün 868, ikinci gün 912 FPS verdi. LUL: Latency Under Load, MLB: Medium Load Boostit, LLC: Load-Line Calibration. Ayrıntı: [BIOS](bios.md).

| Ayar | Ortalama FPS | Not |
|---|---|---|
| PBO Advanced, PBO Limits Motherboard, Boost Override +200 | **+%3,5** | Üç ayar birlikte değişti. Payları ayrı ölçülmedi. |
| Curve Optimizer All Cores −10 | Sapma içinde | |
| Core Tuning Config for Gaming Level 2 | Doğrulanmadı | |
| DDR5 Nitro Mode 1-3-1 | **−%1,4** | |
| Latency Under Load, Medium Load Boostit, LLC 6 | Sapma içinde | |
| SMT kapalı | Sapma içinde | |
| FCLK 2200 MHz | Sapma içinde (+%0,2) | |
| BCLK 101 MHz | +%0,4 | PCIe saati de artar. 102 açılmadı ([BCLK](bios.md#bclk)). |
| iGPU kapalı, Global C-state Enabled, Power Supply Idle Control Typical (birlikte) | Sapma içinde (+%0,25) | |

### RAM

<p><img src="img/ram-fps-tr.svg" alt="RAM, FCLK ve BCLK: ortalama FPS ve P1 FPS" width="900"></p>

| Ayar | Ortalama FPS | Not |
|---|---|---|
| Kitin kendi EXPO/XMP profili | Ölçülmedi | [RAM](bios.md#varsayılan-kitin-expo-veya-xmp-profili) |
| Elle DDR5-8000 (BIOS 2402'den 2503'e geçişle birlikte) | +%1,2, kesin değil. P1 +%4,3 ve kare süresi p99 −%4,0 kesin. | [DDR5-8000](bios.md#ddr5-8000-ileri-düzey) |
| DDR5-6000 CL28 1:1 (8000 Gear 2 yerine) | Sapma içinde (+%0,2 ile +%0,4) | [DDR5-6000](bios.md#ddr5-6000-11-alternatifi) |
| DDR5-6200 1:1 (6000 yerine) | Sapma içinde (−%0,2) | |
| DDR5-6400 1:1 (aynı zamanlamalar) | Ölçülmedi: iki açılışta iki mavi ekran (`0xA`) | |

### Ekran kartı

Ekim ölçümleri:

<p><img src="img/gpu-fps-tr.svg" alt="Ekran kartı hız aşırtma: ortalama FPS ve P1 FPS" width="900"></p>

<p><img src="img/superposition-tr.svg" alt="Ekran kartı hız aşırtma: Superposition puanları" width="900"></p>

Superposition puanları aynı ayarla bile iki kümeye ayrılır (yaklaşık 16050 ve 16680). Puanı olmayan 7 koşu sürücü hatası veya çökmeyle bitti: [Ekran kartı](gpu.md).

| Ayar | Ortalama FPS | Not |
|---|---|---|
| Hız aşırtma: çekirdek +400, bellek +2750, güç %116 | **+%2,6** (gölge Yüksek ile +425: **+%3,3**) | Günlük değer: +425 / +3000 / %116 ([Ekran kartı](gpu.md#günlük-ayar-msi-afterburner-profil-1)). Gecikmesi 25.12'de ölçüldü ([ölçüm](gpu.md#gecikme-ve-güç-sınırı-2512)). |
| Çekirdek +400, +425 veya +450 | Sapma içinde (±%0,3) | +450 iki kez sürücü hatası verdi |
| Yalnızca bellek (+200'den +2750'ye) | +%0,2 | |
| Core Voltage %100 | Etki yok, +8 W | |
| Undervolt: 3245 MHz @ 990 mV | Aynı, −6 W | Uzun oturumda sürücü hatası ([Undervolt](gpu.md#undervolt-vf-eğrisi)) |
| 990 mV'de 3195 veya 3145 MHz | −%0,4 ile −%0,6 | |
| NVIDIA sürücüsü 621.01 ve 621.12 (617.42 yerine) | −%0,8 ile −%1,3 | CS2 ve Windows da güncellendi ([Sürücü](windows.md#nvidia-sürücüsü-ve-sürücü-ayarları)) |
| NVIDIA Low Latency Mode | Ölçülmedi | Dış veride (cs2kitchen, tıklama-ekran) etkisiz |

### Windows

<p><img src="img/windows-vprof-tr.svg" alt="Ekim ve Kasım Windows ve sürücü testleri: ortalama FPS ve P1 FPS" width="900"></p>

| Ayar | Ortalama FPS | Not |
|---|---|---|
| AtlasOS, ReviOS ve RapidOS ayarları | Sapma içinde (±%0,1) | [Custom OS](windows.md#custom-os-ayarları-atlasos-revios-rapidos) |
| Ethernet Energy Efficient Ethernet kapalı | Ölçülmedi | |

## Darboğaz

- **İşlemci:** CS2 sırasında tüm çekirdekler 5425 MHz'de çalıştı. Güç sınırının yalnızca %7,5'i kullanıldı. Sıcaklık en fazla 60 °C oldu.
- **Ekran kartı:** Kare süresinin (~1,07 ms) ~0,98 ms'inde GPU meşguldür. CPU, kare başına ~0,37 ms GPU'yu bekler. GPU süresinin yalnızca ~%20'si çekirdek saatiyle ölçeklenir. 3170 MHz'in üstünde kazanç ölçülemedi.

## Toplam FPS

| Değişiklik | Önce | Sonra | Fark |
|---|---|---|---|
| BIOS ayarları, CS2 tüm çekirdeklerde (19.10) | 911 | 946 | +%3,8 |
| BIOS ayarları ve CPU 0 dışlama (19.10) | 911 | 970 | +%6,4 |
| CPU 0 dışlama ve ekran kartı hız aşırtma, aynı BIOS (23.10) | 926,8 | 971,4 | +%4,8 |

Satırlar ortak adımlar içerir. Birbirine eklemeyin. BIOS toplamı, artık kullanılmayan Curve Optimizer −10 ve Core Tuning Level 2 adımlarını da içerir. Bu testlerde gecikme ölçülmedi.

## Günler arasındaki farklar

Aynı ayarlarla ölçülen ortalama FPS günden güne değişti. Nedenler ölçüldü:

| Gün | Ortalama FPS | Neden |
|---|---|---|
| 24.10 | 989–996 | Gölge Düşük |
| 25.10 | 950–966 | Arka planda bir uygulama yaklaşık 1 çekirdek kullandı (~−%3, P1 ~−%8) |
| 26.10 | 935–949 | Gölge kalitesi Yüksek (−%4,7). Aynı ayarlarla gece oturumu 935, öğleden sonra 946 ölçüldü (%1,2). Bu farkın nedeni bulunamadı. |
| 02.11 | 927–939 (kayıt) | NVIDIA 621.12, yeni CS2 ve Windows sürümü (26.10'a göre −%0,8). Aynı Windows oturumunda ilk ~40 dakikada %1'e varan düşüş. |
| 03.11 | 913–921 (kayıt, özel plan) | 02.11 ile aynı ayarlar. CS2 açıldıktan sonraki ilk ~30 dakikada %0,6 düşüş. |

BIOS, sürücü, RAM ve CS2 sürümü 24–26.10 arasında değişmedi (26.10'daki RAM testleri hariç). Ayrıntı: [Sapma kaynakları](methodology.md#sapma-kaynakları).

Ham veri: [data/](../data/README.md).

---

[Ana sayfa](../README.md)
