# BeamNG Live ECU Tuner (`v0.0 Beta`)

> **BETA SÜRÜMÜ (v0.0 Beta):** Bu proje aktif geliştirme aşamasındaki erken **Beta** sürümüdür. Özellikler, kalibrasyon parametreleri ve arayüz sonraki sürümlerde değişebilir; hata bildirimleri ve geri bildirimler için Issues bölümünü kullanabilirsiniz.

**BeamNG.drive v0.40+** için evrensel, otomatik kalibreli ve gerçek fizik tabanlı canlı motor ECU tuning modu. Stok ve modlu tüm atmosferik (NA), turbo benzinli, turbo dizel, atmosferik dizel, süperşarjlı (Roots / Screw / Centrifugal) ve çift beslemeli (Twincharged) araçlarda orijinal oyun dosyalarını değiştirmeden çalışır.

## Kurulum

1. [Releases](https://github.com/alpperen09/beamng-live-ecu-tuner/releases) sayfasından `universal_ecu_tuner.zip` dosyasını indirin (veya `python scripts/build_mod_zip.py` ile kendiniz paketleyin).
2. ZIP dosyasını BeamNG.drive kullanıcı mod klasörüne kopyalayın:
   - Varsayılan konum: `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods\universal_ecu_tuner.zip`
3. Oyunu başlatın ve **Repository → Mods Manager** bölümünden modun aktif olduğunu doğrulayın.
4. Oyun içi paneli eklemek için: **ESC → UI Apps → Edit Apps → Add App → Universal ECU Tuner**.
5. İsteğe bağlı kısayollar:
   - **Radial Menu (E)** → `ECU Tuning` alt menüsünden hızlı Stage geçişi.
   - **Options → Controls → Vehicle** bölümünde `Universal ECU: Cycle Tuning Stage` ve `Universal ECU: Toggle Stock / Tuned` tuş atamaları.

## Özellikler

- **Otomatik Araç Bazlı Kalibrasyon (`Stock`, `Stage 1`, `Stage 2`, `Stage 3`, `Custom`):**
  - Motor tipi (`na_petrol`, `turbo_petrol`, `diesel_turbo`, `diesel_na`, `supercharged`, `twincharged`), fabrika gücü, turbo harita kapasitesi/boşluğu (`pressurePSI`, `wastegateStart`), mekanik tork sınırı (`maxTorqueRating`), fiziksel devir sınırı (`maxPhysicalRPM`) ve blok malzemesine göre her araç için özgün kalibrasyon hesaplar.
- **Gerçek BeamNG v0.40 Powertrain Fizik Entegrasyonu:**
  - `combustionEngine.torqueCurve` (3 bölgeli Alt/Orta/Üst devir şekillendirme + gerçek redline tork uzatması)
  - `turbocharger.init` & `setWastegateOffset` (gerçek basınç, spool dinamiği ve vites bazlı wastegate tablosu)
  - `supercharger.init` & `setBypassPressure` (gerçek kasnak oranı + vites bazlı elektronik bypass kontrolü)
  - Gerçek devir kesici (`soft`, `rpmDrop`, `timeBased`), gaz pedalı yanıt eğrisi & aktüatör hızı (`throttleSmoother`), otomatik/DCT vites geçiş noktası senkronizasyonu
  - Gerçek yakıt tüketimi (`invBurnEfficiencyTable` & `spentEnergy` tabanlı L/saat ve L/100km)
- **Gerçekçi Motor Aşınması & Termal Koruma:**
  - Yüksek basınç / fakir AFR kaynaklı ek ısı yükü (`thermals.additionalCoolantEnergyPerStep`)
  - Çok aşamalı termal koruma (`Strict`, `Balanced`, `Off`): uyarı güç kısma + histerezisli Limp Mode
  - Mekanik ve termal stres birikimi → gerçek sürtünme (`wearFrictionCoef`), rölanti pürüzlülüğü (`wearIdleAVReadErrorRangeCoef`), kompresyon kaybı ve bakım/rektefiye sıfırlaması
- **Performans Karşılaştırması & Kalıcı Araç Profilleri:**
  - Canlı Dyno grafiği (Stock kesikli vs Aktif Stage düz çizgi + canlı RPM imleci)
  - Stage bazlı otomatik `0-100 km/s`, `100-200 km/s` ve `400m (1/4 mil)` süre kaydı
  - Araç + motor + besleme imzasına göre `settings/universalEcuTuner/profiles.json` altında kalıcı kayıt
  - Modern, daraltılabilir, TR/EN ve PSI/BAR + HP/kW destekli oyun içi UI App

## Geliştirme, Test ve Paketleme

```bash
# BeamNG.drive v0.40 gerçek LuaJIT + powertrain fizik testleri (57 test)
python tests/run_tests.py

# Kuruluma hazır mod ZIP paketini oluşturma (dist/universal_ecu_tuner.zip)
python scripts/build_mod_zip.py
```
