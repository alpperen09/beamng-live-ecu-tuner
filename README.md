# BeamNG Live ECU Tuner (`v1.0.0`)

**BeamNG.drive v0.40+** için evrensel, otomatik kalibreli ve gerçek fizik/ses tabanlı canlı motor ECU tuning modu. Stok ve modlu tüm atmosferik (NA), turbo benzinli, turbo dizel, atmosferik dizel, süperşarjlı (Roots / Screw / Centrifugal) ve çift beslemeli (Twincharged) araçlarda orijinal oyun dosyalarını değiştirmeden çalışır.

## Kurulum

1. [Releases](https://github.com/alpperen09/beamng-live-ecu-tuner/releases) sayfasından `universal_ecu_tuner.zip` dosyasını indirin (veya `python scripts/build_mod_zip.py` ile kendiniz paketleyin).
2. ZIP dosyasını BeamNG.drive kullanıcı mod klasörüne kopyalayın:
   - Varsayılan konum: `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods\universal_ecu_tuner.zip`
3. Oyunu başlatın ve **Repository → Mods Manager** bölümünden modun aktif olduğunu doğrulayın.
4. Oyun içi paneli eklemek için: **ESC → UI Apps → Edit Apps → Add App → Universal ECU Tuner**.
5. Kısayollar:
   - **`Alt + E`** — **Universal ECU Arayüzünü Tamamen Gizle / Geri Aç** (`Kontroller` menüsünden yeniden atanabilir).
   - **Radial Menu (`E`)** → `ECU Tuning` alt menüsünden hızlı Stage geçişi, Egzoz Valfi değiştirme ve Soğuk Çalıştırma tetikleme.
   - **Options → Controls → Vehicle** bölümünde ek kısayollar:
     - `Universal ECU: Show / Hide UI Panel` *(varsayılan: `Alt + E`)*
     - `Universal ECU: Cycle Tuning Stage`
     - `Universal ECU: Toggle Stock / Tuned`
     - `Universal ECU: Cycle Exhaust Valve`
     - `Universal ECU: Cycle Rev Limiter Sound`

## Arayüz Düzeni (10 Sekme — 5×2 Panel)

- **Canlı Üst Göstergeler:** Anlık & maksimum **`GÜÇ (HP/kW)`**, **`TORK (Nm)`**, **`BASINÇ (PSI/BAR)`** ve büyük **`YAĞ SICAKLIĞI (°C)`** + küçük **`SU SICAKLIĞI (°)`** kartları.
- **Kompakt HUD (`-` / `+`):** Sağ üstteki **`-`** tuşu alttaki sekmeleri ve menü içeriğini kapatarak üstteki canlı göstergeleri kompakt HUD olarak bırakır; **`+`** tuşu alt menüyü tekrar açar.
- **Tam Arayüz Gizleme (`Alt + E`):** Eklenti arayüzünü tamamen gizler ve tekrar basıldığında geri açar.
- **Canlı Uygulama (Butonsuz):** `MAP`, `BOOST BY GEAR` ve `EGZOZ` sekmelerindeki tüm ayarlar kaydet/uygula butonuna gerek kalmadan anlık canlı güncellenir.
- **Yerel BeamNG Oyun İçi Bildirimleri:** Her ayar değişikliği BeamNG'nin yerel ikonlu oyun içi bildirimiyle (TR/EN destekli) anlık onay verir.

| Sıra | Sekme | İçerik |
| :-: | :--- | :--- |
| **1** | **`TUNING`** | `STOCK`, `STAGE 1`, `STAGE 2`, `STAGE 3`, `CUSTOM` seçimleri, **`Indestructible Engine`** & **`Indestructible Clutch`** korumaları, **Termal Koruma** (`Sıkı / Dengeli / Kapalı` + 6 sıcaklık sensörü), güç/tork/basınç/kesici fark özetleri, otomatik kalibrasyon profili ve profil kaydet/sıfırla. |
| **2** | **`EGZOZ`** | Canlı **Gelişmiş Devir Kesici (Kesici Sesi)** ve **Aftermarket Egzoz Valfi Kontrolcüsü**. |
| **3** | **`YAKIT`** | Tüm yakıtlar renk kodlu tek sekmede: **Mavi (Performans/Yarış)**, **Yeşil (Normal/Standart + Temiz)** ve **Kırmızı (Kötü/Düşük Oktan + Bayat/Kirli/Sulu Yakıt)**. |
| **4** | **`MAP`** | Canlı özel harita kaydırıcıları (Alt/Orta/Üst devir tork, genel güç çarpanı, turbo basınç & spool, SC kasnak & bypass, devir kesici, gaz tepkisi, AFR zenginleştirme, egzoz patlatma/burble). |
| **5** | **`ANTI-LAG`** | `universal_antilag_als.zip` ile entegre Anti-Lag (`STREET / SPORT / RALLY WRC`), `2-Step Launch Control` ve `Rolling Anti-Lag [U]`. |
| **6** | **`SİSTEM`** | Kayıtlı araç profilleri ve `Alt + E` arayüz gizleme kısayol bilgisi. |
| **7** | **`COLD START`** | **Gerçekçi Soğuk Çalıştırma** ayarları, iklim/ortam seçimi, soğuk başlatma butonları ve canlı soğuk motor telemetrisi. |
| **8** | **`YIPRANMA`** | Motor sağlığı, alt bileşen yıpranması, yağ sistemi & mavi dumanlı yağ yakma, hedefli bakım ve gerçek arıza simülasyonları. |
| **9** | **`BOOST BY GEAR`** | Canlı vites bazlı boost kontrolü (`G1..Gn`) ve hazır rampalar (`Islak Tutunma`, `Cadde`, `Drag`, `%100 Sabit`). |
| **10** | **`DYNO`** | Canlı Dyno grafiği (`Stock` vs `Aktif Stage` + canlı RPM imleci), karşılaştırma tablosu ve `0–100`, `100–200`, `400m` ölçümleri. |

## Özellikler

### v1.0 Sistemleri (Gerçek Fizik & FMOD Ses Entegrasyonu)
- **Motor & Debriyaj Korumaları (`TUNING`):**
  - **`Indestructible Engine`:** Yüksek tork (`overTorqueDamage` / `maxTorqueRating`), aşırı devir (`overRevDamage` / `maxPhysicalAV`) ve aşırı ısınma kaynaklı motor patlamasını engeller; kapatıldığında fabrika limitlerini geri yükler.
  - **`Indestructible Clutch`:** Manuel (`frictionClutch`), santrifüj (`centrifugalClutch`), çift kavramalı (`dctGearbox`) ve otomatik (`torqueConverter`) şanzımanlarda yüksek torkta debriyaj sıyırmasını ve yanmasını engeller (`lockTorque` / `converterTorque` + `calculateInertia()` yeniden hesaplaması ile gerçek fizik desteği).
- **Advanced Rev Limiter (Kesici Sesi Değiştirme — `EGZOZ`):**
  - 8 gerçekçi 2000Hz devir kesici stili: `OEM Soft`, `OEM Fuel Cut`, `Fast Rally`, `Slow Chop`, `Gunshot & Flames`, `Hardcut Popcorn (Dizel)`, `Bee*R Dual-Stage Stutter` ve **`Limiter Delete`** *(kesici iptal — redline üstü serbest devir)*.
  - 8 gerçek BeamNG FMOD egzoz kesici ses bankası (`Auto`, `Motorsport I4`, `Inline-5 Rally`, `Inline-6 Sport`, `Flat-4 Boxer`, `Deep Crossplane V8`, `Race Gunshot Heavy`, `Hardcut Popcorn`).
  - Canlı ayarlanabilir kesme frekansı (`4–28 Hz`), devir düşüşü (`40–500 RPM`), egzoz alevi yoğunluğu (`continuousAfterFireFuel`), ses seviyesi ve dizelde siyah popcorn dumanı.
- **Aftermarket Exhaust Valve Controller (Egzoz Valfi Kontrolcüsü — `EGZOZ`):**
  - 6 çalışma modu: `Closed (Sessiz)`, `Comfort (OEM)`, `Smart Auto` (RPM/gaz/Stage 3'e göre otomatik açılır), `Sport`, `Straight-Pipe Open`, `Manual (%0–100)`.
  - 4 FMOD 5-band EQ ton profili (`OEM`, `Deep`, `Raspy`, `Straight`).
  - Gerçek FMOD `mufflingOffset`, `gainOffset` ve 5-band EQ kontrolü + overrun/patlama açıklık çarpanı + gerçekçi egzoz geri basınç akış farkı (`-1.5%` kapalı → `+2.2%` açık).
- **Realistic Cold Start (Gerçekçi Soğuk Çalıştırma — `COLD START`):**
  - Gerçek motor/yağ/soğutma/egzoz sıcaklıklarını ortam sıcaklığına (`Auto`, `16°C`, `4°C`, `-10°C`) düşürür ve isteğe bağlı motoru kapatıp marşla soğuk başlatma deneyimi sunar.
  - Sıcaklık, dizel ve yakıt uçuculuğuna (örn. E85) göre uzayan gerçek marş süresi (`starterThrottleKillTime`).
  - Aşamalı soğuk çalıştırma: **Startup Flare** (yüksek marş devri), **Catalyst Warm-Up** (katalizör ısıtma yüksek rölanti + belirgin egzoz sesi), soğuk yağ viskozitesi sürtünmesi, soğuk rölanti sarsıntısı, soğuk zengin yakıt trimi, egzoz buharı partikülleri ve isteğe bağlı **Cold Engine Guard** (yağ ısınana kadar yumuşak boost ve devir koruması).
- **Renk Kodlu Yakıt & Saflık Sistemi (`YAKIT`):**
  - **Performans & Yarış Yakıtları (Mavi):** Benzinli `98/100 RON`, `E85 (105 RON)`, `110 RON Race`, `C16/Meth (118 RON)`; Dizel `58 CN Premium`, `65 CN Race`, `Race + WMI`.
  - **Normal / Standart Yakıt (Yeşil):** Benzinli `95 RON Standard`; Dizel `EN590 (51 CN)` + `TEMİZ` yakıt saflığı.
  - **Kötü & Kalitesiz Yakıtlar (Kırmızı):** Benzinli `91 RON`, `87 RON (Vuruntu)`; Dizel `42 CN Kötü Dizel`, `38 CN Kaçak/Isıtma Mazotu` + yakıt kirliliği (`Bayat`, `Kirli/Tortulu`, `Sulu Yakıt`).
  - Gerçek fiziksel stokiyometrik AFR, hacimsel tüketim (`E85 ~+30%`), evaporatif şarj soğutması, vuruntu direnci, tekleme/misfire ve egzoz dumanı modellemesi.
- **Motor Yıpranma & Gerçek Sorunlar Menüsü (`YIPRANMA`):**
  - **Alt Bileşen Sağlığı:** Piston segmanları & kompresyon kaybı, krank/biyel yatakları, buji/enjektör kirlenmesi ve turbo/SC keçe aşınması (gerçek boost kaçağı).
  - **Gerçek Yağ Sistemi & Yağ Yakma:** Canlı yağ seviyesi (`%`), yağ ömrü/kalitesi, yağ viskozitesi (`5W-30`, `5W-40`, `10W-60`), canlı `L / 1000 km` yağ yakma oranı, BeamNG'nin gerçek **mavi yağ yakma dumanı** (`36/38`) ve yağsız kalınca/yatak aşınınca gerçek **motor vuruntu sesi** (`failure_engine_knock`).
  - **Hedefli Bakım & Gerçek Arıza Testi:** Ayrı ayrı `Yağ & Filtre Değişimi`, `Buji & Enjektör Bakımı`, `Segman & Keçe Yenileme`, `Tam Motor Rektefiye`, ayarlanabilir yıpranma hızı (`Kapalı / 1x / 5x / 20x`) ve anlık durum senaryoları (`Sıfır Motor`, `180 Bin km`, `Yağ Yakan`, `Yağsız + Vuruntu`, `Kötü Yakıt + 87 RON`).

### Çekirdek ECU Tuning Özellikleri
- **Otomatik Araç Bazlı Kalibrasyon (`Stock`, `Stage 1`, `Stage 2`, `Stage 3`, `Custom`):**
  - Motor tipi (`na_petrol`, `turbo_petrol`, `diesel_turbo`, `diesel_na`, `supercharged`, `twincharged`), fabrika gücü, turbo harita kapasitesi/boşluğu, mekanik tork sınırı, fiziksel devir sınırı ve blok malzemesine göre her araç için özgün kalibrasyon hesaplar.
- **Gerçek BeamNG v0.40 Powertrain Fizik Entegrasyonu:**
  - `combustionEngine.torqueCurve`, `turbocharger.init` & `setWastegateOffset`, `supercharger.init` & `setBypassPressure`, vites bazlı boost kontrolü, gaz pedalı yanıt eğrisi ve otomatik/DCT vites geçiş noktası senkronizasyonu.
- **Entegre Anti-Lag System (ALS) & 2-Step Launch Menüsü (`ALS`):**
  - `universal_antilag_als.zip` kurulu olduğunda tüm canlı ALS boost göstergesi (hareketli hedef boost çizgisi), Turbo RPM, EGT, termal yük/soğuma barı, `STREET / SPORT / RALLY WRC` mod kontrolleri, `2-Step Launch Control` RPM kaydırıcısı ve `Rolling Anti-Lag [U]` göstergesi tek panelden yönetilir; ECU ve ALS birlikte sorunsuz çalışır.
- **Kalıcı Araç Profilleri & Tercihler:**
  - Tüm Stage, Custom harita, Kesici, Egzoz Valfi, Soğuk Çalıştırma, Yakıt ve Yıpranma durumları araç bazlı olarak `settings/universalEcuTuner/profiles.json` altında, arayüz tercihleri (`dil`, `birimler`, `-`/`+` kompakt menü durumu) `settings/universalEcuTuner/prefs.json` altında kalıcı saklanır.

## Geliştirme, Test ve Paketleme

```bash
# BeamNG.drive v0.40 gerçek LuaJIT + powertrain fizik ve entegrasyon testleri (144 test)
python tests/run_tests.py

# Kuruluma hazır mod ZIP paketini oluşturma (dist/universal_ecu_tuner.zip)
python scripts/build_mod_zip.py
```
