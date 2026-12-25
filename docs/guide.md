# Rehber

## Başlamadan önce

Ayarları uygulamadan önce bu sayfadaki hazırlığı yapın. Taban ölçümü olmadan, bir ayarın sizin sisteminizde işe yarayıp yaramadığını göremezsiniz.

### 1. Depoyu indirin

1. GitHub sayfasında **Code → Download ZIP** seçin ve klasörü açın. Git kullanıyorsanız: `git clone https://github.com/cullewie/cs2bench`.
2. PowerShell'i **yönetici olarak** açın ve depo klasörüne geçin.
3. Betiklerin bu pencerede çalışmasına izin verin. Bu ayar yalnızca açık pencere için geçerlidir:

   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   ```

4. Mevcut durumu görün. Kontrol betiği yalnızca okur ([Kontrol](#kontrol)):

   ```powershell
   .\scripts\check\Test-Configuration.ps1
   ```

### 2. Araçlar

Araçları yalnızca resmi sayfalarından indirin.

| Araç | Ne için | Gerekli mi |
|---|---|---|
| [MSI Afterburner](https://www.msi.com/Landing/afterburner/graphics-cards) | Ekran kartı profili ([Ekran kartı](gpu.md)) | Ekran kartı adımı için |
| [HWiNFO](https://www.hwinfo.com/download/) | FCLK, UCLK, saat ve sıcaklık kontrolü | Önerilir |
| [TestMem5](https://github.com/CoolCmd/TestMem5), [Karhu RAM Test](https://www.karhusoftware.com/ramtest/), [y-cruncher](http://www.numberworld.org/y-cruncher/) veya [MemTest86](https://www.memtest86.com/) | Bellek kararlılık testi ([BIOS](bios.md#bellek-kararlılık-testi)) | RAM'i elle ayarlıyorsanız zorunlu. EXPO/XMP'de önerilir. |
| [OCCT](https://www.ocbase.com/download) | İşlemci, ekran kartı ve ekran kartı belleği kararlılık testi | Hız aşırtma yapıyorsanız |
| [Unigine Superposition](https://benchmark.unigine.com/superposition), [MSI Kombustor](https://geeks3d.com/furmark/kombustor/) | Ekran kartı sınırını bulma ([Kendi sınırınızı bulma](gpu.md#kendi-sınırınızı-bulma)) | Ekran kartı sınırını kendiniz bulacaksanız |
| [CoreCycler](https://github.com/sp00n/corecycler) | Çekirdek bazında işlemci testi | Curve Optimizer değiştirecekseniz |
| [PresentMon 2.6.0](https://github.com/GameTechDev/PresentMon/releases) | Sunum kipi (Legacy Flip) kontrolü, gecikme ve akıcılık ölçümü | İsteğe bağlı. `PresentMon-2.6.0-x64.exe` dosyasını `scripts\windows\` klasörüne koyun. |

### 3. CS2'yi ölçüme hazırlayın

1. Benchmark haritasına abone olun: [CS2 FPS BENCHMARK DUST2](https://steamcommunity.com/sharedfiles/filedetails/?id=3240880604) (Workshop `3240880604`). Steam haritayı indirir.
2. CS2 → **Ayarlar → Oyun → Geliştirici konsolunu etkinleştir** değerini **Evet** yapın. Konsol tuşunu değiştirmeyin (1'in solundaki tuş). Otomasyon bu tuşu kullanır.
3. Steam → CS2 → **Özellikler → Başlatma seçenekleri** alanına `-condebug` ekleyin. Bu seçenek VProf sonuçlarını `console.log` dosyasına yazar. Yalnızca ölçüm için gerekir.
4. Ölçüm sırasında FACEIT'i kapatın. Otomasyon CS2'ye tuş gönderir.
5. Arka planda ağır çalışan uygulamaları kapatın. Bu sistemde Spotify'ın görüntü işleme süreci FPS'i ~%3 düşürdü ([Sapma kaynakları](methodology.md#sapma-kaynakları)).

Elle denemek için konsola `map_workshop 3240880604 de_dust2` yazın. Yaklaşık 129 saniye sonra konsolda `[VProf] FPS: Avg=…, P1=…` satırı görünür.

### 4. Taban ölçümü

Hiçbir ayarı değiştirmeden önce ölçün. CS2 açık ve ön planda olsun, konsol kapalı olsun. Koşu sırasında klavyeye ve fareye dokunmayın.

```powershell
# 1) 6 ısınma koşusu (~15 dakika). Yeni açılan CS2'de FPS ilk ~6 koşuda %1,2-1,3 düşer.
.\scripts\bench\Invoke-Cs2Benchmark.ps1 -Plan ISINMA:0xFFFF:6 -Warmups 6

# 2) 6 kayıt koşusu ve rapor
$bas = Get-Date -Format 'MM/dd HH:mm'
.\scripts\bench\Invoke-Cs2Benchmark.ps1 -Plan TABAN:0xFFFF:6 -Warmups 0
.\scripts\bench\Get-VProfReport.ps1 -Start $bas -Name TABAN
```

- Rapordaki Avg ve P1 medyanlarını not edin.
- Her ayar adımından sonra aynı iki komutu yeni bir CS2 oturumunda tekrarlayın (`TABAN` yerine adımın adını yazın).
- Ayrı oturumlar arasında ±%0,6 sapma normaldir. Daha küçük farklar ayar etkisi sayılmaz. Önemli bir kararı A-B-A sırasıyla doğrulayın: ayar A, ayar B, sonra yine ayar A ([Karar kuralı](methodology.md#karar-kuralı)).
- P1 tek koşuda ±%5 oynar. P1'i yalnızca çok koşunun ortalamasıyla değerlendirin.
- `0xFFFF` 16 mantıksal işlemcinin hepsini kullanır. CPU 0 dışlamasını ölçerken `0xFFFE` kullanın ([Windows](windows.md#cs2yi-cpu-0-dışında-çalıştırma)). Farklı işlemcide maskeyi şu komutla bulun: `'0x{0:X}' -f ((1 -shl [Environment]::ProcessorCount) - 1)`. Bu değer tüm işlemcilerdir. Bir eksiği CPU 0 hariçtir. Örnek: 12 mantıksal işlemcide `0xFFF` ve `0xFFE`. Betik, işlemci sayısını aşan maskeyi kabul etmez.

### 5. Yedek alın

- BIOS'ta mevcut ayarları profile kaydedin: **Tool → ASUS User Profile → Save to Profile**. Bir ayardan sonra sistem açılmazsa bu profile dönersiniz.
- BitLocker kullanıyorsanız kurtarma anahtarını hazır tutun.

## Kontrol

Ayarları uyguladıktan sonra, BIOS güncellemesinden sonra veya CMOS sıfırlamasından sonra tüm ayarları tek komutla doğrulayın.

### Kontrol betiğini çalıştırma

Yönetici PowerShell'de depo klasörünü açın ve şu komutları çalıştırın:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\check\Test-Configuration.ps1               # BIOS, Windows ve ekran kartı
.\scripts\check\Test-Configuration.ps1 -Fan          # Fan ve pompa eğrileriyle birlikte
.\scripts\check\Test-Configuration.ps1 -RamMts 6000  # RAM hızı hedefi (EXPO/XMP veya DDR5-6000)
.\scripts\check\Test-Configuration.ps1 -NoGpu        # Ekran kartı hız aşırtması kullanmıyorsanız
```

> [!NOTE]
> Bu betik **yalnızca okur**. NVRAM'e, kayıt defterine veya başka bir dosyaya yazmaz.

Betik şunları yapar:
- Canlı BIOS değerlerini (UEFI NVRAM) [`bios-target-2503.csv`](../scripts/check/bios-target-2503.csv) listesiyle karşılaştırır.
- Windows'ta şunları denetler: SMT, RAM hızı, Secure Boot, TPM, VBS/HVCI, HAGS, WHEA hataları, güç planında çekirdek park etme ve işlemci boşta kalma.
- Ekran kartında güç sınırını denetler. Afterburner profili uygulanmışsa güç sınırı kartın en yüksek değerindedir. Yeniden başlatmadan veya sürücü hatasından (TDR) sonra stok değere döner. Açılıştan beri TDR olup olmadığını da yazar.
- Oyun Modu, `cs2.exe` için tam ekran iyileştirmeleri, Ethernet EEE ve `steam.exe` ile `cs2.exe` affinity durumunu bilgi olarak gösterir. Bu ayarlar isteğe bağlıdır. Bu satırlar farklı ayar sayılmaz.
- Her farklı ayar için menü yolunu veya düzeltme adımını yazar.
- Çıkış kodu, farklı ayar sayısını verir. 0 ise tüm ayarlar doğrudur.

Örnek çıktının son satırı (CS2 kapalıyken):

```text
Ozet: BIOS 70/70 tamam, Windows 12/16 tamam, toplam farkli: 0
```

"BILGI" satırları farklı ayar sayılmaz. Örnek: HAGS için kayıt defterinde değer yoksa Windows varsayılanı geçerlidir. CS2 kapalıysa `cs2.exe` satırı "calismiyor" gösterir.

**RAM hızı:** Varsayılan hedef, listedeki **Memory Frequency** değeridir (8000). EXPO/XMP veya DDR5-6000 kullanıyorsanız `-RamMts` ile kitin hızını verin. `-RamMts 0` bu kontrolü atlar.

**Ekran kartı saati:** Saat ofseti NVIDIA'nın `nvidia-smi` ve NVML arayüzlerinde görünmez (Afterburner'ın yazdığı ofset orada 0 okunur). Bu yüzden betik güç sınırını gösterge olarak kullanır. Afterburner profil değerlerini birlikte uygular ve sürücü hepsini birlikte sıfırlar.

### Yeni BIOS sürümü kullanıyorsanız

Ayarların NVRAM içindeki konumu değişmiş olabilir. Yeni BIOS dosyasından sözlük oluşturun ve kontrolü bu sözlükle yapın:

```powershell
Add-Type -Path .\scripts\bios\BiosIfr.cs, .\scripts\bios\EfiDec3b.cs
[Prog]::Main(@('C:\indirilenler\BIOS.CAP', '.\yeni_sozluk'))
.\scripts\check\Test-Configuration.ps1 -IfrFile .\yeni_sozluk\ifr_all.tsv
```

AMD Overclocking ayarları (PBO ve Curve Optimizer) sözlükte yoktur. Değişkenin boyutu değiştiyse betik "DUZEN FARKLI" uyarısı verir. Bu ayarları menüden elle kontrol edin.

Ayrıntılı fark için güncelleme öncesi ve sonrası görüntüleri karşılaştırın:

```powershell
.\scripts\bios\Save-NvramSnapshot.ps1 -OutDir .\snap_sonra -Label sonra
.\scripts\bios\Compare-NvramSnapshot.ps1 -A .\snap_guncelleme_oncesi -B .\snap_sonra
```

Betiklerin ayrıntısı: [scripts/README.md](../scripts/README.md).

## Başka sistemlere uyarlama

Bu depodaki değerler tek bir sistemde ölçüldü. Başka bir sistemde aşağıdaki tabloyu kullanın.

| Durum | Yapılacak işlem |
|---|---|
| Aynı işlemci ve anakart, farklı RAM | Kitin kendi EXPO veya XMP profilini kullanın (Ai Overclock Tuner). Elle zamanlamaları ([DDR5-6000](bios.md#ddr5-6000-11-alternatifi), [DDR5-8000](bios.md#ddr5-8000-ileri-düzey)) yalnızca **SK Hynix 24 Gbit M-die, 2 × 24 GB, tek rank** kitinde, başlangıç noktası olarak ve [bellek kararlılık testiyle](bios.md#bellek-kararlılık-testi) kullanın. Windows ve FACEIT adımları aynen geçerlidir. PBO ve Curve Optimizer değerleri işlemci örneğine göre değişir. Bu değerleri kopyalamayın, kararlılığı kendi sisteminizde test edin. |
| Başka X3D işlemci | PBO ve Curve Optimizer değerlerini kopyalamayın. Boost Override üst sınırı işlemciye göre değişir. Çift CCD'li X3D işlemcilerde (9900X3D, 9950X3D) Turbo Game Mode, CCD Parker ve Core Flex X3D preset anlamlı olabilir. Bu değerler burada test edilmedi. |
| Başka ASUS AM5 anakart | Menü adları büyük ölçüde aynıdır. NVRAM ofsetleri farklıdır. Kendi BIOS dosyanızdan ayar sözlüğü çıkarın ve `-IfrFile` ile kontrol edin ([Kontrol](#yeni-bios-sürümü-kullanıyorsanız)). |
| Başka marka anakart | Menü adları farklıdır. Ayarların anlamı aynıdır. Kontrol betiği çalışmaz. Listeyi elle uygulayın. |
| Başka ekran kartı | Günlük değeri kopyalamayın. [Kendi sınırınızı bulma](gpu.md#kendi-sınırınızı-bulma) adımlarını izleyin. Hız aşırtma kullanmıyorsanız kontrol betiğini `-NoGpu` ile çalıştırın. |
| Farklı mantıksal işlemci sayısı | `0xFFFF` ve `0xFFFE` maskeleri 16 mantıksal işlemci içindir. Görev Yöneticisi yöntemi her işlemcide çalışır. PowerShell yöntemi maskeyi kendisi hesaplar ([Windows](windows.md#cs2yi-cpu-0-dışında-çalıştırma)). Benchmark maskeleri: [Taban ölçümü](#4-taban-ölçümü). |
| Intel işlemci | BIOS sayfası geçerli değildir. Windows (CPU 0 dışlama, Legacy Flip, güç planı) ve ekran kartı adımları uygulanabilir, ama Intel'de ölçülmedi. Etkiyi taban ölçümüyle kendiniz doğrulayın. |
| Tüm durumlar | Her seferde tek ayarı değiştirin. Her değişiklikten sonra ölçün ve WHEA hatası olup olmadığına bakın. WHEA hatası olmaması kararlılığı kanıtlamaz. Bellek ve CPU için kararlılık testi yapın. |

### Kendi ayar listenizi oluşturma

1. Ayarlarınızı BIOS'tan elle girin.
2. BIOS görüntüsü alın ve döküm oluşturun:

   ```powershell
   .\scripts\bios\Save-NvramSnapshot.ps1 -OutDir .\snap_benim
   .\scripts\bios\Export-BiosSetting.ps1 -SnapDir .\snap_benim -IfrFile .\sozluk\ifr_all.tsv -OutCsv .\benim.csv -OutMd .\benim.md
   ```

3. [`bios-target-2503.csv`](../scripts/check/bios-target-2503.csv) dosyasının kopyasında `Hedef` ve `Hedef_ham` sütunlarını kendi değerlerinizle değiştirin. Sütunların anlamı: [Hedef ayar listesi](../scripts/check/README.md).
4. Kontrolü kendi listenizle çalıştırın:

   ```powershell
   .\scripts\check\Test-Configuration.ps1 -Hedef .\benim_hedeflerim.csv
   ```

Ayar sözlüğünü (`ifr_all.tsv`) kendi BIOS dosyanızdan oluşturun: [Kontrol](#yeni-bios-sürümü-kullanıyorsanız).

## Sorun giderme

| Belirti | Çözüm |
|---|---|
| RAM ayarından sonra açılmıyor veya bellek eğitimi bitmiyor | Bekleyin. Açılmazsa **Clear CMOS** yapın ve ayarları yeniden girin. Hâlâ açılmazsa bir kademe gevşetin (örneğin Trcd/Trp +2, Trfc1 +32). Bu gevşek değerler denenmedi. |
| RAM frekansını artırdıktan sonra açılıştan kısa süre sonra mavi ekran (`0xA`, `IRQL_NOT_LESS_OR_EQUAL`) | Bellek kararsızdır. BIOS'ta **Tool → ASUS User Profile → Load from Profile** ile önceki ayarı yükleyin. Bu sistemde 6400 1:1, 6000 zamanlamalarıyla iki açılışta da bu hatayı verdi. |
| BCLK değiştirdikten sonra açılmıyor veya BIOS varsayılana dönüyor | Bu anakartta BCLK, PCIe saatini de değiştirir. BCLK'yi 100 MHz yapın ve kayıtlı profili yükleyin. Bu sistemde 102 MHz açılmadı. |
| Rastgele çökme veya WHEA hatası | Önce RAM sıcaklığını kontrol edin. tREFI 65535 sıcaklığa duyarlıdır. Sonra FCLK değerini iki menüde de 2000'e düşürün (WHEA 19 genellikle FCLK kararsızlığıdır). Gerekirse RAM'i EXPO veya XMP profiline alın. |
| FACEIT, Secure Boot, TPM veya VBS hatası | [BIOS: FACEIT ve güvenlik](bios.md#faceit-ve-güvenlik) ayarlarını kontrol edin. Windows Güvenliği → Cihaz güvenliği → Çekirdek yalıtımı → Bellek bütünlüğü açık olmalıdır. |
| Windows 8 mantıksal işlemci gösteriyor | SMT kapalı kalmıştır. Advanced → AMD CBS → SMT Control değerini Auto yapın ve bilgisayarı tamamen kapatıp açın. |
| BIOS güncellemesinden sonra BitLocker anahtarı isteniyor | fTPM sıfırlanmıştır. Kurtarma anahtarını girin. Sonra fTPM'in açık olduğunu kontrol edin. |
| Steam yeniden başlatıldıktan sonra CPU 0 ayarı kayboldu | [CPU 0 adımlarını](windows.md#cs2yi-cpu-0-dışında-çalıştırma) tekrarlayın. |
| Ekran bir an kararıyor, oyun kapanıyor. Olay Görüntüleyicisi'nde `nvlddmkm` 153 veya 14 var. | Ekran kartı hız aşırtması kararsızdır (TDR). Çekirdeği 25 MHz düşürün. TDR sonrası sürücü ofsetleri ve güç sınırını sıfırlar. Afterburner'da profili yeniden yükleyin. |
| TDR yalnızca oyunun ilk dakikalarında oluyor | Kart soğukken saat daha yükseğe çıkar. Soğuk açılıştaki en yüksek saati çökme sınırıyla karşılaştırın ([Ekran kartı](gpu.md#günlük-ayar-msi-afterburner-profil-1)). |
| Yeniden başlatmadan sonra ekran kartı stok saatte | Afterburner'ı açın ve Profil 1'i yükleyin ([Ekran kartı](gpu.md#günlük-ayar-msi-afterburner-profil-1)). Afterburner arka planda açık olsa bile profili uygulamamış olabilir. Kontrol betiğinde güç sınırı satırı **FARKLI** görünür. Otomatik uygulama için [Görev Zamanlayıcı](gpu.md#uygulama) yöntemine bakın. |
| Kontrol betiğinde RAM hızı **FARKLI** (EXPO/XMP veya DDR5-6000 kullanıyorum) | Hedef liste DDR5-8000'i hedefler. Kitin hızını verin: `Test-Configuration.ps1 -RamMts 6000` ([Kontrol](#kontrol)). |
| CS2 oyundan çıkarken çöküyor. Olay günlüğünde `tier0.dll`, erişim ihlali. | CS2'nin kendi hatasıdır. Kapanış sırasında log sistemi kapatılırken olur. Hız aşırtmadan önce de vardı. Oyun içinde etkisi yoktur. |
| Alt-Tab sırasında ekran kararıyor | Tam ekran iyileştirmeleri kapalıyken normaldir (gerçek tam ekran). İstemiyorsanız `cs2.exe` Uyumluluk sekmesindeki kutunun işaretini kaldırın. |
| CS2 aniden kapandı. Döküm `soundsystem.dll` içinde. | Kablosuz kulaklık alıcısı oyun açıkken yeniden bağlanmıştır. CS2 ses aygıtını yeniden başlatırken çöker. CS2 açıkken alıcıyı çıkarıp takmayın. Dökümü [`Get-DumpSummary.ps1`](../scripts/windows/Get-DumpSummary.ps1) ile okuyun. |
| FPS bir gün öncekinden düşük | CS2 sürümünü, oyun ayarlarını ve arka planda çalışan uygulamaları kontrol edin ([Sapma kaynakları](methodology.md#sapma-kaynakları)). |

---

[Ana sayfa](../README.md)
