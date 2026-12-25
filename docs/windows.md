# Windows ve CS2 ayarları

Windows 11 Pro (derleme 26300) ve CS2 için uygulanan ayarlar. BIOS ayarlarından sonra uygulayın. Öncelik girdi gecikmesi ve kararlı kare süresidir. Ortalama FPS yalnızca ek bilgidir.

**PC gecikmesi**, CS2'nin girdiyi okumasından karenin ekrana gönderilmesine kadar geçen süredir. Yazılımla hesaplanır. Fare ve ekran panelinin süresi dahil değildir. Aynı ayarın koşuları arasında 0,06 ms'ye kadar değişir. Bundan küçük farklar ayırt edilemez.

## Windows

| Ayar | Bu sistemdeki değer | Değişince ölçülen fark |
|---|---|---|
| Donanım hızlandırmalı GPU zamanlaması (HAGS) | **Açık** (Ayarlar → Sistem → Ekran → Grafik) | Kapalıyken PC gecikmesi **+0,25 ms** ([ölçüm](#kurulum-ayarları-capframex-testleri)) |
| Güç planı | **Dengeli**. Çekirdek park etme kapalı, işlemci boşta kalma açık. | İşlemci boşta kalma kapalıyken PC gecikmesi **+0,15 ms**. Çekirdek park edince kareden kareye fark **+%15** ([Güç planı](#güç-planı)). |
| CS2 gölge kalitesi | **Düşük** | Yüksek iken PC gecikmesi **+0,25 ms** ([ölçüm](#cs2-ayarları-capframex-testleri)) |
| CS2 MSAA | **Kapalı** | 2x iken PC gecikmesi **+0,24 ms** ([ölçüm](#msaa)) |
| CS2 grafik API'si | **DX11** (varsayılan) | Vulkan ile PC gecikmesi **+1,08 ms** ([ölçüm](#cs2-ayarları-capframex-testleri)) |
| NVIDIA kare kuyruğu | **1** | 2 iken PC gecikmesi **+0,08 ms** ([NVIDIA](#nvidia-ayarları-tek-tek-capframex)) |
| Kesme yerleşimi (Interrupt Affinity) | Varsayılan | Ölçülmedi. GPU ve USB DPC işi zaten CPU 0'da çalışır ([DPC](#dpc-ve-kesme-gecikmesi)). |
| Win32PrioritySeparation | Varsayılan (2 veya 38) | 42, 26 ve 24 gecikmeyi değiştirmedi ([ölçüm](#win32priorityseparation)) |
| Tam ekran iyileştirmeleri (yalnızca `cs2.exe`) | Açık (Windows varsayılanı) | Kapalıyken (Legacy Flip) PC gecikmesi sapma içinde, kareden kareye fark **+%11**, FPS +%1,1 ([ölçüm](#cs2-ayarları-capframex-testleri)) |
| CS2'yi CPU 0 dışında çalıştırma | Kullanılmıyor | PC gecikmesi −0,07 ms (sapma sınırında), kareden kareye fark −%11 ([adımlar](#cs2yi-cpu-0-dışında-çalıştırma)) |
| Oyun Modu | Açık veya kapalı | PC gecikmesi ve akıcılık aynı ([ölçüm](#cs2-ayarları-capframex-testleri)) |
| İşlem önceliği | Normal | Yüksek öncelik PC gecikmesini değiştirmedi ([ölçüm](#cs2-ayarları-capframex-testleri)) |
| Bellek Bütünlüğü (HVCI) | Açık | FACEIT için gerekir |
| Ethernet: Energy Efficient Ethernet | Kapalı (Aygıt Yöneticisi → ağ bağdaştırıcısı → Gelişmiş) | Ölçülmedi. Bağlantı kısa bir süre kopar. |

## DPC ve kesme gecikmesi

**Sonuç:** Sürücü gecikmesi temizdir: CS2 sırasında en uzun DPC 395 µs, en uzun kesme 156 µs, 500 µs üstü olay yok.

**DPC ve kesme süreleri** ([`Measure-DpcLatency.ps1`](../scripts/windows/Measure-DpcLatency.ps1), LatencyMon'un ölçtüğü değerler, kurulum gerekmez):

| Durum | DPC/sn | En uzun DPC | En uzun kesme | 500 µs üstü | CPU 0 zamanı |
|---|---|---|---|---|---|
| Boşta, 60 sn | 1859 | 131 µs (nvlddmkm) | 72 µs | 0 | %2,4 |
| CS2 benchmark | 9754 | 395 µs (nvlddmkm, dxgkrnl) | 156 µs | 0 | %23,2 |

- CS2 sırasında CPU 0 zamanının %23'ü ekran kartı DPC ve kesmelerine gider. Diğer çekirdeklerde bu oran ~%0'dır.
- Kesmeleri başka bir çekirdeğe taşımayın. Bu iş o zaman CS2'nin çekirdeklerine biner.

**Hangi çekirdekte çalışır:** [`Measure-InterruptLoad.ps1`](../scripts/windows/Measure-InterruptLoad.ps1) ile CPU başına kesme ve DPC sayısı ölçüldü:

- CS2 benchmark sırasında saniyede yaklaşık 9700 DPC oluştu. Bunların %99'dan fazlası CPU 0'da çalıştı.
- CPU 0 zamanının yaklaşık %24'ü kesme ve DPC işine gitti.
- Fare hareket edince (8000 Hz) saniyede yaklaşık 4300 ek DPC oluştu. Bunların hepsi CPU 0'da çalıştı.
- Diğer çekirdeklerde DPC yok denecek kadar azdı.

Windows, GPU ve USB işini zaten CPU 0'da çalıştırır. Bu nedenle kesmeleri kayıt defteriyle CPU 0'a bağlamak yeni bir şey değiştirmez. CS2'yi [CPU 0'dan uzak tutmak](#cs2yi-cpu-0-dışında-çalıştırma) bu işi oyundan ayırır.

## Kurulum ayarları: CapFrameX testleri

23.12'de cullewie-s-apps kurulumunun Windows ve NVIDIA ayarları CapFrameX 1.9.3 ile ölçüldü. Her testte ayarlar geçici olarak varsayılana alındı ve sonra geri yüklendi.

**Koşullar:** Benchmark haritası aynıdır. Her blok yeni bir CS2 işlemi, 1 ısınma ve 3 kayıt koşusudur. Her kayıt 100 saniyedir. Sürücü 621.47, ekran kartı stok (2782 MHz), CS2 tüm çekirdeklerde (`0xFFFF`), 1280 × 960, gölge Düşük, MSAA kapalı, Reflex açık, Oyun Modu açık, fare 8000 Hz. Koşullar ve ölçüm aracı farklı olduğu için değerler bu sayfadaki diğer testlerle karşılaştırılamaz.

| Oturum | Durum | PC gecikmesi (ortalama / p99) | 5 ms üstü kare (koşu koşu) | Kare süresi p99 | %1 low | FPS | CapFrameX sensörü |
|---|---|---|---|---|---|---|---|
| `G51` | Mevcut ayarlar | 2,52 / 4,47 ms | 1, 0, 2 | 2,79 ms | 335,3 | 1012,9 | Açık |
| `G52` | NVIDIA profili varsayılan | 2,52 / 4,49 ms | 9, 2, 6 | 2,79 ms | 334,0 | 1021,7 | Açık |
| `G53` | Mevcut ayarlar (NVIDIA geri yüklendi) | 2,53 / 4,54 ms | 0, 0, 3 | 2,79 ms | 335,5 | 1011,1 | Açık |
| `G54` | `DevicePriority` yok, 0,5 ms zamanlayıcı servisi kapalı | 2,54 / 4,61 ms | 1, 19, 1 | 2,79 ms | 328,5 | 1009,1 | Açık |
| `G55` | Mevcut ayarlar | 2,54 / 4,48 ms | 0, 0, 0 | 2,76 ms | 340,8 | 1013,7 | **Kapalı** |
| `G56` | HAGS kapalı | **2,79 / 4,71 ms** | 7, 0, 2 | 2,76 ms | 338,4 | **988,3** | Kapalı |
| `G57` | Oyun ayarları varsayılan | 2,50 / 4,48 ms | 2, 0, 0 | 2,80 ms | 335,0 | 1009,8 | Kapalı |

`G57`'de varsayılana alınan ayarlar: `SystemResponsiveness` 20, `NetworkThrottlingIndex` 10, `Tasks\Games` için `Priority` 2 ve `Scheduling Category` Medium, `DirectXUserGlobalSettings` ve `DisableDynamicPstate` silindi.

- **HAGS:** Kapatınca PC gecikmesi 0,25 ms (%10) uzadı. FPS %2,5 düştü. HAGS açık bütün bloklarda ortalama gecikme 2,47–2,57 ms arasındadır, kapalı blokta 2,78–2,81 ms'dir. Gecikme donanımla ölçülmedi.
- **NVIDIA profili:** Varsayılan profilde PC gecikmesi, p99 ve %1 low aynıdır. FPS %1,0 yüksektir (kare başına ~0,01 ms).
- **`DevicePriority` ve zamanlayıcı servisi:** Ortalama gecikme (+0,01 ms) ve FPS farkı sapma içindedir. 19 takılmanın 16'sı 8 ms'den uzundur ve CapFrameX'in sensör okumasıyla aynı aralıkta oluşur (aşağıda).
- **Oyun ayarları:** Varsayılanlarda gecikme 0,05 ms kısa, %1 low %1,7 ve FPS %0,4 düşüktür. Yönler karışıktır ve farklar bloklar arası sapma kadardır.
- **CapFrameX sensör okuması:** CapFrameX bindirme veya sensör kaydı açıkken sensörleri 250 ms'de bir okur. Benchmark'ta 5 ms'den uzun karelerin çoğu bu okumalara göre sabit bir konumdadır. Okuma kapatılınca (`G55`) üç koşuda da 5 ms'den uzun kare kalmadı, %1 low %1,6 yükseldi. Takılma ölçerken bindirmeyi ve sensör kaydını kapatın.
- **Sınırlar:** Yalnızca NVIDIA testi A-B-A sırasıyla ölçüldü. Diğer testlerde sonda kontrol bloğu yoktur. `G54` ve `G57` birden çok ayarı birlikte değiştirir. Benchmark'ta ağ trafiği, fare hareketi ve başka oyuncu yoktur.
- Aynı gün fare 8000 Hz ve 1000 Hz ile ikişer koşu alındı (`G50`). 1000 Hz koşularından biri baştan sona %5 yavaştı, nedeni bilinmiyor. Diğer üç koşu aynıdır (1008,6–1010,7 FPS).
- Ham veri: [`capframex-runs.csv`](../data/capframex-runs.csv) ve [`capframex/`](../data/capframex), `G50` … `G57`.

## Güç planı

<p><img src="img/guc-plani-fps-tr.svg" alt="Güç planı: ortalama FPS, P1 ve P0,1 FPS" width="900"></p>

<p><img src="img/guc-plani-gecikme-tr.svg" alt="Güç planı: ortalama ve p99 PC gecikmesi" width="900"></p>

**Sonuç:** Dengeli, Yüksek performans ve özel plan arasında gecikme, akıcılık ve FPS farkı sapma içindedir. Çekirdek park eden plan akıcılığı, idle'ı kapatan plan gecikmeyi ve akıcılığı bozdu. Çekirdek park etmenin durumu `powercfg /qh scheme_current sub_processor CPMINCORES` ile görülür: AC değeri `0x00000064` (%100) ise kapalıdır.

03.11'de yedi güç planı koşulu aynı CS2 oturumunda bloklar halinde ölçüldü. Her blok 3 kayıt koşusudur. Başta 2 ısınma koşusu, en sonda başlangıç planıyla bir kontrol bloğu vardır. Her kayıt koşusunda kare süreleri, gecikme ve [akıcılık ölçütleri](methodology.md#akıcılık-ölçütleri) PresentMon ile kaydedildi. İşlemci saatleri ve uyku durumları HWiNFO ile saniyede bir kaydedildi ([`Compare-PowerPlan.ps1`](../scripts/windows/Compare-PowerPlan.ps1)).

**Koşullar** (AC değerleri, `powercfg /qh` ile okundu):

| Blok | Plan | En düşük işlemci durumu | EPP | Çekirdek park etme | İşlemci boşta kalma |
|---|---|---|---|---|---|
| A, H | Bu sistemdeki özel plan (FPSHEAVEN2026, AMD sürümü), kontrol | %100 | 0 | Kapalı | Açık |
| B | Dengeli (Windows varsayılanı) | %0 | 25 | Kapalı | Açık |
| C | Dengeli + "En iyi performans" güç modu (Ayarlar → Sistem → Güç) | %0 | 25 | Kapalı | Açık |
| D | Yüksek performans | %0 | 10 | Kapalı | Açık |
| E | Atlas Power Scheme (Nihai performans kopyası + AtlasOS 0.5.0 ayarları) | %0 | 10 | Kapalı | Açık |
| F | RapidOS 1.3 masaüstü planı (Dengeli kopyası + "En iyi performans" güç modu) | %0 | 20 | **En az %50 çekirdek** | Açık |
| G | Özel plan + idle kapalı ("idle off" planları) | %100 | 0 | Kapalı | **Kapalı** |

**Sonuçlar** (blok ortalaması, 3 koşu):

| Blok | PC gecikmesi | Kareden kareye fark | Animasyon hatası | Saniyenin en uzun karesi | Kare süresi p99 / p99,9 | P1 | Ortalama FPS |
|---|---|---|---|---|---|---|---|
| A: özel plan (başta) | 3,39 ms | 0,252 ms | 0,263 ms | 3,02 ms | 2,69 / 3,20 ms | 337,4 | 919,8 |
| B: Dengeli | 3,45 ms | 0,248 ms | 0,264 ms | 2,97 ms | 2,67 / 3,17 ms | 345,8 | 914,4 |
| C: Dengeli + En iyi performans | 3,44 ms | 0,252 ms | 0,266 ms | 2,98 ms | 2,70 / 3,22 ms | 331,6 | 913,4 |
| D: Yüksek performans | 3,44 ms | 0,251 ms | 0,266 ms | 3,06 ms | 2,70 / 3,21 ms | 350,1 | 911,6 |
| E: Atlas | 3,46 ms | 0,253 ms | 0,266 ms | 2,99 ms | 2,71 / 3,19 ms | 336,0 | 912,3 |
| F: RapidOS | 3,44 ms | **0,291 ms** | **0,294 ms** | **3,29 ms** | **2,98 / 3,49 ms** | 316,9 | **870,6** |
| G: idle kapalı | **3,56 ms** | **0,324 ms** | **0,323 ms** | **3,48 ms** | **3,20 / 3,70 ms** | 302,2 | **847,2** |
| H: özel plan (sonda) | 3,43 ms | 0,256 ms | 0,269 ms | 3,03 ms | 2,73 / 3,25 ms | 335,8 | 913,8 |

**HWiNFO** (koşu penceresi ortalaması):

| Blok | Çekirdek saati: ortalama (en hızlı) | C6'da geçen süre | Efektif saat | Paket gücü | Tctl en yüksek |
|---|---|---|---|---|---|
| A: özel plan (başta) | 5407 (5413) MHz | %0,0 | 2084 MHz | 90,8 W | 64,2 °C |
| B: Dengeli | 5408 (5413) MHz | %0,0 | 2063 MHz | 89,9 W | 64,4 °C |
| C: Dengeli + En iyi performans | 5405 (5414) MHz | %0,0 | 2058 MHz | 89,9 W | 64,4 °C |
| D: Yüksek performans | 5411 (5414) MHz | %0,0 | 2063 MHz | 89,8 W | 64,5 °C |
| E: Atlas | 5400 (5413) MHz | %0,0 | 2067 MHz | 90,8 W | 64,4 °C |
| F: RapidOS | **4530** (5406) MHz | **%32,2** | 2067 MHz | 77,8 W | 63,8 °C |
| G: idle kapalı | **5330** (5333) MHz | %0,0 (C0 %100) | **5297** MHz | **111,1 W** | **68,4 °C** |
| H: özel plan (sonda) | 5411 (5416) MHz | %0,0 | 2084 MHz | 90,8 W | 64,3 °C |

- **Idle kapalı:** Bütün iş parçacıkları sürekli aktif kaldı (C0 %100). Saat 80 MHz düştü (5,33 GHz). Güç 20 W, sıcaklık 4 °C arttı. PC gecikmesi +0,15 ms, kareden kareye fark +%28, animasyon hatası +%22, kare süresi p99 +%18, FPS −%7,4. AtlasOS'un kendi betiği de SMT açıkken idle'ın kapatılmamasını söyler.
- **RapidOS (en az %50 çekirdek):** HWiNFO'daki Core 6 ve Core 7 zamanın %99'unda, Core 4 %59'unda park edildi. CS2'nin işi kalan çekirdeklere yığıldı. PC gecikmesi aynı kaldı, ama kareden kareye fark +%15, animasyon hatası +%11, kare süresi p99 +%10, FPS −%4,9. Paket gücü 13 W düştü.
- **PC gecikmesi:** Özel planda ortalama 0,04 ms (40 µs) kısadır. Koşu aralıkları örtüşür (3,37–3,45 ve 3,42–3,47 ms). Bu fark hissedilmez.
- **Akıcılık:** B, C, D ve E'nin akıcılık ölçütleri, özel planın iki kontrol bloğunun ortalamasından en fazla %2,6 farklıdır. Dengeli her ölçütte biraz daha iyidir (−%0,4 ile −%2,6). Bu fark da sapma içindedir. Özel planın daha akıcı olduğu görülmedi.
- **Özel planın diğer ayarları:** Otonom etkinlik penceresi 1 µs (Dengeli'de 30 ms), boşta kalma yükseltme eşiği %100 ve alçaltma eşiği %0 (çekirdekler sığ uyku durumunda kalır), performans denetim aralığı 5 saniye, boost modu 5. Bu plan fpsheaven'ın Intel ve AMD planlarını içeren paketinden gelir.
- **Oturum içi kayma:** Özel planın iki kontrol bloğu arasında FPS %0,65 düştü (A'dan H'ye). B, C, D ve E son kontrol bloğuna göre +%0,06, −%0,04, −%0,24 ve −%0,17'dir. Doğrusal kayma düzeltmesiyle −%0,45 ile −%0,61 arasındadır. A bloğu, CS2 açıldıktan 21–28 dakika sonra ölçüldü. Bu, oturumun ilk ~40 dakikasındaki düşüşe denk gelir ([Sapma kaynakları](methodology.md#sapma-kaynakları)). Fark ayırt edilemez.
- **Saatler:** B, C, D, E ve kontrol bloklarında 8 çekirdeğin hepsi 5,40–5,41 GHz'de çalıştı. Hiçbir çekirdek C6'ya girmedi. Bu işlemci CPPC otonom kipinde çalışır: saati işlemci seçer. Plan yalnızca alt sınırı, EPP ipucunu, çekirdek park etmeyi ve idle'ı belirler. Microsoft'a göre bu kipte "Aggressive" boost modları ek bir şey yapmaz ([PERFBOOSTMODE](https://learn.microsoft.com/en-us/windows-hardware/customize/power-settings/options-for-perf-state-engine-perfboostmode)). CS2 yükünde planlar saati değiştirmedi. Özel planda efektif saat ~%1 yüksektir, yani çekirdekler biraz daha uzun süre aktif kalır. Olası neden, planın boşta kalma eşikleri ve otonom pencere ayarıdır. Bu fark iki kontrol bloğunda da görülür, ama FPS'e ve akıcılığa yansımadı.
- **Diğer planlar:** "En iyi performans" güç modu Dengeli'den farklı sonuç vermedi. Bu mod, Dengeli'nin kopyası olan RapidOS planında da etkin oldu. Atlas planının işlemci ayarları Yüksek performansla aynıdır. Bu sistemde Yüksek performans ve Nihai performans planlarında en düşük işlemci durumu %0'dır. ReviOS'un "Ultra Performance" planı Nihai performansa eşik ayarları ekler. Bu ayarlar, ReviOS'un kendi koduna göre otonom kipte etkisizdir. Bitsum Highest Performance (Process Lasso) çekirdek park etmeyi kapatır ve işlemciyi taban frekansın altına indirmez. Bu ayarlar özel planda zaten vardır. Bu yüzden ayrıca ölçülmedi.
- **Windows 11 26H2:** Bu sürümde güç planlarında duyurulmuş bir değişiklik yoktur. Yeni "Low Latency Profile", Başlat menüsü, arama veya bir uygulama açılırken işlemciyi 1–3 saniye en yüksek saate çıkarır. Oyun sırasındaki davranışı değiştirmez.
- Ham veri: [`latency-runs.csv`](../data/latency-runs.csv), [`power-plan-cpu.csv`](../data/power-plan-cpu.csv) ve [`windows-gpu-runs.csv`](../data/windows-gpu-runs.csv), `G49`.

## NVIDIA ayarları tek tek: CapFrameX

**Sonuç:** Mevcut ayarlardan daha düşük gecikme veren bir seçenek çıkmadı.

Bütün ayarların ortak grafiği: [Sonuçlar](results.md#51-ayarın-karşılaştırması).

`G52` testinde NVIDIA profilinin tamamı değişti. 23.12 akşamı ve gecesi ayarlar tek tek ölçüldü. Koşullar [kurulum testleriyle](#kurulum-ayarları-capframex-testleri) aynıdır, ancak her blok 2 kayıt koşusudur. CapFrameX sensör okuması kapalıdır. Her testten sonra profil geri yüklendi.

Mevcut değerler: güç modu maksimum performans, doku filtreleme Yüksek performans, negatif LOD Clamp, sürücü LOD kapalı, kare kuyruğu 1, rBAR açık, V-Sync zorla kapalı, shader cache sınırsız, anizotropik filtre Off [Linear], kenar yumuşatma kapalı, threaded optimization Auto.

**Akşam: ayar sürücü varsayılanına alındı**

| Oturum | Durum | PC gecikmesi (ortalama / p99) | 5 ms üstü kare (koşu koşu) | Kare süresi p99 | %1 low | FPS |
|---|---|---|---|---|---|---|
| `G58` | **Mevcut ayarlar** | 2,53 / 4,52 ms | 0, 0 | 2,79 ms | 336,2 | 1015,1 |
| `G59` | Güç modu | 2,54 / 4,56 ms | 0, 0 | 2,80 ms | 336,4 | 1012,0 |
| `G60` | Doku filtreleme kalitesi | 2,51 / 4,46 ms | 0, 0 | 2,77 ms | 339,2 | 1016,8 |
| `G61` | Negatif LOD | 2,53 / 4,51 ms | 0, 0 | 2,79 ms | 336,4 | 1011,0 |
| `G62` | Sürücü LOD | 2,54 / 4,54 ms | 0, 0 | 2,81 ms | 334,5 | 1010,5 |
| `G63` | Kare kuyruğu | 2,55 / 4,54 ms | 0, 0 | 2,80 ms | 336,5 | 1013,1 |
| `G64` | rBAR | 2,54 / 4,52 ms | 0, 0 | 2,79 ms | 337,1 | 1014,2 |
| `G65` | **Mevcut ayarlar** | 2,51 / 4,51 ms | 0, 0 | 2,79 ms | 336,9 | 1013,2 |
| `G66` | V-Sync | 2,52 / 4,52 ms | 0, 0 | 2,78 ms | 338,4 | 1014,4 |
| `G67` | Shader cache | 2,54 / 4,53 ms | 0, 0 | 2,77 ms | 338,7 | 1015,8 |
| `G68` | Anizotropik filtre | 2,50 / 4,51 ms | 0, 0 | 2,77 ms | 338,5 | 1026,7 |
| `G69` | Kenar yumuşatma | 2,57 / 4,65 ms | 0, 0 | 2,79 ms | 336,9 | 1019,8 |
| `G70` | FXAA ve Ansel | 2,53 / 4,48 ms | 0, 0 | 2,79 ms | 338,4 | 1015,0 |
| `G71` | Kalan 21 ayar (birlikte) | 2,52 / 4,47 ms | 0, 0 | 2,78 ms | 338,0 | 1013,4 |
| `G72` | **Mevcut ayarlar** | 2,54 / 4,53 ms | 0, 0 | 2,79 ms | 336,2 | 1012,9 |

**Gece: ayarın diğer seçenekleri**

| Oturum | Durum | PC gecikmesi (ortalama / p99) | 5 ms üstü kare (koşu koşu) | Kare süresi p99 | %1 low | FPS |
|---|---|---|---|---|---|---|
| `G73` | Anizotropik filtre uygulama kontrollü | 2,55 / 4,56 ms | 3, 1 | 2,83 ms | 330,4 | 1003,8 |
| `G74` | Threaded optimization On | 2,54 / 4,52 ms | 2, 6 | 2,83 ms | 330,5 | 1004,2 |
| `G75` | Threaded optimization Off | 2,58 / 4,63 ms | 0, 0 | 2,83 ms | 332,2 | 1005,0 |
| `G76` | **Mevcut ayarlar** | 2,58 / 4,61 ms | 0, 1 | 2,84 ms | 330,5 | 1001,9 |
| `G77` | Kare kuyruğu 2 | 2,63 / 4,74 ms | 0, 3 | 2,84 ms | 330,3 | 999,8 |
| `G78` | Kare kuyruğu 3 | 2,56 / 4,59 ms | 1, 4 | 2,84 ms | 329,5 | 997,0 |
| `G79` | Kare kuyruğu 4 | 2,58 / 4,63 ms | 0, 3 | 2,81 ms | 334,4 | 1004,0 |
| `G80` | rBAR kapalı | 2,59 / 4,65 ms | 5, 7 | 2,85 ms | 326,2 | 1001,9 |
| `G81` | Doku filtreleme Performans | 2,58 / 4,66 ms | 11, 4 | 2,86 ms | 326,4 | 992,6 |
| `G82` | **Mevcut ayarlar** | 2,57 / 4,55 ms | 3, 0 | 2,83 ms | 331,4 | 1004,1 |
| `G83` | Güç modu Adaptif | 2,54 / 4,60 ms | 0, 5 | 2,82 ms | 332,2 | 999,5 |
| `G84` | Trilinear optimizasyonu Off | 2,56 / 4,65 ms | 10, 3 | 2,84 ms | 326,6 | 998,8 |
| `G85` | Anizotropik filtre optimizasyonu On | 2,55 / 4,63 ms | 4, 0 | 2,83 ms | 331,5 | 1003,0 |
| `G86` | Anizotropik örnek optimizasyonu On | 2,54 / 4,58 ms | 0, 3 | 2,81 ms | 333,2 | 1001,3 |
| `G87` | Anizotropik filtre 2x | 2,58 / 4,62 ms | 9, 3 | 2,82 ms | 329,7 | 1006,0 |
| `G88` | Anizotropik filtre 4x | 2,59 / 4,66 ms | 0, 0 | 2,83 ms | 332,8 | 1005,8 |
| `G89` | Anizotropik filtre 8x | 2,56 / 4,55 ms | 0, 7 | 2,82 ms | 332,9 | 1007,9 |
| `G90` | Anizotropik filtre 12x | 2,58 / 4,65 ms | 3, 2 | 2,83 ms | 330,9 | 1008,9 |
| `G91` | **Mevcut ayarlar** | 2,55 / 4,57 ms | 0, 0 | 2,83 ms | 332,2 | 1003,5 |
| `G92` | Anizotropik filtre Off [Point] | 2,55 / 4,61 ms | 2, 0 | 2,81 ms | 333,4 | 1010,5 |
| `G93` | Negatif LOD Allow | 2,52 / 4,61 ms | 3, 8 | 2,81 ms | 331,9 | 1005,1 |
| `G94` | Sürücü LOD On | 2,54 / 4,57 ms | 4, 0 | 2,82 ms | 332,5 | 1010,9 |
| `G95` | Kenar yumuşatma uygulama kontrollü | 2,54 / 4,53 ms | 4, 0 | 2,81 ms | 333,6 | 1010,4 |
| `G96` | **Mevcut ayarlar** | 2,54 / 4,58 ms | 5, 4 | 2,81 ms | 331,4 | 1010,6 |

- **Kare kuyruğu 2:** Ortalama PC gecikmesi 0,08 ms (%3), p99 değeri 0,16 ms uzadı. İki koşusu da kontrol koşularının hepsinden uzundur. 3 ve 4 gecikmeyi değiştirmedi. 2'nin neden 3 ve 4'ten kötü çıktığı bilinmiyor.
- **rBAR kapalı:** Gecikme farkı (+0,04 ms) sapma içindedir. %1 low %1,5 düştü. 8 ms'den uzun kare sayısı 3 ve 7'dir.
- **Doku filtreleme Performans:** Gecikme farkı (+0,02 ms) sapma içindedir. %1 low %1,5, FPS %1,2 düştü.
- **Anizotropik filtre:** Hiçbir değer gecikmeyi değiştirmedi (−0,03 ile +0,04 ms). Uygulama kontrollü değer FPS'i akşam %1,3 artırdı (`G68`), gece artırmadı (−%0,1, `G73`). Kazanç doğrulanmadı. cullewie-s-apps kurulumu 23.12'den beri (`571456b`) bu ayarı uygulama kontrollü bırakır. Bu değer zarar vermez.
- **Kenar yumuşatma uygulama kontrollü:** PC gecikmesi akşam +0,04 ms, gece −0,02 ms'dir. Net fark yok.
- **Diğerleri:** Gecikme farkı en fazla 0,04 ms'dir ve sapma içindedir.
- **Sınırlar:** Blok başına yalnızca 2 koşu vardır. Çok sayıda ayar karşılaştırıldığı için küçük farklar rastlantı olabilir. Mevcut ayarların FPS'i gece boyunca 1001,9 ile 1010,7 arasında değişti ve akşamki değerlerden düşüktü. Nedeni bilinmiyor. Gece bloklarında 5 ms'den uzun kareler mevcut ayarlarla da oluştu (`G96`).
- **Ölçülmeyenler:** Anizotropik filtre 16x ve FXAA Off testleri başlatılamadı. Kalite seçenekleri, V-Sync, G-Sync, FPS sınırı ve Low Latency Mode kapsam dışıydı.
- Ham veri: [`capframex-runs.csv`](../data/capframex-runs.csv) ve [`capframex/`](../data/capframex), `G58` … `G96`.

## CS2 ayarları: CapFrameX testleri

<p><picture>
<source media="(prefers-color-scheme: dark)" srcset="img/gecikme-zaman-tr-dark.svg">
<img src="img/gecikme-zaman-tr-light.svg" alt="Sekiz ayarda PC gecikmesinin 100 saniyelik benchmark boyunca değişimi" width="900">
</picture></p>

MSAA ve ekran kartı panelleri 25.12 testlerindendir ([MSAA](#msaa), [Ekran kartı](gpu.md#gecikme-ve-güç-sınırı-2512)). Diğer paneller 23–24.12 testlerindendir.

**Sonuç:** Vulkan ve gölge kalitesi Yüksek gecikmeyi uzattı. Mevcut ayarlardan ölçülebilir biçimde daha düşük gecikme veren bir seçenek çıkmadı.

24.12 sabahı, gecikmesi ölçülmemiş oyun ve başlatma ayarları tek tek ölçüldü. Koşullar [NVIDIA testleriyle](#nvidia-ayarları-tek-tek-capframex) aynıdır: her blok yeni bir CS2 işlemi, 1 ısınma ve 2 kayıt koşusudur. Her testten sonra ayar geri yüklendi.

Mevcut ayarlar: gölge Düşük, Reflex açık, Oyun Modu açık, tam ekran iyileştirmeleri açık (Independent Flip), işlem önceliği Normal, ek başlatma seçeneği yok.

| Oturum | Durum | PC gecikmesi (ortalama / p99) | Kareden kareye fark | 5 ms üstü kare (koşu koşu) | Kare süresi p99 | %1 low | FPS |
|---|---|---|---|---|---|---|---|
| `G102` | **Mevcut ayarlar** | 2,56 / 4,54 ms | 0,283 ms | 2, 4 | 2,83 ms | 330,5 | 1002,1 |
| `G103` | Reflex kapalı | 2,53 / 4,59 ms | 0,260 ms | 7, 10 | 2,81 ms | 329,8 | 1036,9 |
| `G104` | Reflex açık + Boost | 2,55 / 4,54 ms | 0,269 ms | 0, 3 | 2,80 ms | 335,4 | 1008,9 |
| `G105` | **Mevcut ayarlar** | 2,57 / 4,63 ms | 0,281 ms | 3, 3 | 2,85 ms | 328,5 | 996,8 |
| `G106` | Oyun Modu kapalı | 2,56 / 4,58 ms | 0,284 ms | 0, 4 | 2,85 ms | 328,2 | 996,8 |
| `G107` | Tam ekran iyileştirmeleri kapalı (Legacy Flip) | 2,51 / 4,52 ms | **0,309 ms** | 4, 8 | 2,81 ms | 328,5 | 1014,0 |
| `G108` | CS2 işlem önceliği Yüksek | 2,54 / 4,54 ms | 0,267 ms | 0, 0 | 2,80 ms | 335,6 | 1011,1 |
| `G109` | **Mevcut ayarlar** | 2,54 / 4,55 ms | 0,269 ms | 3, 1 | 2,82 ms | 331,8 | 1008,5 |
| `G110` | `-threads 9 -mainthreadpriority 2` | 2,60 / 4,66 ms | 0,272 ms | 4, 1 | 2,84 ms | 329,4 | 1005,8 |
| `G111` | `-nojoy` grubu | 2,52 / 4,54 ms | 0,280 ms | 8, 0 | 2,83 ms | 329,0 | 1000,1 |
| `G112` | Gölge kalitesi Yüksek | **2,80 / 5,03 ms** | 0,285 ms | 1, 0 | 2,89 ms | 324,8 | 940,9 |
| `G113` | Vulkan (`-vulkan`) | **3,63 / 6,59 ms** | **0,510 ms** | 4, 5 | 3,04 ms | 276,9 | 942,5 |
| `G114` | **Mevcut ayarlar** | kaydedilmedi | 0,276 ms | 3, 1 | 2,81 ms | 332,6 | 1003,9 |

- **Gölge Yüksek:** PC gecikmesi 0,25 ms (%10), p99 değeri 0,46 ms uzadı. FPS %6,2 düştü. Kare başına GPU süresi %9 arttı.
- **Vulkan:** PC gecikmesi 1,08 ms (%42) uzadı. Kareden kareye fark %84 arttı. 4 ms'den uzun kare sayısı 6–11 yerine 185 ve 204 oldu.
- **Reflex kapalı:** Ortalama gecikme aynıdır (−0,02 ms). FPS %3,4 yüksek, kareden kareye fark %6 düşüktür. Ama 5 ms'den uzun kare sayısı 7 ve 10'dur, kontrol koşularında en fazla 4'tür. Bu sonuç benchmark haritasına aittir. Maçta ölçülmedi.
- **Reflex açık + Boost:** Gecikme aynıdır. %1 low farkı (+%1,4) sapma kadardır.
- **Legacy Flip:** PC gecikmesi 0,04 ms kısadır, bu fark sapma içindedir. FPS +%1,1. Kareden kareye fark %11 arttı. Kayıtlardaki sunum kipi değişimi doğruladı. Kareden kareye fark `Present` çağrıları arasında ölçülür. Ekrana çıkış aralıkları karşılaştırılmadı.
- **`-threads 9 -mainthreadpriority 2`:** Gecikme 0,04 ms uzundur ve sapma sınırına yakındır.
- **İşlem önceliği, Oyun Modu ve `-nojoy` grubu:** Gecikme farkı en fazla 0,03 ms'dir.
- **Sınırlar:** Blok başına yalnızca 2 koşu vardır. `G114` kontrol bloğunda PC gecikmesi kaydedilmedi, nedeni bilinmiyor. Bu nedenle gecikme farkları `G102`, `G105` ve `G109` ortalamasına göredir (koşu aralığı 2,53–2,59 ms). Diğer farklar dört kontrol bloğuna göredir.
- Custom OS paketinin servis testi atlandı, çünkü bu servisler ölçüm sırasında zaten çalışmıyordu.
- Ham veri: [`capframex-runs.csv`](../data/capframex-runs.csv) ve [`capframex/`](../data/capframex), `G102` … `G114`.

## MSAA

**Sonuç:** MSAA 2x, PC gecikmesini 0,24 ms (%10) uzattı. Kareden kareye fark değişmedi.

25.12 sabahı MSAA kapalı ve MSAA 2x, A-B-B-A sırasıyla ölçüldü. Her satır yeni bir CS2 işlemi, 1 ısınma ve 1 kayıt koşusudur. CS2'nin `console.log` kaydı her açılışta MSAA değerini doğruladı.

**Koşullar:** Benchmark haritası, kayıt süresi (100 saniye), sürücü, çözünürlük ve gölge kalitesi [CS2 ayarları testleriyle](#cs2-ayarları-capframex-testleri) aynıdır. İki koşul farklıdır: ekran kartı hız aşırtmalı (+425 / +3000, 350 W) ve Reflex kapalı. Bu nedenle değerler yalnızca bu tablo içinde karşılaştırılabilir.

| Oturum | MSAA | PC gecikmesi (ortalama / p99) | Kareden kareye fark | 5 ms üstü kare | Kare süresi p99 | %1 low | %0,1 low | FPS |
|---|---|---|---|---|---|---|---|---|
| `G116` | **Kapalı** | 2,45 / 4,38 ms | 0,265 ms | 0 | 2,78 ms | 337,2 | 294,8 | 1040,3 |
| `G117` | 2x | 2,67 / 4,73 ms | 0,258 ms | 0 | 2,80 ms | 335,6 | 291,6 | 1009,9 |
| `G118` | 2x | 2,68 / 4,79 ms | 0,258 ms | 0 | 2,79 ms | 335,9 | 292,1 | 1005,9 |
| `G119` | **Kapalı** | 2,42 / 4,38 ms | 0,249 ms | 0 | 2,75 ms | 342,3 | 298,8 | 1057,8 |

- **Gecikme:** 2x ile ortalama 0,24 ms (%10), p99 0,38 ms (%9) uzadı. Aynı ayarın iki kaydı arasındaki fark en çok 0,03 ms'dir.
- **Fark sahneye göre değişir:** 100 saniyenin 18'inde 0,5 ms'den büyüktür. MSAA kapalı kayıtların en yavaş 25 saniyesinde ortalama +0,50 ms, kalan 75 saniyede +0,19 ms'dir.
- **Akıcılık:** Kareden kareye fark ve 5 ms'den uzun kare sayısı aynıdır. Kare süresi p99 değeri %0,9 uzun, %1 low %1,2 düşüktür.
- **FPS:** %3,9 düştü. Kare başına GPU süresi %7 arttı, CPU süresi %5 azaldı. Ortalama kart gücü 144 W'tan 153 W'a çıktı.
- **Tekrar:** 25.12 gecesi yapılan [ekran kartı testinde](gpu.md#gecikme-ve-güç-sınırı-2512) aynı ayar (MSAA 2x, +425 / +3000, 350 W) 2,65 ms verdi. Bu testte 2,67 ms'dir.
- **Sınırlar:** Ayar başına yalnızca 2 kayıt vardır. MSAA 4x ve 8x ölçülmedi.
- Ham veri: [`capframex-runs.csv`](../data/capframex-runs.csv) ve [`capframex/`](../data/capframex), `G116` … `G119`. Kart saati ve gücü: [`capframex-gpu.csv`](../data/capframex-gpu.csv).

## Win32PrioritySeparation

**Sonuç:** Varsayılan değer (2 veya 38) ile diğer değerler arasında gecikme farkı yoktur.

Bu sistemde (Windows 11, derleme 26300) varsayılan değer 2'dir. Ölçüm şunu gösterdi: Ön plandaki uygulamanın iş parçacıklarının önceliği 8'den 10'a çıkar. Aynı çekirdeği paylaşan ön plan uygulaması zamanın %99'unu alır, arka plan uygulaması %1'ini alır.

İnternette 38 (0x26), 42 (0x2A), 26 (0x1A) ve 24 (0x18) önerilir. 38, varsayılan 2 ile aynı davranışı seçer. 24.12 gecesi dört değer CapFrameX ile ölçüldü. Koşullar [NVIDIA testleriyle](#nvidia-ayarları-tek-tek-capframex) aynıdır, blok başına 3 kayıt koşusu alındı. Değişiklik yeniden başlatmadan uygulandı: ölçülen zaman dilimi 38 ve 42 ile yaklaşık 17 ms, 26 ve 24 ile 32 ms'dir.

| Oturum | Durum | PC gecikmesi (ortalama / p99) | 5 ms üstü kare (koşu koşu) | Kare süresi p99 | %1 low | FPS |
|---|---|---|---|---|---|---|
| `G97` | 38 (mevcut) | 2,55 / 4,58 ms | 0, 1, 0 | 2,81 ms | 333,7 | 1004,0 |
| `G98` | 42 (kısa, sabit) | 2,54 / 4,55 ms | 9, 14, 1 | 2,80 ms | 332,3 | 1010,3 |
| `G99` | 26 (uzun, sabit) | 2,52 / 4,56 ms | 0, 7, 2 | 2,80 ms | 334,3 | 1012,2 |
| `G100` | 24 (uzun, sabit, ön plan önceliği yok) | 2,55 / 4,54 ms | 6, 1, 6 | 2,80 ms | 333,8 | 1010,0 |
| `G101` | 38 (mevcut) | 2,54 / 4,53 ms | 0, 0, 0 | 2,79 ms | 336,7 | 1013,3 |

- Ortalama PC gecikmesi farkı en fazla 0,03 ms'dir. FPS farkları iki 38 bloğu arasındaki sapma içindedir.
- 5 ms'den uzun kare en az 38 ile oluştu. Koşu sayısı azdır ve aynı gece 38 ile alınan bir NVIDIA kontrol bloğunda da 5 ve 4 uzun kare vardır (`G96`). Bu bir işarettir, kanıt değildir.
- Aynı işlemci ve ekran kartıyla yapılan bir dış veri setinde (cs2kitchen/cs2FpsBoostReal) bu ayarın etkisi ölçüm sapmasının içinde kaldı.
- Ham veri: [`capframex-runs.csv`](../data/capframex-runs.csv) ve [`capframex/`](../data/capframex), `G97` … `G101`.

## Tam ekran iyileştirmelerini kapatma (Legacy Flip)

**Sonuç:** Gecikme farkı sapma içindedir. FPS yaklaşık %1,1 artar, ama 24.12 testinde kareden kareye fark %11 arttı ([ölçüm](#cs2-ayarları-capframex-testleri)). Aşağıdaki Ekim ölçümünde bu ölçüt kaydedilmedi.

Windows, tam ekran oyunları varsayılan olarak "Independent Flip" kipinde sunar. Tam ekran iyileştirmeleri (FSO) kapatılınca CS2 "Legacy Flip" kipine geçer (gerçek tam ekran).

1. CS2'yi kapatın.
2. `...\Counter-Strike Global Offensive\game\bin\win64\cs2.exe` dosyasına sağ tıklayın. **Özellikler → Uyumluluk** seçin.
3. **Tam ekran iyileştirmelerini devre dışı bırak** kutusunu işaretleyin ve **Tamam** seçin.
4. CS2'yi yeniden açın.

Aynı ayar kayıt defterinde şu değerdir: `HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers`, ad = `cs2.exe` dosyasının tam yolu, değer = `~ DISABLEDXMAXIMIZEDWINDOWEDMODE`. Geri almak için kutunun işaretini kaldırın.

**Kontrol:** PresentMon'da `PresentMode` sütunu **Hardware: Legacy Flip** göstermelidir. Varsayılan durumda **Hardware: Independent Flip** gösterir.

**Ölçüm** (üç taze CS2 oturumu, A-B-A sırasıyla, her biri 6 koşu, GPU +425, CPU 0 hariç):

| | A: Independent Flip | B: Legacy Flip (FSO kapalı) | A': Independent Flip (tekrar) |
|---|---|---|---|
| Kare başlangıcından ekrana (PresentMon, ortalama / p99) | 1,94 / 3,66 ms | 1,95 / 3,57 ms | 1,93 / 3,63 ms |
| GPU meşgul süresi | 0,96 ms | 0,95 ms | 0,96 ms |
| P1 (VProf) | 346,5 | 348,4 | 346,6 |
| Ortalama FPS (VProf, 6 koşu) | 982,7 | **994,9** | 985,0 |

- Kare başlangıcından ekrana geçen ortalama süre aynıdır (+0,02 ms). p99 0,07 ms kısadır, ama iki A oturumu arasında da 0,03 ms fark vardır. Bu testte PC gecikmesi kaydedilmedi.
- P1 değişmez.
- Legacy Flip, iki Independent Flip oturumunun ortalamasından ortalama FPS'te **%1,13** yüksektir (6 sıra konumunun 6'sında). Aynı ayarda iki oturum arasındaki fark (A' − A) %0,23'tür.
- Independent Flip'te CPU her karede ~0,40 ms `Present` çağrısında bekler. Legacy Flip'te bu bekleme yoktur.
- **Yan etki:** Alt-Tab sırasında ekran kipi değişir ve ekran kısa bir süre kararır. Bazı bindirmeler ve bildirimler oyunun üstünde görünmeyebilir.
- Sonuç sisteme göre değişebilir. İki kipi kendi sisteminizde deneyin.

## Arka plan uygulamalarının önceliği (Process Lasso benzeri)

**Sonuç:** Gecikme ve akıcılık değişmedi.

Bazı rehberler Process Lasso ile CS2 dışındaki uygulamaların önceliğini düşürmeyi önerir. 02.11'de bu, Process Lasso kurulmadan ölçüldü. B bloğunda oturumdaki arka plan uygulamalarının önceliği çalışma anında en düşük seviyeye (Idle) çekildi: Chrome, Steam ve tarayıcı bileşenleri, WebView2, Afterburner ve Görev Yöneticisi (29–30 süreç). CS2, Windows kabuğu, sistem hizmetleri, Defender, NVIDIA ve ses süreçlerine dokunulmadı. Aynı CS2 oturumunda A, B ve C blokları 3'er koşuyla ölçüldü ([`Measure-FrameLatency.ps1`](../scripts/windows/Measure-FrameLatency.ps1), plan alanı `L`).

| Blok ortalaması | A: normal | B: arka plan Idle | C: normal |
|---|---|---|---|
| PC gecikmesi (ortalama / p99) | 3,43 / 6,02 ms | 3,44 / 5,90 ms | 3,48 / 6,00 ms |
| Kare başlangıcından ekrana (ortalama) | 2,012 ms | 2,011 ms | 2,015 ms |
| Kare süresi p99 / p99,9 | 2,71 / 3,17 ms | 2,72 / 3,22 ms | 2,71 / 3,19 ms |
| 4 ms'den uzun kare (koşu başına) | 17,0 | 18,0 | 14,0 |
| P1 (VProf) | 337,0 | 333,5 | 332,2 |
| Ortalama FPS (VProf) | 911,4 | 910,2 | 910,4 |

- Ortalama gecikme, takılma ve P1 aynı. FPS −%0,07.
- **Akıcılık** (03.11'de aynı kayıtlardan hesaplandı): B'de kareden kareye fark +%1,2, animasyon hatası +%0,2, saniyenin en uzun karesi +%1,2. Etki yok.
- PC gecikmesinin p99 değeri B'de ~0,1 ms düşüktür. Buna karşılık kare süresi p99,9 değeri 0,03 ms yüksektir.
- Neden: CS2 öndeyken Windows zaten onun iş parçacıklarına öncelik verir. Oyun sırasında arka plan yükü 0,11–0,14 çekirdektir ve CS2 ile aynı çekirdek için yarışmaz.
- Ham veri: [`latency-runs.csv`](../data/latency-runs.csv) ve [`windows-gpu-runs.csv`](../data/windows-gpu-runs.csv), `G48`.

## CS2 oyun içi ayarları

Ekim ve Kasım ölçümlerinde bu ayarlar sabit tutuldu. Tek istisna gölge kalitesidir: 26.10'da Düşük'ten Yüksek'e alındı. Aralık testlerinin farklı ayarları [23–24.12](#kurulum-ayarları-capframex-testleri) ve [25.12](#msaa) test koşullarındadır. Kaynak: `cs2_video.txt`.

> [!NOTE]
> Bu tablo ölçüm ayarlarını gösterir, öneri değildir. Gölge kalitesi, MSAA ve Reflex dışındaki grafik ayarlarının etkisi ölçülmedi.
>
> - **NVIDIA Reflex:** Ekim, Kasım ve 25.12 ölçümlerinde kapalıydı, 23–24.12 testlerinde açıktı. Açık ve kapalı durumda ortalama PC gecikmesi aynıdır ([ölçüm](#cs2-ayarları-capframex-testleri)).
> - **`-condebug`:** Yalnızca ölçüm için gerekir. Oyun için gerekmez.
> - **Anizotropik filtre:** NVIDIA genel ayarı oyun içi değeri geçersiz kılar. Gecikmeye etkisi yoktur ([ölçüm](#nvidia-ayarları-tek-tek-capframex)). İkisinden birini seçmeniz yeterlidir.

| Ayar | Değer |
|---|---|
| Çözünürlük | 1280 × 960 (4:3), tam ekran |
| Yenileme hızı | 360 Hz |
| V-Sync | Kapalı |
| `fps_max` | 0 (sınırsız) |
| MSAA | 2x. 23–24.12 testlerinde kapalıydı. |
| Anizotropik filtre | 16x. 26.10'dan beri NVIDIA genel 3D ayarında anizotropik filtre kapalıdır. Bu ayar oyun içi 16x değerini geçersiz kılar. |
| Gölge kalitesi | Yüksek (26.10'dan itibaren). Önceki ölçümler Düşük ile yapıldı. |
| Doku kalitesi | Düşük |
| Dinamik gölgeler | Tümü |
| Parçacık ve ortam aydınlatması | Düşük veya kapalı |
| FSR | Kapalı |
| NVIDIA Reflex | Kapalı |
| Başlatma seçenekleri | `+exec crosshair.cfg -condebug` ([test edilen ek seçenekler](#cs2-başlatma-seçenekleri)) |

`-condebug` seçeneği, VProf sonuçlarının `console.log` dosyasına yazılması için gerekir.

**Gölge kalitesi Yüksek:** PC gecikmesini 0,25 ms (%10) uzattı ([ölçüm](#cs2-ayarları-capframex-testleri)). Ortalama FPS'i Ekim ölçümünde %4,7 ([Ekran kartı](gpu.md#gölge-kalitesi-yüksek-ile-2610)), 24.12'de %6,2 düşürdü. Karşılığında rakip gölgeleri daha uzaktan ve daha net çizilir.

**MSAA 2x:** PC gecikmesini 0,24 ms (%10) uzattı, ortalama FPS'i %3,9 düşürdü ([ölçüm](#msaa)).

## Oyun Modu

**Sonuç:** 24.12 testinde PC gecikmesi aynıdır ([ölçüm](#cs2-ayarları-capframex-testleri)). Akıcılık, P1, P99 ve FPS kazancı yok.

02.11'de Oyun Modu (Ayarlar → Oyun → Oyun Modu) bloklu olarak ölçüldü. `cs2.exe` Windows'un oyun listesinde kayıtlıdır, bu yüzden Oyun Modu açıkken CS2'ye uygulanır. Aynı oturumda custom OS paketi ikinci kez ölçüldü. Bloklar aynı Windows oturumunda A, G, B, A sırasıyla ölçüldü. Her blok yeni bir CS2 işlemidir: 2 ısınma ve 3 kayıt koşusu.

| Blok | Durum | 3 kayıt koşusu ortalaması | P1 (kayıt ortalaması) | P99 medyanı | Oyun içi arka plan yükü |
|---|---|---|---|---|---|
| A1 | Mevcut, Oyun Modu kapalı (kontrol 1) | 926,57 | 347,1 | 2,84 ms | 0,116 çekirdek |
| G2 | Oyun Modu açık | 924,73 | 343,3 | 2,93 ms | 0,144 çekirdek |
| B3 | Custom OS paketi (ikinci ölçüm) | 927,83 | 344,4 | 2,84 ms | 0,111 çekirdek |
| A4 | Mevcut, Oyun Modu kapalı (kontrol 2) | 927,00 | 350,7 | 2,87 ms | 0,109 çekirdek |

- **Gecikme:** Her blokta PresentMon açıktı, ama canlı yakalama hiç kare kaydetmedi. PresentMon saniyede ~7.900 ETW olayı kaybetti. Bu sayı farenin 8000 Hz raporlama hızına yakındır. Bu yüzden Oyun Modu'nun gecikmesi bu testte ölçülemedi. Sonradan kurulan dosya kaydı yöntemi için bkz. [CPU 0: Gecikme ve akıcılık](#gecikme-ve-akıcılık).
- Kontrol bloklarının doğrusal ara değerine göre: Oyun Modu −%0,21 (P1 −%1,4), custom OS paketi +%0,11. Kontrol blokları arasındaki kayma %0,05'tir. İkisi de sapma içindedir.
- **Akıcılık:** Oyun Modu açıkken her saniyenin en uzun karesinin 95. yüzdeliği 4,38 ms, kontrol bloklarında 4,14 ms oldu. Fark, 3 koşudan birindeki 4,79 ms'lik tek değerden gelir. Tipik saniyedeki en uzun kare aynıdır (3,23 ve 3,21 ms).
- Ham veri: [`windows-gpu-runs.csv`](../data/windows-gpu-runs.csv), `G43` … `G46`.

## CS2 başlatma seçenekleri

**Sonuç:** 24.12 testinde gecikmeyi azaltmadılar ([ölçüm](#cs2-ayarları-capframex-testleri)). FPS ve kare süresinde kazanç yok.

02.11'de ek başlatma seçenekleri aynı Windows oturumunda bloklar halinde ölçüldü. Her blok yeni bir CS2 işlemidir: 2 ısınma ve 3 kayıt koşusu. Seçenekler `steam -applaunch 730 <seçenekler>` ile verildi. Steam'deki kayıtlı seçenekler değişmedi. Komut satırı her blokta doğrulandı. Bloklar A, B, C, D, E, F sırasıyla ölçüldü. A, D ve F ek seçeneksiz kontrol bloklarıdır.

| Blok | Ek seçenek | 3 kayıt koşusu ortalaması | P1 (5 koşu ortalaması) | P99 medyanı |
|---|---|---|---|---|
| A | yok (kontrol 1) | 936,73 | 340,8 | 2,95 ms |
| B | `-threads 9` | 927,80 | 341,6 | 2,90 ms |
| C | `-threads 9 -mainthreadpriority 2` | 926,93 | 345,8 | 2,87 ms |
| D | yok (kontrol 2) | 927,27 | 346,5 | 2,87 ms |
| E | `-nojoy +violence_hblood 0 +engine_low_latency_sleep_after_client_tick true` | 929,10 | 338,3 | 2,97 ms |
| F | yok (kontrol 3) | 928,77 | 347,0 | 2,91 ms |

- Kontrol bloklarında FPS A'dan D'ye %1,0 düştü, D'den F'ye değişmedi. Düşüş, oturumun ilk ~40 dakikasında oldu. Yalnızca A ile karşılaştırılsaydı her seçenek ~%1 kayıp gibi görünürdü.
- En yakın kontrol bloklarına göre: B +%0,06, C −%0,04, E +%0,12. Hepsi sapma içindedir.
- E'de P1 %2,4 düşük, P99 biraz yüksek çıktı. P1 koşudan koşuya ~10 FPS oynar. Fark anlamlı değildir.
- CS2, E'deki komutları hatasız kabul etti (`console.log` içinde "Unknown command" yok).
- `violence_hblood 0` yalnızca kanı kapatır. Benchmark haritasında hasar olmadığı için bu testte etkisi görülemez.
- `engine_low_latency_sleep_after_client_tick` giriş gecikmesiyle ilgilidir. 24.12 testinde bu grubun PC gecikmesi farkı −0,03 ms'dir ve sapma içindedir.
- Ham veri: [`windows-gpu-runs.csv`](../data/windows-gpu-runs.csv), `G33` … `G38`.

## Custom OS ayarları (AtlasOS, ReviOS, RapidOS)

**Sonuç:** Gecikmeye etkisi ölçülmedi. Akıcılıkta, P1'de ve FPS'te kazanç yok.

02.11'de açık kaynaklı Windows playbook'larının kaynak kodu incelendi: AtlasOS 0.5.0, ReviOS 26.10 (Revision Tool ile) ve RapidOS 1.3. Tiny11 yalnızca Windows imajını küçültür. Performans ayarı yoktur. AtlasOS 0.5.0 ve RapidOS 1.3 bu sistemin Windows sürümünü (build 26300) desteklemez.

**FACEIT nedeniyle test edilmedi:** ReviOS ve RapidOS VBS/HVCI'yi varsayılan olarak kapatır. AtlasOS kurulumunda otomatik Windows Update kapatma varsayılan olarak seçilidir. Defender, Spectre ve CFG korumaları, Smart App Control ve AMD PSP aygıtı da test edilmedi.

**Bu sistemde ölçümlerden önce zaten açık olanlar:** Özel güç planı (minimum işlemci %100, EPP 0, çekirdek park etme kapalı, USB ve PCIe güç tasarrufu kapalı), Win32PrioritySeparation (2, 0x26 ile aynı davranış), fare ivmesi kapalı, MSI kesme modu, EEE kapalı, `cs2.exe` için tam ekran iyileştirmeleri kapalı. Bu liste, custom OS paketinin neden az şey değiştirdiğini açıklamak içindir. Bir öneri listesi değildir. Ölçülen ve önerilen ayarlar sayfanın başındaki tablodadır. Güç planında Dengeli yeterlidir ([Güç planı](#güç-planı)). MSI kesme modu, USB ve PCIe güç tasarrufu ve fare ivmesi ayrıca ölçülmedi.

**Bu sistemde etki mekanizması olmayanlar (salt okunur ölçüm):**

- **MMCSS** (SystemResponsiveness 10, "Games" görevi, NetworkThrottlingIndex): Yalnızca kendini MMCSS'e kaydeden iş parçacıklarını etkiler. CS2'de bunu yalnızca SDL3 kütüphanesi (ses) yapar.
- **HPET aygıtı:** QPC frekansı 10 MHz'dir. Zaman kaynağı TSC'dir. HPET kullanılmaz.
- **Zamanlayıcı çözünürlüğü:** CS2 1 ms çözünürlüğü kendisi ister (`tier0.dll`, `timeBeginPeriod`). `fps_max 0` ile kareler arasında bekleme yoktur.
- **Bellek sıkıştırma:** Sıkıştırılmış bellek ~1 MB'tır. 48 GB'ın 38 GB'ı boştur.
- **Fault Tolerant Heap:** CS2'ye uygulanmamış (`FTH\State` boş).
- **MPO:** Legacy Flip ile kullanılmaz.
- **TCP ayarları:** CS2 oyun trafiği UDP kullanır. Benchmark çevrimdışıdır.

**Paket testi (A-B-A):** B bloğunda üç playbook'un FACEIT'e dokunmayan ve yeniden başlatma gerektirmeyen ortak kalemleri uygulandı. Çalışan 9 hizmet geçici olarak durduruldu: SysMain, DiagTrack, PcaSvc, TrkWks, WSearch, DPS, WdiSystemHost, SSDPSRV ve lfsvc. Başlangıç türleri değişmedi. Game DVR, uygulama yakalama ve arka plan uygulamaları kapatıldı. Windows Update hizmetlerine dokunulmadı. Bloklar aynı Windows oturumunda ölçüldü. Her blok yeni bir CS2 işlemidir: 2 ısınma ve 3 kayıt koşusu. Arka plan yükü, blok boyunca bütün işlemlerin işlemci süresinden hesaplandı.

| Blok | Durum | 3 kayıt koşusu ortalaması | P1 (kayıt ortalaması) | P99 medyanı | Oyun içi arka plan yükü |
|---|---|---|---|---|---|
| A1 | Mevcut (kontrol 1) | 926,83 | 345,0 | 2,89 ms | 0,137 çekirdek |
| B2 | Custom OS paketi | 926,43 | 347,8 | 2,88 ms | 0,106 çekirdek |
| A3 | Mevcut (kontrol 2) | 926,93 | 338,5 | 2,99 ms | 0,138 çekirdek |

- B2, kontrol bloklarının ortalamasından %0,05 düşüktür. İki kontrol bloğu arasındaki kayma %0,01'dir. Etki yoktur.
- Paketin kapattığı hizmetler oyun sırasında 0,0046 çekirdek kullanıyordu (en çok DiagTrack). CS2 ise ~4,1 çekirdek kullanır. B2'deki arka plan düşüşünün büyük kısmı NVIDIA hizmetlerinin dalgalanmasıdır.
- Dış testlerdeki kazançlar (PCGH, Mart 2024: AtlasOS 0.3.2, Ryzen 5 5600X, ortalama +%2–8) eski işlemcilerde ve güvenlik korumaları kapatılarak ölçüldü. Bu depoda bunlar FACEIT nedeniyle uygulanmaz.
- İkinci ölçüm (aynı gün, [Oyun Modu](#oyun-modu) testiyle aynı oturumda): kontrol bloklarına göre +%0,11. İki ölçümün ortalaması sıfıra yakındır.
- **Akıcılık:** İki ölçümün 6 koşusunda P1, P99 ve tipik saniyedeki en uzun kare kontrol bloklarıyla aynıdır. Her saniyenin en uzun karesinin 95. yüzdeliği 6 koşudan birinde 5,62 ms'ye çıktı. Kontrol bloklarının 12 koşusunda en yüksek değer 4,36 ms'dir. Paket akıcılığı iyileştirmedi.
- Ham veri: [`windows-gpu-runs.csv`](../data/windows-gpu-runs.csv), `G40` … `G42` ve `G45`. `G39` ilk denemedir: betik hatası yüzünden ilk kayıt koşusundan sonra durdu ve analize alınmadı.

## NVIDIA sürücüsü ve sürücü ayarları

Bu testlerde gecikme ölçülmedi. Güncel tek tek sonuçlar: [NVIDIA ayarları tek tek](#nvidia-ayarları-tek-tek-capframex).

**Sürücü sürümü:** 26.10'a kadar NVIDIA 617.42 kullanıldı. Sonra 621.01 (26.10), ardından 621.12 (02.11 itibarıyla) kuruldu.

| Oturum | Sürücü | 3 kayıt koşusu ortalaması | Not |
|---|---|---|---|
| `G25` (26.10) | 617.42 | 946,23 | Son 617.42 oturumu |
| `G26` (26.10) | 621.01 | 936,97 | Yeniden başlatmadan kuruldu. `G25`'e göre −%0,98. |
| `G28` (02.11) | 621.12 | 938,70 | Taze açılış. `G25`'e göre −%0,8 (5 sıranın 5'inde düşük). |

- P1, P99, GPU saati (3195 MHz) ve güç değişmedi.
- 621.x ile ölçülen üç oturumun hepsi 617.42 oturumlarından %0,8 ile %1,3 düşüktür. Aynı dönemde CS2 ve Windows da güncellendi. Fark sürücüye atfedilemez.

**NVIDIA App genel 3D ayarları (26.10, `G27`):** Güç yönetimi maksimum performans, V-Sync zorla kapalı, doku süzme yüksek performans, anizotropik filtre kapalı. `G26`'ya göre −%0,28. Etki yok.

**Doku süzme kalitesi (02.11, `G29` ve `G30`):** Yalnızca CS2 sürücü profilinde "Texture filtering - Quality" Kalite yapıldı. Aynı Windows oturumunda Performans ile karşılaştırıldı.

| | Kalite | Performans |
|---|---|---|
| 3 kayıt koşusu ortalaması | 932,27 | 935,67 |
| P1 / P99 (kayıt medyanı) | 348,1 / 2,87 ms | 353,8 / 2,86 ms |

- Kalite, Performans'tan %0,36 düşüktür (5 sıranın 5'inde).
- Aynı ayarın iki oturumu arasındaki fark %0,32'dir. Fark bu sapma kadardır. Kalite daha iyi değildir.
- Genel profil Performans olarak kaldı. CS2 profilindeki değişiklik silindi.

## CS2'yi CPU 0 dışında çalıştırma

**Sonuç:** Bu sistemde kullanılmıyor. PC gecikmesi −0,07 ms (sapma sınırında), kareden kareye fark −%11, FPS +%1,8 ile +%2,5.

Uygularsanız adımları her Steam açılışında tekrarlayın.

1. Steam açıkken Görev Yöneticisi'nde **Ayrıntılar** sekmesini açın.
2. `steam.exe` satırına sağ tıklayın ve **Benzeşimi ayarla** seçin.
3. **CPU 0** kutusunun işaretini kaldırın ve **Tamam** seçin.
4. CS2'yi Steam'den başlatın. CS2 bu ayarı Steam'den devralır. `cs2.exe` dosyasına ayrıca dokunmanız gerekmez.

CS2'yi NVIDIA App ile başlatırsanız CS2 yine `steam.exe` altında açılır ve ayarı devralır. Bu durum denendi ve doğrulandı.

**PowerShell ile (Görev Yöneticisi yerine):** Steam açıkken şu komut CPU 0'ı kaldırır. Mantıksal işlemci sayısına göre maskeyi kendisi hesaplar. Yönetici gerekmez.

```powershell
Get-Process steam | ForEach-Object { $_.ProcessorAffinity = [IntPtr]((1 -shl [Environment]::ProcessorCount) - 2) }
```

CS2 zaten açıksa aynı komutu `steam` yerine `cs2` ile çalıştırın veya [`Set-Cs2Affinity.ps1`](../scripts/bench/Set-Cs2Affinity.ps1) kullanın (`-Mask 0xFFFE`, 16 mantıksal işlemci için). Bu ayar CS2 kapanınca sıfırlanır.

> [!NOTE]
> Steam, Windows açılışında kendiliğinden başlarsa CPU 0 ayarı uygulanmamış olur. Ayarı her Steam açılışında kontrol edin. Kontrol betiği `steam.exe` ve `cs2.exe` durumunu gösterir ([Kontrol](guide.md#kontrol)).

> [!IMPORTANT]
> **FACEIT:** Ölçümler FACEIT kapalıyken yapıldı. FACEIT açıkken `cs2.exe` benzeşimini değiştirmek ve FACEIT istemcisinden açılan CS2'nin Steam ayarını devralması denenmedi. Ayarı Steam'de, CS2'yi açmadan önce yapın. Maçta `cs2.exe` satırını Görev Yöneticisi'nde kontrol edin.

**Kalıcı yol (denenmedi):** Steam'i şu komutla başlatabilirsiniz:

```bat
cmd /c start "" /affinity FFFE "C:\Program Files (x86)\Steam\steam.exe"
```

FACEIT'in bu yöntemle ilgili resmi bir açıklaması yoktur.

### Gecikme ve akıcılık

02.11'de aynı CS2 oturumunda A (CPU 0 hariç), B (tüm çekirdekler) ve C (CPU 0 hariç, kontrol) blokları 3'er koşuyla ölçüldü. Her koşuda kare süreleri ve gecikme [`Measure-FrameLatency.ps1`](../scripts/windows/Measure-FrameLatency.ps1) ile kaydedildi ([yöntem](methodology.md#presentmon)). Yalnızca `cs2.exe` işleminin çalışma anındaki işlemci maskesi değişti.

| Blok ortalaması | A: CPU 0 hariç | B: tüm çekirdekler | C: CPU 0 hariç |
|---|---|---|---|
| PC gecikmesi (ortalama / p99) | 3,331 / 5,972 ms | 3,412 / 5,918 ms | 3,360 / 5,960 ms |
| Kare başlangıcından ekrana (ortalama / p99) | 1,968 / 3,528 ms | 1,983 / 3,574 ms | 1,964 / 3,539 ms |
| Kareden kareye fark (ortalama / p99) | 0,255 / 1,93 ms | 0,291 / 2,01 ms | 0,262 / 1,96 ms |
| Saniyenin en uzun karesi (medyan) | 3,02 ms | 3,16 ms | 3,06 ms |
| Animasyon hatası (ortalama / p99) | 0,255 / 1,90 ms | 0,273 / 1,94 ms | 0,258 / 1,92 ms |
| Kare süresi sapması | 0,444 ms | 0,463 ms | 0,455 ms |
| 4 ms'den uzun kare (koşu başına) | 14,7 | 18,0 | 17,7 |
| Kare süresi p99 / p99,9 | 2,72 / 3,21 ms | 2,83 / 3,34 ms | 2,77 / 3,24 ms |
| P1 (VProf) | 356,3 | 328,9 | 350,1 |
| Ortalama FPS (VProf) | 924,3 | 901,8 | 922,1 |

- PC gecikmesi B'de ortalama 0,07 ms (%2) daha uzundur. p99 farkı yoktur. 4 ms'den uzun kare sayısı kontrol blokları arasında da 14,7 ile 17,7 arasında oynar. Bu fark ayırt edilemez.
- B, A ve C'nin ortalamasına göre: kare süresi p99 +%3,1, p99,9 +%3,5, P1 −%6,9, FPS −%2,3. B'nin üç koşusunun da p99 değeri, A ve C'nin bütün koşularından yüksektir.
- **Akıcılık** (03.11'de aynı kayıtlardan hesaplandı, [akıcılık ölçütleri](methodology.md#akıcılık-ölçütleri)): B'de kareden kareye fark %12,5, animasyon hatası %6,6, saniyenin en uzun karesi %3,9 ve kare süresi sapması %3,0 daha yüksektir. Kareden kareye farkta ve animasyon hatasında B'nin üç koşusu, A ve C'nin bütün koşularından yüksektir.
- P1'de koşular kısmen örtüşür. B'nin iki koşusu A ve C'nin bütün koşularından düşüktür. Üçüncü koşusu (345,0) ise A ve C'nin iki koşusundan (340,0 ve 343,8) yüksektir. P1 farkı tek oturumda ölçüldü.
- PC gecikmesi, CS2'nin girdiyi okuduğu andan karenin ekrana çıktığı ana kadar geçen süredir (Reflex PCLStats işaretleri). Fare ve ekran panelinin süresi dahil değildir. Reflex bu testte kapalıydı.
- Ham veri: [`latency-runs.csv`](../data/latency-runs.csv) ve [`windows-gpu-runs.csv`](../data/windows-gpu-runs.csv), `G47`.

## FACEIT nedeniyle değiştirilmeyen ayarlar

Ölçüm sırasında bu ayarlara dokunulmadı: Secure Boot, CSM, Firmware TPM, IOMMU, SVM, DMA koruması, Pluton, VBS/HVCI ve Windows Update.

## Fan ve pompa (isteğe bağlı)

Fan ayarları performans ölçümünün parçası değildir.

- **CPU ve kasa fanı:** PWM Mode, Manual eğri. 20, 30, 40, 50, 60, 67, 70 ve 100 °C noktalarında %20, 26, 34, 45, 60, 80, 100 ve 100.
- **AIO pompa:** PWM Mode, Manual eğri. 30, 40, 50, 58, 65, 70, 85 ve 100 °C noktalarında %20, 20, 36, 52, 68, 84, 100 ve 100.
- **Ölçülen pompa devri:** Boşta yaklaşık 1240 rpm. Tam hızda yaklaşık 2780 rpm.

---

**Önceki adım:** [BIOS](bios.md) · **Sonraki adım:** [Ekran kartı](gpu.md) · [Ana sayfa](../README.md)
