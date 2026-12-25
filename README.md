<p align="center"><img src="docs/img/banner.webp" width="900" alt="cs2bench"></p>

<p align="center">
<a href="docs/results.md">Bütün sonuçlar</a> ·
<a href="docs/windows.md">Windows ve CS2</a> ·
<a href="docs/bios.md">BIOS</a> ·
<a href="docs/gpu.md">Ekran kartı</a> ·
<a href="data/README.md">Ham veri</a> ·
<a href="docs/README.en.md">English</a>
</p>

CS2 ayarlarının girdi gecikmesine, akıcılığa ve FPS'e etkisi: ayarı kendi bilgisayarınızda ölçen bir test ve Ryzen 7 9800X3D, RTX 5070 Ti ile alınmış ölçümler.

## Test

PowerShell'i **yönetici olarak** açın ve çalıştırın:

```powershell
iwr https://raw.githubusercontent.com/cullewie/cs2bench/main/cs2bench.ps1 -useb | iex
```

CS2 Latency Test penceresi açılır. Test şu anki durumu ölçer, ayarı (BIOS, Windows, NVIDIA veya CS2) sizin değiştirmenizi bekler, yeniden ölçer ve ikisini karşılaştırır. Bilgisayar yeniden başlarsa pencere oturum açılınca kendiliğinden gelir. Süre yaklaşık 40 dakikadır, pencerede 20 dakika seçilebilir.

Sonuç masaüstünde tek zip dosyasıdır (`CS2TEST_<tarih>.zip`). Pencere kapatılınca testin dosyaları ve CapFrameX kaldırılır. CapFrameX testten önce kurulu olsa da kaldırılır, eski kayıtları için sorulur.

**Gerekenler**

- Steam'de kurulu CS2. Geliştirici konsolu açık ve varsayılan tuşunda (Esc'in altındaki tuş) olmalıdır.
- FACEIT kapalı. Test CS2'ye tuş gönderir. FACEIT veya başka bir hile koruması açıkken çalıştırmayın.
- CapFrameX kurulu değilse test kendisi kurar.

### Hazır testler

Bir gruptaki ayarların seçeneklerini sırayla kendisi dener ve her ayarı ilk değerine döndürür. Bir seçenek yaklaşık 10 dakika sürer. Test değişecek ayarları ve süreyi gösterir, onaydan önce hiçbir ayarı değiştirmez.

```powershell
$Test = 'MENU'; iwr https://raw.githubusercontent.com/cullewie/cs2bench/main/cs2bench.ps1 -useb | iex
```

| `$Test` | Denenen ayarlar |
|---|---|
| `NVIDIA` | Anizotropik filtre, Threaded optimization, kare kuyruğu, rBAR, doku filtreleme, güç modu, trilinear ve anizotropik optimizasyonlar, LOD, kenar yumuşatma, FXAA |
| `WINDOWS` | Win32PrioritySeparation, Oyun Modu, HAGS, tam ekran iyileştirmeleri, CS2 işlem önceliği, güç planları, boost ve otonom mod, kesme ayarları, zamanlayıcı ve arka plan servisleri, MMCSS değerleri |
| `CS2` | Reflex, başlatma seçenekleri, Vulkan |
| `OC` | Etkin ekran kartı hız aşırtmasının parçaları: stok, yalnızca çekirdek, yalnızca bellek, stok güç sınırı |
| `HEPSI` | Yukarıdakilerin hepsi |
| `KONTROL` | Hiçbir ayar değişmez. İşlemci saatini, mevcut ayarları ve BIOS ayarlarını okur (ROG STRIX X870-A GAMING WIFI). |

Test yarıda kalırsa aynı komut kaldığı yerden devam eder. Yöntem: [CS2 Latency Test](docs/methodology.md#cs2-latency-test).

## Sonuçlar

Her satır, tek ayar değiştirilerek alınan 2 veya 3 benchmark kaydının ortalamasıdır. Kalın satır kontroldür: aynı testte, ayar değiştirilmeden ölçülen durum. 23–24.12 kontrol kayıtlarında PC gecikmesi 2,50 ile 2,59 ms arasında değişti. Bu aralığın içindeki bir fark, ayarın etkisi olarak görülemez.

### CS2 ayarları

<p><img src="docs/img/cs2-gecikme-tr.svg" alt="CS2 ayarları: ortalama ve p99 PC gecikmesi" width="900"></p>

### Windows ayarları

<p><img src="docs/img/windows-gecikme-tr.svg" alt="Windows ayarları: ortalama ve p99 PC gecikmesi" width="900"></p>

### Ekran kartı hız aşırtma

<p><img src="docs/img/gpu-gecikme-tr.svg" alt="Hız aşırtma ve güç sınırı: ortalama ve p99 PC gecikmesi" width="900"></p>

### Gecikme, saniye saniye

<p><picture>
<source media="(prefers-color-scheme: dark)" srcset="docs/img/gecikme-zaman-tr-dark.svg">
<img src="docs/img/gecikme-zaman-tr-light.svg" alt="Sekiz ayarda PC gecikmesinin 100 saniyelik benchmark boyunca değişimi" width="900">
</picture></p>

**PC gecikmesi:** CS2'nin girdiyi okumasından karenin ekrana gönderilmesine kadar geçen süre. Yazılımla hesaplanır. Fare ve ekran paneli dahil değildir. **p99:** Karelerin %99'unda gecikme bu değerin altındadır.

NVIDIA, FPS, kare süresi, BIOS, RAM, ekran kartı ve güç planı grafikleri: [Bütün sonuçlar](docs/results.md).

## İçerik

| Yer | Konu |
|---|---|
| [Sonuçlar](docs/results.md) | Bütün grafikler ve tablolar |
| [Windows ve CS2](docs/windows.md) | Windows, NVIDIA ve oyun içi ayar testleri |
| [BIOS](docs/bios.md) | RAM zamanlamaları, PBO, FACEIT ayarları |
| [Ekran kartı](docs/gpu.md) | Hız aşırtma ve undervolt testleri |
| [Ölçüm yöntemi](docs/methodology.md) | Test sistemi, benchmark, karar kuralı, sınırlar |
| [Rehber](docs/guide.md) | Hazırlık, ayar kontrolü, başka sistemlere uyarlama, sorun giderme |
| [`app/`](app) | CS2 Latency Test |
| [`scripts/`](scripts/README.md) | Diğer ölçüm, kontrol ve analiz betikleri |
| [`data/`](data/README.md) | Ham veri ve veri sözlüğü |
