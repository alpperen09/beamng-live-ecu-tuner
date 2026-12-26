<div align="center">

![BeamNG Live ECU Tuner](https://img.shields.io/badge/BEAMNG_LIVE_ECU_TUNER-E53935?style=for-the-badge&logo=speedtest&logoColor=white)
![Platform](https://img.shields.io/badge/BEAMNG.DRIVE-v0.40%2B-0078D7?style=for-the-badge&logo=steam&logoColor=white)
![Tests](https://img.shields.io/badge/LUAJIT_TESTS-144_PASSED-2EA043?style=for-the-badge&logo=lua&logoColor=white)
![Version](https://img.shields.io/badge/VERSION-v1.1.0-F97316?style=for-the-badge&logo=github&logoColor=white)

<h3>BeamNG.drive v0.40+ için Evrensel, Otomatik Kalibreli Canlı ECU Tuning Sistemi</h3>

<p>
  <a href="#-özellikler">Özellikler</a> •
  <a href="#-arayüz-galerisi">Arayüz</a> •
  <a href="#-kurulum">Kurulum</a> •
  <a href="#-kısayollar">Kısayollar</a> •
  <a href="#-mimari-ve-testler">Mimari &amp; Testler</a> •
  <a href="https://github.com/alpperen09/beamng-live-ecu-tuner/releases/latest">İndir</a>
</p>

<p>
  <strong>🇹🇷 Türkçe</strong> &nbsp;|&nbsp; <a href="./README.en.md">🇬🇧 English</a>
</p>

<br>

<img src="docs/screenshots/tr/tuning.png" alt="Universal ECU Tuner - Tuning Paneli" width="520">

</div>

---

## 🚀 Nedir?

**BeamNG Live ECU Tuner (`v1.1.0`)**, BeamNG.drive'ın gerçek powertrain, termal ve FMOD ses motorunu doğrudan canlı olarak kalibre eden **evrensel** bir ECU tuning modudur. Orijinal oyun dosyalarına dokunmadan; stok ve modlu **atmosferik (NA)**, **turbo benzinli**, **turbo dizel**, **atmosferik dizel**, **süperşarjlı** *(Roots / Screw / Centrifugal)* ve **çift beslemeli (Twincharged)** tüm içten yanmalı araçlarda otomatik çalışır.

Her araca körü körüne aynı güç çarpanını uygulamaz — aracın motor tipini, fabrika güç/tork eğrisini, turbo harita kapasitesini, mekanik tork limitini, fiziksel devir sınırını ve blok malzemesini analiz ederek **araca özel Stage 1 / Stage 2 / Stage 3 kalibrasyonu** üretir.

---

## 🖼️ Arayüz Galerisi

10 sekmeli (5×2), TR/EN ve PSI/BAR + HP/kW destekli, canlı güncellenen ve `Alt + E` ile tek tuşla gizlenebilen oyun içi kontrol paneli:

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
      <br><strong>ANTI-LAG</strong> — Entegre Street/Sport/Rally ALS, 2-Step Launch &amp; Rolling ALS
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

## ✨ Özellikler

### 10 Sekmeli Canlı Arayüz (5×2 Düzen)

| # | Sekme | Öne Çıkan Yetenekler |
| :-: | :--- | :--- |
| **1** | **`TUNING`** | `STOCK`, `STAGE 1`, `STAGE 2`, `STAGE 3`, `CUSTOM` seçimleri • **`Indestructible Engine`** &amp; **`Indestructible Clutch`** korumaları • **Termal Koruma** (`Sıkı / Dengeli / Kapalı` + 6 sıcaklık sensörü) • Otomatik kalibrasyon profili. |
| **2** | **`EGZOZ`** | Canlı **Gelişmiş Devir Kesici** (8 stil + 8 FMOD ses bankası + **`LIMITER DELETE`**) • Canlı **Aftermarket Egzoz Valfi Kontrolcüsü** (6 mod + 4 EQ tonu). |
| **3** | **`YAKIT`** | Tüm yakıtlar renk kodlu tek sekmede: **Mavi (Performans/Yarış)**, **Yeşil (Normal/Standart + Temiz)** ve **Kırmızı (Düşük Oktan/Setan + Bayat/Kirli/Sulu Yakıt)**. |
| **4** | **`MAP`** | Kaydet/uygula butonu olmadan canlı güncellenen Alt/Orta/Üst devir tork, genel güç çarpanı, turbo basınç/spool, SC kasnak/bypass, devir kesici, gaz tepkisi, AFR ve egzoz patlatma haritası. |
| **5** | **`ANTI-LAG`** | `universal_antilag_als.zip` ile tam entegrasyon — canlı hedef boost çubuğu, Turbo RPM, EGT, `STREET / SPORT / RALLY WRC`, `2-Step Launch` ve `Rolling Anti-Lag [U]`. |
| **6** | **`SİSTEM`** | Kalıcı araç profilleri (`profiles.json`) yönetimi ve `Alt + E` gizleme kısayolu. |
| **7** | **`COLD START`** | **Gerçekçi Soğuk Çalıştırma** ayarları, ortam iklimi (`Auto / 16°C / 4°C / -10°C`), marşla soğuk başlatma ve canlı soğuk motor telemetrisi. |
| **8** | **`YIPRANMA`** | Segman/kompresyon, krank/biyel yatakları, buji/enjektör, turbo keçe yıpranması • Canlı yağ seviyesi/kalitesi (`5W-30 / 5W-40 / 10W-60`), mavi dumanlı yağ yakma, hedefli bakım ve arıza test senaryoları. |
| **9** | **`BOOST BY GEAR`** | Canlı vites bazlı boost kontrolü (`G1..Gn`) ve hazır çekiş rampaları (`Islak Tutunma`, `Cadde`, `Drag`, `%100 Sabit`). |
| **10** | **`DYNO`** | Canlı Dyno grafiği (`Stock` kesikli vs `Aktif Stage` düz eğri + canlı RPM imleci), detaylı karşılaştırma tablosu ve `0–100`, `100–200`, `400m` performans ölçümleri. |

### Gerçek BeamNG v0.40 Fizik & Ses Sistemleri

- **🛡️ `Indestructible Engine` &amp; `Indestructible Clutch`:**
  - **Indestructible Engine:** Yüksek tork (`maxTorqueRating` / `overTorqueDamage`), aşırı devir (`maxPhysicalAV` / `overRevDamage`) ve aşırı ısınma kaynaklı motor patlamasını engeller; kapatıldığında fabrika limitlerini eksiksiz geri yükler.
  - **Indestructible Clutch:** Manuel (`frictionClutch`), santrifüj (`centrifugalClutch`), çift kavrama (`dctGearbox`) ve otomatik (`torqueConverter`) şanzımanlarda gerçek `lockTorque` / `converterTorque` + `calculateInertia()` yeniden hesaplamasıyla sıyırmayı ve debriyaj yanmasını sıfırlar.
- **🔊 Gelişmiş Devir Kesici &amp; `LIMITER DELETE`:**
  - 8 gerçek 2000Hz kesici karakteri: `Yumuşak OEM`, `Standart`, `Hızlı Ralli`, `Tok Yavaş`, `Patlamalı`, `Popcorn (Dizel)`, `Bee*R Çift` ve **`Limiter Delete`** *(kesici iptal — redline üstünde serbest devir)*.
  - 8 gerçek BeamNG FMOD egzoz kesici ses bankası, canlı kesme frekansı (`4–28 Hz`), devir sekme (`40–500 RPM`), alev yoğunluğu ve ses ayarı.
- **🎺 Aftermarket Egzoz Valfi Kontrolcüsü:**
  - 6 çalışma modu (`Kapalı`, `Konfor`, `Akıllı Oto`, `Spor`, `Düz Boru`, `Manuel %0–100`) + 4 FMOD 5-band EQ tonu (`OEM`, `Tok Bas`, `Yırtıcı`, `Saf Düz`), gerçek `mufflingOffset`/`gainOffset` ve egzoz geri basınç akış kazancı.
- **❄️ Gerçekçi Soğuk Çalıştırma (Cold Start):**
  - Motor/yağ/soğutma/egzoz sıcaklıklarını gerçek ortam havasına düşürür; yakıt uçuculuğu (E85) ve dizel durumuna göre uzayan marş süresi, **Startup Flare**, **Catalyst Warm-Up**, soğuk yağ sürtünmesi, soğuk zengin yakıt, egzoz buharı ve isteğe bağlı **Cold Engine Guard**.
- **⛽ Renk Kodlu Yakıt &amp; Saflık Fiziği:**
  - **Performans (Mavi):** `98/100 RON`, `E85 (105 RON)`, `110 RON Race`, `C16/Meth (118 RON)` *(Dizel: `58 CN`, `65 CN`, `Race + WMI`)*.
  - **Normal (Yeşil):** `95 RON Standard` *(Dizel: `EN590 51 CN`)* + `TEMİZ` yakıt saflığı.
  - **Kötü (Kırmızı):** `91 RON`, `87 RON` *(Dizel: `42 CN`, `38 CN`)* + `BAYAT`, `KİRLİ / TORTULU`, `SULU YAKIT` *(gerçek güç kaybı, vuruntu, tekleme ve kirli egzoz dumanı)*.
- **🔧 Motor Yıpranma &amp; Gerçek Yağ Yakma:**
  - Mavi yağ yakma egzoz dumanı (`36/38` partikül), gerçek yağ tüketimi (`L / 1000 km`), düşük yağda/yatak aşınmasında gerçek motor vuruntu sesi (`failure_engine_knock`) ve parça bazlı bakım/rektefiye.
- **🔔 Yerel BeamNG Oyun İçi Bildirimleri &amp; Kompakt HUD:**
  - Her ayar değişikliği BeamNG'nin yerel ikonlu toast bildirimiyle (`powerGauge05`, `fuelPumpFilling`, `exhaustMuffler`, `coolantTemp`, `engine`, `transmissionM`, `cogs`) anlık bilgi verir.
  - Sağ üst **`-` / `+`** butonu üst canlı göstergeleri (büyük **Yağ Sıcaklığı** + küçük **Su Sıcaklığı**, `HP`/`Nm`/`PSI` maksimum birimleri) koruyarak alt menüyü kompakt HUD'a daraltır/açar.

---

## 📦 Kurulum

1. [**Releases**](https://github.com/alpperen09/beamng-live-ecu-tuner/releases/latest) sayfasından `universal_ecu_tuner.zip` dosyasını indirin *(veya kaynak koddan `python scripts/build_mod_zip.py` ile paketleyin)*.
2. İndirdiğiniz ZIP dosyasını **çıkarmadan** BeamNG.drive mod klasörüne kopyalayın:
   ```text
   %LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods\universal_ecu_tuner.zip
   ```
3. Oyunu açın ve **Repository → Mods Manager** menüsünden modun **Aktif** olduğunu doğrulayın.
4. Oyun içi paneli eklemek için: **ESC → UI Apps → Edit Apps → Add App → Universal ECU Tuner**.

> [!TIP]
> **Anti-Lag (`ANTI-LAG` sekmesi):** İsteğe bağlı `universal_antilag_als.zip` modu kuruluysa, tüm Street/Sport/Rally Anti-Lag, 2-Step Launch ve Rolling ALS kontrolleri otomatik olarak `ANTI-LAG` sekmesinde aktif olur.

---

## ⌨️ Kısayollar

| Tuş / Menü | İşlev | Not |
| :--- | :--- | :--- |
| **`Alt + E`** | **Universal ECU Arayüzünü Tamamen Gizle / Geri Aç** | Varsayılan tuş (`Kontroller` menüsünden değiştirilebilir) |
| **Sağ Üst `-` / `+`** | Alt sekmeleri kapat / aç (üst göstergeler kompakt HUD kalır) | Tercih diske kaydedilir |
| **Radial Menü (`E`)** | `ECU Tuning` → Hızlı Stage, Egzoz Valfi, Soğuk Çalıştırma | Tüm araçlarda aktif |
| **Kontroller → Vehicle** | `Cycle Tuning Stage`, `Toggle Stock/Tuned`, `Cycle Exhaust Valve`, `Cycle Rev Limiter Sound` | İsteğe bağlı tuş atanabilir |

---

## 🏗️ Mimari ve Testler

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
│           ├── exhaustValve.lua                     # 6-mod egzoz valfi + FMOD 5-band EQ
│           ├── coldStart.lua                        # Gerçekçi soğuk çalıştırma & Cold Guard
│           ├── raceFuel.lua                         # Performans/Normal/Kötü yakıt & saflık fiziği
│           ├── wearAndThermals.lua                  # Termal koruma, yağ yakma, aşınma & vuruntu
│           └── telemetry.lua                        # Canlı telemetri, Dyno & yol ölçümleri
├── settings/inputmaps/
│   └── keyboard_universal_ecu_tuner.json            # Varsayılan Alt+E klavye ataması
└── ui/modules/apps/UniversalEcuTuner/
    ├── app.js                                       # 10 sekmeli AngularJS + Canvas canlı UI
    └── app.json                                     # BeamNG UI App manifesti
```

### Otomatik Fizik Testleri & Paketleme

Tüm sistem, BeamNG.drive v0.40'ın gerçek `combustionEngine.lua`, `turbocharger.lua`, `supercharger.lua`, `combustionEngineThermals.lua`, `frictionClutch.lua`, `dctGearbox.lua` ve `torqueConverter.lua` dosyalarına karşı **144 otomatik LuaJIT testiyle** doğrulanmıştır:

```bash
# BeamNG.drive v0.40 gerçek LuaJIT + powertrain fizik testleri (144/144 geçti)
python tests/run_tests.py

# Kuruluma hazır mod ZIP paketini oluşturma (dist/universal_ecu_tuner.zip)
python scripts/build_mod_zip.py
```

---

<div align="center">
  <sub>BeamNG.drive v0.40+ için ❤️ ile geliştirildi — <a href="./README.en.md">English Documentation</a></sub>
</div>
