# Veri sözlüğü

Bu klasör, depodaki tüm sonuçların ham verisini içerir. Ölçüm tabloları CSV biçimindedir. Anonimleştirilmiş CS2 `console.log` kayıtları [`console-logs/`](console-logs/README.md) klasöründedir.

## Genel kurallar

- **Biçim:** Virgülle ayrılmış, tırnaklı alanlar, UTF-8 kodlama. Bazı dosyalarda UTF-8 BOM vardır (Excel için).
- **Ondalık ayırıcı:** Nokta (örnek: `942.2`).
- **Tarih:** `YYYY-AA-GG` (örnek: `2026-10-24`).
- **Boş hücre:** Değer kaydedilmedi.
- **Metin:** Türkçe karakterler ASCII olarak yazıldı (örnek: `Golge Yuksek`, `kayit`, `isinma`).
- **FPS değerleri:** CS2'nin VProf özetinden alındı (`capframex-runs.csv` hariç: CapFrameX kare sürelerinden hesaplandı). Benchmark haritası: Workshop `3240880604` (de_dust2). Ayrıntı: [Ölçüm yöntemi](../docs/methodology.md).

## Dosyalar

| Dosya | Satır | İçerik |
|---|---|---|
| [`bios-runs.csv`](bios-runs.csv) | 134 | BIOS testlerinin tüm benchmark koşuları ve 2 maç |
| [`bios-summary.csv`](bios-summary.csv) | 18 | BIOS testlerinde test ve koşul başına medyan, en düşük ve en yüksek değerler |
| [`bios-tests.csv`](bios-tests.csv) | 14 | Her BIOS testinin durumu, değişen ayar, yöntem ve sonuç |
| [`bios-final-state.csv`](bios-final-state.csv) | 2336 | Güncel BIOS ayarlarının tam dökümü (26.10.2026) |
| [`bios-aod-fields.csv`](bios-aod-fields.csv) | 227 | AMD Overclocking değişkeninin (AodSetupRpl) alanları |
| [`windows-gpu-runs.csv`](windows-gpu-runs.csv) | 308 | Windows, ekran kartı, FCLK, sunum kipi, gölge, RAM, BCLK, sürücü, Curve Optimizer, başlatma seçeneği, custom OS, Oyun Modu, gecikme, arka plan önceliği ve güç planı testlerinin CS2 koşuları |
| [`latency-runs.csv`](latency-runs.csv) | 42 | Gecikme, arka plan önceliği ve güç planı testlerinin kayıt koşuları: kare süresi yüzdelikleri, akıcılık ölçütleri, kare başlangıcından ekrana süre ve PC gecikmesi |
| [`capframex-runs.csv`](capframex-runs.csv) | 162 | 23–25.12 Windows, NVIDIA, CS2 ve ekran kartı testlerinin CapFrameX kayıtları: FPS, kare süresi yüzdelikleri, PC gecikmesi ve takılma sayıları |
| [`capframex/`](capframex) | 162 dosya | Aynı kayıtların kare verisi: `D1` … `D6` ve `G50` … `G57` kare kare (`.csv.gz`), `G58` … `G119` dağılım özeti (`.txt.gz`) |
| [`capframex-gpu.csv`](capframex-gpu.csv) | 264 | 25.12 kayıtları (`G115` … `G119`) sırasında ekran kartı ölçümleri: saat, güç, sıcaklık, yük ve güç sınırı |
| [`power-plan-cpu.csv`](power-plan-cpu.csv) | 24 | Güç planı testinin kayıt koşularında HWiNFO işlemci özeti: çekirdek saatleri, efektif saat, C6 ve C0, paket gücü, sıcaklık |
| [`gpu-superposition.csv`](gpu-superposition.csv) | 53 | Unigine Superposition 1080p Extreme puanları |
| [`gpu-stability.csv`](gpu-stability.csv) | 24 | Ekran kartı kararlılık testleri |
| [`console-logs/`](console-logs/README.md) | 36 dosya | Anonimleştirilmiş CS2 `console.log` kayıtları (VProf raporları dahil). 19.10, 26.10, 02.11 ve 03.11 oturumları. |

## bios-runs.csv

BIOS testlerinin (18–19.10.2026) her CS2 koşusu.

| Sütun | Anlamı | Birim |
|---|---|---|
| `Tarih` | Koşunun tarihi | |
| `Oturum` | CS2 oturumu: `O0` … `O10`. `O1m` = maç. Oturumun testleri `bios-tests.csv` dosyasındadır. | |
| `Sira` | Koşunun oturumdaki sırası | |
| `Dakika` | Oturumun ilk koşusundan sonra geçen süre | dakika |
| `Test` | Test adı (örnek: `PBO200_MB`, `CoreL2`, `NitroCombo`) | |
| `Kosul` | Koşul etiketi ve CS2 affinity maskesi. Örnek: `B (0xFFFF)` tüm çekirdekler, `A1 (0xFFFE, CPU0 haric)`, `H (0xFFFF, High)` yüksek öncelik | |
| `Tip` | `kayit` = karşılaştırmaya girer. `isinma` = ısınma koşusu, karşılaştırmaya girmez. `olcum-disi` = başka bir ölçüm sırasında alındı. `mac` = gerçek maç, benchmark ile karşılaştırılamaz. | |
| `Avg_FPS` | Ortalama FPS | FPS |
| `P1_FPS` | %1 düşük FPS | FPS |
| `P99_ms` | Karelerin %99'unun altında kaldığı süre | ms |
| `Ort_kare_ms` | Ortalama kare süresi | ms |
| `Maks1s_P50_ms` | Her saniyedeki en uzun karenin medyanı | ms |
| `Maks1s_P95_ms` | Her saniyedeki en uzun karenin 95. yüzdeliği. Takılmayı gösterir. | ms |
| `Kare` | Koşudaki kare sayısı | |
| `Saniye` | Koşudaki 1 saniyelik aralık sayısı | saniye |
| `Not` | Özel durumlar | |

## bios-summary.csv

`bios-runs.csv` dosyasındaki `kayit` koşularından hesaplandı. Sütunlar: `Test`, `Oturum`, `Kosul`, `n` (koşu sayısı), ardından `Avg`, `P1`, `P99` için `_medyan`, `_min`, `_maks` değerleri, `Ort_kare_medyan_ms`, `Maks1s_P50_medyan_ms` ve `Maks1s_P95_medyan_ms`. Birimler `bios-runs.csv` ile aynıdır.

## bios-tests.csv

| Sütun | Anlamı |
|---|---|
| `Test`, `Oturum`, `Tarih` | Test adı, CS2 oturumu ve tarih |
| `BIOS_durumu` | Testteki BIOS ayarlarının özeti |
| `Bu_testte_degisen` | Bir önceki teste göre değişen ayar |
| `Affinity`, `Oncelik` | CS2 affinity maskesi ve işlem önceliği |
| `Isinma`, `Kayit` | Isınma ve kayıt koşusu sayısı |
| `Yontem` | Ölçüm yöntemi (elle veya otomatik, dönüşümlü sıra) |
| `NVRAM_goruntusu` | Testin BIOS görüntüsünün adı |
| `Karsilastirma` | Karşılaştırılan test |
| `Sonuc` | Ölçülen etki ve karar |

## bios-final-state.csv

Güncel BIOS ayarlarının tam dökümü. 26.10.2026 tarihli NVRAM görüntüsünden [`Export-BiosSetting.ps1`](../scripts/bios/Export-BiosSetting.ps1) ile oluşturuldu. Bu işlemciyle ilgisi olmayan `AmdSetupPHX` ve `AmdSetupSTXKRK` değişkenleri çıkarıldı.

| Sütun | Anlamı |
|---|---|
| `Form` | BIOS menü sayfası |
| `Prompt` | Ayarın menüdeki adı |
| `VarStore` | Ayarın saklandığı UEFI değişkeni (örnek: `VARSTORE_OCMR_SETTINGS_NAME`, `AmdSetupRPL`, `Setup`) |
| `Off`, `Size` | Değişken içindeki konum (onaltılık) ve bayt sayısı |
| `Value`, `ValueHex` | Ham değer (ondalık ve onaltılık) |
| `Option` | Değerin menüdeki karşılığı |
| `Default` | `E` = varsayılan değerde. `H` = varsayılandan farklı. `?` = varsayılan bilinmiyor. |
| `Sup` | `GIZLI` = menüde her zaman gizli. `KOSUL` = başka bir ayara bağlı olarak görünür. Boş = her zaman görünür. |
| `Gray` | `GRI` = koşula bağlı olarak değiştirilemez |
| `Range` | En küçük, en büyük değer ve adım |
| `Kind` | Ayar türü: `OneOf` (seçim listesi), `Numeric` (sayı), `CheckBox` |

## bios-aod-fields.csv

AMD Overclocking menüsünün ayarlarını saklayan `AodSetupRpl` değişkeninin alanları. Bu menü BIOS ayar sözlüğünde yoktur. Alan adları ve konumları NVRAM farklarından çıkarıldı.

| Sütun | Anlamı |
|---|---|
| `Ofset` | Alanın değişken içindeki konumu (onaltılık) |
| `Alan` | Alan adı (örnek: `AodFclkFrequency`, `AodAllCoreCurveOptimizerMagnitude`) |
| `Bayt` | Alanın bayt sayısı |
| `Son_durum` | Güncel değer (26.10.2026) |
| `Baslangic_Asama1` | RAM Aşama 1 başlangıcındaki değer |
| `Eski_profil_2402` | BIOS 2402 profilindeki değer |

Çok baytlı alanlarda (örnek: `Header`, 44 bayt) değer bir sayı olarak gösterilir ve anlamlı değildir.

## windows-gpu-runs.csv

Windows ve ekran kartı testlerinin (23.10–03.11.2026) her CS2 koşusu. `G21` … `G25` oturumları 26.10 RAM ve BCLK testleridir: her oturumda BIOS ayarı farklıdır, ekran kartı ayarı aynıdır. BIOS ayarı ilk satırın `Not` sütunundadır.

`G26` … `G38` oturumları 26.10 ve 02.11 testleridir: NVIDIA sürücüsü 621.01 ve 621.12 (`G26`, `G28`), NVIDIA App 3D ayarları (`G27`), doku süzme kalitesi (`G29`, `G30`), Curve Optimizer −10 ve Auto (`G31`, `G32`) ve CS2 başlatma seçenekleri (`G33` … `G38`). `G33` … `G38` aynı Windows oturumunda ölçüldü. Her biri yeni bir CS2 işlemidir. `G33`, `G36` ve `G38` ek seçeneksiz kontrol bloklarıdır.

`G39` … `G42` oturumları 02.11 custom OS paket testidir ([Windows: Custom OS ayarları](../docs/windows.md#custom-os-ayarları-atlasos-revios-rapidos)). `G40` … `G42` aynı Windows oturumunda A-B-A sırasıyla ölçüldü. Her biri yeni bir CS2 işlemidir. `G41`'de 9 hizmet geçici olarak durduruldu, Game DVR ve arka plan uygulamaları kapatıldı. `G40` ve `G42` kontrol bloklarıdır. `G39` ilk denemedir: betik hatası yüzünden ilk kayıt koşusundan sonra durdu. Bu koşu `gecersiz` olarak işaretlendi.

`G43` … `G46` oturumları 02.11 Oyun Modu testidir ([Windows: Oyun Modu](../docs/windows.md#oyun-modu)). Aynı Windows oturumunda A, G, B, A sırasıyla ölçüldü. `G44`'te Oyun Modu açıktı. `G45` custom OS paketinin ikinci ölçümüdür. `G43` ve `G46` kontrol bloklarıdır.

`G47` 02.11 gecikme testidir ([Windows: Gecikme ve akıcılık](../docs/windows.md#gecikme-ve-akıcılık)). Tek bir CS2 oturumunda A (CPU 0 hariç), B (tüm çekirdekler) ve C (CPU 0 hariç) blokları ölçüldü. Bu oturumda GPU kaydı tutulmadı, GPU sütunları boştur. Gecikme değerleri `latency-runs.csv` dosyasındadır.

`G48` 02.11 arka plan önceliği testidir ([Windows: Arka plan uygulamalarının önceliği](../docs/windows.md#arka-plan-uygulamalarının-önceliği-process-lasso-benzeri)). Tek bir CS2 oturumunda A (normal), B (arka plan uygulamaları Idle önceliğinde) ve C (normal) blokları ölçüldü. GPU kaydı tutulmadı.

`G49` 03.11 güç planı testidir ([Windows: Güç planı](../docs/windows.md#güç-planı)). Tek bir CS2 oturumunda A ve H (özel plan, kontrol), B (Dengeli), C (Dengeli + "En iyi performans" güç modu), D (Yüksek performans), E (Atlas), F (RapidOS) ve G (özel plan + idle kapalı) blokları ölçüldü. GPU kaydı tutulmadı. İşlemci değerleri `power-plan-cpu.csv` dosyasındadır.

| Sütun | Anlamı | Birim |
|---|---|---|
| `Tarih` | Koşunun tarihi | |
| `Oturum` | CS2 oturumu: `G1` … `G49` | |
| `Sira` | Koşunun oturumdaki sırası | |
| `Test` | Test adı (örnek: `2x2`, `Sunum modu`, `Undervolt`, `Golge Yuksek`) | |
| `Kosul` | Oturumdaki koşul etiketi. `W1`, `W2` = ısınma. | |
| `GPU_ayar` | Ekran kartı ayarı: çekirdek ofseti / bellek ofseti / güç sınırı yüzdesi. `V0` = Core Voltage 0. `VF ... @ ... mV` = undervolt eğrisi. | MHz / MHz / % |
| `Benzesim` | CS2 affinity maskesi: `0xFFFF` tüm mantıksal işlemciler, `0xFFFE` CPU 0 hariç | |
| `Tip` | `kayit`, `isinma`, `gecersiz` (koşul bozuldu) veya `cokme` (koşu yarıda kaldı) | |
| `Avg_FPS`, `P1_FPS` | Ortalama FPS ve %1 düşük FPS | FPS |
| `GPU_MHz` | Yük altında GPU çekirdek saatinin medyanı (`nvidia-smi`) | MHz |
| `Bellek_MHz` | Yük altında bellek saatinin medyanı (`nvidia-smi` birimi) | MHz |
| `GPU_W` | Yük altında ortalama kart gücü (`nvidia-smi`) | W |
| `Not` | Özel durumlar | |

## latency-runs.csv

02.11 gecikme (`G47`) ve arka plan önceliği (`G48`) testlerinin ve 03.11 güç planı testinin (`G49`) kayıt koşuları. Değerler her koşunun VProf penceresinden (raporun 125 ile 3 saniye öncesi arası) hesaplandı. Kaynak: WPR ile dosyaya alınan kayıt ve `PresentMon --etl_file` ([yöntem](../docs/methodology.md#presentmon)). Akıcılık sütunları ([tanımlar](../docs/methodology.md#akıcılık-ölçütleri)) 03.11'de üç testin kayıtlarından hesaplandı.

| Sütun | Anlamı | Birim |
|---|---|---|
| `Tarih`, `Oturum`, `Kosu` | Tarih, CS2 oturumu ve koşu adı (`A1` … `H3`) | |
| `Benzesim` | CS2 affinity maskesi: `0xFFFE` CPU 0 hariç, `0xFFFF` tüm mantıksal işlemciler | |
| `Kosul` | `G47`: `CPU 0 haric` veya `tum cekirdekler`. `G48`: `normal` veya `arka plan Idle` (oturumdaki arka plan uygulamaları en düşük öncelikte). `G49`: güç planı (`FPSHEAVEN2026`, `Dengeli`, `Dengeli + En iyi performans`, `Yuksek performans`, `Atlas`, `RapidOS`, `FPSHEAVEN2026 + idle kapali`) | |
| `Avg_FPS`, `P1_FPS` | VProf ortalama FPS ve %1 düşük FPS | FPS |
| `Kare` | PresentMon'un penceredeki kare sayısı | |
| `Kare_p50_ms`, `Kare_p99_ms`, `Kare_p999_ms` | Kare süresinin medyanı, 99. ve 99,9. yüzdeliği | ms |
| `Kare_4ms_ustu` | 4 ms'den uzun kare sayısı (takılma) | |
| `Ekran_gecikmesi_ort_ms`, `Ekran_gecikmesi_p99_ms` | Kare başlangıcından ekrana süre: ortalama ve 99. yüzdelik | ms |
| `PC_gecikmesi_ort_ms`, `PC_gecikmesi_p99_ms` | Girdinin okunmasından ekrana süre (Reflex PCLStats işaretleri): ortalama ve 99. yüzdelik | ms |
| `Kare_std_ms` | Kare süresinin standart sapması | ms |
| `Kare_farki_ort_ms`, `Kare_farki_p99_ms` | Art arda iki karenin süre farkı (mutlak değer): ortalama ve 99. yüzdelik | ms |
| `Maks1s_P50_ms`, `Maks1s_P95_ms` | Her 1 saniyelik aralıktaki en uzun karenin medyanı ve 95. yüzdeliği | ms |
| `Kare_6ms_ustu`, `Kare_8ms_ustu` | 6 ve 8 ms'den uzun kare sayısı | |
| `Animasyon_hatasi_ort_ms`, `Animasyon_hatasi_p99_ms` | PresentMon `MsAnimationError` (mutlak değer): ortalama ve 99. yüzdelik | ms |
| `Simulasyon_araligi_std_ms` | `MsBetweenSimulationStart` değerinin standart sapması | ms |
| `PC_gecikmesi_std_ms` | PC gecikmesinin standart sapması | ms |
| `Not` | Özel durumlar | |

## capframex-runs.csv

23–25.12 testlerinin kayıt koşuları ([kurulum ayarları](../docs/windows.md#kurulum-ayarları-capframex-testleri), [NVIDIA ayarları](../docs/windows.md#nvidia-ayarları-tek-tek-capframex), [Win32PrioritySeparation](../docs/windows.md#win32priorityseparation), [CS2 ayarları](../docs/windows.md#cs2-ayarları-capframex-testleri), [MSAA](../docs/windows.md#msaa), [ekran kartı](../docs/gpu.md#gecikme-ve-güç-sınırı-2512)). Her satır bir CapFrameX 1.9.3 kaydıdır: benchmark kayıtları 100, 23.12 deathmatch kayıtları (`D1` … `D6`) 120 saniyedir. Deathmatch kayıtlarında oyun içi görüntü ayarları kaydedilmedi. Isınma koşuları kaydedilmedi. CS2 affinity maskesi `0xFFFF`'tir (tüm çekirdekler).

`D1` … `G114` kayıtlarında ekran kartı stoktur. `G115` … `G119` kayıtlarında (25.12) Reflex kapalı, gölge Düşük'tür. `G115` tek bir CS2 oturumudur: MSAA 2x, ekran kartı ayarı `Kosul` sütunundadır. `G116` … `G119` dört ayrı CS2 işlemidir: ekran kartı +425 / +3000 / 350 W, MSAA değeri `Kosul` sütunundadır. Çekirdek ve bellek ofseti Afterburner birimindedir (MHz).

| Sütun | Anlamı | Birim |
|---|---|---|
| `Tarih`, `Saat`, `Oturum`, `Kosu` | Tarih, kaydın bittiği yerel saat, CS2 oturumu (`G50` … `G119`) veya deathmatch kaydı (`D1` … `D6`) ve sıra | |
| `Kosul` | Bloktaki ayar durumu | |
| `HAGS` | CapFrameX'in kaydettiği HAGS durumu | |
| `Fare_Hz` | Fare raporlama hızı | Hz |
| `CapFrameX_sensor`, `Sensor_okuma` | CapFrameX sensör okuması açık mı ve kayıttaki okuma sayısı | |
| `Avg_FPS` | Kare sayısı / toplam süre | FPS |
| `Low1_FPS`, `Low01_FPS` | En uzun %1 ve %0,1 karenin ortalama süresinden hesaplanan FPS. VProf `P1_FPS` ile aynı değildir. | FPS |
| `Kare`, `Kare_p50_ms`, `Kare_p99_ms`, `Kare_p999_ms` | Kare sayısı ve kare süresi yüzdelikleri | ms |
| `Kare_farki_ort_ms`, `Animasyon_hatasi_ort_ms` | Art arda iki karenin süre farkı ve animasyon hatası (mutlak değer ortalaması). Animasyon hatası `G107` için boştur, çünkü CapFrameX Legacy Flip ile geçersiz değer kaydetti. | ms |
| `PC_gecikmesi_ort_ms`, `_p50_ms`, `_p99_ms` | CapFrameX `PcLatency`: ortalama, medyan ve 99. yüzdelik. `G114` için boştur, çünkü değer kaydedilmedi. | ms |
| `GPU_aktif_ort_ms`, `CPU_aktif_ort_ms` | Kare başına GPU ve CPU aktif süresi | ms |
| `Maks1s_P50_ms` | Her saniyedeki en uzun karenin medyanı | ms |
| `Kare_4ms_ustu` … `Kare_8ms_ustu` | 4, 5, 6 ve 8 ms'den uzun kare sayısı | |
| `Kare_verisi` | Kare verisinin dosyası | |
| `JSON_SHA256` | Özgün CapFrameX JSON dosyasının SHA-256 değeri. JSON dosyaları boyutları nedeniyle depoda yoktur. `G73` … `G119` için boştur, çünkü özgün dosyalar ölçüm yapılan bilgisayardan alınmadı. | |

`capframex/*.csv.gz` dosyalarının sütunları: `MsBetweenPresents`, `PcLatency`, `GpuActive`, `CpuActive`, `AnimationError` (ms, 3 ondalık, kare sırasıyla). `PcLatency` için `0`, o karede değer olmadığını gösterir.

`capframex/*.txt.gz` dosyaları her kaydın dağılımını tutar. Kare sırası yoktur, ama tablodaki FPS, süre ve uzun kare değerleri bu dosyalardan yeniden hesaplanabilir. Süreler 0,0001 ms birimindedir. Satırlar:

- `FT`, `PCL`, `GPU`, `CPU`, `ANIM`, `FARK`: kare süresi, PC gecikmesi, GPU aktif, CPU aktif, animasyon hatası ve art arda iki karenin farkı. İlk sayı değer sayısıdır. Sonraki sayılar küçükten büyüğe sıralı değerlerdir ve her sayı bir önceki değere göre farktır. `fark:n`, değerin `n` kez geçtiğini gösterir. `-2147483648`, o karede değer olmadığını gösterir.
- `SANIYE`: her saniye için kare sayısı, en uzun kare ve ortalama PC gecikmesi (`:` ile ayrılmış).
- `UZUN`: 4 ms'den uzun her kare için kayıttaki zaman, kare süresi, CPU aktif, GPU aktif ve PC gecikmesi.

## capframex-gpu.csv

25.12 kayıtları (`G115` … `G119`) sırasında `nvidia-smi` ile 5 saniyede bir alınan ekran kartı ölçümleri. Her kayıtta 22 ölçüm vardır.

| Sütun | Anlamı | Birim |
|---|---|---|
| `Tarih`, `Oturum`, `Kosu` | Tarih, CS2 oturumu ve koşu (`capframex-runs.csv` ile aynı) | |
| `Olcum` | Kayıttaki ölçüm sırası | |
| `GPU_MHz`, `Bellek_MHz` | Çekirdek ve bellek saati | MHz |
| `GPU_W` | Kart gücü | W |
| `GPU_C` | Çekirdek sıcaklığı | °C |
| `GPU_yuk_yuzde` | Kart yükü | % |
| `Guc_siniri_W` | Geçerli güç sınırı | W |
| `Saat_nedeni` | `clocks_event_reasons.active` bit maskesi (onaltılık). `0x4` biti güç sınırının devrede olduğunu gösterir. Bu bit hiçbir satırda yoktur. | |

## power-plan-cpu.csv

03.11 güç planı testinin (`G49`) kayıt koşularında HWiNFO işlemci özeti. HWiNFO sensörleri saniyede bir okundu ([`Export-HwinfoLog.ps1`](../scripts/hwinfo/Export-HwinfoLog.ps1)). Değerler her koşunun VProf penceresinden (raporun 125 ile 3 saniye öncesi arası) hesaplandı. Ham HWiNFO kaydı yayımlanmadı (donanım seri numaraları içerir).

| Sütun | Anlamı | Birim |
|---|---|---|
| `Tarih`, `Oturum`, `Kosu` | Tarih, CS2 oturumu ve koşu adı (`A1` … `H3`) | |
| `Kosul` | Güç planı (`latency-runs.csv` ile aynı adlar) | |
| `Ornek` | Penceredeki HWiNFO örnek sayısı | |
| `Cekirdek_MHz_ort`, `Cekirdek_MHz_en_hizli` | Çekirdek saati (`Core N Clock`): 8 çekirdeğin ortalaması ve her örnekteki en hızlı çekirdeğin ortalaması | MHz |
| `Efektif_MHz_ort`, `Efektif_MHz_en_yuksek` | Efektif saat (uyku dahil ortalama saat): HWiNFO `Average Effective Clock` ve her örnekte en yüksek iş parçacığının ortalaması | MHz |
| `Paket_W` | İşlemci paket gücünün ortalaması | W |
| `Tctl_maks_C` | Penceredeki en yüksek Tctl/Tdie | °C |
| `C6_ort_yuzde`, `C0_ort_yuzde` | Çekirdeklerin C6 (derin uyku, park dahil) ve C0 (aktif) durumunda geçirdiği sürenin ortalaması | % |
| `Cekirdek_MHz_0_7`, `C6_yuzde_0_7` | Çekirdek 0 … 7 için saat ve C6 oranı, `/` ile ayrılmış | MHz, % |
| `Not` | Özel durumlar | |

## gpu-superposition.csv

Unigine Superposition 1.1, 1080p Extreme puanları.

| Sütun | Anlamı | Birim |
|---|---|---|
| `Tarih` | Ölçüm tarihi | |
| `Seri` | `A` = 23.10, stok, çekirdek ve bellek adımları (fan %70 sabit). `UV` = 23.10, ilk undervolt denemesi. `B` = 23.10, bellek +3000 ile çekirdek sınırı (fan otomatik). `V` = 24.10, Core Voltage %100. `U` = 25.10, undervolt serisi. | |
| `Sira` | Serideki sıra | |
| `Cekirdek_ofset`, `Bellek_ofset` | Afterburner ofsetleri. `VF egrisi` = undervolt eğrisi kullanıldı. | MHz |
| `Guc_limiti_yuzde` | Güç sınırı (%100 = 300 W, %116 = 350 W) | % |
| `Fan` | Fan ayarı | |
| `VF_hedef` | Undervolt hedefi (frekans @ voltaj) veya Core Voltage ayarı | |
| `Puan` | Superposition puanı | |
| `GPU_MHz`, `Bellek_MHz` | Koşu sırasında çekirdek ve bellek saati | MHz |
| `Voltaj_mV` | Çekirdek voltajı | mV |
| `GPU_W` | Kart gücü | W |
| `Sonuc` | `temiz`, `TDR` (sürücü sıfırlandı) veya `cokme` | |
| `Not` | Özel durumlar | |

## gpu-stability.csv

| Sütun | Anlamı | Birim |
|---|---|---|
| `Tarih` | Test tarihi | |
| `Ayar` | Ekran kartı ayarı (çekirdek / bellek / güç veya VF eğrisi) | |
| `Test` | Test aracı: OCCT, MSI Kombustor, Superposition veya CS2 benchmark | |
| `Test_ayari` | Testin ayarları | |
| `Sure_dk` | Test süresi | dakika |
| `Sonuc` | `gecti`, `temiz`, `TDR` veya `cokme` | |
| `GPU_MHz` | Çekirdek saati | MHz |
| `GPU_W` | Ortalama kart gücü | W |
| `Maks_C` | En yüksek GPU sıcaklığı | °C |
| `Not` | Özel durumlar | |

## Lisans

Bu klasördeki veriler deponun [MIT lisansı](../LICENSE) kapsamındadır.

---

[Ana sayfa](../README.md)
