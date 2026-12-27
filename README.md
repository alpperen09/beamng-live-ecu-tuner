<div align="center">

![BeamNG Live ECU Tuner](https://img.shields.io/badge/BEAMNG_LIVE_ECU_TUNER-E53935?style=for-the-badge&logo=speedtest&logoColor=white)
![Platform](https://img.shields.io/badge/BEAMNG.DRIVE-v0.40%2B-0078D7?style=for-the-badge&logo=steam&logoColor=white)
![License](https://img.shields.io/badge/LICENSE-MIT-2EA043?style=for-the-badge&logo=github&logoColor=white)
![Tests](https://img.shields.io/badge/TESTS-169_PASSED-0EA5E9?style=for-the-badge&logo=lua&logoColor=white)
![Version](https://img.shields.io/badge/VERSION-v1.1.1-F97316?style=for-the-badge&logo=rocket&logoColor=white)

<h3>BeamNG.drive v0.40+ için Evrensel, Otomatik Kalibreli Canlı ECU Tuning Sistemi</h3>

<p>
  <a href="#özellikler">Özellikler</a> •
  <a href="#arayüz-galerisi">Arayüz</a> •
  <a href="#uyumluluk-ve-kalibrasyon">Uyumluluk</a> •
  <a href="#kurulum">Kurulum</a> •
  <a href="#kısayollar">Kısayollar</a> •
  <a href="#sık-sorulan-sorular-faq">FAQ</a> •
  <a href="#yol-haritası-roadmap">Yol Haritası</a> •
  <a href="https://github.com/alpperen09/beamng-live-ecu-tuner/releases/latest">İndir</a>
</p>

<p>
  <strong>Türkçe</strong> &nbsp;|&nbsp; <a href="./README.en.md">English</a>
</p>

<br>

<img src="docs/screenshots/tr/tuning.png" alt="Universal ECU Tuner - Tuning Paneli" width="520">

</div>

---

## Nedir?

**BeamNG Live ECU Tuner (`v1.1.1`)**, BeamNG.drive'ın gerçek powertrain, termal ve FMOD ses motorunu doğrudan canlı olarak kalibre eden **evrensel, hepsi-bir-arada** bir ECU tuning modudur. Orijinal oyun dosyalarına dokunmadan; stok ve modlu **atmosferik (NA)**, **turbo benzinli**, **turbo dizel**, **atmosferik dizel**, **süperşarjlı** *(Roots / Screw / Centrifugal)* ve **çift beslemeli (Twincharged)** tüm içten yanmalı araçlarda otomatik çalışır.

Her araca sabit bir güç çarpanı uygulamaz — aracın motor tipini, fabrika güç/tork eğrisini, turbo harita kapasitesini, mekanik tork limitini, fiziksel devir sınırını ve blok malzemesini analiz ederek **araca özel Stage 1 / Stage 2 / Stage 3 kalibrasyonu** üretir. **Yerleşik Anti-Lag (ALS), 2-Step Launch Control ve Rolling Anti-Lag** motoru doğrudan tek ZIP paketine dahildir; ekstra bir mod kurulumu gerektirmez.

---

## Arayüz Galerisi

10 sekmeli (5×2), TR/EN ve PSI/BAR + HP/kW destekli, canlı güncellenen, `-`/`+` kompakt HUD modlu ve `Alt + E` ile tek tuşla gizlenebilen oyun içi kontrol paneli:

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/tr/tuning.png" alt="TUNING Sekmesi" width="100%">
      <br><strong>TUNING</strong> — Stage 1–3, Indestructible Engine/Clutch &amp; Termal Koruma
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/tr/exhaust.png" alt="EGZOZ Sekmesi" width="100%">
      <br><strong>EGZOZ</strong> — 8 Kesici Stili (Limiter Delete dahil) &amp; Egzoz Valfi Kontrolcüsü
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/tr/fuel.png" alt="YAKIT Sekmesi" width="100%">
      <br><strong>YAKIT</strong> — Renk Kodlu Performans (Mavi), Normal (Yeşil) &amp; Kötü Yakıtlar (Kırmızı)
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/tr/antilag.png" alt="ANTI-LAG Sekmesi" width="100%">
      <br><strong>ANTI-LAG</strong> — Yerleşik Street/Sport/Rally ALS, 2-Step Launch &amp; Rolling ALS
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/tr/wear.png" alt="YIPRANMA Sekmesi" width="100%">
      <br><strong>YIPRANMA</strong> — Alt Bileşen Sağlığı, Mavi Dumanlı Yağ Yakma &amp; Hedefli Bakım
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/tr/dyno.png" alt="DYNO Sekmesi" width="100%">
      <br><strong>DYNO</strong> — Canlı Stock vs Tuned HP/Nm Eğrisi &amp; 0–100 / 100–200 / 400m Süreleri
    </td>
  </tr>
</table>

---

## Oyun İçi Demo & Ses Klipleri

> [!NOTE]
> Oyun içi kısa video/GIF demoları *(aşağıdaki sahneler için)* yakında bu bölüme eklenecektir:
> - **Devir Kesici & `LIMITER DELETE` Karşılaştırması:** `Gunshot`, `Bee*R Çift`, `Popcorn (Dizel)` ve kesicisiz serbest devir sesi.
> - **Egzoz Valfi Geçişleri:** `Kapalı` → `Spor` → `Düz Boru` canlı FMOD ton farkı.
> - **Gerçekçi Soğuk Çalıştırma (`-10°C`):** Uzayan marş, yüksek rölanti Startup Flare, katalizör ısıtma sesi ve egzoz buharı.
> - **Motor Yıpranma & Yağ Yakma:** Aşınmış segmanlarda mavi egzoz dumanı ve yağsız yatak vuruntusu.

---

## Özellikler

### 10 Sekmeli Canlı Arayüz (5×2 Düzen)

| # | Sekme | Öne Çıkan Yetenekler |
| :-: | :--- | :--- |
| **1** | **`TUNING`** | `STOCK`, `STAGE 1`, `STAGE 2`, `STAGE 3`, `CUSTOM` seçimleri • **`Indestructible Engine`** &amp; **`Indestructible Clutch`** korumaları • **Termal Koruma** (`Sıkı / Dengeli / Kapalı` + 6 sıcaklık sensörü) • Otomatik kalibrasyon profili. |
| **2** | **`EGZOZ`** | Canlı **Gelişmiş Devir Kesici** (8 stil + 8 FMOD ses bankası + **`LIMITER DELETE`**) • Canlı **Aftermarket Egzoz Valfi Kontrolcüsü** (6 mod + 4 EQ tonu). |
| **3** | **`YAKIT`** | Tüm yakıtlar renk kodlu tek sekmede: **Mavi (Performans/Yarış)**, **Yeşil (Normal/Standart + Temiz)** ve **Kırmızı (Düşük Oktan/Setan + Bayat/Kirli/Sulu Yakıt)**. |
| **4** | **`MAP`** | Kaydet/uygula butonu olmadan canlı güncellenen Alt/Orta/Üst devir tork, genel güç çarpanı, turbo basınç/spool, SC kasnak/bypass, devir kesici, gaz tepkisi, AFR ve egzoz patlatma haritası. |
| **5** | **`ANTI-LAG`** | **Yerleşik Anti-Lag, 2-Step Launch &amp; Rolling ALS** — ekstra mod gerekmeden canlı hedef boost çubuğu, Turbo RPM, EGT, `STREET / SPORT / RALLY WRC`, `2-Step Launch [Shift+U]` ve `Rolling Anti-Lag [U]`. |
| **6** | **`SİSTEM`** | Kalıcı araç profilleri (`profiles.json`) yönetimi ve `Alt + E` gizleme kısayolu. |
| **7** | **`COLD START`** | **Gerçekçi Soğuk Çalıştırma** ayarları, ortam iklimi (`Auto / 16°C / 4°C / -10°C`), marşla soğuk başlatma ve canlı soğuk motor telemetrisi. |
| **8** | **`YIPRANMA`** | Segman/kompresyon, krank/biyel yatakları, buji/enjektör, turbo keçe yıpranması • Canlı yağ seviyesi/kalitesi (`5W-30 / 5W-40 / 10W-60`), mavi dumanlı yağ yakma, hedefli bakım ve arıza test senaryoları. |
| **9** | **`BOOST BY GEAR`** | Canlı vites bazlı boost kontrolü (`G1..Gn`) ve hazır çekiş rampaları (`Islak Tutunma`, `Cadde`, `Drag`, `%100 Sabit`). |
| **10** | **`DYNO`** | Canlı Dyno grafiği (`Stock` kesikli vs `Aktif Stage` düz eğri + canlı RPM imleci), detaylı karşılaştırma tablosu ve `0–100`, `100–200`, `400m` performans ölçümleri. |

### Gerçek BeamNG v0.40 Fizik & Ses Sistemleri

- **Yerleşik Anti-Lag (ALS), 2-Step Launch &amp; Rolling Anti-Lag:**
  - `STREET (~%56)`, `SPORT (~%78)` ve `RALLY WRC (~%95)` haritaları; 2000Hz kapalı çevrim ateşleme kesmesi, analitik feedforward + PID turbo basınç kontrolü, egzoz patlamaları/alevleri ve dizel araçlarda alevsiz yoğun siyah duman fiziği.
  - `U` (Rolling Anti-Lag / Anlık 2-Step) ve `Shift + U` (2-Step Launch Control) kısayollarında `%20` alt ölü bölge üzeri **gaza orantılı kademeli boost**, Stage/yakıt değişimlerinde otomatik hedef basınç senkronizasyonu ve Cold Guard/termal korumayla çakışmasız işbirliği.
- **`Indestructible Engine` &amp; `Indestructible Clutch`:**
  - **Indestructible Engine:** Yüksek tork (`maxTorqueRating` / `overTorqueDamage`), aşırı devir (`maxPhysicalAV` / `overRevDamage`) ve aşırı ısınma kaynaklı motor patlamasını engeller; kapatıldığında fabrika limitlerini eksiksiz geri yükler.
  - **Indestructible Clutch:** Manuel (`frictionClutch`), santrifüj (`centrifugalClutch`), çift kavrama (`dctGearbox`) ve otomatik (`torqueConverter`) şanzımanlarda gerçek `lockTorque` / `converterTorque` + `calculateInertia()` yeniden hesaplamasıyla sıyırmayı ve debriyaj yanmasını sıfırlar.
- **Gelişmiş Devir Kesici &amp; `LIMITER DELETE`:**
  - 8 gerçek 2000Hz kesici karakteri: `Yumuşak OEM`, `Standart`, `Hızlı Ralli`, `Tok Yavaş`, `Patlamalı`, `Popcorn (Dizel)`, `Bee*R Çift` ve **`Limiter Delete`** *(kesici iptal — redline üstünde serbest devir)*.
  - 8 gerçek BeamNG FMOD egzoz kesici ses bankası, canlı kesme frekansı (`4–28 Hz`), devir sekme (`40–500 RPM`), alev yoğunluğu ve ses ayarı.
- **Aftermarket Egzoz Valfi Kontrolcüsü:**
  - 6 çalışma modu (`Kapalı`, `Konfor`, `Akıllı Oto`, `Spor`, `Düz Boru`, `Manuel %0–100`) + 4 FMOD 5-band EQ tonu (`OEM`, `Tok Bas`, `Yırtıcı`, `Saf Düz`), gerçek `mufflingOffset`/`gainOffset` ve egzoz geri basınç akış kazancı.
- **Gerçekçi Soğuk Çalıştırma (Cold Start):**
  - Motor/yağ/soğutma/egzoz sıcaklıklarını gerçek ortam havasına düşürür; yakıt uçuculuğu (E85) ve dizel durumuna göre uzayan marş süresi, **Startup Flare**, **Catalyst Warm-Up**, soğuk yağ sürtünmesi, soğuk zengin yakıt, egzoz buharı ve isteğe bağlı **Cold Engine Guard**.
- **Renk Kodlu Yakıt &amp; Saflık Fiziği:**
  - **Performans (Mavi):** `98/100 RON`, `E85 (105 RON)`, `110 RON Race`, `C16/Meth (118 RON)` *(Dizel: `58 CN`, `65 CN`, `Race + WMI`)*.
  - **Normal (Yeşil):** `95 RON Standard` *(Dizel: `EN590 51 CN`)* + `TEMİZ` yakıt saflığı.
  - **Kötü (Kırmızı):** `91 RON`, `87 RON` *(Dizel: `42 CN`, `38 CN`)* + `BAYAT`, `KİRLİ / TORTULU`, `SULU YAKIT` *(gerçek güç kaybı, vuruntu, tekleme ve kirli egzoz dumanı)*.
- **Motor Yıpranma &amp; Gerçek Yağ Yakma:**
  - Mavi yağ yakma egzoz dumanı (`36/38` partikül), gerçek yağ tüketimi (`L / 1000 km`), düşük yağda/yatak aşınmasında gerçek motor vuruntu sesi (`failure_engine_knock`) ve parça bazlı bakım/rektefiye.
- **Yerel BeamNG Oyun İçi Bildirimleri &amp; Kompakt HUD:**
  - Her ayar değişikliği BeamNG'nin yerel ikonlu toast bildirimiyle (`powerGauge05`, `fuelPumpFilling`, `exhaustMuffler`, `coolantTemp`, `engine`, `transmissionM`, `cogs`) anlık bilgi verir.
  - Sağ üst **`-` / `+`** butonu üst canlı göstergeleri (büyük **Yağ Sıcaklığı** + küçük **Su Sıcaklığı**, `HP`/`Nm`/`PSI` maksimum birimleri) koruyarak alt menüyü kompakt HUD'a daraltır/açar.

---

## Uyumluluk ve Kalibrasyon

### Motor & Şanzıman Uyumluluk Matrisi

| Motor / Aktarma Tipi | Stage 1–3 & MAP | Boost By Gear | Yakıt / WMI | Kesici & Valfler | Indestructible Koruma |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Atmosferik Benzin (NA)** | Evet | — *(Yük % gösterir)* | Evet *(87–118 RON / E85)* | Evet *(Alev + 8 stil)* | Evet *(Motor + Debriyaj)* |
| **Turbo Benzin** | Evet | Evet *(Wastegate)* | Evet *(87–118 RON / E85)* | Evet *(Alev + 8 stil)* | Evet *(Motor + Debriyaj)* |
| **Turbo Dizel** | Evet | Evet *(Wastegate)* | Evet *(38–65 CN + WMI)* | Evet *(Popcorn Siyah Duman)* | Evet *(Motor + Debriyaj)* |
| **Atmosferik Dizel** | Evet | — | Evet *(38–65 CN + WMI)* | Evet *(Popcorn Siyah Duman)* | Evet *(Motor + Debriyaj)* |
| **Süperşarjlı (Roots/Screw/Centr.)** | Evet | Evet *(Bypass)* | Evet *(87–118 RON / E85)* | Evet *(Alev + 8 stil)* | Evet *(Motor + Debriyaj)* |
| **Çift Beslemeli (Twincharged)** | Evet | Evet *(Turbo + SC)* | Evet *(87–118 RON / E85)* | Evet *(Alev + 8 stil)* | Evet *(Motor + Debriyaj)* |
| **Manuel / DCT / Otomatik / Santrifüj** | Evet | Evet | Evet | Evet | Evet *(`frictionClutch`, `dctGearbox`, `torqueConverter`, `centrifugalClutch`)* |
| **Elektrikli Araçlar (EV)** | — *(Otomatik pasif, hata vermez)* | — | — | — | — |

### Gerçek Araç Kalibrasyon Örnekleri (Stock → Stage 3)

Aşağıdaki değerler BeamNG.drive v0.40'ın gerçek `combustionEngine.lua` ve `turbocharger.lua` / `supercharger.lua` fiziğinde yapılan otomatik test çıktılarıdır — her araç kendi mekanik boşluğuna göre farklı ölçeklenir:

| Test Aracı / Motor Mimarisi | Fabrika (Stock) | Stage 1 | Stage 2 | Stage 3 | Stage 3 Devir Limiti |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **Vivace 2.5T** *(Turbo Benzin — Geniş Boşluk)* | `278.1 HP` / `349.1 Nm` @ `7000 RPM` | **+14.2%** | **+29.4%** | **+46.6%** | `7750 RPM` *(+750)* |
| **Twincharged Mod** *(Çift Beslemeli)* | `267.3 HP` / `373.4 Nm` @ `7500 RPM` | **+14.9%** | **+30.2%** | **+47.6%** | `8250 RPM` *(+750)* |
| **Vivace 2.0D** *(Turbo Dizel)* | `178.5 HP` / `353.3 Nm` @ `4800 RPM` | **+9.2%** | **+20.4%** | **+32.5%** | `5200 RPM` *(+400)* |
| **Race Turbo 915 HP** *(Zorlanmış Yarış Motoru)* | `914.8 HP` / `938.2 Nm` @ `8500 RPM` | **+7.5%** | **+17.3%** | **+27.5%** | `8850 RPM` *(+350)* |
| **Barstow V8 SC** *(Süperşarjlı)* | `308.5 HP` / `484.1 Nm` @ `5250 RPM` | **+8.2%** | **+15.3%** | **+22.9%** | `5850 RPM` *(+600)* |
| **Covet 1.5 NA** *(Atmosferik Benzin)* | `99.9 HP` / `120.7 Nm` @ `7000 RPM` | **+7.4%** | **+14.4%** | **+21.9%** | `7650 RPM` *(+650)* |

---

## Kardeş Mod & Uyumluluk

### Kardeş Mod: Universal Anti-Lag System (`beamng-als`)

Bu moddaki yerleşik **Anti-Lag, 2-Step Launch Control ve Rolling Anti-Lag** motoru, kardeş projemiz [**Universal Anti-Lag System (`beamng-als`)**](https://github.com/alpperen09/beamng-als) tabanlı olarak doğrudan **`universal_ecu_tuner.zip`** içine entegre edilmiştir.

- **Tek Paket, Ekstra Kurulum Yok:** `universal_ecu_tuner.zip` tek başına tüm ECU ve Anti-Lag / 2-Step / Rolling ALS özelliklerini eksiksiz çalıştırır — ayrıca `beamng-als` kurmanız gerekmez.
- **Sadece Anti-Lag İsteyenler İçin:** ECU tuning olmadan yalnızca bağımsız Anti-Lag sistemini kullanmak isterseniz kardeş mod [**`beamng-als`**](https://github.com/alpperen09/beamng-als) projesine göz atabilirsiniz.
- **Önceki Sürümden Yükseltme Notu:** Daha önce bağımsız `universal_antilag_als.zip` modunu kurduysanız çift tuş tetiklenmesini önlemek için **Mods Manager** üzerinden `universal_antilag_als` modunu devre dışı bırakmanız önerilir.
- **Modlu Araç & Motor Paketleri:** Orijinal oyun dosyalarını değiştirmez (`lua/vehicle/extensions/auto/` üzerinden dinamik bağlanır); standart `combustionEngine` kullanan tüm modlu araç ve motor paketleriyle uyumludur.

---

## Kurulum

1. [**Releases**](https://github.com/alpperen09/beamng-live-ecu-tuner/releases/latest) sayfasından `universal_ecu_tuner.zip` dosyasını indirin *(veya kaynak koddan `python scripts/build_mod_zip.py` ile paketleyin)*.
2. İndirdiğiniz ZIP dosyasını **çıkarmadan** BeamNG.drive kullanıcı mod klasörüne kopyalayın:
   ```text
   %LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods\universal_ecu_tuner.zip
   ```
3. Oyunu açın ve **Repository → Mods Manager** menüsünden modun **Aktif** olduğunu doğrulayın.
4. Oyun içi paneli eklemek için: **ESC → UI Apps → Edit Apps → Add App → Universal ECU Tuner**.

---

## Kısayollar

| Tuş / Menü | İşlev | Not |
| :--- | :--- | :--- |
| **`Alt + E`** | **Universal ECU Arayüzünü Tamamen Gizle / Geri Aç** | Varsayılan tuş (`Kontroller` menüsünden değiştirilebilir) |
| **`Y`** | **Anti-Lag (ALS) Aç / Kapa** | Yerleşik — turbo araçlarda aktif |
| **`Shift + Y`** | **Anti-Lag Modu Değiştir** (`STREET → SPORT → RALLY WRC`) | Seçilen mod araç profiline kaydedilir |
| **`U`** *(basılı tut + gaz > %20)* | **Rolling Anti-Lag** *(hareketliyken)* / **Anlık 2-Step Spool** *(dururken)* | Gaza orantılı boost + 2000Hz devir kilidi |
| **`Shift + U`** | **2-Step Launch Control Aç / Kapa** | Atmosferik ve süperşarjlı araçlarda da çalışır |
| **`Alt + K`** / **`Alt + J`** | **2-Step Kalkış Devrini Artır / Azalt** (`+250` / `-250 RPM`) | Devir kesici yükseldikçe üst sınır otomatik genişler |
| **Sağ Üst `-` / `+`** | Alt sekmeleri kapat / aç (üst göstergeler kompakt HUD kalır) | Tercih diske kaydedilir |
| **Radial Menü (`E`)** | `ECU Tuning` → Hızlı Stage, Anti-Lag, 2-Step, Egzoz Valfi, Soğuk Çalıştırma | Tüm araçlarda aktif |
| **Kontroller → Vehicle** | `Cycle Tuning Stage`, `Toggle Stock/Tuned`, `Cycle Exhaust Valve`, `Cycle Rev Limiter Sound` | İsteğe bağlı tuş atanabilir |

---

## Sık Sorulan Sorular (FAQ)

<details>
<summary><strong>UI App listede görünmüyor veya güncelleme sonrası eski arayüz geliyor?</strong></summary>

1. **Repository → Mods Manager** bölümünde `universal_ecu_tuner` modunun aktif olduğundan ve eski/çift kopya ZIP bulunmadığından emin olun.
2. Oyun içindeyken **`F5`** tuşuna basarak UI önbelleğini yenileyin veya oyunu yeniden başlatın.
</details>

<details>
<summary><strong><code>Alt + E</code> çalışmıyor veya başka bir tuşa atamak istiyorum?</strong></summary>

- **Options → Controls → Vehicle** bölümünde `Universal ECU: Show / Hide UI Panel` aksiyonunu bulup istediğiniz herhangi bir tuşa/kombinasyona yeniden atayabilirsiniz.
- Modu oyun içinden yeni aktif ettiyseniz binding önbelleği otomatik yenilenir; yine de tepki vermezse `Ctrl + L` veya oyunu yeniden başlatmak yeterlidir.
</details>

<details>
<summary><strong>Anti-Lag için ayrı olarak <code>beamng-als</code> kurmam gerekiyor mu? Önceden kurduysam ne yapmalıyım?</strong></summary>

- Hayır! `v1.1.1` itibarıyla Anti-Lag, 2-Step Launch ve Rolling ALS motoru doğrudan `universal_ecu_tuner.zip` içinde yerleşiktir. Tek ZIP kurmanız yeterlidir.
- Daha önce ayrı olarak `universal_antilag_als.zip` kurduysanız, `Y / U / Shift+U / Alt+K / Alt+J` tuşlarının çift tetiklenmemesi için **Repository → Mods Manager** menüsünden `universal_antilag_als` modunu devre dışı bırakın.
</details>

<details>
<summary><strong>Kayıtlı araç profillerim ve tercihlerim nerede tutuluyor? Nasıl yedeklerim/sıfırlarım?</strong></summary>

- Tüm kayıtlı araç profilleri `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\settings\universalEcuTuner\profiles.json`, UI tercihleri (`dil`, `birimler`, kompakt HUD) ise `prefs.json` dosyasında tutulur.
- Tek bir aracı fabrika ayarlarına döndürmek için `TUNING` sekmesindeki **`Fabrika Sıfırla`** butonunu veya `SİSTEM` sekmesindeki profil silme (`×`) butonunu kullanabilirsiniz.
</details>

<details>
<summary><strong>Yüksek güçte motor patlıyor veya debriyaj sıyırıyor, ne yapmalıyım?</strong></summary>

- **`TUNING`** sekmesindeki **`MOTOR & DEBRİYAJ KORUMASI`** panelinden **`Indestructible Engine`** ve **`Indestructible Clutch`** anahtarlarını **`ON`** yapmanız yeterlidir. Hem yüksek tork/devir patlamasını hem de manuel/DCT/otomatik debriyaj sıyırmasını anında engeller.
</details>

---

## Yol Haritası (Roadmap)

Gelecek sürümler (`v1.2+`) için planlanan özellikler:

- [ ] **Stage 1 / 2 / 3'e Göre Otomatik Yakıt Değişimi:** Seçilen Stage'e göre uygun performans/yarış yakıtını otomatik eşleme *(isteğe bağlı aç/kapa)*.
- [ ] **`Ctrl + Q` Vanilla Sürüş Modlarına Göre Stage Atama:** BeamNG'nin yerleşik sürüş modlarına *(Comfort / Sport / Race / ESC Off vb.)* özel Stock / Stage 1–2–3 eşleştirme ayarı.
- [ ] **TCU / Şanzıman Tuning Modülü:** Otomatik ve DCT şanzımanlarda vites geçiş hızı, agresif/ekonomik geçiş devirleri (`shiftPoints`), tork konvertörü kilitlenme devri ve vites düşürürken ara gaz (`rev-match blip`).
- [ ] **NOS / Nitrous Oxide Kontrolcüsü:** Gerçek `nitrousOxideInjection` üzerinden canlı shot gücü (`50–300 HP`), aktivasyon devri, minimum gaz `%` eşiği ve 1. vites kilidi.
- [ ] **Çoklu Özel Harita Slotları (`Map 1 / Map 2 / Map 3`):** Araç başına birden fazla özel harita *(Günlük / Pist / Drag)* kaydetme ve sürüşte tek tuşla geçiş.
- [ ] **Profil Paylaşımı (Import / Export):** Hazırlanan ECU haritası, kesici ve egzoz ayarlarını JSON/kod olarak dışa aktarıp paylaşma.
- [ ] **Canlı Veri Kaydedici (ECU Datalogger):** Sürüş sırasında RPM, Boost, AFR, EGT, Yağ Sıcaklığı ve Vuruntu verilerini zaman çizelgesinde kaydetme/inceleme.
- [ ] **Atmosferik & Süperşarjlılar İçin Vites Bazlı Tork Limiti (ECU Traction):** Her motor tipinde 1.–2. viteste patinajı kesen tork sınırlaması.
- [ ] **Eco & Vale Modu:** Yakıt tasarrufu için düşük boost + yumuşak gaz (**Eco**) veya devir/hız/güç kısıtlı koruma (**Vale**) modu.
- [ ] **Soğuk Motorda Akıllı Pop/Bang & Kesici Koruması:** Yağ `< 70°C` iken egzoz patlatmalarını ve agresif kesiciyi otomatik kısan gerçekçi ECU mantığı.
- [ ] **Özelleştirilebilir Mini HUD & Tema Ayarı:** Şeffaflık, vurgu rengi ve kompakt modda gösterilecek telemetri kartlarını seçme.
- [ ] **BeamMP Çoklu Oyuncu Senkronizasyonu:** Kesici patlamaları, egzoz valfi ve yağ yakma efektlerinin çoklu oyuncu sunucularında kararlı senkronizasyonu.

---

## Sürüm Geçmişi (Changelog)

<details open>
<summary><strong>v1.1.1</strong> — Hepsi-Bir-Arada Yerleşik Anti-Lag & Mod Manager İkon Sürümü (Güncel)</summary>

- Kardeş proje [**`beamng-als`**](https://github.com/alpperen09/beamng-als) tabanlı **Anti-Lag (Street / Sport / Rally WRC), 2-Step Launch Control ve Rolling Anti-Lag** motoru doğrudan tek proje ve tek ZIP paketi (`universal_ecu_tuner.zip`) içine yerleşik modül (`antiLag.lua`) olarak entegre edildi — artık ayrı mod kurulumu gerekmiyor.
- 6 Anti-Lag kısayolu (`Y`, `Shift+Y`, `U`, `Shift+U`, `Alt+K`, `Alt+J`) doğrudan `universalEcu` aksiyonlarına ve varsayılan klavye haritasına birleştirildi; tüm ALS aksiyonları için TR/EN yerel BeamNG ikonlu bildirimler eklendi.
- Stage/Custom/Yakıt değişimlerinde ALS hedef boost ve 2-Step üst devir limiti otomatik senkronize edilir; Cold Guard ve Termal Koruma boost kısmasıyla çakışmasız işbirliği yapar; seçili ALS modu ve 2-Step devri araç profiline (`profiles.json`) kalıcı kaydedilir.
- BeamNG.drive Mod Manager görünümü için özel 512×512 motorsport ECU ikonu (`mod_info/UECUTUNER/icon.jpg`), alfasayısal `UECUTUNER` kimliği, başlık, kısa açıklama (`tag_line`) ve detay sayfası eklendi.
- `169 / 169` gerçek BeamNG.drive v0.40 LuaJIT motor & Anti-Lag fiziği testi doğrulandı.
</details>

<details>
<summary><strong>v1.1.0</strong> — Kararlı Sürüm</summary>

- `TUNING` sekmesine gerçek BeamNG fizikli **`Indestructible Engine`** ve **`Indestructible Clutch`** *(Manuel/DCT/Otomatik/Santrifüj)* korumaları eklendi.
- `EGZOZ` sekmesindeki kesici listesine 8. seçenek olarak gerçek **`LIMITER DELETE`** eklendi.
- 10 sekmeli (5×2) yeni menü düzeni (`TUNING / EGZOZ / YAKIT / MAP / ANTI-LAG` • `SİSTEM / COLD START / YIPRANMA / BOOST BY GEAR / DYNO`), Termal Koruma `TUNING` altına taşındı.
- `MAP`, `BOOST BY GEAR` ve `EGZOZ` sekmelerindeki uygula/kaydet butonları kaldırılıp tamamen canlı güncellemeye geçildi.
- Tüm yakıtlar renk kodlu (Mavi / Yeşil / Kırmızı) tek `YAKIT` sekmesinde toplandı.
- Her ayar için yerel BeamNG ikonlu toast bildirimi, büyük Yağ Sıcaklığı / küçük Su Sıcaklığı göstergesi, maks. `HP`/`Nm`/`PSI` birimleri, `-`/`+` kompakt HUD ve **`Alt + E`** tam UI gizleme kısayolu eklendi.
- `144 / 144` gerçek BeamNG.drive v0.40 LuaJIT motor fiziği testi doğrulandı.
</details>

<details>
<summary><strong>v1.0.0</strong> — Büyük Özellik Güncellemesi</summary>

- Gelişmiş Devir Kesici (7 stil, 8 FMOD ses bankası), Gerçekçi Soğuk Çalıştırma, Aftermarket Egzoz Valfi Kontrolcüsü, Yarış Yakıtı Seçici, Motor Yıpranma & Yağ Yakma menüsü ve entegre Anti-Lag (`ALS`) sekmesi eklendi.
</details>

<details>
<summary><strong>v0.0-beta</strong> — İlk Beta Yayın</summary>

- Otomatik araç bazlı Stage 1–3 kalibrasyonu, Custom harita, vites bazlı boost, canlı Dyno karşılaştırması, termal koruma ve kalıcı araç profilleri ile ilk sürüm.
</details>

---

## Mimari, Testler & Katkı

```text
src/
├── lua/
│   ├── ge/extensions/
│   │   ├── universalEcuManager.lua                  # Kalıcı profiller, UI tercihleri & Alt+E gizleme
│   │   └── core/input/actions/universalEcu.json     # Oyun içi kısayol aksiyonları
│   └── vehicle/
│       ├── extensions/auto/universalEcu.lua         # Araç başına otomatik yüklenen ana ECU
│       └── universalEcu/
│           ├── engineAnalyzer.lua                   # Motor, turbo/SC & debriyaj baseline analizi
│           ├── stageCalibrator.lua                  # Araç bazlı otomatik Stage 1–3 kalibrasyonu
│           ├── ecuRuntime.lua                       # Canlı torqueCurve, boost, Indestructible Engine/Clutch
│           ├── advancedRevLimiter.lua               # 2000Hz 8-stil kesici + Limiter Delete + FMOD SFX
│           ├── antiLag.lua                          # Yerleşik 2000Hz Anti-Lag, 2-Step Launch & Rolling ALS
│           ├── exhaustValve.lua                     # 6-mod egzoz valfi + FMOD 5-band EQ
│           ├── coldStart.lua                        # Gerçekçi soğuk çalıştırma & Cold Guard
│           ├── raceFuel.lua                         # Performans/Normal/Kötü yakıt & saflık fiziği
│           ├── wearAndThermals.lua                  # Termal koruma, yağ yakma, aşınma & vuruntu
│           └── telemetry.lua                        # Canlı telemetri, Dyno & yol ölçümleri
├── settings/inputmaps/
│   └── keyboard_universal_ecu_tuner.json            # Varsayılan Alt+E & 6 Anti-Lag klavye ataması
└── ui/modules/apps/UniversalEcuTuner/
    ├── app.js                                       # 10 sekmeli AngularJS + Canvas canlı UI
    └── app.json                                     # BeamNG UI App manifesti
```

### Otomatik Fizik Testleri & Paketleme

Tüm sistem, BeamNG.drive v0.40'ın gerçek `combustionEngine.lua`, `turbocharger.lua`, `supercharger.lua`, `combustionEngineThermals.lua`, `frictionClutch.lua`, `dctGearbox.lua`, `torqueConverter.lua` ve `controlSystems.lua` dosyalarına karşı **169 otomatik LuaJIT testiyle** doğrulanmıştır:

Testler Windows'ta BeamNG.drive kurulum klasörünü Steam'in kayıt defteri girdisinden otomatik bulur. Farklı bir kurulum için testten önce PowerShell'de `$env:BEAMNG_DIR = 'E:\Oyunlar\BeamNG.drive'` komutunu kendi oyun yolunuzla çalıştırın. Klasör `Bin64` dizinini içermelidir.

```bash
# BeamNG.drive v0.40 gerçek LuaJIT + powertrain & Anti-Lag fizik testleri (169/169 geçti)
python tests/run_tests.py

# Kuruluma hazır mod ZIP paketini oluşturma (dist/universal_ecu_tuner.zip)
python scripts/build_mod_zip.py
```

### Katkı & Hata Bildirimi

Hata bildirimi veya özellik önerisi için [**Issues**](https://github.com/alpperen09/beamng-live-ecu-tuner/issues) açabilirsiniz. Hata bildirimlerinde kullandığınız araç/mod adını ve mümkünse `beamng.log` dosyasındaki ilgili satırları paylaşmanız çözümü hızlandırır.

### Lisans

Bu proje [MIT Lisansı](./LICENSE) altında lisanslanmıştır.

---

<div align="center">
  <sub>BeamNG.drive v0.40+ için geliştirildi — <a href="./README.en.md">English Documentation</a></sub>
</div>
