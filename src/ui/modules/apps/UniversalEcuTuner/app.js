angular.module('beamng.apps')
.directive('universalEcuTuner', ['$timeout', function ($timeout) {

  const I18N = {
    en: {
      title: 'UNIVERSAL ECU',
      subtitle: 'AUTO-CALIBRATING POWERTRAIN TUNER',
      tabStages: 'STAGES',
      tabDyno: 'DYNO',
      tabCustom: 'CUSTOM MAP',
      tabGear: 'GEAR BOOST',
      tabHealth: 'HEALTH',
      noIceTitle: 'No Combustion Engine Detected',
      noIceDesc: 'Universal ECU Tuner automatically activates on petrol, diesel, turbocharged, supercharged, and twincharged vehicles (stock & modded).',
      power: 'POWER',
      torque: 'TORQUE',
      boost: 'BOOST',
      load: 'LOAD',
      coolant: 'COOLANT',
      oil: 'OIL',
      egt: 'EGT',
      cylWall: 'CYL WALL',
      turboTemp: 'TURBO',
      fuel: 'FUEL',
      health: 'HEALTH',
      stageStock: 'STOCK',
      stageStockSub: 'Factory OEM Calibration',
      stage1: 'STAGE 1',
      stage1Sub: 'Daily Performance & Crisp Response',
      stage2: 'STAGE 2',
      stage2Sub: 'High Torque, Boost & Street Sport',
      stage3: 'STAGE 3',
      stage3Sub: 'Aggressive Race Calibration',
      stageCustom: 'CUSTOM',
      stageCustomSub: 'User-Defined Engine Map',
      autoCalTitle: 'AUTO-CALIBRATION PROFILE',
      mechLimit: 'Torque Rating',
      unlimited: 'Unrated',
      turboCap: 'Turbo Map Cap',
      headroom: 'Headroom',
      mechStress: 'Mechanical Load',
      saveProfile: 'Save Profile',
      editCustom: 'Edit in Custom',
      factoryReset: 'Factory Reset',
      dynoStock: 'Stock',
      dynoActive: 'Active Stage',
      metric: 'METRIC',
      before: 'STOCK',
      after: 'TUNED',
      delta: 'DELTA',
      peakPower: 'Peak Power',
      peakTorque: 'Peak Torque',
      peakBoost: 'Target Boost',
      revLimit: 'Rev Limiter',
      roadBench: 'ROAD PERFORMANCE BENCHMARKS',
      resetBench: 'Clear Runs',
      zero100: '0-100 km/h',
      roll100200: '100-200 km/h',
      quarterMile: '1/4 Mile',
      seedFrom: 'Load Base:',
      torqueLow: 'Low RPM Torque Map',
      torqueMid: 'Mid RPM Torque Map',
      torqueHigh: 'High RPM Torque Map',
      globalTrim: 'Global Power Trim',
      targetBoost: 'Turbo Target Boost',
      spoolGain: 'Turbo Spool Response',
      scPulley: 'Supercharger Pulley Ratio',
      scBypass: 'Supercharger Bypass Cap',
      revLimiter: 'Rev Limiter RPM',
      limiterType: 'Limiter Cut Style',
      throttleResp: 'Throttle Pedal Response',
      fuelEnrich: 'Fuel / AFR Enrichment',
      afterfire: 'Exhaust Overrun / Pops',
      applyCustom: 'FLASH CUSTOM MAP',
      gearBoostEnable: 'Per-Gear Boost Control',
      gearBoostNA: 'This vehicle is Naturally Aspirated (no turbocharger or supercharger detected). Per-gear boost control requires forced induction.',
      gearRampStreet: 'Street Ramp',
      gearRampDrag: 'Drag Ramp',
      gearRampWet: 'Traction Wet',
      gearRampFlat: '100% Flat',
      applyGears: 'APPLY GEAR MAP',
      activeGear: 'ACTIVE',
      wearTitle: 'ENGINE WEAR & STRESS',
      wearAccum: 'Cumulative Wear',
      stressNow: 'Instant Stress',
      knockRisk: 'Knock Risk',
      compRet: 'Compression',
      serviceBtn: 'Service / Rebuild Engine',
      thermalProtTitle: 'THERMAL PROTECTION',
      protStrict: 'STRICT',
      protBalanced: 'BALANCED',
      protOff: 'OFF (RACE)',
      protNormal: 'NORMAL',
      protWarning: 'DERATE WARNING',
      protLimp: 'LIMP MODE ACTIVE',
      protDisabled: 'DISABLED',
      extraHeat: 'ECU Thermal Load',
      profilesTitle: 'PERSISTENT VEHICLE PROFILES',
      noProfiles: 'No saved vehicle profiles yet. Select any stage to auto-save.',
      activeProfile: 'CURRENT',
      ind_na_petrol: 'NA PETROL',
      ind_turbo_petrol: 'TURBO PETROL',
      ind_diesel_turbo: 'TURBO DIESEL',
      ind_diesel_na: 'NA DIESEL',
      ind_supercharged: 'SUPERCHARGED',
      ind_twincharged: 'TWINCHARGED',
      reason_coolant: 'COOLANT OVERHEAT',
      reason_oil: 'OIL OVERHEAT',
      reason_turbo: 'TURBO OVERHEAT',
      reason_cyl_wall: 'CYLINDER WALL HEAT'
    },
    tr: {
      title: 'UNIVERSAL ECU',
      subtitle: 'OTOMATİK KALİBRELİ MOTOR TUNİNG SİSTEMİ',
      tabStages: 'STAGE',
      tabDyno: 'DYNO',
      tabCustom: 'ÖZEL HARİTA',
      tabGear: 'VİTES BOOST',
      tabHealth: 'SAĞLIK',
      noIceTitle: 'İçten Yanmalı Motor Algılanmadı',
      noIceDesc: 'Universal ECU Tuner; stok ve modlu atmosferik, turbo, süperşarjlı, çift beslemeli ve dizel motorlarda otomatik aktif olur.',
      power: 'GÜÇ',
      torque: 'TORK',
      boost: 'BASINÇ',
      load: 'YÜK',
      coolant: 'SU SIC.',
      oil: 'YAĞ SIC.',
      egt: 'EGZOZ',
      cylWall: 'SİLİNDİR',
      turboTemp: 'TURBO',
      fuel: 'YAKIT',
      health: 'SAĞLIK',
      stageStock: 'STOCK',
      stageStockSub: 'Fabrika Orijinal Ayarları',
      stage1: 'STAGE 1',
      stage1Sub: 'Günlük Kullanım & Keskin Tepki',
      stage2: 'STAGE 2',
      stage2Sub: 'Yüksek Güç, Tork & Turbo Basıncı',
      stage3: 'STAGE 3',
      stage3Sub: 'Agresif Yarış Kalibrasyonu',
      stageCustom: 'CUSTOM',
      stageCustomSub: 'Kullanıcı Özel Motor Haritası',
      autoCalTitle: 'OTOMATİK KALİBRASYON PROFİLİ',
      mechLimit: 'Mekanik Tork Limiti',
      unlimited: 'Limitsiz',
      turboCap: 'Turbo Kapasitesi',
      headroom: 'Boşluk',
      mechStress: 'Mekanik Yük',
      saveProfile: 'Profili Kaydet',
      editCustom: 'Custom Düzenle',
      factoryReset: 'Fabrika Sıfırla',
      dynoStock: 'Stock',
      dynoActive: 'Aktif Stage',
      metric: 'METRİK',
      before: 'STOCK',
      after: 'TUNED',
      delta: 'FARK',
      peakPower: 'Maks. Güç',
      peakTorque: 'Maks. Tork',
      peakBoost: 'Hedef Basınç',
      revLimit: 'Devir Kesici',
      roadBench: 'YOL PERFORMANS ÖLÇÜMLERİ',
      resetBench: 'Süreleri Temizle',
      zero100: '0-100 km/s',
      roll100200: '100-200 km/s',
      quarterMile: '400m (1/4 Mil)',
      seedFrom: 'Taban Yükle:',
      torqueLow: 'Alt Devir Tork Haritası',
      torqueMid: 'Orta Devir Tork Haritası',
      torqueHigh: 'Üst Devir Tork Haritası',
      globalTrim: 'Genel Güç Çarpanı',
      targetBoost: 'Turbo Hedef Basınç',
      spoolGain: 'Turbo Dolum Tepkisi',
      scPulley: 'Süperşarj Kasnak Oranı',
      scBypass: 'Süperşarj Bypass Limiti',
      revLimiter: 'Devir Kesici (RPM)',
      limiterType: 'Kesici Karakteri',
      throttleResp: 'Gaz Pedalı Tepkisi',
      fuelEnrich: 'Yakıt / AFR Zenginleştirme',
      afterfire: 'Egzoz Patlatma / Burble',
      applyCustom: 'HARİTAYI YÜKLE',
      gearBoostEnable: 'Vites Bazlı Boost Kontrolü',
      gearBoostNA: 'Bu araç atmosferik motorludur (turbo veya süperşarj yok). Vites bazlı boost kontrolü aşırı beslemeli araçlarda çalışır.',
      gearRampStreet: 'Cadde Rampası',
      gearRampDrag: 'Drag Rampası',
      gearRampWet: 'Islak Tutunma',
      gearRampFlat: '%100 Sabit',
      applyGears: 'VİTES BOOST UYGULA',
      activeGear: 'AKTİF',
      wearTitle: 'MOTOR AŞINMASI & STRES',
      wearAccum: 'Toplam Aşınma',
      stressNow: 'Anlık Stres',
      knockRisk: 'Vuruntu Riski',
      compRet: 'Kompresyon',
      serviceBtn: 'Motor Bakım / Rektefiye',
      thermalProtTitle: 'TERMAL KORUMA',
      protStrict: 'SIKI',
      protBalanced: 'DENGELİ',
      protOff: 'KAPALI (YARIŞ)',
      protNormal: 'NORMAL',
      protWarning: 'GÜÇ KISMA UYARISI',
      protLimp: 'KORUMA MODU AKTİF',
      protDisabled: 'DEVRE DIŞI',
      extraHeat: 'ECU Ek Isı Yükü',
      profilesTitle: 'KAYITLI ARAÇ PROFİLLERİ',
      noProfiles: 'Henüz kayıtlı profil yok. Bir Stage seçtiğinizde otomatik kaydedilir.',
      activeProfile: 'MEVCUT',
      ind_na_petrol: 'ATMOSFERİK BENZİN',
      ind_turbo_petrol: 'TURBO BENZİN',
      ind_diesel_turbo: 'TURBO DİZEL',
      ind_diesel_na: 'ATMOSFERİK DİZEL',
      ind_supercharged: 'SÜPERŞARJLI',
      ind_twincharged: 'ÇİFT BESLEMELİ',
      reason_coolant: 'HARARET (SU)',
      reason_oil: 'YAĞ AŞIRI SICAK',
      reason_turbo: 'TURBO AŞIRI SICAK',
      reason_cyl_wall: 'SİLİNDİR ISI LİMİTİ'
    }
  };

  function jsToLua(val) {
    if (val === null || val === undefined) return 'nil';
    const t = typeof val;
    if (t === 'number') return Number.isFinite(val) ? String(val) : '0';
    if (t === 'boolean') return val ? 'true' : 'false';
    if (t === 'string') return JSON.stringify(val);
    if (Array.isArray(val)) {
      return '{' + val.map(jsToLua).join(',') + '}';
    }
    if (t === 'object') {
      const parts = [];
      for (const k of Object.keys(val)) {
        if (val[k] === undefined) continue;
        const numKey = /^\d+$/.test(k) ? `[${k}]` : `[${JSON.stringify(k)}]`;
        parts.push(`${numKey}=${jsToLua(val[k])}`);
      }
      return '{' + parts.join(',') + '}';
    }
    return 'nil';
  }

  return {
    restrict: 'EA',
    replace: true,
    scope: true,
    template: `
<div class="uecu-root" ng-class="{'uecu-compact': ui.compact}" ng-mousedown="$event.stopPropagation()">
  <style>
    .uecu-root {
      width: 100%;
      height: 100%;
      box-sizing: border-box;
      display: flex;
      flex-direction: column;
      background: linear-gradient(165deg, rgba(13, 17, 25, 0.95) 0%, rgba(8, 11, 17, 0.96) 100%);
      border: 1px solid rgba(255, 255, 255, 0.12);
      border-top: 2px solid #ff6a00;
      border-radius: 10px;
      color: #e6edf7;
      font-family: 'Overpass', 'Roboto', 'Open Sans', sans-serif;
      font-size: 12px;
      overflow: hidden;
      box-shadow: 0 12px 32px rgba(0, 0, 0, 0.55);
      user-select: none;
    }
    .uecu-root.uecu-compact { height: auto; }
    .uecu-root * { box-sizing: border-box; }

    .uecu-header {
      display: flex;
      align-items: center;
      justify-content: space-between;
      padding: 8px 11px;
      background: rgba(255, 255, 255, 0.03);
      border-bottom: 1px solid rgba(255, 255, 255, 0.08);
      gap: 6px;
      flex-shrink: 0;
    }
    .uecu-brand { display: flex; flex-direction: column; min-width: 0; }
    .uecu-title-row { display: flex; align-items: center; gap: 6px; }
    .uecu-title { font-weight: 800; font-size: 13px; letter-spacing: 0.9px; color: #ffffff; }
    .uecu-badge {
      font-size: 9px; font-weight: 700; letter-spacing: 0.5px;
      padding: 2px 6px; border-radius: 4px;
      background: rgba(255, 106, 0, 0.18); color: #ff8c3a; border: 1px solid rgba(255, 106, 0, 0.4);
      white-space: nowrap;
    }
    .uecu-badge.cyan { background: rgba(0, 210, 255, 0.14); color: #38e2ff; border-color: rgba(0, 210, 255, 0.35); }
    .uecu-badge.green { background: rgba(34, 197, 94, 0.15); color: #4ade80; border-color: rgba(34, 197, 94, 0.35); }
    .uecu-badge.red { background: rgba(239, 68, 68, 0.22); color: #f87171; border-color: rgba(239, 68, 68, 0.5); }
    .uecu-badge.amber { background: rgba(245, 158, 11, 0.2); color: #fbbf24; border-color: rgba(245, 158, 11, 0.45); }

    .uecu-sub { font-size: 10px; color: #8c9bb3; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; margin-top: 1px; }

    .uecu-hdr-actions { display: flex; align-items: center; gap: 4px; flex-shrink: 0; }
    .uecu-pill-btn {
      background: rgba(255, 255, 255, 0.06);
      border: 1px solid rgba(255, 255, 255, 0.12);
      color: #c8d4e6;
      border-radius: 5px;
      padding: 3px 7px;
      font-size: 10px;
      font-weight: 700;
      cursor: pointer;
      transition: all 0.12s ease;
    }
    .uecu-pill-btn:hover { background: rgba(255, 106, 0, 0.22); border-color: #ff6a00; color: #fff; }
    .uecu-pill-btn.active { background: #ff6a00; border-color: #ff6a00; color: #0b0e14; }

    .uecu-alert {
      padding: 5px 10px;
      font-size: 10px;
      font-weight: 700;
      letter-spacing: 0.4px;
      display: flex;
      justify-content: space-between;
      align-items: center;
      flex-shrink: 0;
    }
    .uecu-alert.warning { background: rgba(245, 158, 11, 0.22); color: #fcd34d; border-bottom: 1px solid rgba(245, 158, 11, 0.4); }
    .uecu-alert.limp { background: rgba(239, 68, 68, 0.28); color: #fca5a5; border-bottom: 1px solid rgba(239, 68, 68, 0.55); }

    /* Live Telemetry Strip */
    .uecu-gauges {
      display: grid;
      grid-template-columns: repeat(4, 1fr);
      gap: 6px;
      padding: 7px 10px 6px 10px;
      background: rgba(0, 0, 0, 0.28);
      border-bottom: 1px solid rgba(255, 255, 255, 0.07);
      flex-shrink: 0;
    }
    .uecu-gauge-card {
      background: rgba(255, 255, 255, 0.035);
      border: 1px solid rgba(255, 255, 255, 0.08);
      border-radius: 7px;
      padding: 6px 7px 5px 7px;
      display: flex;
      flex-direction: column;
      gap: 2px;
    }
    .uecu-g-label { font-size: 9px; font-weight: 700; color: #7f8fa8; letter-spacing: 0.6px; display: flex; justify-content: space-between; }
    .uecu-g-val { font-family: 'Roboto Mono', monospace; font-size: 16px; font-weight: 700; color: #fff; line-height: 1.1; }
    .uecu-g-unit { font-size: 9px; font-weight: 600; color: #8c9bb3; margin-left: 2px; }
    .uecu-bar { width: 100%; height: 4px; background: rgba(255, 255, 255, 0.09); border-radius: 2px; overflow: hidden; margin-top: 2px; }
    .uecu-bar-fill { height: 100%; border-radius: 2px; transition: width 0.08s linear; }
    .uecu-fill-hp { background: linear-gradient(90deg, #ff6a00, #ffae00); }
    .uecu-fill-tq { background: linear-gradient(90deg, #0ea5e9, #38e2ff); }
    .uecu-fill-boost { background: linear-gradient(90deg, #10b981, #4ade80); }
    .uecu-fill-temp { background: linear-gradient(90deg, #22c55e, #f59e0b); }
    .uecu-fill-temp.hot { background: linear-gradient(90deg, #f59e0b, #ef4444); }

    .uecu-substrip {
      display: flex;
      align-items: center;
      justify-content: space-between;
      padding: 4px 10px;
      background: rgba(0, 0, 0, 0.35);
      border-bottom: 1px solid rgba(255, 255, 255, 0.07);
      font-family: 'Roboto Mono', monospace;
      font-size: 10px;
      color: #a4b3c9;
      flex-shrink: 0;
      gap: 6px;
    }
    .uecu-substrip span strong { color: #eef4ff; }

    /* Navigation Tabs */
    .uecu-tabs {
      display: grid;
      grid-template-columns: repeat(5, 1fr);
      gap: 4px;
      padding: 6px 10px;
      background: rgba(255, 255, 255, 0.02);
      border-bottom: 1px solid rgba(255, 255, 255, 0.08);
      flex-shrink: 0;
    }
    .uecu-tab {
      background: rgba(255, 255, 255, 0.04);
      border: 1px solid rgba(255, 255, 255, 0.07);
      color: #93a3bc;
      border-radius: 6px;
      padding: 5px 4px;
      font-size: 10px;
      font-weight: 700;
      letter-spacing: 0.4px;
      text-align: center;
      cursor: pointer;
      transition: all 0.14s ease;
    }
    .uecu-tab:hover { color: #fff; background: rgba(255, 255, 255, 0.08); }
    .uecu-tab.active {
      background: rgba(255, 106, 0, 0.2);
      border-color: #ff6a00;
      color: #ff9447;
      box-shadow: inset 0 0 10px rgba(255, 106, 0, 0.18);
    }

    /* Main Scroll Body */
    .uecu-body {
      flex: 1;
      overflow-y: auto;
      padding: 9px 10px 10px 10px;
      display: flex;
      flex-direction: column;
      gap: 8px;
    }
    .uecu-body::-webkit-scrollbar { width: 5px; }
    .uecu-body::-webkit-scrollbar-thumb { background: rgba(255,255,255,0.18); border-radius: 3px; }

    /* Stage Cards */
    .uecu-stage-grid {
      display: grid;
      grid-template-columns: repeat(5, 1fr);
      gap: 5px;
    }
    .uecu-stage-btn {
      background: rgba(255, 255, 255, 0.04);
      border: 1px solid rgba(255, 255, 255, 0.1);
      border-radius: 7px;
      padding: 8px 4px;
      text-align: center;
      cursor: pointer;
      transition: all 0.14s ease;
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 3px;
    }
    .uecu-stage-btn:hover { background: rgba(255, 255, 255, 0.09); border-color: rgba(255, 255, 255, 0.25); }
    .uecu-stage-btn.active {
      background: linear-gradient(180deg, rgba(255, 106, 0, 0.28) 0%, rgba(255, 106, 0, 0.10) 100%);
      border-color: #ff6a00;
      box-shadow: 0 0 14px rgba(255, 106, 0, 0.22);
    }
    .uecu-stage-name { font-weight: 800; font-size: 11px; color: #fff; letter-spacing: 0.4px; }
    .uecu-stage-meta { font-family: 'Roboto Mono', monospace; font-size: 9px; color: #95a7c0; }
    .uecu-stage-btn.active .uecu-stage-meta { color: #ffb37a; }

    /* Section Panels */
    .uecu-panel {
      background: rgba(255, 255, 255, 0.03);
      border: 1px solid rgba(255, 255, 255, 0.08);
      border-radius: 8px;
      padding: 8px 10px;
      display: flex;
      flex-direction: column;
      gap: 6px;
    }
    .uecu-panel-hdr {
      display: flex;
      align-items: center;
      justify-content: space-between;
      font-size: 10px;
      font-weight: 800;
      letter-spacing: 0.7px;
      color: #93a6c2;
    }

    /* Delta summary cards */
    .uecu-delta-grid {
      display: grid;
      grid-template-columns: repeat(4, 1fr);
      gap: 6px;
    }
    .uecu-delta-box {
      background: rgba(0, 0, 0, 0.3);
      border: 1px solid rgba(255, 255, 255, 0.07);
      border-radius: 6px;
      padding: 6px;
      text-align: center;
    }
    .uecu-delta-k { font-size: 9px; color: #8394ad; font-weight: 700; }
    .uecu-delta-v { font-family: 'Roboto Mono', monospace; font-size: 13px; font-weight: 800; color: #fff; margin-top: 2px; }
    .uecu-delta-d { font-family: 'Roboto Mono', monospace; font-size: 10px; font-weight: 700; margin-top: 1px; }
    .pos { color: #4ade80; }
    .neg { color: #f87171; }
    .neu { color: #8c9bb3; }

    .uecu-kv-grid {
      display: grid;
      grid-template-columns: repeat(2, 1fr);
      gap: 5px 10px;
      font-size: 11px;
    }
    .uecu-kv { display: flex; justify-content: space-between; align-items: center; border-bottom: 1px dashed rgba(255,255,255,0.06); padding-bottom: 3px; }
    .uecu-kv span { color: #8d9eb8; }
    .uecu-kv strong { font-family: 'Roboto Mono', monospace; color: #f1f5f9; }

    /* Buttons */
    .uecu-btn-row { display: flex; gap: 6px; flex-wrap: wrap; }
    .uecu-btn {
      flex: 1;
      background: rgba(255, 255, 255, 0.07);
      border: 1px solid rgba(255, 255, 255, 0.14);
      color: #e6edf7;
      border-radius: 6px;
      padding: 6px 8px;
      font-size: 10px;
      font-weight: 700;
      letter-spacing: 0.4px;
      cursor: pointer;
      text-align: center;
      transition: all 0.12s ease;
    }
    .uecu-btn:hover { background: rgba(255, 255, 255, 0.14); }
    .uecu-btn.primary { background: #ff6a00; border-color: #ff7e24; color: #0a0d13; font-weight: 800; }
    .uecu-btn.primary:hover { background: #ff7f24; }
    .uecu-btn.danger { background: rgba(239, 68, 68, 0.18); border-color: rgba(239, 68, 68, 0.45); color: #fca5a5; }
    .uecu-btn.danger:hover { background: rgba(239, 68, 68, 0.32); }

    /* Dyno Canvas */
    .uecu-dyno-wrap {
      position: relative;
      width: 100%;
      height: 175px;
      background: rgba(5, 8, 13, 0.72);
      border: 1px solid rgba(255, 255, 255, 0.09);
      border-radius: 7px;
      overflow: hidden;
    }
    .uecu-dyno-wrap canvas {
      position: absolute;
      top: 0; left: 0;
      width: 100%; height: 100%;
    }
    .uecu-legend { display: flex; gap: 10px; font-size: 10px; color: #9fb0c9; flex-wrap: wrap; }
    .uecu-leg-dot { display: inline-block; width: 10px; height: 3px; vertical-align: middle; margin-right: 4px; border-radius: 2px; }

    /* Tables */
    .uecu-table { width: 100%; border-collapse: collapse; font-size: 11px; }
    .uecu-table th { text-align: left; font-size: 9px; color: #7e90aa; font-weight: 700; padding: 4px 5px; border-bottom: 1px solid rgba(255,255,255,0.09); }
    .uecu-table td { padding: 4px 5px; border-bottom: 1px solid rgba(255,255,255,0.05); font-family: 'Roboto Mono', monospace; }
    .uecu-table td:first-child { font-family: 'Overpass', sans-serif; color: #cbd5e1; font-weight: 600; }

    /* Sliders */
    .uecu-slider-row { display: flex; flex-direction: column; gap: 3px; }
    .uecu-slider-top { display: flex; justify-content: space-between; font-size: 11px; }
    .uecu-slider-top span { color: #b7c4d8; }
    .uecu-slider-top strong { font-family: 'Roboto Mono', monospace; color: #ff9e57; }
    .uecu-range {
      -webkit-appearance: none;
      width: 100%;
      height: 5px;
      border-radius: 3px;
      background: rgba(255, 255, 255, 0.14);
      outline: none;
      cursor: pointer;
    }
    .uecu-range::-webkit-slider-thumb {
      -webkit-appearance: none;
      width: 13px;
      height: 13px;
      border-radius: 50%;
      background: #ff6a00;
      border: 2px solid #fff;
      cursor: pointer;
    }

    /* Gear Boost Rows */
    .uecu-gear-row {
      display: grid;
      grid-template-columns: 56px 1fr 84px;
      align-items: center;
      gap: 8px;
      padding: 4px 6px;
      border-radius: 5px;
      background: rgba(0, 0, 0, 0.24);
      border: 1px solid transparent;
    }
    .uecu-gear-row.current {
      border-color: rgba(0, 210, 255, 0.55);
      background: rgba(0, 210, 255, 0.08);
    }
    .uecu-gear-tag { font-family: 'Roboto Mono', monospace; font-weight: 800; font-size: 11px; color: #fff; }
    .uecu-gear-val { font-family: 'Roboto Mono', monospace; font-size: 10px; text-align: right; color: #4ade80; }

    /* Sensor Grid */
    .uecu-sensor-grid {
      display: grid;
      grid-template-columns: repeat(3, 1fr);
      gap: 6px;
    }
    .uecu-sensor {
      background: rgba(0, 0, 0, 0.28);
      border: 1px solid rgba(255, 255, 255, 0.07);
      border-radius: 6px;
      padding: 5px 7px;
    }
    .uecu-sensor-k { font-size: 9px; color: #7e90aa; font-weight: 700; }
    .uecu-sensor-v { font-family: 'Roboto Mono', monospace; font-size: 13px; font-weight: 700; color: #fff; margin-top: 1px; }

    .uecu-profile-item {
      display: flex;
      align-items: center;
      justify-content: space-between;
      padding: 5px 7px;
      background: rgba(0,0,0,0.28);
      border: 1px solid rgba(255,255,255,0.07);
      border-radius: 6px;
      gap: 6px;
    }
    .uecu-profile-item.mine { border-color: rgba(255, 106, 0, 0.5); }

    .uecu-empty {
      flex: 1;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      text-align: center;
      padding: 20px;
      color: #8f9fb8;
      gap: 8px;
    }
    .uecu-empty strong { color: #fff; font-size: 14px; }
  </style>

  <!-- HEADER -->
  <div class="uecu-header">
    <div class="uecu-brand">
      <div class="uecu-title-row">
        <span class="uecu-title">{{ tr('title') }}</span>
        <span class="uecu-badge" ng-if="ecu.supported">{{ tr('ind_' + ecu.vehicleInfo.inductionType) }}</span>
        <span class="uecu-badge cyan" ng-if="ecu.supported">{{ ecu.activeConfig.label | uppercase }}</span>
      </div>
      <div class="uecu-sub" ng-if="ecu.supported">
        {{ ecu.vehicleInfo.model | uppercase }} &bull; {{ ecu.vehicleInfo.uiName }} &bull; {{ ecu.vehicleInfo.fuelType | uppercase }}
      </div>
      <div class="uecu-sub" ng-if="!ecu.supported">{{ tr('subtitle') }}</div>
    </div>
    <div class="uecu-hdr-actions">
      <select ng-if="ecu.engines && ecu.engines.length > 1"
              ng-model="ui.selectedEngine"
              ng-change="selectEngine()"
              class="uecu-pill-btn"
              style="background:#141a24; color:#fff;">
        <option ng-repeat="e in ecu.engines" value="{{ e.name }}">{{ e.uiName }}</option>
      </select>
      <button class="uecu-pill-btn" ng-click="toggleUnits()">{{ prefs.unitPressure | uppercase }}/{{ prefs.unitPower | uppercase }}</button>
      <button class="uecu-pill-btn" ng-click="toggleLang()">{{ prefs.lang | uppercase }}</button>
      <button class="uecu-pill-btn" ng-click="ui.compact = !ui.compact">{{ ui.compact ? '+' : '-' }}</button>
    </div>
  </div>

  <!-- THERMAL PROTECTION ALERT BANNER -->
  <div class="uecu-alert"
       ng-if="ecu.supported && (tel.protectionStatus === 'warning' || tel.protectionStatus === 'limp')"
       ng-class="tel.protectionStatus">
    <span>&#9888; {{ tel.protectionStatus === 'limp' ? tr('protLimp') : tr('protWarning') }}: {{ tr('reason_' + (tel.protectionReason || 'coolant')) }}</span>
    <span>-{{ tel.boostDeratePct }}% BOOST</span>
  </div>

  <!-- LIVE TELEMETRY STRIP (ALWAYS VISIBLE WHEN ICE SUPPORTED) -->
  <div class="uecu-gauges" ng-if="ecu.supported">
    <div class="uecu-gauge-card">
      <div class="uecu-g-label"><span>{{ tr('power') }}</span><span>{{ formatPower(ecu.comparison.current.maxPowerHP) }}</span></div>
      <div class="uecu-g-val">{{ formatPower(tel.hp) }}<span class="uecu-g-unit">{{ prefs.unitPower === 'kw' ? 'kW' : 'HP' }}</span></div>
      <div class="uecu-bar"><div class="uecu-bar-fill uecu-fill-hp" ng-style="{width: clampPct(tel.hp / (ecu.comparison.current.maxPowerHP || 1) * 100) + '%'}"></div></div>
    </div>
    <div class="uecu-gauge-card">
      <div class="uecu-g-label"><span>{{ tr('torque') }}</span><span>{{ ecu.comparison.current.maxTorqueNm | number:0 }}</span></div>
      <div class="uecu-g-val">{{ tel.torqueNm | number:0 }}<span class="uecu-g-unit">Nm</span></div>
      <div class="uecu-bar"><div class="uecu-bar-fill uecu-fill-tq" ng-style="{width: clampPct(tel.torqueNm / (ecu.comparison.current.maxTorqueNm || 1) * 100) + '%'}"></div></div>
    </div>
    <div class="uecu-gauge-card" ng-if="ecu.vehicleInfo.hasTurbo || ecu.vehicleInfo.hasSupercharger">
      <div class="uecu-g-label"><span>{{ tr('boost') }}</span><span>{{ formatBoost(ecu.comparison.current.boostPSI) }}</span></div>
      <div class="uecu-g-val">{{ formatBoost(tel.boostPSI) }}<span class="uecu-g-unit">{{ prefs.unitPressure === 'bar' ? 'BAR' : 'PSI' }}</span></div>
      <div class="uecu-bar"><div class="uecu-bar-fill uecu-fill-boost" ng-style="{width: clampPct((tel.boostPSI / (ecu.comparison.current.boostPSI || 15)) * 100) + '%'}"></div></div>
    </div>
    <div class="uecu-gauge-card" ng-if="!ecu.vehicleInfo.hasTurbo && !ecu.vehicleInfo.hasSupercharger">
      <div class="uecu-g-label"><span>{{ tr('load') }}</span><span>NA</span></div>
      <div class="uecu-g-val">{{ tel.engineLoadPct }}<span class="uecu-g-unit">%</span></div>
      <div class="uecu-bar"><div class="uecu-bar-fill uecu-fill-boost" ng-style="{width: clampPct(tel.engineLoadPct) + '%'}"></div></div>
    </div>
    <div class="uecu-gauge-card">
      <div class="uecu-g-label"><span>{{ tr('coolant') }}</span><span>{{ tr('oil') }} {{ tel.oilTemp | number:0 }}&deg;</span></div>
      <div class="uecu-g-val">{{ tel.coolantTemp | number:0 }}<span class="uecu-g-unit">&deg;C</span></div>
      <div class="uecu-bar"><div class="uecu-bar-fill uecu-fill-temp" ng-class="{'hot': tel.coolantTemp >= 106 || tel.oilTemp >= 128}" ng-style="{width: clampPct((tel.coolantTemp - 40) / 90 * 100) + '%'}"></div></div>
    </div>
  </div>

  <!-- COMPACT SUB-TELEMETRY BAR -->
  <div class="uecu-substrip" ng-if="ecu.supported">
    <span>RPM <strong>{{ tel.rpm }}</strong>/{{ tel.maxRPM || ecu.comparison.current.maxRPM }}</span>
    <span>G <strong>{{ tel.gearName }}</strong></span>
    <span>{{ tr('fuel') }} <strong>{{ tel.fuelRateLph | number:1 }}</strong> L/h</span>
    <span>AFR <strong>{{ tel.estimatedAfr | number:1 }}</strong></span>
    <span>{{ tr('health') }} <strong ng-class="{'pos': tel.healthPercent >= 75, 'neg': tel.healthPercent < 40}">{{ tel.healthPercent | number:0 }}%</strong></span>
  </div>

  <!-- UNSUPPORTED VEHICLE STATE -->
  <div class="uecu-empty" ng-if="!ecu.supported && !ui.compact">
    <strong>{{ tr('noIceTitle') }}</strong>
    <div>{{ tr('noIceDesc') }}</div>
    <button class="uecu-pill-btn" ng-click="refreshVehicle()">RE-SCAN POWERTRAIN</button>
  </div>

  <!-- TABS -->
  <div class="uecu-tabs" ng-if="ecu.supported && !ui.compact">
    <div class="uecu-tab" ng-class="{active: ui.tab === 'stages'}" ng-click="setTab('stages')">{{ tr('tabStages') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'dyno'}" ng-click="setTab('dyno')">{{ tr('tabDyno') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'custom'}" ng-click="setTab('custom')">{{ tr('tabCustom') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'gear'}" ng-click="setTab('gear')">{{ tr('tabGear') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'health'}" ng-click="setTab('health')">{{ tr('tabHealth') }}</div>
  </div>

  <!-- BODY CONTENT -->
  <div class="uecu-body" ng-if="ecu.supported && !ui.compact">

    <!-- ==================== TAB 1: STAGES ==================== -->
    <div ng-if="ui.tab === 'stages'" style="display:flex; flex-direction:column; gap:8px;">
      <div class="uecu-stage-grid">
        <div class="uecu-stage-btn" ng-class="{active: ecu.activeConfig.stageId === 'stock'}" ng-click="selectStage('stock')">
          <div class="uecu-stage-name">{{ tr('stageStock') }}</div>
          <div class="uecu-stage-meta">OEM</div>
        </div>
        <div class="uecu-stage-btn" ng-class="{active: ecu.activeConfig.stageId === 'stage1'}" ng-click="selectStage('stage1')">
          <div class="uecu-stage-name">{{ tr('stage1') }}</div>
          <div class="uecu-stage-meta">{{ stageMeta('stage1') }}</div>
        </div>
        <div class="uecu-stage-btn" ng-class="{active: ecu.activeConfig.stageId === 'stage2'}" ng-click="selectStage('stage2')">
          <div class="uecu-stage-name">{{ tr('stage2') }}</div>
          <div class="uecu-stage-meta">{{ stageMeta('stage2') }}</div>
        </div>
        <div class="uecu-stage-btn" ng-class="{active: ecu.activeConfig.stageId === 'stage3'}" ng-click="selectStage('stage3')">
          <div class="uecu-stage-name">{{ tr('stage3') }}</div>
          <div class="uecu-stage-meta">{{ stageMeta('stage3') }}</div>
        </div>
        <div class="uecu-stage-btn" ng-class="{active: ecu.activeConfig.stageId === 'custom'}" ng-click="selectStage('custom')">
          <div class="uecu-stage-name">{{ tr('stageCustom') }}</div>
          <div class="uecu-stage-meta">MAP</div>
        </div>
      </div>

      <!-- BEFORE VS AFTER DELTA CARDS -->
      <div class="uecu-delta-grid">
        <div class="uecu-delta-box">
          <div class="uecu-delta-k">{{ tr('peakPower') }}</div>
          <div class="uecu-delta-v">{{ formatPower(ecu.comparison.current.maxPowerHP) }} {{ prefs.unitPower === 'kw' ? 'kW' : 'HP' }}</div>
          <div class="uecu-delta-d" ng-class="deltaClass(ecu.comparison.delta.powerHP)">
            {{ signed(formatPowerNum(ecu.comparison.delta.powerHP)) }} ({{ signed(ecu.comparison.delta.powerPct) }}%)
          </div>
        </div>
        <div class="uecu-delta-box">
          <div class="uecu-delta-k">{{ tr('peakTorque') }}</div>
          <div class="uecu-delta-v">{{ ecu.comparison.current.maxTorqueNm | number:0 }} Nm</div>
          <div class="uecu-delta-d" ng-class="deltaClass(ecu.comparison.delta.torqueNm)">
            {{ signed(ecu.comparison.delta.torqueNm) }} ({{ signed(ecu.comparison.delta.torquePct) }}%)
          </div>
        </div>
        <div class="uecu-delta-box">
          <div class="uecu-delta-k">{{ tr('peakBoost') }}</div>
          <div class="uecu-delta-v" ng-if="ecu.vehicleInfo.hasTurbo || ecu.vehicleInfo.hasSupercharger">
            {{ formatBoost(ecu.comparison.current.boostPSI) }} {{ prefs.unitPressure | uppercase }}
          </div>
          <div class="uecu-delta-v" ng-if="!ecu.vehicleInfo.hasTurbo && !ecu.vehicleInfo.hasSupercharger">NA</div>
          <div class="uecu-delta-d" ng-class="deltaClass(ecu.comparison.delta.boostPSI)">
            <span ng-if="ecu.vehicleInfo.hasTurbo || ecu.vehicleInfo.hasSupercharger">{{ signed(formatBoostNum(ecu.comparison.delta.boostPSI)) }} {{ prefs.unitPressure | uppercase }}</span>
            <span ng-if="!ecu.vehicleInfo.hasTurbo && !ecu.vehicleInfo.hasSupercharger">--</span>
          </div>
        </div>
        <div class="uecu-delta-box">
          <div class="uecu-delta-k">{{ tr('revLimit') }}</div>
          <div class="uecu-delta-v">{{ ecu.comparison.current.maxRPM }}</div>
          <div class="uecu-delta-d" ng-class="deltaClass(ecu.comparison.delta.maxRPM)">
            {{ signed(ecu.comparison.delta.maxRPM) }} RPM
          </div>
        </div>
      </div>

      <!-- AUTO-CALIBRATION DETAILS -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('autoCalTitle') }}</span>
          <span class="uecu-badge" ng-class="stressBadgeClass(ecu.comparison.delta.mechLoadPct)">
            {{ tr('mechStress') }}: {{ ecu.comparison.delta.mechLoadPct | number:0 }}%
          </span>
        </div>
        <div class="uecu-kv-grid">
          <div class="uecu-kv">
            <span>{{ tr('mechLimit') }}</span>
            <strong>{{ ecu.vehicleInfo.hasTorqueRating ? (ecu.vehicleInfo.maxTorqueRating + ' Nm') : tr('unlimited') }}</strong>
          </div>
          <div class="uecu-kv">
            <span>Physical RPM</span>
            <strong>{{ ecu.vehicleInfo.maxPhysicalRPM }} RPM</strong>
          </div>
          <div class="uecu-kv" ng-if="ecu.vehicleInfo.hasTurbo">
            <span>{{ tr('turboCap') }}</span>
            <strong>{{ formatBoost(ecu.vehicleInfo.turboMaxMapPSI) }} {{ prefs.unitPressure | uppercase }}</strong>
          </div>
          <div class="uecu-kv" ng-if="ecu.vehicleInfo.hasTurbo">
            <span>{{ tr('headroom') }}</span>
            <strong>+{{ formatBoost(ecu.vehicleInfo.turboHeadroomPSI) }} {{ prefs.unitPressure | uppercase }}</strong>
          </div>
          <div class="uecu-kv">
            <span>Throttle Map</span>
            <strong>{{ ecu.activeConfig.throttleResponsePct }}%</strong>
          </div>
          <div class="uecu-kv">
            <span>Fuel Enrichment</span>
            <strong>{{ signed(ecu.activeConfig.fuelEnrichmentPct) }}%</strong>
          </div>
        </div>
        <div class="uecu-bar" style="height:6px; margin-top:2px;">
          <div class="uecu-bar-fill"
               ng-style="{width: clampPct(ecu.comparison.delta.mechLoadPct) + '%', background: stressBarColor(ecu.comparison.delta.mechLoadPct)}"></div>
        </div>
      </div>

      <!-- QUICK ACTIONS -->
      <div class="uecu-btn-row">
        <button class="uecu-btn primary" ng-click="saveProfile()">{{ tr('saveProfile') }}</button>
        <button class="uecu-btn" ng-click="copyCurrentToCustom()">{{ tr('editCustom') }}</button>
        <button class="uecu-btn danger" ng-click="resetFactory()">{{ tr('factoryReset') }}</button>
      </div>
    </div>

    <!-- ==================== TAB 2: DYNO & BENCHMARKS ==================== -->
    <div ng-if="ui.tab === 'dyno'" style="display:flex; flex-direction:column; gap:8px;">
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>DYNO: {{ tr('dynoStock') }} vs {{ ecu.activeConfig.label | uppercase }}</span>
          <div class="uecu-legend">
            <span><i class="uecu-leg-dot" style="background:#ff6a00;"></i>HP (Tuned)</span>
            <span><i class="uecu-leg-dot" style="background:#38e2ff;"></i>Nm (Tuned)</span>
            <span><i class="uecu-leg-dot" style="background:#94a3b8; border-top:1px dashed #94a3b8;"></i>Stock</span>
          </div>
        </div>
        <div class="uecu-dyno-wrap" id="uecu-dyno-wrap">
          <canvas id="uecu-dyno-static"></canvas>
          <canvas id="uecu-dyno-live"></canvas>
        </div>
      </div>

      <!-- SPEC COMPARISON TABLE -->
      <div class="uecu-panel">
        <table class="uecu-table">
          <thead>
            <tr>
              <th>{{ tr('metric') }}</th>
              <th>{{ tr('before') }}</th>
              <th>{{ tr('after') }}</th>
              <th>{{ tr('delta') }}</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td>{{ tr('peakPower') }}</td>
              <td>{{ formatPower(ecu.comparison.stock.maxPowerHP) }} @ {{ ecu.comparison.stock.maxPowerRPM }}</td>
              <td>{{ formatPower(ecu.comparison.current.maxPowerHP) }} @ {{ ecu.comparison.current.maxPowerRPM }}</td>
              <td ng-class="deltaClass(ecu.comparison.delta.powerHP)">{{ signed(formatPowerNum(ecu.comparison.delta.powerHP)) }} ({{ signed(ecu.comparison.delta.powerPct) }}%)</td>
            </tr>
            <tr>
              <td>{{ tr('peakTorque') }}</td>
              <td>{{ ecu.comparison.stock.maxTorqueNm | number:0 }} Nm @ {{ ecu.comparison.stock.maxTorqueRPM }}</td>
              <td>{{ ecu.comparison.current.maxTorqueNm | number:0 }} Nm @ {{ ecu.comparison.current.maxTorqueRPM }}</td>
              <td ng-class="deltaClass(ecu.comparison.delta.torqueNm)">{{ signed(ecu.comparison.delta.torqueNm) }} Nm ({{ signed(ecu.comparison.delta.torquePct) }}%)</td>
            </tr>
            <tr ng-if="ecu.vehicleInfo.hasTurbo || ecu.vehicleInfo.hasSupercharger">
              <td>{{ tr('peakBoost') }}</td>
              <td>{{ formatBoost(ecu.comparison.stock.boostPSI) }} {{ prefs.unitPressure | uppercase }}</td>
              <td>{{ formatBoost(ecu.comparison.current.boostPSI) }} {{ prefs.unitPressure | uppercase }}</td>
              <td ng-class="deltaClass(ecu.comparison.delta.boostPSI)">{{ signed(formatBoostNum(ecu.comparison.delta.boostPSI)) }} {{ prefs.unitPressure | uppercase }}</td>
            </tr>
            <tr>
              <td>{{ tr('revLimit') }}</td>
              <td>{{ ecu.comparison.stock.maxRPM }} RPM</td>
              <td>{{ ecu.comparison.current.maxRPM }} RPM</td>
              <td ng-class="deltaClass(ecu.comparison.delta.maxRPM)">{{ signed(ecu.comparison.delta.maxRPM) }} RPM</td>
            </tr>
          </tbody>
        </table>
      </div>

      <!-- ROAD BENCHMARKS PER STAGE -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('roadBench') }}</span>
          <button class="uecu-pill-btn" ng-click="resetBenchmarks()">{{ tr('resetBench') }}</button>
        </div>
        <table class="uecu-table">
          <thead>
            <tr>
              <th>STAGE</th>
              <th>{{ tr('zero100') }}</th>
              <th>{{ tr('roll100200') }}</th>
              <th>{{ tr('quarterMile') }}</th>
            </tr>
          </thead>
          <tbody>
            <tr ng-repeat="st in ['stock','stage1','stage2','stage3','custom']"
                ng-style="ecu.activeConfig.stageId === st ? {'background':'rgba(255,106,0,0.10)'} : {}">
              <td>{{ st | uppercase }}</td>
              <td>{{ tel.benchmarks[st].zeroTo100 ? (tel.benchmarks[st].zeroTo100 + ' s') : '--' }}</td>
              <td>{{ tel.benchmarks[st].roll100to200 ? (tel.benchmarks[st].roll100to200 + ' s') : '--' }}</td>
              <td>{{ tel.benchmarks[st].quarterET ? (tel.benchmarks[st].quarterET + 's @ ' + tel.benchmarks[st].quarterTrapKmh + 'km/h') : '--' }}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- ==================== TAB 3: CUSTOM MAP ==================== -->
    <div ng-if="ui.tab === 'custom'" style="display:flex; flex-direction:column; gap:7px;">
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('seedFrom') }}</span>
          <div style="display:flex; gap:4px;">
            <button class="uecu-pill-btn" ng-click="seedCustom('stock')">STOCK</button>
            <button class="uecu-pill-btn" ng-click="seedCustom('stage1')">S1</button>
            <button class="uecu-pill-btn" ng-click="seedCustom('stage2')">S2</button>
            <button class="uecu-pill-btn" ng-click="seedCustom('stage3')">S3</button>
          </div>
        </div>

        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('torqueLow') }}</span><strong>{{ customDraft.torqueLowPct | number:1 }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.torqueLowPct" min="{{ ecu.calibration.limits.minTorqueBandPct }}" max="{{ ecu.calibration.limits.maxTorqueBandPct }}" step="0.5">
        </div>
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('torqueMid') }}</span><strong>{{ customDraft.torqueMidPct | number:1 }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.torqueMidPct" min="{{ ecu.calibration.limits.minTorqueBandPct }}" max="{{ ecu.calibration.limits.maxTorqueBandPct }}" step="0.5">
        </div>
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('torqueHigh') }}</span><strong>{{ customDraft.torqueHighPct | number:1 }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.torqueHighPct" min="{{ ecu.calibration.limits.minTorqueBandPct }}" max="{{ ecu.calibration.limits.maxTorqueBandPct }}" step="0.5">
        </div>
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('globalTrim') }}</span><strong>{{ customDraft.globalTorquePct | number:1 }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.globalTorquePct" min="{{ ecu.calibration.limits.minGlobalTorquePct }}" max="{{ ecu.calibration.limits.maxGlobalTorquePct }}" step="1">
        </div>
      </div>

      <!-- FORCED INDUCTION CUSTOM CONTROLS -->
      <div class="uecu-panel" ng-if="ecu.vehicleInfo.hasTurbo || ecu.vehicleInfo.hasSupercharger">
        <div class="uecu-slider-row" ng-if="ecu.vehicleInfo.hasTurbo">
          <div class="uecu-slider-top"><span>{{ tr('targetBoost') }}</span><strong>{{ formatBoost(customDraft.turboTargetPSI) }} {{ prefs.unitPressure | uppercase }}</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.turboTargetPSI" min="{{ ecu.calibration.limits.minBoostPSI }}" max="{{ ecu.calibration.limits.maxBoostPSI }}" step="0.5">
        </div>
        <div class="uecu-slider-row" ng-if="ecu.vehicleInfo.hasTurbo">
          <div class="uecu-slider-top"><span>{{ tr('spoolGain') }}</span><strong>{{ customDraft.turboSpoolGainPct }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.turboSpoolGainPct" min="{{ ecu.calibration.limits.minSpoolPct }}" max="{{ ecu.calibration.limits.maxSpoolPct }}" step="2">
        </div>
        <div class="uecu-slider-row" ng-if="ecu.vehicleInfo.hasSupercharger">
          <div class="uecu-slider-top"><span>{{ tr('scPulley') }}</span><strong>{{ customDraft.scPulleyRatioPct }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.scPulleyRatioPct" min="{{ ecu.calibration.limits.minScPulleyPct }}" max="{{ ecu.calibration.limits.maxScPulleyPct }}" step="1">
        </div>
        <div class="uecu-slider-row" ng-if="ecu.vehicleInfo.hasSupercharger">
          <div class="uecu-slider-top"><span>{{ tr('scBypass') }}</span><strong>{{ formatBoost(customDraft.scBypassPSI) }} {{ prefs.unitPressure | uppercase }}</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.scBypassPSI" min="2" max="{{ ecu.calibration.limits.maxBoostPSI * 1.2 || 35 }}" step="0.5">
        </div>
      </div>

      <!-- REV LIMITER, THROTTLE, FUEL, BURBLE -->
      <div class="uecu-panel">
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('revLimiter') }}</span><strong>{{ customDraft.revLimiterRPM }} RPM</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.revLimiterRPM" min="{{ ecu.calibration.limits.minRevLimiterRPM }}" max="{{ ecu.calibration.limits.maxRevLimiterRPM }}" step="50">
        </div>
        <div class="uecu-kv" style="border:none; padding:2px 0;">
          <span>{{ tr('limiterType') }}</span>
          <div style="display:flex; gap:4px;">
            <button class="uecu-pill-btn" ng-class="{active: customDraft.revLimiterType === 'soft'}" ng-click="customDraft.revLimiterType = 'soft'">SOFT</button>
            <button class="uecu-pill-btn" ng-class="{active: customDraft.revLimiterType === 'rpmDrop'}" ng-click="customDraft.revLimiterType = 'rpmDrop'">RPM DROP</button>
            <button class="uecu-pill-btn" ng-class="{active: customDraft.revLimiterType === 'timeBased'}" ng-click="customDraft.revLimiterType = 'timeBased'">RACE CUT</button>
          </div>
        </div>
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('throttleResp') }}</span><strong>{{ customDraft.throttleResponsePct }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.throttleResponsePct" min="{{ ecu.calibration.limits.minThrottleRespPct }}" max="{{ ecu.calibration.limits.maxThrottleRespPct }}" step="2">
        </div>
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('fuelEnrich') }}</span><strong>{{ signed(customDraft.fuelEnrichmentPct) }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.fuelEnrichmentPct" min="{{ ecu.calibration.limits.minFuelEnrichPct }}" max="{{ ecu.calibration.limits.maxFuelEnrichPct }}" step="1">
        </div>
        <div class="uecu-kv" style="border:none; padding:2px 0;" ng-if="!ecu.vehicleInfo.isDiesel">
          <span>{{ tr('afterfire') }}</span>
          <div style="display:flex; gap:4px;">
            <button class="uecu-pill-btn" ng-class="{active: customDraft.afterfireLevel == 0}" ng-click="customDraft.afterfireLevel = 0">OFF</button>
            <button class="uecu-pill-btn" ng-class="{active: customDraft.afterfireLevel == 1}" ng-click="customDraft.afterfireLevel = 1">MILD</button>
            <button class="uecu-pill-btn" ng-class="{active: customDraft.afterfireLevel == 2}" ng-click="customDraft.afterfireLevel = 2">SPORT</button>
            <button class="uecu-pill-btn" ng-class="{active: customDraft.afterfireLevel == 3}" ng-click="customDraft.afterfireLevel = 3">RACE</button>
          </div>
        </div>
      </div>

      <button class="uecu-btn primary" style="padding:8px;" ng-click="applyCustomDraft()">{{ tr('applyCustom') }}</button>
    </div>

    <!-- ==================== TAB 4: PER-GEAR BOOST ==================== -->
    <div ng-if="ui.tab === 'gear'" style="display:flex; flex-direction:column; gap:8px;">
      <div class="uecu-panel" ng-if="!ecu.vehicleInfo.hasTurbo && !ecu.vehicleInfo.hasSupercharger">
        <div style="color:#9eb0c9; padding:12px 4px; text-align:center;">{{ tr('gearBoostNA') }}</div>
      </div>

      <div class="uecu-panel" ng-if="ecu.vehicleInfo.hasTurbo || ecu.vehicleInfo.hasSupercharger">
        <div class="uecu-panel-hdr">
          <span>{{ tr('gearBoostEnable') }}</span>
          <button class="uecu-pill-btn" ng-class="{active: gearDraft.enabled}" ng-click="toggleGearBoostEnabled()">
            {{ gearDraft.enabled ? 'ON' : 'OFF' }}
          </button>
        </div>

        <div class="uecu-btn-row">
          <button class="uecu-pill-btn" ng-click="applyGearPreset('wet')">{{ tr('gearRampWet') }}</button>
          <button class="uecu-pill-btn" ng-click="applyGearPreset('street')">{{ tr('gearRampStreet') }}</button>
          <button class="uecu-pill-btn" ng-click="applyGearPreset('drag')">{{ tr('gearRampDrag') }}</button>
          <button class="uecu-pill-btn" ng-click="applyGearPreset('flat')">{{ tr('gearRampFlat') }}</button>
        </div>

        <div style="display:flex; flex-direction:column; gap:5px; margin-top:4px;">
          <div class="uecu-gear-row" ng-repeat="g in gearIndices" ng-class="{current: tel.gearIndex === g}">
            <div class="uecu-gear-tag">
              G{{ g }} <span class="uecu-badge cyan" style="padding:1px 3px; font-size:8px;" ng-if="tel.gearIndex === g">{{ tr('activeGear') }}</span>
            </div>
            <input class="uecu-range" type="range" min="35" max="115" step="1"
                   ng-disabled="!gearDraft.enabled"
                   ng-model="gearDraft.values[g]">
            <div class="uecu-gear-val">
              {{ gearDraft.values[g] }}% &bull; {{ gearTargetBoostText(g) }}
            </div>
          </div>
        </div>

        <button class="uecu-btn primary" style="margin-top:4px;" ng-click="applyGearDraft()">{{ tr('applyGears') }}</button>
      </div>
    </div>

    <!-- ==================== TAB 5: HEALTH, THERMALS & PROFILES ==================== -->
    <div ng-if="ui.tab === 'health'" style="display:flex; flex-direction:column; gap:8px;">
      <!-- WEAR & HEALTH -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('wearTitle') }}</span>
          <span class="uecu-badge" ng-class="tel.healthPercent >= 75 ? 'green' : (tel.healthPercent >= 45 ? 'amber' : 'red')">
            {{ tr('health') }}: {{ tel.healthPercent | number:1 }}%
          </span>
        </div>
        <div class="uecu-bar" style="height:7px;">
          <div class="uecu-bar-fill" ng-style="{width: clampPct(tel.healthPercent) + '%', background: tel.healthPercent >= 75 ? '#22c55e' : (tel.healthPercent >= 45 ? '#f59e0b' : '#ef4444')}"></div>
        </div>
        <div class="uecu-kv-grid">
          <div class="uecu-kv"><span>{{ tr('wearAccum') }}</span><strong>{{ tel.wearPercent | number:1 }}%</strong></div>
          <div class="uecu-kv"><span>{{ tr('stressNow') }}</span><strong>{{ tel.stressRate | number:0 }}%</strong></div>
          <div class="uecu-kv"><span>{{ tr('knockRisk') }}</span><strong ng-class="{'neg': tel.knockRisk > 0.45}">{{ (tel.knockRisk * 100) | number:0 }}%</strong></div>
          <div class="uecu-kv"><span>{{ tr('compRet') }}</span><strong>{{ ecu.wear.powerCoef | number:1 }}%</strong></div>
        </div>
        <button class="uecu-btn" ng-click="serviceEngine()">{{ tr('serviceBtn') }}</button>
      </div>

      <!-- THERMAL PROTECTION & SENSORS -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('thermalProtTitle') }}</span>
          <span class="uecu-badge" ng-class="protBadgeClass(tel.protectionStatus)">{{ protLabel(tel.protectionStatus) }}</span>
        </div>
        <div class="uecu-btn-row">
          <button class="uecu-pill-btn" style="flex:1;" ng-class="{active: ecu.activeConfig.thermalProtectionMode === 'strict'}" ng-click="setProtMode('strict')">{{ tr('protStrict') }}</button>
          <button class="uecu-pill-btn" style="flex:1;" ng-class="{active: ecu.activeConfig.thermalProtectionMode === 'balanced'}" ng-click="setProtMode('balanced')">{{ tr('protBalanced') }}</button>
          <button class="uecu-pill-btn" style="flex:1;" ng-class="{active: ecu.activeConfig.thermalProtectionMode === 'off'}" ng-click="setProtMode('off')">{{ tr('protOff') }}</button>
        </div>
        <div class="uecu-sensor-grid">
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('coolant') }}</div><div class="uecu-sensor-v">{{ tel.coolantTemp | number:0 }} &deg;C</div></div>
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('oil') }}</div><div class="uecu-sensor-v">{{ tel.oilTemp | number:0 }} &deg;C</div></div>
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('cylWall') }}</div><div class="uecu-sensor-v">{{ tel.cylWallTemp | number:0 }} &deg;C</div></div>
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('egt') }}</div><div class="uecu-sensor-v">{{ tel.exhaustTemp | number:0 }} &deg;C</div></div>
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('fuel') }}</div><div class="uecu-sensor-v">{{ tel.fuelRateL100 | number:1 }} L/100</div></div>
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('extraHeat') }}</div><div class="uecu-sensor-v">+{{ (tel.extraHeatWatts / 1000) | number:1 }} kW</div></div>
        </div>
      </div>

      <!-- PERSISTENT VEHICLE PROFILES -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('profilesTitle') }} ({{ savedProfiles.length }})</span>
          <button class="uecu-pill-btn" ng-click="saveProfile()">{{ tr('saveProfile') }}</button>
        </div>
        <div ng-if="savedProfiles.length === 0" style="color:#8b9cb5; font-size:10px; padding:4px 0;">
          {{ tr('noProfiles') }}
        </div>
        <div style="display:flex; flex-direction:column; gap:4px; max-height:110px; overflow-y:auto;">
          <div class="uecu-profile-item" ng-repeat="p in savedProfiles" ng-class="{mine: p.profileKey === ecu.vehicleInfo.profileKey}">
            <div style="min-width:0;">
              <div style="font-weight:700; color:#fff; font-size:11px; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">
                {{ p.vehicleModel | uppercase }}
                <span class="uecu-badge" style="margin-left:4px;">{{ p.activeStageId | uppercase }}</span>
                <span class="uecu-badge green" style="margin-left:3px;" ng-if="p.profileKey === ecu.vehicleInfo.profileKey">{{ tr('activeProfile') }}</span>
              </div>
              <div style="font-size:9px; color:#8b9cb5;">{{ p.enginePart }} &bull; Wear {{ p.wearPercent | number:0 }}%</div>
            </div>
            <button class="uecu-pill-btn" ng-click="deleteSavedProfile(p.profileKey)">&times;</button>
          </div>
        </div>
      </div>
    </div>

  </div>
</div>`,
    link: function (scope, element) {
      scope.ui = {
        tab: 'stages',
        compact: false,
        selectedEngine: 'mainEngine'
      };

      scope.prefs = {
        lang: 'en',
        unitPressure: 'psi',
        unitPower: 'hp',
        unitTemp: 'c'
      };

      scope.ecu = {
        supported: false,
        engines: [],
        vehicleInfo: {},
        calibration: { factors: {}, limits: {}, presets: {} },
        activeConfig: { stageId: 'stock', label: 'Stock' },
        customConfig: {},
        comparison: { stock: {}, current: {}, delta: {} },
        wear: { wearPercent: 0, healthPercent: 100, powerCoef: 100 }
      };

      scope.tel = {
        hp: 0, kw: 0, torqueNm: 0, rpm: 0, maxRPM: 6000,
        boostPSI: 0, boostBar: 0, gearIndex: 0, gearName: 'N',
        speedKmh: 0, throttlePct: 0, engineLoadPct: 0,
        fuelRateLph: 0, fuelRateL100: 0, fuelRemainingPct: 100, estimatedAfr: 14.7,
        coolantTemp: 80, oilTemp: 80, exhaustTemp: 80, cylWallTemp: 80, turboTemp: 240,
        extraHeatWatts: 0, wearPercent: 0, healthPercent: 100,
        stressRate: 0, knockRisk: 0, protectionStatus: 'normal', protectionReason: '', boostDeratePct: 0,
        benchmarks: {}
      };

      scope.customDraft = {};
      scope.gearDraft = { enabled: false, values: {} };
      scope.gearIndices = [1, 2, 3, 4, 5, 6];
      scope.savedProfiles = [];

      // Translation helper
      scope.tr = function (key) {
        const dict = I18N[scope.prefs.lang] || I18N.en;
        return dict[key] || I18N.en[key] || key;
      };

      scope.clampPct = function (v) {
        const n = Number(v);
        if (!Number.isFinite(n)) return 0;
        return Math.max(0, Math.min(100, n));
      };

      scope.formatPowerNum = function (hpVal) {
        const n = Number(hpVal) || 0;
        return scope.prefs.unitPower === 'kw' ? Math.round(n * 0.735499 * 10) / 10 : Math.round(n * 10) / 10;
      };

      scope.formatPower = function (hpVal) {
        return Math.round(scope.formatPowerNum(hpVal));
      };

      scope.formatBoostNum = function (psiVal) {
        const n = Number(psiVal) || 0;
        return scope.prefs.unitPressure === 'bar' ? Math.round(n * 0.0689476 * 100) / 100 : Math.round(n * 10) / 10;
      };

      scope.formatBoost = function (psiVal) {
        const v = scope.formatBoostNum(psiVal);
        return scope.prefs.unitPressure === 'bar' ? v.toFixed(2) : v.toFixed(1);
      };

      scope.signed = function (val) {
        const n = Number(val) || 0;
        if (n > 0) return '+' + n;
        return String(n);
      };

      scope.deltaClass = function (val) {
        const n = Number(val) || 0;
        if (n > 0.05) return 'pos';
        if (n < -0.05) return 'neg';
        return 'neu';
      };

      scope.stressBadgeClass = function (pct) {
        if (pct >= 106) return 'red';
        if (pct >= 94) return 'amber';
        return 'green';
      };

      scope.stressBarColor = function (pct) {
        if (pct >= 106) return '#ef4444';
        if (pct >= 94) return '#f59e0b';
        return '#22c55e';
      };

      scope.protBadgeClass = function (st) {
        if (st === 'limp') return 'red';
        if (st === 'warning') return 'amber';
        if (st === 'disabled') return 'cyan';
        return 'green';
      };

      scope.protLabel = function (st) {
        if (st === 'limp') return scope.tr('protLimp');
        if (st === 'warning') return scope.tr('protWarning');
        if (st === 'disabled') return scope.tr('protDisabled');
        return scope.tr('protNormal');
      };

      scope.stageMeta = function (stageId) {
        const p = scope.ecu.calibration && scope.ecu.calibration.presets && scope.ecu.calibration.presets[stageId];
        if (!p) return '--';
        if (scope.ecu.vehicleInfo.hasTurbo) {
          return scope.formatBoost(p.turboTargetPSI) + ' ' + scope.prefs.unitPressure.toUpperCase();
        }
        if (scope.ecu.vehicleInfo.hasSupercharger) {
          return p.scPulleyRatioPct + '% SC';
        }
        return '+' + Math.round((p.torqueHighPct || 100) - 100) + '% VE';
      };

      scope.gearTargetBoostText = function (g) {
        const pct = Number(scope.gearDraft.values[g] || 100) * 0.01;
        const baseTarget = scope.ecu.vehicleInfo.hasTurbo
          ? (scope.ecu.activeConfig.stageId === 'stock'
              ? (scope.ecu.vehicleInfo.stockBoostPSI || 0)
              : (scope.ecu.activeConfig.turboTargetPSI || scope.ecu.vehicleInfo.stockBoostPSI || 0))
          : (scope.ecu.comparison.current.boostPSI || 0);
        return scope.formatBoost(baseTarget * pct) + ' ' + scope.prefs.unitPressure.toUpperCase();
      };

      // Sync local UI drafts when full state arrives from vehicle Lua
      function syncDraftsFromState() {
        if (!scope.ecu.supported) return;
        scope.ui.selectedEngine = scope.ecu.engineName || 'mainEngine';
        const src = scope.ecu.customConfig || scope.ecu.activeConfig || {};
        scope.customDraft = angular.copy(src);
        scope.customDraft.torqueLowPct = Number(scope.customDraft.torqueLowPct || 100);
        scope.customDraft.torqueMidPct = Number(scope.customDraft.torqueMidPct || 100);
        scope.customDraft.torqueHighPct = Number(scope.customDraft.torqueHighPct || 100);
        scope.customDraft.globalTorquePct = Number(scope.customDraft.globalTorquePct || 100);
        scope.customDraft.turboTargetPSI = Number(scope.customDraft.turboTargetPSI || scope.ecu.vehicleInfo.stockBoostPSI || 0);
        scope.customDraft.turboSpoolGainPct = Number(scope.customDraft.turboSpoolGainPct || 100);
        scope.customDraft.scPulleyRatioPct = Number(scope.customDraft.scPulleyRatioPct || 100);
        scope.customDraft.scBypassPSI = Number(scope.customDraft.scBypassPSI || 20);
        scope.customDraft.revLimiterRPM = Number(scope.customDraft.revLimiterRPM || scope.ecu.comparison.stock.maxRPM || 6500);
        scope.customDraft.throttleResponsePct = Number(scope.customDraft.throttleResponsePct || 100);
        scope.customDraft.fuelEnrichmentPct = Number(scope.customDraft.fuelEnrichmentPct || 0);
        scope.customDraft.afterfireLevel = Number(scope.customDraft.afterfireLevel || 0);

        const maxG = Math.max(1, Math.min(18, Number(scope.ecu.vehicleInfo.maxGearIndex) || 6));
        scope.gearIndices = [];
        scope.gearDraft.enabled = !!(scope.ecu.activeConfig && scope.ecu.activeConfig.gearBoostEnabled);
        scope.gearDraft.values = {};
        const gb = (scope.ecu.activeConfig && scope.ecu.activeConfig.gearBoostPct) || {};
        for (let g = 1; g <= maxG; g++) {
          scope.gearIndices.push(g);
          scope.gearDraft.values[g] = Number(gb[g] !== undefined ? gb[g] : (gb[String(g)] !== undefined ? gb[String(g)] : 100));
        }
      }

      // ==================== DYNO CANVAS RENDERING ====================
      let dynoMaxRPM = 7000;
      const pad = { top: 14, right: 38, bottom: 22, left: 38 };

      function drawStaticDyno() {
        const wrap = element[0].querySelector('#uecu-dyno-wrap');
        const staticCanvas = element[0].querySelector('#uecu-dyno-static');
        const liveCanvas = element[0].querySelector('#uecu-dyno-live');
        if (!wrap || !staticCanvas || !liveCanvas || !scope.ecu.supported) return;

        const w = Math.max(wrap.clientWidth, 260);
        const h = Math.max(wrap.clientHeight, 140);
        if (staticCanvas.width !== w || staticCanvas.height !== h) {
          staticCanvas.width = w;
          staticCanvas.height = h;
          liveCanvas.width = w;
          liveCanvas.height = h;
        }

        const ctx = staticCanvas.getContext('2d');
        ctx.clearRect(0, 0, w, h);

        const comp = scope.ecu.comparison;
        if (!comp || !comp.stock || !comp.current) return;
        const stockPts = comp.stock.points || [];
        const curPts = comp.current.points || [];
        if (stockPts.length < 2 && curPts.length < 2) return;

        dynoMaxRPM = Math.max(comp.stock.maxRPM || 6000, comp.current.maxRPM || 6000, 2000);
        const pwMult = scope.prefs.unitPower === 'kw' ? 0.735499 : 1.0;
        const maxHP = Math.max((comp.stock.maxPowerHP || 100) * pwMult, (comp.current.maxPowerHP || 100) * pwMult, 50) * 1.12;
        const maxTq = Math.max(comp.stock.maxTorqueNm || 100, comp.current.maxTorqueNm || 100, 50) * 1.12;

        const plotW = w - pad.left - pad.right;
        const plotH = h - pad.top - pad.bottom;

        // Grid lines
        ctx.strokeStyle = 'rgba(255,255,255,0.07)';
        ctx.lineWidth = 1;
        ctx.font = '9px Roboto Mono, monospace';
        for (let i = 0; i <= 4; i++) {
          const y = pad.top + (plotH * i) / 4;
          ctx.beginPath();
          ctx.moveTo(pad.left, y);
          ctx.lineTo(w - pad.right, y);
          ctx.stroke();

          // Left axis (Torque Nm)
          const tqVal = Math.round(maxTq * (1 - i / 4));
          ctx.fillStyle = '#38e2ff';
          ctx.textAlign = 'right';
          ctx.fillText(String(tqVal), pad.left - 4, y + 3);

          // Right axis (Power HP/kW)
          const hpVal = Math.round(maxHP * (1 - i / 4));
          ctx.fillStyle = '#ff8c3a';
          ctx.textAlign = 'left';
          ctx.fillText(String(hpVal), w - pad.right + 4, y + 3);
        }

        const rpmStep = dynoMaxRPM > 8000 ? 2000 : (dynoMaxRPM < 3500 ? 500 : 1000);
        ctx.fillStyle = '#7e90aa';
        ctx.textAlign = 'center';
        for (let r = 0; r <= dynoMaxRPM; r += rpmStep) {
          const x = pad.left + (r / dynoMaxRPM) * plotW;
          ctx.beginPath();
          ctx.moveTo(x, pad.top);
          ctx.lineTo(x, h - pad.bottom);
          ctx.stroke();
          ctx.fillText((r / 1000).toFixed(r % 1000 === 0 ? 0 : 1) + 'k', x, h - 6);
        }

        function plotLine(pts, accessor, maxY, color, dashed, lineW) {
          if (!pts || pts.length < 2) return;
          ctx.save();
          ctx.beginPath();
          ctx.strokeStyle = color;
          ctx.lineWidth = lineW;
          if (dashed) ctx.setLineDash([4, 4]);
          for (let i = 0; i < pts.length; i++) {
            const pt = pts[i];
            const x = pad.left + (Math.min(pt.rpm, dynoMaxRPM) / dynoMaxRPM) * plotW;
            const yVal = Math.max(0, accessor(pt));
            const y = pad.top + plotH - (yVal / maxY) * plotH;
            if (i === 0) ctx.moveTo(x, y);
            else ctx.lineTo(x, y);
          }
          ctx.stroke();
          ctx.restore();
        }

        // Stock dashed baseline
        plotLine(stockPts, p => p.torque, maxTq, 'rgba(56, 226, 255, 0.42)', true, 1.5);
        plotLine(stockPts, p => p.power * pwMult, maxHP, 'rgba(255, 106, 0, 0.45)', true, 1.5);

        // Active tuned solid curves
        plotLine(curPts, p => p.torque, maxTq, '#38e2ff', false, 2.2);
        plotLine(curPts, p => p.power * pwMult, maxHP, '#ff6a00', false, 2.4);
      }

      function drawLiveRpmCursor() {
        const liveCanvas = element[0].querySelector('#uecu-dyno-live');
        if (!liveCanvas || scope.ui.tab !== 'dyno') return;
        const ctx = liveCanvas.getContext('2d');
        const w = liveCanvas.width;
        const h = liveCanvas.height;
        ctx.clearRect(0, 0, w, h);

        const rpm = scope.tel.rpm || 0;
        if (rpm <= 0 || dynoMaxRPM <= 0) return;
        const plotW = w - pad.left - pad.right;
        const x = pad.left + Math.min(rpm / dynoMaxRPM, 1) * plotW;

        ctx.save();
        ctx.strokeStyle = 'rgba(255, 255, 255, 0.85)';
        ctx.lineWidth = 1.5;
        ctx.beginPath();
        ctx.moveTo(x, pad.top);
        ctx.lineTo(x, h - pad.bottom);
        ctx.stroke();
        ctx.restore();
      }

      // ==================== USER ACTIONS -> LUA ====================
      function runVlua(cmd) {
        if (typeof bngApi !== 'undefined' && bngApi.activeObjectLua) {
          bngApi.activeObjectLua(cmd);
        }
      }

      function runGeLua(cmd) {
        if (typeof bngApi !== 'undefined' && bngApi.engineLua) {
          bngApi.engineLua(cmd);
        }
      }

      scope.setTab = function (tab) {
        scope.ui.tab = tab;
        if (tab === 'dyno') {
          $timeout(drawStaticDyno, 40);
        }
      };

      scope.refreshVehicle = function () {
        runGeLua('if extensions.universalEcuManager then extensions.universalEcuManager.requestManagerData() end');
        runVlua('if extensions.universalEcu then extensions.universalEcu.requestState() end');
      };

      scope.selectEngine = function () {
        runVlua(`if extensions.universalEcu then extensions.universalEcu.selectEngine(${JSON.stringify(scope.ui.selectedEngine)}) end`);
      };

      scope.selectStage = function (stageId) {
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setStage(${JSON.stringify(stageId)}, true) end`);
      };

      scope.seedCustom = function (presetId) {
        const p = scope.ecu.calibration && scope.ecu.calibration.presets && scope.ecu.calibration.presets[presetId];
        if (!p) return;
        scope.customDraft = angular.copy(p);
        scope.customDraft.stageId = 'custom';
      };

      scope.copyCurrentToCustom = function () {
        const curId = (scope.ecu.activeConfig && scope.ecu.activeConfig.stageId) || 'stage1';
        if (curId !== 'custom') {
          runVlua(`if extensions.universalEcu then extensions.universalEcu.copyPresetToCustom(${JSON.stringify(curId)}) end`);
        }
        scope.ui.tab = 'custom';
      };

      scope.applyCustomDraft = function () {
        const payload = {
          stageId: 'custom',
          torqueLowPct: Number(scope.customDraft.torqueLowPct),
          torqueMidPct: Number(scope.customDraft.torqueMidPct),
          torqueHighPct: Number(scope.customDraft.torqueHighPct),
          globalTorquePct: Number(scope.customDraft.globalTorquePct),
          turboTargetPSI: Number(scope.customDraft.turboTargetPSI),
          turboSpoolGainPct: Number(scope.customDraft.turboSpoolGainPct),
          scPulleyRatioPct: Number(scope.customDraft.scPulleyRatioPct),
          scBypassPSI: Number(scope.customDraft.scBypassPSI),
          revLimiterRPM: Number(scope.customDraft.revLimiterRPM),
          revLimiterType: String(scope.customDraft.revLimiterType || 'rpmDrop'),
          throttleResponsePct: Number(scope.customDraft.throttleResponsePct),
          fuelEnrichmentPct: Number(scope.customDraft.fuelEnrichmentPct),
          afterfireLevel: Number(scope.customDraft.afterfireLevel || 0),
          gearBoostEnabled: !!scope.gearDraft.enabled,
          gearBoostPct: scope.gearDraft.values,
          thermalProtectionMode: scope.ecu.activeConfig.thermalProtectionMode || 'balanced'
        };
        runVlua(`if extensions.universalEcu then extensions.universalEcu.applyCustomMap(${jsToLua(payload)}, true) end`);
      };

      scope.toggleGearBoostEnabled = function () {
        scope.gearDraft.enabled = !scope.gearDraft.enabled;
        scope.applyGearDraft();
      };

      scope.applyGearPreset = function (mode) {
        scope.gearDraft.enabled = true;
        const n = scope.gearIndices.length;
        for (let i = 0; i < n; i++) {
          const g = scope.gearIndices[i];
          if (mode === 'flat') scope.gearDraft.values[g] = 100;
          else if (mode === 'wet') scope.gearDraft.values[g] = g === 1 ? 55 : (g === 2 ? 70 : (g === 3 ? 85 : 100));
          else if (mode === 'street') scope.gearDraft.values[g] = g === 1 ? 75 : (g === 2 ? 88 : (g === 3 ? 96 : 100));
          else if (mode === 'drag') scope.gearDraft.values[g] = g === 1 ? 85 : (g === 2 ? 95 : 105);
        }
        scope.applyGearDraft();
      };

      scope.applyGearDraft = function () {
        const cleanGears = {};
        for (const g of scope.gearIndices) {
          cleanGears[g] = Number(scope.gearDraft.values[g] || 100);
        }
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setGearBoost(${scope.gearDraft.enabled ? 'true' : 'false'}, ${jsToLua(cleanGears)}) end`);
      };

      scope.setProtMode = function (mode) {
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setThermalProtectionMode(${JSON.stringify(mode)}) end`);
      };

      scope.serviceEngine = function () {
        runVlua('if extensions.universalEcu then extensions.universalEcu.serviceEngine() end');
      };

      scope.resetBenchmarks = function () {
        runVlua('if extensions.universalEcu then extensions.universalEcu.resetBenchmarks() end');
      };

      scope.saveProfile = function () {
        runVlua('if extensions.universalEcu then extensions.universalEcu.saveProfileNow() end');
      };

      scope.resetFactory = function () {
        runVlua('if extensions.universalEcu then extensions.universalEcu.resetProfileToFactory() end');
      };

      scope.deleteSavedProfile = function (key) {
        runGeLua(`if extensions.universalEcuManager then extensions.universalEcuManager.deleteProfile(${JSON.stringify(key)}) end`);
      };

      scope.toggleLang = function () {
        scope.prefs.lang = scope.prefs.lang === 'en' ? 'tr' : 'en';
        runGeLua(`if extensions.universalEcuManager then extensions.universalEcuManager.setUiPrefs(${jsToLua(scope.prefs)}) end`);
      };

      scope.toggleUnits = function () {
        if (scope.prefs.unitPressure === 'psi') {
          scope.prefs.unitPressure = 'bar';
          scope.prefs.unitPower = 'kw';
        } else {
          scope.prefs.unitPressure = 'psi';
          scope.prefs.unitPower = 'hp';
        }
        runGeLua(`if extensions.universalEcuManager then extensions.universalEcuManager.setUiPrefs(${jsToLua(scope.prefs)}) end`);
        if (scope.ui.tab === 'dyno') $timeout(drawStaticDyno, 20);
      };

      // ==================== BEAMNG EVENT LISTENERS ====================
      scope.$on('UniversalEcuState', function (_, data) {
        scope.$evalAsync(function () {
          if (!data) return;
          scope.ecu = data;
          if (data.benchmarks) {
            scope.tel.benchmarks = data.benchmarks;
          }
          if (data.wear) {
            scope.tel.wearPercent = data.wear.wearPercent;
            scope.tel.healthPercent = data.wear.healthPercent;
          }
          syncDraftsFromState();
          if (scope.ui.tab === 'dyno') {
            $timeout(drawStaticDyno, 25);
          }
        });
      });

      scope.$on('UniversalEcuTelemetry', function (_, data) {
        scope.$evalAsync(function () {
          if (!data) return;
          Object.assign(scope.tel, data);
          if (scope.ui.tab === 'dyno') {
            drawLiveRpmCursor();
          }
        });
      });

      scope.$on('UniversalEcuPrefs', function (_, data) {
        scope.$evalAsync(function () {
          if (data && typeof data === 'object') {
            Object.assign(scope.prefs, data);
            if (scope.ui.tab === 'dyno') $timeout(drawStaticDyno, 25);
          }
        });
      });

      scope.$on('UniversalEcuProfiles', function (_, data) {
        scope.$evalAsync(function () {
          scope.savedProfiles = (data && Array.isArray(data.profiles)) ? data.profiles : [];
        });
      });

      scope.$on('VehicleFocusChanged', function () {
        $timeout(scope.refreshVehicle, 80);
      });

      scope.$on('VehicleChange', function () {
        $timeout(scope.refreshVehicle, 120);
      });

      scope.$on('app:resized', function () {
        if (scope.ui.tab === 'dyno') {
          $timeout(drawStaticDyno, 30);
        }
      });

      // Initial sync on mount
      $timeout(scope.refreshVehicle, 150);
    }
  };
}]);
