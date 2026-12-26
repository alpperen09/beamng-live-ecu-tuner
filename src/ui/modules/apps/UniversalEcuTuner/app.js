angular.module('beamng.apps')
.directive('universalEcuTuner', ['$timeout', function ($timeout) {

  const I18N = {
    en: {
      title: 'UNIVERSAL ECU',
      subtitle: 'AUTO-CALIBRATING POWERTRAIN TUNER v1.1',
      tabSystem: 'SYSTEM',
      tabStages: 'TUNING',
      tabCustom: 'MAP',
      tabGear: 'BOOST BY GEAR',
      tabFuel: 'FUEL',
      tabPro: 'EXHAUST',
      tabCold: 'COLD START',
      tabAls: 'ANTI-LAG',
      tabWear: 'WEAR',
      tabDyno: 'DYNO',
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
      stage1: 'STAGE 1',
      stage2: 'STAGE 2',
      stage3: 'STAGE 3',
      stageCustom: 'CUSTOM',
      autoCalTitle: 'AUTO-CALIBRATION PROFILE',
      mechLimit: 'Torque Rating',
      blockMat: 'Block Material',
      unlimited: 'Unrated',
      turboCap: 'Turbo Map Cap',
      headroom: 'Headroom',
      mechStress: 'Mechanical Load',
      saveProfile: 'Save Profile',
      editCustom: 'Edit in Map',
      factoryReset: 'Factory Reset',
      revLimiterLabel: 'Rev Limiter',
      exhaustValveLabel: 'Exhaust Valve',
      dynoStock: 'Stock',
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
      wearTitle: 'ENGINE HEALTH & SUBSYSTEM WEAR',
      wearAccum: 'Total Wear',
      stressNow: 'Instant Stress',
      knockRisk: 'Knock Risk',
      compRet: 'Compression',
      serviceBtn: 'Full Engine Rebuild (100%)',
      wearRateLabel: 'Wear Simulation Speed',
      wrate_off: 'OFF',
      wrate_realistic: 'REAL 1x',
      wrate_fast: 'FAST 5x',
      wrate_extreme: 'DEMO 20x',
      compRings: 'Piston Rings & Compression',
      compBearings: 'Rod & Crank Bearings',
      compIgnition: 'Spark Plugs & Injectors',
      compFi: 'Turbo / SC Seals & Bearings',
      oilSysTitle: 'OIL SYSTEM & OIL BURNING',
      oilLevel: 'Oil Level',
      oilQuality: 'Oil Life / Quality',
      oilBurnRate: 'Oil Burn Rate',
      oilViscosity: 'Engine Oil Grade',
      oilSmokeBadge: 'BLUE SMOKE / BURNING OIL',
      oilLowBadge: 'OIL STARVATION!',
      changeOilBtn: 'Oil & Filter Change',
      fuelQualTitle: 'POOR & SUB-NORMAL FUEL (DEGRADED)',
      stageFuelTitle: 'PERFORMANCE & RACE FUEL (CLEAN)',
      fuelActiveTitle: 'ACTIVE FUEL PROFILE',
      fuelPerfTitle: 'PERFORMANCE & RACE FUELS',
      fuelNormalTitle: 'NORMAL / STANDARD FUEL',
      fuelPoorTitle: 'POOR & DEGRADED FUELS',
      fuelPurityTitle: 'FUEL PURITY / CONTAMINATION',
      fuelPerfTag: 'PERFORMANCE',
      fuelNormalTag: 'NORMAL',
      fuelPoorTag: 'POOR FUEL',
      stageFuelOverridden: 'CANCELLED (POOR FUEL IN WEAR)',
      wearFuelInactive: 'OFF (STAGE FUEL ACTIVE)',
      clearPoorFuel: 'CLEAR / CLEAN',
      fuelPurityLabel: 'Fuel Contamination / Poor Purity',
      fuelLowOctLabel: 'Below-Normal Octane / Cetane',
      fqual_clean: 'CLEAN',
      fqual_aged: 'AGED / STALE',
      fqual_contaminated: 'DIRTY',
      fqual_water_mixed: 'WATER-MIXED',
      repairsTitle: 'MAINTENANCE, REPAIRS & CONDITION TEST',
      repairPlugsBtn: 'Plugs & Injectors',
      repairRingsBtn: 'Rings & Seals',
      simTestLabel: 'Test Real Engine Conditions:',
      simFresh: 'Brand New',
      simHighMile: '180k km Worn',
      simOilBurn: 'Oil Burner',
      simLowOil: 'Low Oil + Knock',
      simBadFuel: 'Bad Fuel + 87 RON',
      faultsNominal: 'ALL ENGINE SYSTEMS HEALTHY',
      fault_oil_burning: 'OIL BURNING (BLUE SMOKE)',
      fault_low_oil: 'CRITICAL LOW OIL',
      fault_oil_degraded: 'DEGRADED OIL SLUDGE',
      fault_ring_blowby: 'WORN PISTON RINGS',
      fault_bearing_knock: 'ROD BEARING KNOCK',
      fault_misfire_fouled: 'MISFIRE / FOULED PLUGS',
      fault_fuel_knock: 'LOW-OCTANE DETONATION',
      fault_bad_fuel: 'POOR FUEL QUALITY',
      fault_turbo_wear: 'TURBO / SC BOOST LEAK',
      wearAlertBanner: 'ENGINE DIAGNOSTIC WARNING',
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
      // v1.0 Features
      advRevTitle: 'ADVANCED REV LIMITER (SOUND & CUT)',
      revSoundBank: 'Exhaust Cut Sound Bank',
      revCutRate: 'Cut Frequency',
      revRpmBounce: 'RPM Bounce Window',
      revFlame: 'Flame Burst Intensity',
      revVol: 'Limiter Bang Volume',
      applyRev: 'APPLY REV LIMITER SOUND',
      rev_oem_soft: 'OEM SOFT',
      rev_oem_fuel: 'FUEL CUT',
      rev_fast_rally: 'FAST RALLY',
      rev_slow_chop: 'SLOW CHOP',
      rev_gunshot_flames: 'GUNSHOT',
      rev_popcorn_diesel: 'POPCORN',
      rev_bee_r_stutter: 'BEE*R STUTTER',
      rev_limiter_delete: 'LIMITER DELETE',
      revLimiterDeleteNote: 'Rev limiter removed — engine revs freely past redline (enable Indestructible Engine in TUNING to avoid over-rev blowup).',
      valveTitle: 'AFTERMARKET EXHAUST VALVE CONTROLLER',
      valveOpen: 'VALVE OPENING',
      valveTone: 'Exhaust Tone EQ',
      valveAutoRpm: 'Auto Open RPM',
      valveAutoThr: 'Auto Open Throttle',
      valveManualPct: 'Manual Valve Opening',
      applyValve: 'UPDATE EXHAUST VALVE',
      vmode_closed: 'CLOSED',
      vmode_comfort: 'COMFORT',
      vmode_auto: 'SMART AUTO',
      vmode_sport: 'SPORT',
      vmode_open: 'OPEN PIPE',
      vmode_manual: 'MANUAL',
      vtone_oem: 'OEM',
      vtone_deep: 'DEEP BASS',
      vtone_raspy: 'RASPY',
      vtone_straight: 'RAW PIPE',
      fuelTitle: 'RACE FUEL SELECTOR',
      fuelStoich: 'Stoich AFR',
      fuelCooling: 'Cooling',
      fuelBurn: 'Flow',
      fuelKnockResist: 'Knock Resist',
      coldTitle: 'REALISTIC COLD START',
      coldEnable: 'Enable Cold Start',
      coldOnSpawn: 'Start Cold on Spawn',
      coldGuard: 'Cold Rev/Boost Guard',
      coldBark: 'Cat Warm-Up Bark',
      coldClimate: 'Ambient Climate',
      coldTriggerStop: 'Cold Start (Stop & Cool)',
      coldCoolOnly: 'Cool Engine Now',
      coldTargetIdle: 'Target Idle',
      coldStatusTitle: 'LIVE COLD START STATUS',
      coldAmbientLabel: 'Ambient',
      coldFactorLabel: 'Cold Enrich',
      cphase_warm: 'WARM',
      cphase_off_cold: 'COLD SOAK',
      cphase_cranking: 'CRANKING',
      cphase_flare: 'STARTUP FLARE',
      cphase_cat_warmup: 'CAT WARM-UP',
      cphase_warming: 'WARMING UP',
      ind_na_petrol: 'NA PETROL',
      ind_turbo_petrol: 'TURBO PETROL',
      ind_diesel_turbo: 'TURBO DIESEL',
      ind_diesel_na: 'NA DIESEL',
      ind_supercharged: 'SUPERCHARGED',
      ind_twincharged: 'TWINCHARGED',
      alsTitle: 'ANTI-LAG SYSTEM (ALS)',
      alsNotDetectedTitle: 'Universal Anti-Lag (ALS) Mod Not Detected',
      alsNotDetectedDesc: 'Install and enable universal_antilag_als.zip to control Street/Sport/Rally Anti-Lag, 2-Step Launch Control, and Rolling ALS directly from this tab.',
      alsRecheck: 'RE-CHECK ALS MOD',
      alsControlsTitle: 'ANTI-LAG MODE & BOOST TARGET',
      alsOnBtn: 'ALS ON',
      alsOffBtn: 'ALS OFF',
      alsCycleBtn: 'CYCLE MODE',
      alsNoTurboNote: 'No turbocharger detected on this vehicle. Anti-Lag is disabled, but 2-Step Launch Control below is fully available.',
      alsModeStreet: 'STREET',
      alsModeSport: 'SPORT',
      alsModeRally: 'RALLY WRC',
      alsThermalLoad: 'ALS Thermal Load',
      alsCooldown: 'COOLDOWN',
      alsLaunchTitle: '2-STEP LAUNCH & ROLLING ALS',
      alsLaunchOn: '2-STEP ON',
      alsLaunchOff: '2-STEP OFF',
      alsLaunchRpm: '2-Step Launch RPM',
      alsRollingHint: 'HOLD [U] + THROTTLE > 20% FOR ROLLING ALS / MANUAL SPOOL',
      alsRollingLocked: 'ROLLING LOCK ACTIVE',
      alsTurboRpm: 'TURBO RPM',
      alsState_active: 'ANTI-LAG ACTIVE',
      alsState_launch: 'LAUNCH MODE',
      alsState_rolling: 'ANTI-LAG ACTIVE',
      alsState_manual: 'LAUNCH MODE',
      alsState_armed: 'ALS ARMED',
      alsState_standby: 'ALS STANDBY',
      alsState_cooldown: 'COOLDOWN',
      alsState_noturbo: 'NO TURBO',
      alsState_off: 'OFF',
      alsHdr_launch: 'LAUNCH MODE',
      alsHdr_active: 'ANTI-LAG ACTIVE',
      alsHdr_armed: 'ALS ARMED',
      alsHdr_standby: 'ALS STANDBY',
      alsHdr_cooldown: 'ALS COOLDOWN',
      alsHdr_launchArmed: 'LAUNCH ARMED',
      alsHdr_noturbo: 'NO TURBO',
      reason_coolant: 'COOLANT OVERHEAT',
      reason_oil: 'OIL OVERHEAT',
      reason_turbo: 'TURBO OVERHEAT',
      reason_cyl_wall: 'CYLINDER WALL HEAT',
      hideGaugesHint: 'Collapse menu tabs (-)',
      showGaugesHint: 'Expand menu tabs (+)',
      uiHotkeyLabel: 'Hide / Show ECU UI Hotkey',
      afterfireOff: 'OFF',
      afterfireMild: 'MILD',
      afterfireSport: 'SPORT',
      afterfireRace: 'RACE',
      durabilityTitle: 'ENGINE & CLUTCH PROTECTION',
      shieldActive: 'SHIELD ACTIVE',
      indestructibleEngine: 'Indestructible Engine',
      indestructibleEngineSub: 'No over-torque / over-rev blowup',
      indestructibleClutch: 'Indestructible Clutch',
      indestructibleClutchSub: 'No high-torque slip or burn',
      shieldedUnlimited: 'UNLIMITED (SHIELD)'
    },
    tr: {
      title: 'UNIVERSAL ECU',
      subtitle: 'OTOMATİK KALİBRELİ MOTOR TUNİNG v1.1',
      tabSystem: 'SİSTEM',
      tabStages: 'TUNING',
      tabCustom: 'MAP',
      tabGear: 'BOOST BY GEAR',
      tabFuel: 'YAKIT',
      tabPro: 'EGZOZ',
      tabCold: 'COLD START',
      tabAls: 'ANTI-LAG',
      tabWear: 'YIPRANMA',
      tabDyno: 'DYNO',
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
      stage1: 'STAGE 1',
      stage2: 'STAGE 2',
      stage3: 'STAGE 3',
      stageCustom: 'CUSTOM',
      autoCalTitle: 'OTOMATİK KALİBRASYON PROFİLİ',
      mechLimit: 'Mekanik Tork Limiti',
      blockMat: 'Blok Malzemesi',
      unlimited: 'Limitsiz',
      turboCap: 'Turbo Kapasitesi',
      headroom: 'Boşluk',
      mechStress: 'Mekanik Yük',
      saveProfile: 'Profili Kaydet',
      editCustom: 'Map\'te Düzenle',
      factoryReset: 'Fabrika Sıfırla',
      revLimiterLabel: 'Kesici Sesi',
      exhaustValveLabel: 'Egzoz Valfi',
      dynoStock: 'Stock',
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
      wearTitle: 'MOTOR SAĞLIĞI & PARÇA YIPRANMASI',
      wearAccum: 'Toplam Yıpranma',
      stressNow: 'Anlık Stres',
      knockRisk: 'Vuruntu Riski',
      compRet: 'Kompresyon',
      serviceBtn: 'Tam Motor Rektefiye (%100)',
      wearRateLabel: 'Yıpranma Hızı',
      wrate_off: 'KAPALI',
      wrate_realistic: 'GERÇEK 1x',
      wrate_fast: 'HIZLI 5x',
      wrate_extreme: 'DEMO 20x',
      compRings: 'Piston Segmanları & Kompresyon',
      compBearings: 'Krank & Biyel Yatakları',
      compIgnition: 'Bujiler & Enjektörler',
      compFi: 'Turbo / SC Keçe & Yatak',
      oilSysTitle: 'YAĞ SİSTEMİ & YAĞ YAKMA',
      oilLevel: 'Yağ Seviyesi',
      oilQuality: 'Yağ Kalitesi / Ömrü',
      oilBurnRate: 'Yağ Yakma Oranı',
      oilViscosity: 'Motor Yağı Viskozitesi',
      oilSmokeBadge: 'MAVİ DUMAN / YAĞ YAKIYOR',
      oilLowBadge: 'YAĞ EKSİK / YATAK RİSKİ!',
      changeOilBtn: 'Yağ & Filtre Değişimi',
      fuelQualTitle: 'NORMAL ALTI & KALİTESİZ YAKIT',
      stageFuelTitle: 'PERFORMANS & YARIŞ YAKITI (TEMİZ)',
      fuelActiveTitle: 'AKTİF YAKIT PROFİLİ',
      fuelPerfTitle: 'PERFORMANS & YARIŞ YAKITLARI',
      fuelNormalTitle: 'NORMAL / STANDART YAKIT',
      fuelPoorTitle: 'KÖTÜ & KALİTESİZ YAKITLAR',
      fuelPurityTitle: 'YAKIT TEMİZLİĞİ / KİRLENME',
      fuelPerfTag: 'PERFORMANS',
      fuelNormalTag: 'NORMAL',
      fuelPoorTag: 'KÖTÜ YAKIT',
      stageFuelOverridden: 'İPTAL (YIPRANMA YAKITI AKTİF)',
      wearFuelInactive: 'PASİF (STAGE YAKITI AKTİF)',
      clearPoorFuel: 'TEMİZLE',
      fuelPurityLabel: 'Yakıt Kirlenmesi / Bozulması',
      fuelLowOctLabel: 'Normalin Altındaki Oktan / Setan',
      fqual_clean: 'TEMİZ',
      fqual_aged: 'BAYAT',
      fqual_contaminated: 'KİRLİ / TORTULU',
      fqual_water_mixed: 'SULU YAKIT',
      repairsTitle: 'BAKIM, ONARIM & GERÇEK SORUN TESTİ',
      repairPlugsBtn: 'Buji & Enjektör',
      repairRingsBtn: 'Segman & Keçe',
      simTestLabel: 'Gerçek Arıza / Eskime Simülasyonu:',
      simFresh: 'Sıfır Motor',
      simHighMile: '180 Bin km',
      simOilBurn: 'Yağ Yakan',
      simLowOil: 'Yağsız + Vuruntu',
      simBadFuel: 'Kötü Yakıt + 87',
      faultsNominal: 'TÜM MOTOR SİSTEMLERİ SAĞLIKLI',
      fault_oil_burning: 'YAĞ YAKMA (MAVİ DUMAN)',
      fault_low_oil: 'KRİTİK DÜŞÜK YAĞ',
      fault_oil_degraded: 'BOZULMUŞ YAĞ',
      fault_ring_blowby: 'AŞINMIŞ SEGMANLAR',
      fault_bearing_knock: 'YATAK VURUNTUSU',
      fault_misfire_fouled: 'TEKLİYOR / KİRLİ BUJİ',
      fault_fuel_knock: 'DÜŞÜK OKTAN VURUNTUSU',
      fault_bad_fuel: 'KALİTESİZ YAKIT',
      fault_turbo_wear: 'TURBO / SC KAÇAK',
      wearAlertBanner: 'MOTOR YIPRANMA UYARISI',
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
      // v1.0 Özellikleri
      advRevTitle: 'GELİŞMİŞ DEVİR KESİCİ (KESİCİ SESİ)',
      revSoundBank: 'Kesici Ses Bankası',
      revCutRate: 'Kesme Frekansı',
      revRpmBounce: 'Devir Sekme Aralığı',
      revFlame: 'Alev Patlama Şiddeti',
      revVol: 'Kesici Patlama Sesi',
      applyRev: 'KESİCİ SESİNİ UYGULA',
      rev_oem_soft: 'YUMUŞAK OEM',
      rev_oem_fuel: 'STANDART',
      rev_fast_rally: 'HIZLI RALLİ',
      rev_slow_chop: 'TOK YAVAŞ',
      rev_gunshot_flames: 'PATLAMALI',
      rev_popcorn_diesel: 'POPCORN',
      rev_bee_r_stutter: 'BEE*R ÇİFT',
      rev_limiter_delete: 'LIMITER DELETE',
      revLimiterDeleteNote: 'Devir kesici iptal — motor redline üstüne serbestçe çıkar (patlamayı önlemek için TUNING sekmesinden Indestructible Engine açabilirsiniz).',
      valveTitle: 'AFTERMARKET EGZOZ VALFİ KONTROLCÜSÜ',
      valveOpen: 'VALF AÇIKLIĞI',
      valveTone: 'Egzoz Tonu EQ',
      valveAutoRpm: 'Otomatik Açılma Devri',
      valveAutoThr: 'Otomatik Açılma Gaz %',
      valveManualPct: 'Manuel Valf Açıklığı',
      applyValve: 'EGZOZ VALFİNİ GÜNCELLE',
      vmode_closed: 'KAPALI',
      vmode_comfort: 'KONFOR',
      vmode_auto: 'AKILLI OTO',
      vmode_sport: 'SPOR',
      vmode_open: 'DÜZ BORU',
      vmode_manual: 'MANUEL',
      vtone_oem: 'OEM',
      vtone_deep: 'TOK BAS',
      vtone_raspy: 'YIRTICI',
      vtone_straight: 'SAF DÜZ',
      fuelTitle: 'YARIŞ YAKITI SEÇİCİ',
      fuelStoich: 'Stoik AFR',
      fuelCooling: 'Soğutma',
      fuelBurn: 'Tüketim',
      fuelKnockResist: 'Vuruntu Direnci',
      coldTitle: 'GERÇEKÇİ SOĞUK ÇALIŞTIRMA (COLD START)',
      coldEnable: 'Cold Start Aktif',
      coldOnSpawn: 'Araç Soğuk Doğsun',
      coldGuard: 'Soğuk Devir/Boost Koruma',
      coldBark: 'Katalizör Isıtma Sesi',
      coldClimate: 'Ortam Havası',
      coldTriggerStop: 'Soğuk Başlat (Durdur & Soğut)',
      coldCoolOnly: 'Motoru Şimdi Soğut',
      coldTargetIdle: 'Hedef Rölanti',
      coldStatusTitle: 'CANLI COLD START DURUMU',
      coldAmbientLabel: 'Ortam Havası',
      coldFactorLabel: 'Soğuk Zengin.',
      cphase_warm: 'ISINDI',
      cphase_off_cold: 'SOĞUK BEKLEME',
      cphase_cranking: 'MARŞ',
      cphase_flare: 'İLK MARŞ YÜKSELMESİ',
      cphase_cat_warmup: 'KATALİZÖR ISITMA',
      cphase_warming: 'ISINIYOR',
      ind_na_petrol: 'ATMOSFERİK BENZİN',
      ind_turbo_petrol: 'TURBO BENZİN',
      ind_diesel_turbo: 'TURBO DİZEL',
      ind_diesel_na: 'ATMOSFERİK DİZEL',
      ind_supercharged: 'SÜPERŞARJLI',
      ind_twincharged: 'ÇİFT BESLEMELİ',
      alsTitle: 'ANTI-LAG SİSTEMİ (ALS)',
      alsNotDetectedTitle: 'Universal Anti-Lag (ALS) Modu Algılanmadı',
      alsNotDetectedDesc: 'Street/Sport/Rally Anti-Lag, 2-Step Launch Control ve Rolling ALS özelliklerini bu sekmeden yönetmek için universal_antilag_als.zip modunun aktif olması gerekir.',
      alsRecheck: 'ALS MODUNU KONTROL ET',
      alsControlsTitle: 'ANTI-LAG MODU & HEDEF BOOST',
      alsOnBtn: 'ALS AÇIK',
      alsOffBtn: 'ALS KAPALI',
      alsCycleBtn: 'MOD DEĞİŞTİR',
      alsNoTurboNote: 'Bu araçta turbo algılanmadı. Anti-Lag devre dışı, ancak aşağıdaki 2-Step Launch Control atmosferik/süperşarjlı motorlarda da çalışır.',
      alsModeStreet: 'STREET',
      alsModeSport: 'SPORT',
      alsModeRally: 'RALLY WRC',
      alsThermalLoad: 'ALS Termal Yük',
      alsCooldown: 'SOĞUMA',
      alsLaunchTitle: '2-STEP LAUNCH & ROLLING ALS',
      alsLaunchOn: '2-STEP AÇIK',
      alsLaunchOff: '2-STEP KAPALI',
      alsLaunchRpm: '2-Step Kalkış Devri',
      alsRollingHint: 'ROLLING ALS / ANLIK SPOOL İÇİN [U] BASILI TUT + GAZ > %20',
      alsRollingLocked: 'ROLLING KİLİT AKTİF',
      alsTurboRpm: 'TURBO RPM',
      alsState_active: 'ANTI-LAG AKTİF',
      alsState_launch: 'LAUNCH MODU',
      alsState_rolling: 'ANTI-LAG AKTİF',
      alsState_manual: 'LAUNCH MODU',
      alsState_armed: 'HAZIR (ARMED)',
      alsState_standby: 'BEKLEMEDE',
      alsState_cooldown: 'SOĞUYOR',
      alsState_noturbo: 'TURBO YOK',
      alsState_off: 'KAPALI',
      alsHdr_launch: 'LAUNCH MODU',
      alsHdr_active: 'ANTI-LAG AKTİF',
      alsHdr_armed: 'ALS HAZIR',
      alsHdr_standby: 'ALS BEKLEME',
      alsHdr_cooldown: 'ALS SOĞUMA',
      alsHdr_launchArmed: 'LAUNCH HAZIR',
      alsHdr_noturbo: 'TURBO YOK',
      reason_coolant: 'HARARET (SU)',
      reason_oil: 'YAĞ AŞIRI SICAK',
      reason_turbo: 'TURBO AŞIRI SICAK',
      reason_cyl_wall: 'SİLİNDİR ISI LİMİTİ',
      hideGaugesHint: 'Alt menüyü kapat (-)',
      showGaugesHint: 'Alt menüyü aç (+)',
      uiHotkeyLabel: 'Arayüzü Gizle / Göster Kısayolu',
      afterfireOff: 'KAPALI',
      afterfireMild: 'HAFİF',
      afterfireSport: 'SPOR',
      afterfireRace: 'YARIŞ',
      durabilityTitle: 'MOTOR & DEBRİYAJ KORUMASI',
      shieldActive: 'KORUMA AKTİF',
      indestructibleEngine: 'Indestructible Engine',
      indestructibleEngineSub: 'Yüksek torkta patlamayı engeller',
      indestructibleClutch: 'Indestructible Clutch',
      indestructibleClutchSub: 'Yüksek torkta sıyırmayı engeller',
      shieldedUnlimited: 'LİMİTSİZ (KORUMALI)'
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
<div class="uecu-root" ng-class="{'uecu-compact': ui.compact, 'uecu-hidden': ui.hidden}" ng-mousedown="$event.stopPropagation()">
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
    .uecu-root.uecu-hidden {
      display: none !important;
      pointer-events: none !important;
    }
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
    .uecu-brand { display: flex; flex-direction: column; min-width: 0; flex: 1; overflow: hidden; }
    .uecu-title-row { display: flex; align-items: center; gap: 4px; flex-wrap: nowrap; overflow: hidden; }
    .uecu-title { font-weight: 800; font-size: 12.5px; letter-spacing: 0.7px; color: #ffffff; white-space: nowrap; flex-shrink: 0; }
    .uecu-badge {
      font-size: 8.5px; font-weight: 700; letter-spacing: 0.3px;
      padding: 2px 4.5px; border-radius: 4px;
      background: rgba(255, 106, 0, 0.18); color: #ff8c3a; border: 1px solid rgba(255, 106, 0, 0.4);
      white-space: nowrap; flex-shrink: 0;
    }
    .uecu-badge.cyan { background: rgba(0, 210, 255, 0.14); color: #38e2ff; border-color: rgba(0, 210, 255, 0.35); }
    .uecu-badge.blue { background: rgba(59, 130, 246, 0.22); color: #60a5fa; border-color: rgba(59, 130, 246, 0.52); }
    .uecu-badge.green { background: rgba(34, 197, 94, 0.15); color: #4ade80; border-color: rgba(34, 197, 94, 0.35); }
    .uecu-badge.red { background: rgba(239, 68, 68, 0.22); color: #f87171; border-color: rgba(239, 68, 68, 0.5); }
    .uecu-badge.amber { background: rgba(245, 158, 11, 0.2); color: #fbbf24; border-color: rgba(245, 158, 11, 0.45); }
    .uecu-badge.purple { background: rgba(168, 85, 247, 0.2); color: #d8b4fe; border-color: rgba(168, 85, 247, 0.45); }
    .uecu-badge.ice { background: rgba(56, 189, 248, 0.2); color: #7dd3fc; border-color: rgba(56, 189, 248, 0.45); }

    .uecu-sub { font-size: 10px; color: #8c9bb3; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; margin-top: 1px; }

    .uecu-hdr-actions { display: flex; align-items: center; gap: 4px; flex-shrink: 0; }
    .uecu-pill-btn {
      background: rgba(255, 255, 255, 0.06);
      border: 1px solid rgba(255, 255, 255, 0.12);
      color: #c8d4e6;
      border-radius: 5px;
      padding: 3px 6px;
      font-size: 10px;
      font-weight: 700;
      cursor: pointer;
      transition: all 0.12s ease;
    }
    .uecu-pill-btn:hover { background: rgba(255, 106, 0, 0.22); border-color: #ff6a00; color: #fff; }
    .uecu-pill-btn.active { background: #ff6a00; border-color: #ff6a00; color: #0b0e14; }
    .uecu-pill-btn.active-cyan { background: #0ea5e9; border-color: #38e2ff; color: #061018; }
    .uecu-pill-btn.active-green { background: #16a34a; border-color: #4ade80; color: #052e16; font-weight: 800; }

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
    .uecu-alert.cold { background: rgba(14, 165, 233, 0.22); color: #7dd3fc; border-bottom: 1px solid rgba(56, 189, 248, 0.45); }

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
    .uecu-g-label { font-size: 9px; font-weight: 700; color: #7f8fa8; letter-spacing: 0.45px; display: flex; justify-content: space-between; align-items: center; gap: 3px; white-space: nowrap; }
    .uecu-g-val { font-family: 'Roboto Mono', monospace; font-size: 16px; font-weight: 700; color: #fff; line-height: 1.1; }
    .uecu-g-unit { font-size: 9px; font-weight: 600; color: #8c9bb3; margin-left: 2px; }
    .uecu-bar { width: 100%; height: 4px; background: rgba(255, 255, 255, 0.09); border-radius: 2px; overflow: hidden; margin-top: 2px; }
    .uecu-bar-fill { height: 100%; border-radius: 2px; transition: width 0.08s linear; }
    .uecu-fill-hp { background: linear-gradient(90deg, #ff6a00, #ffae00); }
    .uecu-fill-tq { background: linear-gradient(90deg, #0ea5e9, #38e2ff); }
    .uecu-fill-boost { background: linear-gradient(90deg, #10b981, #4ade80); }
    .uecu-fill-temp { background: linear-gradient(90deg, #22c55e, #f59e0b); }
    .uecu-fill-temp.hot { background: linear-gradient(90deg, #f59e0b, #ef4444); }
    .uecu-fill-temp.cold { background: linear-gradient(90deg, #0284c7, #38bdf8); }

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

    /* Navigation Tabs (10 Tabs - 2 clean rows of 5) */
    .uecu-tabs {
      display: grid;
      grid-template-columns: repeat(5, 1fr);
      gap: 4px;
      padding: 6px 8px;
      background: rgba(255, 255, 255, 0.02);
      border-bottom: 1px solid rgba(255, 255, 255, 0.08);
      flex-shrink: 0;
    }
    .uecu-tab {
      background: rgba(255, 255, 255, 0.04);
      border: 1px solid rgba(255, 255, 255, 0.08);
      color: #93a3bc;
      border-radius: 6px;
      padding: 5px 2px;
      font-size: 9px;
      font-weight: 800;
      letter-spacing: 0.2px;
      text-align: center;
      cursor: pointer;
      transition: all 0.14s ease;
      white-space: nowrap;
      overflow: hidden;
      text-overflow: ellipsis;
    }
    .uecu-tab.warn-dot { border-color: rgba(239, 68, 68, 0.55); color: #fca5a5; }
    .uecu-tab.als-live { border-color: rgba(255, 87, 34, 0.65); color: #ffab76; }
    .uecu-tab.ice-dot { border-color: rgba(56, 189, 248, 0.6); color: #7dd3fc; }
    .uecu-tab.fuel-perf-dot { border-color: rgba(59, 130, 246, 0.55); color: #93c5fd; }
    .uecu-tab.fuel-normal-dot { border-color: rgba(34, 197, 94, 0.45); color: #86efac; }
    .uecu-tab.fuel-poor-dot { border-color: rgba(239, 68, 68, 0.6); color: #fca5a5; }
    .uecu-als-bar-wrap {
      position: relative;
      height: 11px;
      background: rgba(255, 255, 255, 0.10);
      border-radius: 5px;
      overflow: hidden;
    }
    .uecu-als-bar-fill {
      height: 100%;
      border-radius: 5px;
      transition: width 0.06s linear;
    }
    .uecu-als-target-mark {
      position: absolute;
      top: 0;
      bottom: 0;
      width: 2px;
      background: #ffffff;
      box-shadow: 0 0 5px #ffffff;
    }
    .uecu-als-dot {
      display: inline-block;
      width: 8px;
      height: 8px;
      border-radius: 50%;
      flex-shrink: 0;
    }
    .uecu-fault-wrap { display: flex; flex-wrap: wrap; gap: 4px; }
    .uecu-comp-row { display: flex; flex-direction: column; gap: 3px; }
    .uecu-comp-top { display: flex; justify-content: space-between; font-size: 10px; color: #cbd5e1; }
    .uecu-comp-top strong { font-family: 'Roboto Mono', monospace; }
    .uecu-tab:hover { color: #fff; background: rgba(255, 255, 255, 0.08); }
    .uecu-tab.active {
      background: rgba(255, 106, 0, 0.2);
      border-color: #ff6a00;
      color: #ff9447;
      box-shadow: inset 0 0 10px rgba(255, 106, 0, 0.18);
    }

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

    .uecu-stage-grid { display: grid; grid-template-columns: repeat(5, 1fr); gap: 5px; }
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
      letter-spacing: 0.6px;
      color: #93a6c2;
      gap: 6px;
    }

    .uecu-delta-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 6px; }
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

    .uecu-kv-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 5px 10px; font-size: 11px; }
    .uecu-kv { display: flex; justify-content: space-between; align-items: center; border-bottom: 1px dashed rgba(255,255,255,0.06); padding-bottom: 3px; }
    .uecu-kv span { color: #8d9eb8; }
    .uecu-kv strong { font-family: 'Roboto Mono', monospace; color: #f1f5f9; }

    .uecu-btn-row { display: flex; gap: 5px; flex-wrap: wrap; }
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
    .uecu-btn.ice-btn { background: rgba(14, 165, 233, 0.22); border-color: rgba(56, 189, 248, 0.5); color: #bae6fd; font-weight: 800; }
    .uecu-btn.ice-btn:hover { background: rgba(14, 165, 233, 0.36); }
    .uecu-btn.danger { background: rgba(239, 68, 68, 0.18); border-color: rgba(239, 68, 68, 0.45); color: #fca5a5; }
    .uecu-btn.danger:hover { background: rgba(239, 68, 68, 0.32); }

    /* Chip grids for v1.0 Pro controls */
    .uecu-chip-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 4px; }
    .uecu-chip-grid-3 { display: grid; grid-template-columns: repeat(3, 1fr); gap: 5px; }
    .uecu-chip {
      background: rgba(255, 255, 255, 0.045);
      border: 1px solid rgba(255, 255, 255, 0.1);
      color: #b7c4d8;
      border-radius: 5px;
      padding: 5px 4px;
      font-size: 9.5px;
      font-weight: 700;
      text-align: center;
      cursor: pointer;
      transition: all 0.12s ease;
    }
    .uecu-chip:hover { background: rgba(255, 255, 255, 0.1); color: #fff; }
    .uecu-chip.active {
      background: rgba(255, 106, 0, 0.24);
      border-color: #ff6a00;
      color: #ffb37a;
    }
    .uecu-chip.active-cyan {
      background: rgba(14, 165, 233, 0.24);
      border-color: #38bdf8;
      color: #bae6fd;
    }
    .uecu-chip.chip-green {
      border-color: rgba(34, 197, 94, 0.30);
      color: #86efac;
    }
    .uecu-chip.chip-green:hover {
      border-color: rgba(74, 222, 128, 0.65);
      background: rgba(34, 197, 94, 0.16);
      color: #dcfce7;
    }
    .uecu-chip.chip-green.active {
      background: rgba(34, 197, 94, 0.26);
      border-color: #22c55e;
      color: #dcfce7;
      box-shadow: 0 0 8px rgba(34, 197, 94, 0.28);
    }
    .uecu-chip.chip-red {
      border-color: rgba(239, 68, 68, 0.30);
      color: #fca5a5;
    }
    .uecu-chip.chip-red:hover {
      border-color: rgba(248, 113, 113, 0.65);
      background: rgba(239, 68, 68, 0.16);
      color: #fee2e2;
    }
    .uecu-chip.chip-red.active {
      background: rgba(239, 68, 68, 0.28);
      border-color: #ef4444;
      color: #fee2e2;
      box-shadow: 0 0 8px rgba(239, 68, 68, 0.30);
    }

    /* Fuel selector cards (Blue = Performance, Green = Normal, Red = Poor) */
    .uecu-fuel-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 5px; }
    .uecu-fuel-grid-2 { display: grid; grid-template-columns: repeat(2, 1fr); gap: 5px; }
    .uecu-fuel-grid-1 { display: grid; grid-template-columns: 1fr; gap: 5px; }
    .uecu-panel.fuel-panel-perf {
      border-color: rgba(59, 130, 246, 0.34);
      background: rgba(30, 58, 138, 0.12);
    }
    .uecu-panel.fuel-panel-normal {
      border-color: rgba(34, 197, 94, 0.34);
      background: rgba(20, 83, 45, 0.12);
    }
    .uecu-panel.fuel-panel-poor {
      border-color: rgba(239, 68, 68, 0.36);
      background: rgba(127, 29, 29, 0.12);
    }
    .uecu-fuel-card {
      background: rgba(0, 0, 0, 0.3);
      border: 1px solid rgba(255, 255, 255, 0.09);
      border-radius: 6px;
      padding: 6px 7px;
      cursor: pointer;
      transition: all 0.13s ease;
      display: flex;
      flex-direction: column;
      gap: 2px;
    }
    .uecu-fuel-card:hover { border-color: rgba(255, 255, 255, 0.28); background: rgba(255, 255, 255, 0.06); }
    .uecu-fuel-card.fuel-perf {
      border-color: rgba(59, 130, 246, 0.30);
      background: rgba(15, 29, 58, 0.50);
    }
    .uecu-fuel-card.fuel-perf:hover {
      border-color: rgba(96, 165, 250, 0.70);
      background: rgba(30, 64, 175, 0.28);
    }
    .uecu-fuel-card.fuel-perf.active {
      border-color: #3b82f6;
      background: rgba(59, 130, 246, 0.26);
      box-shadow: 0 0 12px rgba(59, 130, 246, 0.36), inset 0 0 0 1px rgba(147, 197, 253, 0.35);
    }
    .uecu-fuel-card.fuel-perf .uecu-fuel-rating { color: #60a5fa; }
    .uecu-fuel-card.fuel-normal {
      border-color: rgba(34, 197, 94, 0.30);
      background: rgba(13, 42, 26, 0.50);
    }
    .uecu-fuel-card.fuel-normal:hover {
      border-color: rgba(74, 222, 128, 0.70);
      background: rgba(22, 101, 52, 0.28);
    }
    .uecu-fuel-card.fuel-normal.active {
      border-color: #22c55e;
      background: rgba(34, 197, 94, 0.24);
      box-shadow: 0 0 12px rgba(34, 197, 94, 0.32), inset 0 0 0 1px rgba(134, 239, 172, 0.35);
    }
    .uecu-fuel-card.fuel-normal .uecu-fuel-rating { color: #4ade80; }
    .uecu-fuel-card.fuel-poor {
      border-color: rgba(239, 68, 68, 0.32);
      background: rgba(54, 16, 18, 0.50);
    }
    .uecu-fuel-card.fuel-poor:hover {
      border-color: rgba(248, 113, 113, 0.70);
      background: rgba(153, 27, 27, 0.28);
    }
    .uecu-fuel-card.fuel-poor.active {
      border-color: #ef4444;
      background: rgba(239, 68, 68, 0.26);
      box-shadow: 0 0 12px rgba(239, 68, 68, 0.34), inset 0 0 0 1px rgba(252, 165, 165, 0.35);
    }
    .uecu-fuel-card.fuel-poor .uecu-fuel-rating { color: #f87171; }
    .uecu-fuel-name { font-size: 10.5px; font-weight: 800; color: #fff; }
    .uecu-fuel-rating { font-family: 'Roboto Mono', monospace; font-size: 9px; color: #60a5fa; font-weight: 700; }
    .uecu-fuel-stats { font-family: 'Roboto Mono', monospace; font-size: 8.5px; color: #94a3b8; display: flex; justify-content: space-between; margin-top: 2px; }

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
    .uecu-dyno-wrap canvas { position: absolute; top: 0; left: 0; width: 100%; height: 100%; }
    .uecu-legend { display: flex; gap: 10px; font-size: 10px; color: #9fb0c9; flex-wrap: wrap; }
    .uecu-leg-dot { display: inline-block; width: 10px; height: 3px; vertical-align: middle; margin-right: 4px; border-radius: 2px; }

    .uecu-table { width: 100%; border-collapse: collapse; font-size: 11px; }
    .uecu-table th { text-align: left; font-size: 9px; color: #7e90aa; font-weight: 700; padding: 4px 5px; border-bottom: 1px solid rgba(255,255,255,0.09); }
    .uecu-table td { padding: 4px 5px; border-bottom: 1px solid rgba(255,255,255,0.05); font-family: 'Roboto Mono', monospace; }
    .uecu-table td:first-child { font-family: 'Overpass', sans-serif; color: #cbd5e1; font-weight: 600; }

    .uecu-slider-row { display: flex; flex-direction: column; gap: 3px; }
    .uecu-slider-top { display: flex; justify-content: space-between; font-size: 10.5px; }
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
    .uecu-gear-row.current { border-color: rgba(0, 210, 255, 0.55); background: rgba(0, 210, 255, 0.08); }
    .uecu-gear-tag { font-family: 'Roboto Mono', monospace; font-weight: 800; font-size: 11px; color: #fff; }
    .uecu-gear-val { font-family: 'Roboto Mono', monospace; font-size: 10px; text-align: right; color: #4ade80; }

    .uecu-sensor-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 6px; }
    .uecu-sensor { background: rgba(0, 0, 0, 0.28); border: 1px solid rgba(255, 255, 255, 0.07); border-radius: 6px; padding: 5px 7px; }
    .uecu-sensor-k { font-size: 9px; color: #7e90aa; font-weight: 700; }
    .uecu-sensor-v { font-family: 'Roboto Mono', monospace; font-size: 13px; font-weight: 700; color: #fff; margin-top: 1px; }

    .uecu-profile-item {
      display: flex; align-items: center; justify-content: space-between;
      padding: 5px 7px; background: rgba(0,0,0,0.28);
      border: 1px solid rgba(255,255,255,0.07); border-radius: 6px; gap: 6px;
    }
    .uecu-profile-item.mine { border-color: rgba(255, 106, 0, 0.5); }

    .uecu-toggle-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 5px; }
    .uecu-toggle-row {
      display: flex; justify-content: space-between; align-items: center;
      background: rgba(0,0,0,0.24); border: 1px solid rgba(255,255,255,0.07);
      border-radius: 5px; padding: 4px 6px; font-size: 10px; color: #cbd5e1;
    }

    .uecu-empty {
      flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center;
      text-align: center; padding: 20px; color: #8f9fb8; gap: 8px;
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
        <span class="uecu-badge" style="cursor:pointer;"
              ng-if="ecu.supported && ecu.raceFuel"
              ng-class="fuelBadgeClass()"
              ng-click="setTab('fuel')">{{ ecu.raceFuel.profile.rating }}</span>
        <span class="uecu-badge red" style="cursor:pointer;"
              ng-if="ecu.supported && als.connected && (als.data.isEnabled || als.data.launchEnabled || als.data.manualHold)"
              ng-click="setTab('als')">{{ alsHeaderBadgeText() }}</span>
      </div>
      <div class="uecu-sub" ng-if="ecu.supported">
        {{ ecu.vehicleInfo.model | uppercase }} &bull; {{ ecu.vehicleInfo.uiName }} &bull; VALVE {{ tel.valveOpenPct }}%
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
      <button class="uecu-pill-btn"
              ng-click="toggleCompactMenu()"
              title="{{ ui.compact ? tr('showGaugesHint') : tr('hideGaugesHint') }}">{{ ui.compact ? '+' : '-' }}</button>
    </div>
  </div>

  <!-- THERMAL PROTECTION ALERT BANNER -->
  <div class="uecu-alert"
       style="cursor:pointer;"
       ng-if="ecu.supported && (tel.protectionStatus === 'warning' || tel.protectionStatus === 'limp')"
       ng-class="tel.protectionStatus"
       ng-click="setTab('stages')">
    <span>&#9888; {{ tel.protectionStatus === 'limp' ? tr('protLimp') : tr('protWarning') }}: {{ tr('reason_' + (tel.protectionReason || 'coolant')) }}</span>
    <span>-{{ tel.boostDeratePct }}% BOOST</span>
  </div>

  <!-- COLD START ACTIVE BANNER -->
  <div class="uecu-alert cold"
       style="cursor:pointer;"
       ng-if="ecu.supported && tel.coldPhase && tel.coldPhase !== 'warm' && tel.protectionStatus === 'normal'"
       ng-click="setTab('cold')">
    <span>&#10052; {{ tr('cphase_' + tel.coldPhase) }} ({{ tel.oilTemp | number:0 }}&deg;C OIL)</span>
    <span>IDLE {{ tel.coldTargetIdleRPM }} RPM</span>
  </div>

  <!-- ACTIVE ENGINE WEAR / FAULT BANNER (click jumps to Wear tab) -->
  <div class="uecu-alert warning"
       style="cursor:pointer;"
       ng-if="ecu.supported && tel.activeFaults && tel.activeFaults.length > 0 && tel.protectionStatus === 'normal' && (!tel.coldPhase || tel.coldPhase === 'warm')"
       ng-click="setTab('wear')">
    <span>&#9888; {{ tr('wearAlertBanner') }}: {{ tr('fault_' + tel.activeFaults[0]) }}</span>
    <span>{{ tel.activeFaults.length > 1 ? ('+' + (tel.activeFaults.length - 1)) : (tel.healthPercent | number:0) + '%' }}</span>
  </div>

  <!-- LIVE TELEMETRY STRIP (always stays visible in compact mode) -->
  <div class="uecu-gauges" ng-if="ecu.supported">
    <div class="uecu-gauge-card">
      <div class="uecu-g-label"><span>{{ tr('power') }}</span><span>{{ formatPower(ecu.comparison.current.maxPowerHP) }} {{ prefs.unitPower === 'kw' ? 'kW' : 'HP' }}</span></div>
      <div class="uecu-g-val">{{ formatPower(tel.hp) }}<span class="uecu-g-unit">{{ prefs.unitPower === 'kw' ? 'kW' : 'HP' }}</span></div>
      <div class="uecu-bar"><div class="uecu-bar-fill uecu-fill-hp" ng-style="{width: clampPct(tel.hp / (ecu.comparison.current.maxPowerHP || 1) * 100) + '%'}"></div></div>
    </div>
    <div class="uecu-gauge-card">
      <div class="uecu-g-label"><span>{{ tr('torque') }}</span><span>{{ ecu.comparison.current.maxTorqueNm | number:0 }} Nm</span></div>
      <div class="uecu-g-val">{{ tel.torqueNm | number:0 }}<span class="uecu-g-unit">Nm</span></div>
      <div class="uecu-bar"><div class="uecu-bar-fill uecu-fill-tq" ng-style="{width: clampPct(tel.torqueNm / (ecu.comparison.current.maxTorqueNm || 1) * 100) + '%'}"></div></div>
    </div>
    <div class="uecu-gauge-card" ng-if="ecu.vehicleInfo.hasTurbo || ecu.vehicleInfo.hasSupercharger">
      <div class="uecu-g-label"><span>{{ tr('boost') }}</span><span>{{ formatBoost(ecu.comparison.current.boostPSI) }} {{ prefs.unitPressure === 'bar' ? 'BAR' : 'PSI' }}</span></div>
      <div class="uecu-g-val">{{ formatBoost(tel.boostPSI) }}<span class="uecu-g-unit">{{ prefs.unitPressure === 'bar' ? 'BAR' : 'PSI' }}</span></div>
      <div class="uecu-bar"><div class="uecu-bar-fill uecu-fill-boost" ng-style="{width: clampPct((tel.boostPSI / (ecu.comparison.current.boostPSI || 15)) * 100) + '%'}"></div></div>
    </div>
    <div class="uecu-gauge-card" ng-if="!ecu.vehicleInfo.hasTurbo && !ecu.vehicleInfo.hasSupercharger">
      <div class="uecu-g-label"><span>{{ tr('load') }}</span><span>NA</span></div>
      <div class="uecu-g-val">{{ tel.engineLoadPct }}<span class="uecu-g-unit">%</span></div>
      <div class="uecu-bar"><div class="uecu-bar-fill uecu-fill-boost" ng-style="{width: clampPct(tel.engineLoadPct) + '%'}"></div></div>
    </div>
    <div class="uecu-gauge-card">
      <div class="uecu-g-label"><span>{{ tr('oil') }}</span><span>{{ tr('coolant') }} {{ tel.coolantTemp | number:0 }}&deg;</span></div>
      <div class="uecu-g-val">{{ tel.oilTemp | number:0 }}<span class="uecu-g-unit">&deg;C</span></div>
      <div class="uecu-bar"><div class="uecu-bar-fill uecu-fill-temp" ng-class="{'hot': tel.oilTemp >= 125 || tel.coolantTemp >= 106, 'cold': tel.oilTemp < 55}" ng-style="{width: clampPct((tel.oilTemp - 10) / 135 * 100) + '%'}"></div></div>
    </div>
  </div>

  <!-- COMPACT SUB-TELEMETRY BAR -->
  <div class="uecu-substrip" ng-if="ecu.supported">
    <span>RPM <strong ng-style="tel.revCutting ? {'color':'#ef4444'} : {}">{{ tel.rpm }}</strong>/{{ tel.maxRPM || ecu.comparison.current.maxRPM }}</span>
    <span>G <strong>{{ tel.gearName }}</strong></span>
    <span>{{ tr('fuel') }} <strong>{{ tel.fuelRateLph | number:1 }}</strong> L/h</span>
    <span>AFR <strong>{{ tel.estimatedAfr | number:1 }}</strong></span>
    <span style="cursor:pointer;" ng-click="setTab('wear')">{{ tr('health') }} <strong ng-class="{'pos': tel.healthPercent >= 75, 'neg': tel.healthPercent < 40}">{{ tel.healthPercent | number:0 }}%</strong></span>
  </div>

  <!-- UNSUPPORTED VEHICLE STATE -->
  <div class="uecu-empty" ng-if="!ecu.supported && !ui.compact">
    <strong>{{ tr('noIceTitle') }}</strong>
    <div>{{ tr('noIceDesc') }}</div>
    <button class="uecu-pill-btn" ng-click="refreshVehicle()">RE-SCAN POWERTRAIN</button>
  </div>

  <!-- 10 NAVIGATION TABS (5x2 CUSTOM ORDER) -->
  <div class="uecu-tabs" ng-if="ecu.supported && !ui.compact">
    <div class="uecu-tab" ng-class="{active: ui.tab === 'stages'}" ng-click="setTab('stages')">{{ tr('tabStages') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'pro'}" ng-click="setTab('pro')">{{ tr('tabPro') }}</div>
    <div class="uecu-tab" ng-class="{'active': ui.tab === 'fuel', 'fuel-perf-dot': ui.tab !== 'fuel' && fuelCategory() === 'perf', 'fuel-normal-dot': ui.tab !== 'fuel' && fuelCategory() === 'normal', 'fuel-poor-dot': ui.tab !== 'fuel' && fuelCategory() === 'poor'}" ng-click="setTab('fuel')">{{ tr('tabFuel') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'custom'}" ng-click="setTab('custom')">{{ tr('tabCustom') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'als', 'als-live': als.connected && (als.data.isEnabled || als.data.launchEnabled || als.data.manualHold)}" ng-click="setTab('als')">{{ tr('tabAls') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'system'}" ng-click="setTab('system')">{{ tr('tabSystem') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'cold', 'ice-dot': ui.tab !== 'cold' && tel.coldPhase && tel.coldPhase !== 'warm'}" ng-click="setTab('cold')">{{ tr('tabCold') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'wear', 'warn-dot': tel.activeFaults && tel.activeFaults.length > 0}" ng-click="setTab('wear')">{{ tr('tabWear') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'gear'}" ng-click="setTab('gear')">{{ tr('tabGear') }}</div>
    <div class="uecu-tab" ng-class="{active: ui.tab === 'dyno'}" ng-click="setTab('dyno')">{{ tr('tabDyno') }}</div>
  </div>

  <!-- BODY CONTENT (toggled by +/-) -->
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

      <!-- ENGINE & CLUTCH PROTECTION (INDESTRUCTIBLE ENGINE & INDESTRUCTIBLE CLUTCH) -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('durabilityTitle') }}</span>
          <span class="uecu-badge green" ng-if="ecu.durability && (ecu.durability.indestructibleEngine || ecu.durability.indestructibleClutch)">
            {{ tr('shieldActive') }}
          </span>
        </div>
        <div class="uecu-toggle-grid">
          <div class="uecu-toggle-row" ng-style="ecu.durability.indestructibleEngine ? {'border-color':'rgba(34,197,94,0.55)','background':'rgba(20,83,45,0.22)'} : {}">
            <div style="display:flex; flex-direction:column; gap:1px; min-width:0; padding-right:4px;">
              <span style="font-weight:800; color:#eef4ff;">{{ tr('indestructibleEngine') }}</span>
              <span style="font-size:8.5px; color:#8d9eb8;">{{ tr('indestructibleEngineSub') }}</span>
            </div>
            <button class="uecu-pill-btn"
                    ng-class="{'active-green': ecu.durability.indestructibleEngine}"
                    ng-click="toggleIndestructibleEngine()">
              {{ ecu.durability.indestructibleEngine ? 'ON' : 'OFF' }}
            </button>
          </div>
          <div class="uecu-toggle-row" ng-style="ecu.durability.indestructibleClutch ? {'border-color':'rgba(34,197,94,0.55)','background':'rgba(20,83,45,0.22)'} : {}">
            <div style="display:flex; flex-direction:column; gap:1px; min-width:0; padding-right:4px;">
              <span style="font-weight:800; color:#eef4ff;">{{ tr('indestructibleClutch') }}</span>
              <span style="font-size:8.5px; color:#8d9eb8;">{{ tr('indestructibleClutchSub') }}</span>
            </div>
            <button class="uecu-pill-btn"
                    ng-class="{'active-green': ecu.durability.indestructibleClutch}"
                    ng-click="toggleIndestructibleClutch()">
              {{ ecu.durability.indestructibleClutch ? 'ON' : 'OFF' }}
            </button>
          </div>
        </div>
      </div>

      <!-- THERMAL PROTECTION (UNDER ENGINE & CLUTCH PROTECTION) -->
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
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('extraHeat') }}</div><div class="uecu-sensor-v">{{ formatHeatKw(tel.extraHeatWatts) }} kW</div></div>
        </div>
      </div>

      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('autoCalTitle') }}</span>
          <span class="uecu-badge green" ng-if="ecu.durability && ecu.durability.indestructibleEngine">
            {{ tr('shieldActive') }}
          </span>
          <span class="uecu-badge" ng-if="!(ecu.durability && ecu.durability.indestructibleEngine)" ng-class="stressBadgeClass(ecu.comparison.delta.mechLoadPct)">
            {{ tr('mechStress') }}: {{ ecu.comparison.delta.mechLoadPct | number:0 }}%
          </span>
        </div>
        <div class="uecu-kv-grid">
          <div class="uecu-kv">
            <span>{{ tr('mechLimit') }}</span>
            <strong ng-if="ecu.durability && ecu.durability.indestructibleEngine" class="pos">{{ tr('shieldedUnlimited') }}</strong>
            <strong ng-if="!(ecu.durability && ecu.durability.indestructibleEngine)">{{ ecu.vehicleInfo.hasTorqueRating ? (ecu.vehicleInfo.maxTorqueRating + ' Nm') : tr('unlimited') }}</strong>
          </div>
          <div class="uecu-kv">
            <span>{{ tr('blockMat') }}</span>
            <strong>{{ ecu.vehicleInfo.blockMaterial | uppercase }}</strong>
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
            <span>{{ tr('revLimiterLabel') }}</span>
            <strong>{{ tr('rev_' + (ecu.revLimiter.config.style || 'oem_fuel')) }}</strong>
          </div>
          <div class="uecu-kv">
            <span>{{ tr('exhaustValveLabel') }}</span>
            <strong>{{ tr('vmode_' + (ecu.exhaustValve.config.mode || 'comfort')) }} ({{ tel.valveOpenPct }}%)</strong>
          </div>
        </div>
        <div class="uecu-bar" style="height:6px; margin-top:2px;">
          <div class="uecu-bar-fill"
               ng-style="{width: clampPct(ecu.comparison.delta.mechLoadPct) + '%', background: stressBarColor(ecu.comparison.delta.mechLoadPct)}"></div>
        </div>
      </div>

      <div class="uecu-btn-row">
        <button class="uecu-btn primary" ng-click="saveProfile()">{{ tr('saveProfile') }}</button>
        <button class="uecu-btn" ng-click="copyCurrentToCustom()">{{ tr('editCustom') }}</button>
        <button class="uecu-btn danger" ng-click="resetFactory()">{{ tr('factoryReset') }}</button>
      </div>
    </div>

    <!-- ==================== TAB: FUEL (PERFORMANCE [BLUE] / NORMAL [GREEN] / POOR [RED]) ==================== -->
    <div ng-if="ui.tab === 'fuel'" style="display:flex; flex-direction:column; gap:8px;">

      <!-- ACTIVE FUEL SUMMARY -->
      <div class="uecu-panel" ng-class="{'fuel-panel-perf': fuelCategory() === 'perf', 'fuel-panel-normal': fuelCategory() === 'normal', 'fuel-panel-poor': fuelCategory() === 'poor'}">
        <div class="uecu-panel-hdr">
          <span>{{ tr('fuelActiveTitle') }}</span>
          <div style="display:flex; align-items:center; gap:4px;">
            <span class="uecu-badge" ng-class="fuelBadgeClass()">
              {{ ecu.raceFuel.profile.label }} ({{ ecu.raceFuel.profile.rating }})<span ng-if="ecu.raceFuel.qualityId && ecu.raceFuel.qualityId !== 'clean'"> &bull; {{ tr('fqual_' + ecu.raceFuel.qualityId) }}</span>
            </span>
            <button class="uecu-pill-btn" ng-if="fuelCategory() === 'poor'" ng-click="clearDegradedFuel()">{{ tr('clearPoorFuel') }}</button>
          </div>
        </div>
        <div class="uecu-kv-grid">
          <div class="uecu-kv"><span>{{ tr('fuelStoich') }}</span><strong>{{ ecu.raceFuel.profile.stoichAfr }}</strong></div>
          <div class="uecu-kv"><span>{{ tr('fuelBurn') }}</span><strong>{{ signed(ecu.raceFuel.profile.burnRatePct) }}%</strong></div>
          <div class="uecu-kv" ng-if="ecu.vehicleInfo.hasTurbo"><span>{{ tr('peakBoost') }}</span><strong>{{ signed(formatBoostNum(ecu.raceFuel.profile.boostBonusPSI)) }} {{ prefs.unitPressure | uppercase }}</strong></div>
          <div class="uecu-kv" ng-if="!ecu.vehicleInfo.hasTurbo"><span>{{ tr('fuelCooling') }}</span><strong>{{ signed(ecu.raceFuel.profile.coolingPct) }}%</strong></div>
          <div class="uecu-kv"><span>{{ tr('fuelKnockResist') }}</span><strong>x{{ ecu.raceFuel.profile.knockResist }}</strong></div>
        </div>
      </div>

      <!-- 1. PERFORMANCE & RACE FUELS (BLUE) -->
      <div class="uecu-panel fuel-panel-perf">
        <div class="uecu-panel-hdr">
          <span style="color:#93c5fd;">{{ tr('fuelPerfTitle') }}</span>
          <span class="uecu-badge blue">{{ tr('fuelPerfTag') }}</span>
        </div>
        <div ng-class="perfFuels.length === 3 ? 'uecu-fuel-grid' : 'uecu-fuel-grid-2'">
          <div class="uecu-fuel-card fuel-perf"
               ng-repeat="fl in perfFuels"
               ng-class="{active: ecu.raceFuel.fuelId === fl.id && ecu.raceFuel.qualityId === 'clean'}"
               ng-click="selectRaceFuel(fl.id)">
            <div class="uecu-fuel-name">{{ fl.label }}</div>
            <div class="uecu-fuel-rating">{{ fl.rating }}</div>
            <div class="uecu-fuel-stats">
              <span style="color:#60a5fa;">{{ signed(fl.torquePct) }}% PWR</span>
              <span>{{ tr('fuelBurn') }} {{ signed(fl.burnRatePct) }}%</span>
            </div>
            <div class="uecu-fuel-stats">
              <span ng-if="ecu.vehicleInfo.hasTurbo">{{ signed(formatBoostNum(fl.boostBonusPSI)) }} {{ prefs.unitPressure | uppercase }}</span>
              <span ng-if="!ecu.vehicleInfo.hasTurbo">AFR {{ fl.stoichAfr }}</span>
              <span style="color:#93c5fd;" ng-if="fl.coolingPct > 0">-{{ fl.coolingPct }}% HEAT</span>
              <span ng-if="fl.coolingPct <= 0">x{{ fl.knockResist }} KNOCK</span>
            </div>
          </div>
        </div>
      </div>

      <!-- 2. NORMAL / STANDARD FUEL (GREEN) -->
      <div class="uecu-panel fuel-panel-normal">
        <div class="uecu-panel-hdr">
          <span style="color:#86efac;">{{ tr('fuelNormalTitle') }}</span>
          <span class="uecu-badge green">{{ tr('fuelNormalTag') }}</span>
        </div>
        <div class="uecu-fuel-grid-1">
          <div class="uecu-fuel-card fuel-normal"
               ng-repeat="fl in normalFuels"
               ng-class="{active: ecu.raceFuel.fuelId === fl.id && ecu.raceFuel.qualityId === 'clean'}"
               ng-click="selectRaceFuel(fl.id)">
            <div style="display:flex; justify-content:space-between; align-items:center;">
              <div class="uecu-fuel-name">{{ fl.label }}</div>
              <div class="uecu-fuel-rating">{{ fl.rating }}</div>
            </div>
            <div class="uecu-fuel-stats">
              <span class="pos">0% PWR (OEM)</span>
              <span>AFR {{ fl.stoichAfr }}</span>
              <span>{{ tr('fuelBurn') }} 0%</span>
              <span>x{{ fl.knockResist }} KNOCK</span>
            </div>
          </div>
        </div>
      </div>

      <!-- 3. POOR / DEGRADED FUELS & CONTAMINATION (RED) -->
      <div class="uecu-panel fuel-panel-poor">
        <div class="uecu-panel-hdr">
          <span style="color:#fca5a5;">{{ tr('fuelPoorTitle') }}</span>
          <span class="uecu-badge red">{{ tr('fuelPoorTag') }}</span>
        </div>

        <div class="uecu-fuel-grid-2">
          <div class="uecu-fuel-card fuel-poor"
               ng-repeat="fl in poorFuels"
               ng-class="{active: ecu.raceFuel.fuelId === fl.id}"
               ng-click="selectRaceFuel(fl.id)">
            <div class="uecu-fuel-name">{{ fl.label }}</div>
            <div class="uecu-fuel-rating">{{ fl.rating }}</div>
            <div class="uecu-fuel-stats">
              <span class="neg">{{ signed(fl.torquePct) }}% PWR</span>
              <span>{{ tr('fuelBurn') }} {{ signed(fl.burnRatePct) }}%</span>
            </div>
            <div class="uecu-fuel-stats">
              <span ng-if="ecu.vehicleInfo.hasTurbo">{{ signed(formatBoostNum(fl.boostBonusPSI)) }} {{ prefs.unitPressure | uppercase }}</span>
              <span ng-if="!ecu.vehicleInfo.hasTurbo">AFR {{ fl.stoichAfr }}</span>
              <span class="neg">x{{ fl.knockResist }} KNOCK</span>
            </div>
          </div>
        </div>

        <div style="display:flex; flex-direction:column; gap:4px; margin-top:3px;">
          <div style="font-size:9.5px; color:#fca5a5; font-weight:700;">{{ tr('fuelPurityTitle') }}</div>
          <div class="uecu-chip-grid">
            <div class="uecu-chip"
                 ng-repeat="fq in allFuelQualities"
                 ng-class="{'chip-green': fq === 'clean', 'chip-red': fq !== 'clean', 'active': ecu.raceFuel.qualityId === fq}"
                 ng-click="fq === 'clean' ? selectFuelQuality('clean') : toggleFuelQuality(fq)">
              {{ tr('fqual_' + fq) }}
            </div>
          </div>
        </div>
      </div>

    </div>

    <!-- ==================== TAB 2: DYNO & BENCHMARKS ==================== -->
    <div ng-if="ui.tab === 'dyno'" style="display:flex; flex-direction:column; gap:8px;">
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>DYNO: {{ tr('dynoStock') }} vs {{ ecu.activeConfig.label | uppercase }}</span>
          <div class="uecu-legend">
            <span><i class="uecu-leg-dot" style="background:#ff6a00;"></i>HP</span>
            <span><i class="uecu-leg-dot" style="background:#38e2ff;"></i>Nm</span>
            <span><i class="uecu-leg-dot" style="background:#94a3b8; border-top:1px dashed #94a3b8;"></i>Stock</span>
          </div>
        </div>
        <div class="uecu-dyno-wrap" id="uecu-dyno-wrap">
          <canvas id="uecu-dyno-static"></canvas>
          <canvas id="uecu-dyno-live"></canvas>
        </div>
      </div>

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

    <!-- ==================== TAB 3: CUSTOM MAP (LIVE AUTO-APPLY) ==================== -->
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
          <input class="uecu-range" type="range" ng-model="customDraft.torqueLowPct" ng-change="onCustomSliderChange('torqueLowPct')" min="{{ ecu.calibration.limits.minTorqueBandPct }}" max="{{ ecu.calibration.limits.maxTorqueBandPct }}" step="0.5">
        </div>
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('torqueMid') }}</span><strong>{{ customDraft.torqueMidPct | number:1 }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.torqueMidPct" ng-change="onCustomSliderChange('torqueMidPct')" min="{{ ecu.calibration.limits.minTorqueBandPct }}" max="{{ ecu.calibration.limits.maxTorqueBandPct }}" step="0.5">
        </div>
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('torqueHigh') }}</span><strong>{{ customDraft.torqueHighPct | number:1 }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.torqueHighPct" ng-change="onCustomSliderChange('torqueHighPct')" min="{{ ecu.calibration.limits.minTorqueBandPct }}" max="{{ ecu.calibration.limits.maxTorqueBandPct }}" step="0.5">
        </div>
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('globalTrim') }}</span><strong>{{ customDraft.globalTorquePct | number:1 }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.globalTorquePct" ng-change="onCustomSliderChange('globalTorquePct')" min="{{ ecu.calibration.limits.minGlobalTorquePct }}" max="{{ ecu.calibration.limits.maxGlobalTorquePct }}" step="1">
        </div>
      </div>

      <div class="uecu-panel" ng-if="ecu.vehicleInfo.hasTurbo || ecu.vehicleInfo.hasSupercharger">
        <div class="uecu-slider-row" ng-if="ecu.vehicleInfo.hasTurbo">
          <div class="uecu-slider-top"><span>{{ tr('targetBoost') }}</span><strong>{{ formatBoost(customDraft.turboTargetPSI) }} {{ prefs.unitPressure | uppercase }}</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.turboTargetPSI" ng-change="onCustomSliderChange('turboTargetPSI')" min="{{ ecu.calibration.limits.minBoostPSI }}" max="{{ ecu.calibration.limits.maxBoostPSI }}" step="0.5">
        </div>
        <div class="uecu-slider-row" ng-if="ecu.vehicleInfo.hasTurbo">
          <div class="uecu-slider-top"><span>{{ tr('spoolGain') }}</span><strong>{{ customDraft.turboSpoolGainPct }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.turboSpoolGainPct" ng-change="onCustomSliderChange('turboSpoolGainPct')" min="{{ ecu.calibration.limits.minSpoolPct }}" max="{{ ecu.calibration.limits.maxSpoolPct }}" step="2">
        </div>
        <div class="uecu-slider-row" ng-if="ecu.vehicleInfo.hasSupercharger">
          <div class="uecu-slider-top"><span>{{ tr('scPulley') }}</span><strong>{{ customDraft.scPulleyRatioPct }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.scPulleyRatioPct" ng-change="onCustomSliderChange('scPulleyRatioPct')" min="{{ ecu.calibration.limits.minScPulleyPct }}" max="{{ ecu.calibration.limits.maxScPulleyPct }}" step="1">
        </div>
        <div class="uecu-slider-row" ng-if="ecu.vehicleInfo.hasSupercharger">
          <div class="uecu-slider-top"><span>{{ tr('scBypass') }}</span><strong>{{ formatBoost(customDraft.scBypassPSI) }} {{ prefs.unitPressure | uppercase }}</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.scBypassPSI" ng-change="onCustomSliderChange('scBypassPSI')" min="2" max="{{ ecu.calibration.limits.maxBoostPSI * 1.2 || 35 }}" step="0.5">
        </div>
      </div>

      <div class="uecu-panel">
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('revLimiter') }}</span><strong>{{ customDraft.revLimiterRPM }} RPM</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.revLimiterRPM" ng-change="onCustomSliderChange('revLimiterRPM')" min="{{ ecu.calibration.limits.minRevLimiterRPM }}" max="{{ ecu.calibration.limits.maxRevLimiterRPM }}" step="50">
        </div>
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('throttleResp') }}</span><strong>{{ customDraft.throttleResponsePct }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.throttleResponsePct" ng-change="onCustomSliderChange('throttleResponsePct')" min="{{ ecu.calibration.limits.minThrottleRespPct }}" max="{{ ecu.calibration.limits.maxThrottleRespPct }}" step="2">
        </div>
        <div class="uecu-slider-row">
          <div class="uecu-slider-top"><span>{{ tr('fuelEnrich') }}</span><strong>{{ signed(customDraft.fuelEnrichmentPct) }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="customDraft.fuelEnrichmentPct" ng-change="onCustomSliderChange('fuelEnrichmentPct')" min="{{ ecu.calibration.limits.minFuelEnrichPct }}" max="{{ ecu.calibration.limits.maxFuelEnrichPct }}" step="1">
        </div>
        <div class="uecu-kv" style="border:none; padding:2px 0;" ng-if="!ecu.vehicleInfo.isDiesel">
          <span>{{ tr('afterfire') }}</span>
          <div style="display:flex; gap:4px;">
            <button class="uecu-pill-btn" ng-class="{active: customDraft.afterfireLevel == 0}" ng-click="setAfterfireLevel(0)">OFF</button>
            <button class="uecu-pill-btn" ng-class="{active: customDraft.afterfireLevel == 1}" ng-click="setAfterfireLevel(1)">MILD</button>
            <button class="uecu-pill-btn" ng-class="{active: customDraft.afterfireLevel == 2}" ng-click="setAfterfireLevel(2)">SPORT</button>
            <button class="uecu-pill-btn" ng-class="{active: customDraft.afterfireLevel == 3}" ng-click="setAfterfireLevel(3)">RACE</button>
          </div>
        </div>
      </div>
    </div>

    <!-- ==================== TAB 4: PER-GEAR BOOST (LIVE AUTO-APPLY) ==================== -->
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
                   ng-model="gearDraft.values[g]"
                   ng-change="onGearSliderChange(g)">
            <div class="uecu-gear-val">{{ gearDraft.values[g] }}% &bull; {{ gearTargetBoostText(g) }}</div>
          </div>
        </div>
      </div>
    </div>

    <!-- ==================== TAB 5: INTEGRATED ANTI-LAG SYSTEM (ALS) & 2-STEP ==================== -->
    <div ng-if="ui.tab === 'als'" style="display:flex; flex-direction:column; gap:8px;">
      <div class="uecu-panel" ng-if="!als.connected" style="text-align:center; padding:16px 12px; gap:8px;">
        <strong style="color:#fff; font-size:12px;">{{ tr('alsNotDetectedTitle') }}</strong>
        <div style="color:#8f9fb8; font-size:10.5px;">{{ tr('alsNotDetectedDesc') }}</div>
        <button class="uecu-btn primary" style="max-width:210px; margin:4px auto 0 auto;" ng-click="refreshAls()">{{ tr('alsRecheck') }}</button>
      </div>

      <div ng-if="als.connected" style="display:flex; flex-direction:column; gap:8px;">
        <!-- 1. LIVE ALS BOOST, TARGET MARKER & TELEMETRY -->
        <div class="uecu-panel">
          <div class="uecu-panel-hdr">
            <div style="display:flex; align-items:center; gap:6px;">
              <span class="uecu-als-dot" ng-style="{'background': als.view.dotColor, 'box-shadow': als.view.dotGlow}"></span>
              <span>{{ tr('alsTitle') }}</span>
            </div>
            <span class="uecu-badge" ng-style="{'background': als.view.badgeBg, 'color': als.view.badgeColor, 'border-color': als.view.badgeBorder}">
              {{ tr('alsState_' + (als.data.state || 'off')) }}
            </span>
          </div>

          <div style="display:flex; justify-content:space-between; align-items:baseline; font-size:11px;">
            <span style="color:#9aa3b2; font-weight:700;">{{ tr('boost') }}</span>
            <span style="font-family:'Roboto Mono', monospace; font-size:12px; font-weight:800; color:#fff;">
              {{ als.view.boostBar | number:2 }} bar <span style="color:#8b95a5; font-weight:500;">({{ als.view.boostPSI | number:1 }} psi)</span>
            </span>
          </div>
          <div class="uecu-als-bar-wrap">
            <div class="uecu-als-bar-fill" ng-style="{'width': als.view.boostPercent + '%', 'background': als.view.barGradient}"></div>
            <div class="uecu-als-target-mark" ng-if="als.view.targetPercent > 2" ng-style="{'left': als.view.targetPercent + '%'}"></div>
          </div>

          <div class="uecu-sensor-grid" style="margin-top:2px;">
            <div class="uecu-sensor">
              <div class="uecu-sensor-k">{{ tr('alsTurboRpm') }}</div>
              <div class="uecu-sensor-v">{{ als.view.turboRpmK }}k</div>
            </div>
            <div class="uecu-sensor">
              <div class="uecu-sensor-k">{{ tr('egt') }}</div>
              <div class="uecu-sensor-v" ng-style="{'color': als.view.egtColor}">{{ als.data.exhaustTemp | number:0 }} &deg;C</div>
            </div>
            <div class="uecu-sensor">
              <div class="uecu-sensor-k">2-STEP RPM</div>
              <div class="uecu-sensor-v" ng-style="{'color': als.data.launchEnabled ? '#ffb020' : '#94a3b8'}">{{ als.data.launchRPM }}</div>
            </div>
          </div>

          <div class="uecu-comp-row" ng-if="als.data.hasTurbo">
            <div class="uecu-comp-top">
              <span>{{ tr('alsThermalLoad') }}</span>
              <strong ng-style="{'color': als.data.cooldownRemaining > 0 ? '#60a5fa' : (als.data.thermalLoad > 0.75 ? '#ef4444' : '#cbd5e1')}">
                <span ng-if="als.data.cooldownRemaining > 0">{{ tr('alsCooldown') }} {{ als.data.cooldownRemaining | number:1 }}s</span>
                <span ng-if="!(als.data.cooldownRemaining > 0)">{{ (als.data.thermalLoad * 100) | number:0 }}%</span>
              </strong>
            </div>
            <div class="uecu-bar" style="height:5px;">
              <div class="uecu-bar-fill" ng-style="{'width': clampPct((als.data.thermalLoad || 0) * 100) + '%', 'background': als.data.thermalLoad > 0.75 ? '#ef4444' : '#f59e0b'}"></div>
            </div>
          </div>
        </div>

        <!-- 2. ANTI-LAG MODE & TOGGLE CONTROLS -->
        <div class="uecu-panel">
          <div class="uecu-panel-hdr">
            <span>{{ tr('alsControlsTitle') }}</span>
            <span class="uecu-badge cyan" ng-if="als.data.hasTurbo">{{ als.view.modeLabel }}</span>
          </div>

          <div ng-if="!als.data.hasTurbo" style="color:#9eb0c9; font-size:10.5px; padding:4px 0;">
            {{ tr('alsNoTurboNote') }}
          </div>

          <div ng-if="als.data.hasTurbo" style="display:flex; flex-direction:column; gap:6px;">
            <div class="uecu-btn-row">
              <button class="uecu-btn"
                      ng-style="als.data.isEnabled ? {'background':'#e64a19','border-color':'#ff7043','color':'#fff','font-weight':'800'} : {}"
                      ng-click="toggleAls()">
                {{ als.data.isEnabled ? tr('alsOnBtn') : tr('alsOffBtn') }} [Y]
              </button>
              <button class="uecu-btn" ng-click="cycleAlsMode()">
                {{ tr('alsCycleBtn') }} [SHIFT+Y]
              </button>
            </div>

            <div class="uecu-chip-grid-3">
              <div class="uecu-chip"
                   ng-class="{'active-cyan': als.data.selectedMode === 'street'}"
                   ng-click="setAlsMode('street')">
                {{ tr('alsModeStreet') }} (~56%)
              </div>
              <div class="uecu-chip"
                   ng-class="{active: als.data.selectedMode === 'sport'}"
                   ng-click="setAlsMode('sport')">
                {{ tr('alsModeSport') }} (~78%)
              </div>
              <div class="uecu-chip"
                   ng-style="als.data.selectedMode === 'rally' ? {'background':'rgba(220,38,38,0.28)','border-color':'#ef4444','color':'#fca5a5'} : {}"
                   ng-click="setAlsMode('rally')">
                {{ tr('alsModeRally') }} (~95%)
              </div>
            </div>
          </div>
        </div>

        <!-- 3. 2-STEP LAUNCH CONTROL & ROLLING ANTI-LAG -->
        <div class="uecu-panel">
          <div class="uecu-panel-hdr">
            <span>{{ tr('alsLaunchTitle') }}</span>
            <span class="uecu-badge" ng-class="als.data.launchEnabled ? 'amber' : 'cyan'">
              {{ als.data.launchEnabled ? (als.data.launchRPM + ' RPM') : 'OFF' }}
            </span>
          </div>

          <div class="uecu-btn-row">
            <button class="uecu-btn"
                    ng-style="als.data.launchEnabled ? {'background':'#d97706','border-color':'#f59e0b','color':'#0a0d13','font-weight':'800'} : {}"
                    ng-click="toggleAlsLaunch()">
              {{ als.data.launchEnabled ? tr('alsLaunchOn') : tr('alsLaunchOff') }} [SHIFT+U]
            </button>
            <button class="uecu-pill-btn" style="padding:5px 10px;" ng-click="changeAlsRpm(-250)">-250 [ALT+J]</button>
            <button class="uecu-pill-btn" style="padding:5px 10px;" ng-click="changeAlsRpm(250)">+250 [ALT+K]</button>
          </div>

          <div class="uecu-slider-row">
            <div class="uecu-slider-top">
              <span>{{ tr('alsLaunchRpm') }}</span>
              <strong>{{ als.launchRpmDraft }} RPM</strong>
            </div>
            <input class="uecu-range" type="range"
                   ng-model="als.launchRpmDraft"
                   ng-change="applyAlsLaunchRpm()"
                   min="{{ als.data.launchRPMMin || 1500 }}"
                   max="{{ als.data.launchRPMMax || 7000 }}"
                   step="250">
          </div>

          <div class="uecu-toggle-row"
               ng-style="als.data.manualHold ? {'border-color':'rgba(255,23,68,0.65)','background':'rgba(255,23,68,0.16)','color':'#fca5a5'} : {}">
            <span ng-if="!als.data.manualHold">{{ tr('alsRollingHint') }}</span>
            <span ng-if="als.data.manualHold" style="font-weight:800;">&#9889; {{ tr('alsRollingLocked') }} <span ng-if="als.data.rollingRPM > 0">@ {{ als.data.rollingRPM }} RPM</span></span>
          </div>
        </div>
      </div>
    </div>

    <!-- ==================== TAB 6: SOUND, VALVE & COLD START ==================== -->
    <div ng-if="ui.tab === 'pro'" style="display:flex; flex-direction:column; gap:8px;">

      <!-- 1. ADVANCED REV LIMITER (KESİCİ SESİ DEĞİŞTİRME) -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('advRevTitle') }}</span>
          <span class="uecu-badge" ng-class="tel.revCutting ? 'red' : 'cyan'">
            {{ tel.revCutting ? 'CUTTING!' : tr('rev_' + (revDraft.style || 'oem_fuel')) }}
          </span>
        </div>

        <div class="uecu-chip-grid">
          <div class="uecu-chip" ng-repeat="st in revStyles"
               ng-class="{active: revDraft.style === st}"
               ng-style="st === 'limiter_delete' && revDraft.style === 'limiter_delete' ? {'background':'rgba(220,38,38,0.28)','border-color':'#ef4444','color':'#fca5a5'} : {}"
               ng-click="pickRevStyle(st)">
            {{ tr('rev_' + st) }}
          </div>
        </div>

        <div ng-if="revDraft.style === 'limiter_delete'"
             style="font-size:9.5px; color:#fca5a5; background:rgba(220,38,38,0.12); border:1px solid rgba(239,68,68,0.35); border-radius:5px; padding:5px 7px;">
          &#9888; {{ tr('revLimiterDeleteNote') }}
        </div>

        <div class="uecu-kv" style="border:none; padding:2px 0;" ng-if="revDraft.style !== 'limiter_delete'">
          <span>{{ tr('revSoundBank') }}</span>
          <select ng-model="revDraft.soundBank" ng-change="onRevBankChange()" class="uecu-pill-btn" style="background:#141a24; color:#fff;">
            <option value="auto">Auto-Match Engine</option>
            <option value="motorsport_i4">Motorsport I4</option>
            <option value="inline5">Inline-5 Rally</option>
            <option value="inline6">Inline-6 Sport</option>
            <option value="boxer">Flat-4 Boxer</option>
            <option value="deep_v8">Deep Crossplane V8</option>
            <option value="gunshot_race">Race Gunshot Heavy</option>
            <option value="popcorn_crackle">Hardcut Popcorn</option>
          </select>
        </div>

        <div style="display:grid; grid-template-columns:1fr 1fr; gap:6px 10px;" ng-if="revDraft.style !== 'oem_soft' && revDraft.style !== 'limiter_delete'">
          <div class="uecu-slider-row">
            <div class="uecu-slider-top"><span>{{ tr('revCutRate') }}</span><strong>{{ revDraft.cutRateHz }} Hz</strong></div>
            <input class="uecu-range" type="range" ng-model="revDraft.cutRateHz" ng-change="onRevSliderChange('cutRateHz')" min="4" max="28" step="1">
          </div>
          <div class="uecu-slider-row">
            <div class="uecu-slider-top"><span>{{ tr('revRpmBounce') }}</span><strong>{{ revDraft.rpmDrop }} RPM</strong></div>
            <input class="uecu-range" type="range" ng-model="revDraft.rpmDrop" ng-change="onRevSliderChange('rpmDrop')" min="40" max="500" step="10">
          </div>
          <div class="uecu-slider-row" ng-if="!ecu.vehicleInfo.isDiesel">
            <div class="uecu-slider-top"><span>{{ tr('revFlame') }}</span><strong>{{ revDraft.flameIntensityPct }}%</strong></div>
            <input class="uecu-range" type="range" ng-model="revDraft.flameIntensityPct" ng-change="onRevSliderChange('flameIntensityPct')" min="0" max="100" step="5">
          </div>
          <div class="uecu-slider-row">
            <div class="uecu-slider-top"><span>{{ tr('revVol') }}</span><strong>{{ revDraft.soundVolumePct }}%</strong></div>
            <input class="uecu-range" type="range" ng-model="revDraft.soundVolumePct" ng-change="onRevSliderChange('soundVolumePct')" min="0" max="100" step="5">
          </div>
        </div>
      </div>

      <!-- 2. AFTERMARKET EXHAUST VALVE CONTROLLER (LIVE AUTO-APPLY) -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('valveTitle') }}</span>
          <span class="uecu-badge green">{{ tr('valveOpen') }}: {{ tel.valveOpenPct }}% ({{ signed(tel.valveFlowBonusPct) }}% FLOW)</span>
        </div>
        <div class="uecu-bar" style="height:5px;">
          <div class="uecu-bar-fill uecu-fill-hp" ng-style="{width: clampPct(tel.valveOpenPct) + '%'}"></div>
        </div>

        <div class="uecu-chip-grid-3">
          <div class="uecu-chip" ng-repeat="vm in valveModes"
               ng-class="{active: valveDraft.mode === vm}"
               ng-click="pickValveMode(vm)">
            {{ tr('vmode_' + vm) }}
          </div>
        </div>

        <div class="uecu-kv" style="border:none; padding:2px 0;">
          <span>{{ tr('valveTone') }}</span>
          <div style="display:flex; gap:4px;">
            <button class="uecu-pill-btn" ng-repeat="tn in valveTones"
                    ng-class="{active: valveDraft.tone === tn}"
                    ng-click="pickValveTone(tn)">{{ tr('vtone_' + tn) }}</button>
          </div>
        </div>

        <div class="uecu-slider-row" ng-if="valveDraft.mode === 'manual'">
          <div class="uecu-slider-top"><span>{{ tr('valveManualPct') }}</span><strong>{{ valveDraft.manualPct }}%</strong></div>
          <input class="uecu-range" type="range" ng-model="valveDraft.manualPct" min="0" max="100" step="2" ng-change="onValveSliderChange('manualPct')">
        </div>

        <div style="display:grid; grid-template-columns:1fr 1fr; gap:6px 10px;" ng-if="valveDraft.mode === 'auto'">
          <div class="uecu-slider-row">
            <div class="uecu-slider-top"><span>{{ tr('valveAutoRpm') }}</span><strong>{{ valveDraft.autoOpenRPM }} RPM</strong></div>
            <input class="uecu-range" type="range" ng-model="valveDraft.autoOpenRPM" ng-change="onValveSliderChange('autoOpenRPM')" min="1500" max="7500" step="100">
          </div>
          <div class="uecu-slider-row">
            <div class="uecu-slider-top"><span>{{ tr('valveAutoThr') }}</span><strong>{{ valveDraft.autoOpenThrottlePct }}%</strong></div>
            <input class="uecu-range" type="range" ng-model="valveDraft.autoOpenThrottlePct" ng-change="onValveSliderChange('autoOpenThrottlePct')" min="20" max="95" step="2">
          </div>
        </div>
      </div>

    </div>

    <!-- ==================== TAB: REALISTIC COLD START ==================== -->
    <div ng-if="ui.tab === 'cold'" style="display:flex; flex-direction:column; gap:8px;">

      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('coldTitle') }}</span>
          <span class="uecu-badge" ng-class="tel.coldPhase === 'warm' ? 'green' : 'ice'">
            {{ tr('cphase_' + (tel.coldPhase || 'warm')) }} &bull; {{ tel.coldAmbientC | number:0 }}&deg;C
          </span>
        </div>

        <div class="uecu-toggle-grid">
          <div class="uecu-toggle-row">
            <span>{{ tr('coldEnable') }}</span>
            <button class="uecu-pill-btn" ng-class="{'active-cyan': coldDraft.enabled}" ng-click="toggleColdField('enabled')">{{ coldDraft.enabled ? 'ON' : 'OFF' }}</button>
          </div>
          <div class="uecu-toggle-row">
            <span>{{ tr('coldOnSpawn') }}</span>
            <button class="uecu-pill-btn" ng-class="{'active-cyan': coldDraft.startColdOnSpawn}" ng-click="toggleColdField('startColdOnSpawn')">{{ coldDraft.startColdOnSpawn ? 'ON' : 'OFF' }}</button>
          </div>
          <div class="uecu-toggle-row">
            <span>{{ tr('coldGuard') }}</span>
            <button class="uecu-pill-btn" ng-class="{'active-cyan': coldDraft.coldProtection}" ng-click="toggleColdField('coldProtection')">{{ coldDraft.coldProtection ? 'ON' : 'OFF' }}</button>
          </div>
          <div class="uecu-toggle-row">
            <span>{{ tr('coldBark') }}</span>
            <button class="uecu-pill-btn" ng-class="{'active-cyan': coldDraft.loudCatWarmup}" ng-click="toggleColdField('loudCatWarmup')">{{ coldDraft.loudCatWarmup ? 'ON' : 'OFF' }}</button>
          </div>
        </div>

        <div class="uecu-kv" style="border:none; padding:2px 0;">
          <span>{{ tr('coldClimate') }}</span>
          <div style="display:flex; gap:4px;">
            <button class="uecu-pill-btn" ng-class="{'active-cyan': coldDraft.ambientMode === 'auto'}" ng-click="setColdAmbient('auto')">AUTO</button>
            <button class="uecu-pill-btn" ng-class="{'active-cyan': coldDraft.ambientMode === 'mild'}" ng-click="setColdAmbient('mild')">16&deg;C</button>
            <button class="uecu-pill-btn" ng-class="{'active-cyan': coldDraft.ambientMode === 'chilly'}" ng-click="setColdAmbient('chilly')">4&deg;C</button>
            <button class="uecu-pill-btn" ng-class="{'active-cyan': coldDraft.ambientMode === 'freezing'}" ng-click="setColdAmbient('freezing')">-10&deg;C</button>
          </div>
        </div>

        <div class="uecu-btn-row">
          <button class="uecu-btn ice-btn" ng-click="triggerColdStart(true)">{{ tr('coldTriggerStop') }}</button>
          <button class="uecu-btn" ng-click="triggerColdStart(false)">{{ tr('coldCoolOnly') }}</button>
        </div>
      </div>

      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('coldStatusTitle') }}</span>
          <span class="uecu-badge" ng-class="tel.coldPhase === 'warm' ? 'green' : 'ice'">{{ tr('cphase_' + (tel.coldPhase || 'warm')) }}</span>
        </div>
        <div class="uecu-sensor-grid">
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('coolant') }}</div><div class="uecu-sensor-v">{{ tel.coolantTemp | number:0 }} &deg;C</div></div>
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('oil') }}</div><div class="uecu-sensor-v">{{ tel.oilTemp | number:0 }} &deg;C</div></div>
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('coldTargetIdle') }}</div><div class="uecu-sensor-v">{{ tel.coldTargetIdleRPM }} RPM</div></div>
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('coldAmbientLabel') }}</div><div class="uecu-sensor-v">{{ tel.coldAmbientC | number:0 }} &deg;C</div></div>
          <div class="uecu-sensor"><div class="uecu-sensor-k">{{ tr('coldFactorLabel') }}</div><div class="uecu-sensor-v">{{ (tel.coldFactor * 100) | number:0 }}%</div></div>
          <div class="uecu-sensor"><div class="uecu-sensor-k">AFR</div><div class="uecu-sensor-v">{{ tel.estimatedAfr | number:1 }}</div></div>
        </div>
      </div>

    </div>

    <!-- ==================== TAB 6: ENGINE WEAR, OIL BURNING & FUEL QUALITY ==================== -->
    <div ng-if="ui.tab === 'wear'" style="display:flex; flex-direction:column; gap:8px;">

      <!-- 1. ENGINE HEALTH, ACTIVE FAULTS & SUBSYSTEM BREAKDOWN -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('wearTitle') }}</span>
          <span class="uecu-badge" ng-class="healthBadgeClass(tel.healthPercent)">
            {{ tr('health') }}: {{ tel.healthPercent | number:1 }}%
          </span>
        </div>
        <div class="uecu-bar" style="height:7px;">
          <div class="uecu-bar-fill" ng-style="{width: clampPct(tel.healthPercent) + '%', background: healthBarColor(tel.healthPercent)}"></div>
        </div>

        <div class="uecu-fault-wrap">
          <span class="uecu-badge green" ng-if="!tel.activeFaults || tel.activeFaults.length === 0">{{ tr('faultsNominal') }}</span>
          <span class="uecu-badge red" ng-repeat="f in tel.activeFaults">&#9888; {{ tr('fault_' + f) }}</span>
        </div>

        <div style="display:flex; flex-direction:column; gap:5px; margin-top:2px;">
          <div class="uecu-comp-row">
            <div class="uecu-comp-top">
              <span>{{ tr('compRings') }}</span>
              <strong ng-style="{color: healthBarColor(100 - tel.ringWearPct)}">{{ (100 - tel.ringWearPct) | number:0 }}% &bull; {{ tr('compRet') }} {{ tel.compRetPct | number:1 }}%</strong>
            </div>
            <div class="uecu-bar"><div class="uecu-bar-fill" ng-style="{width: clampPct(100 - tel.ringWearPct) + '%', background: healthBarColor(100 - tel.ringWearPct)}"></div></div>
          </div>

          <div class="uecu-comp-row">
            <div class="uecu-comp-top">
              <span>{{ tr('compBearings') }}</span>
              <strong ng-style="{color: healthBarColor(100 - tel.bearingWearPct)}">{{ (100 - tel.bearingWearPct) | number:0 }}%</strong>
            </div>
            <div class="uecu-bar"><div class="uecu-bar-fill" ng-style="{width: clampPct(100 - tel.bearingWearPct) + '%', background: healthBarColor(100 - tel.bearingWearPct)}"></div></div>
          </div>

          <div class="uecu-comp-row">
            <div class="uecu-comp-top">
              <span>{{ tr('compIgnition') }}</span>
              <strong ng-style="{color: healthBarColor(100 - tel.ignitionWearPct)}">{{ (100 - tel.ignitionWearPct) | number:0 }}%<span ng-if="tel.misfirePct > 0"> &bull; MISFIRE {{ tel.misfirePct | number:1 }}%</span></strong>
            </div>
            <div class="uecu-bar"><div class="uecu-bar-fill" ng-style="{width: clampPct(100 - tel.ignitionWearPct) + '%', background: healthBarColor(100 - tel.ignitionWearPct)}"></div></div>
          </div>

          <div class="uecu-comp-row" ng-if="ecu.vehicleInfo.hasTurbo || ecu.vehicleInfo.hasSupercharger">
            <div class="uecu-comp-top">
              <span>{{ tr('compFi') }}</span>
              <strong ng-style="{color: healthBarColor(100 - tel.fiWearPct)}">{{ (100 - tel.fiWearPct) | number:0 }}%<span ng-if="tel.fiBoostLossPct > 0.2"> (-{{ tel.fiBoostLossPct | number:1 }}% BOOST)</span></strong>
            </div>
            <div class="uecu-bar"><div class="uecu-bar-fill" ng-style="{width: clampPct(100 - tel.fiWearPct) + '%', background: healthBarColor(100 - tel.fiWearPct)}"></div></div>
          </div>
        </div>

        <div class="uecu-kv-grid" style="margin-top:2px;">
          <div class="uecu-kv"><span>{{ tr('wearAccum') }}</span><strong>{{ tel.wearPercent | number:1 }}%</strong></div>
          <div class="uecu-kv"><span>{{ tr('stressNow') }}</span><strong>{{ tel.stressRate | number:0 }}%</strong></div>
          <div class="uecu-kv"><span>{{ tr('knockRisk') }}</span><strong ng-class="{'neg': tel.knockRisk > 0.45}">{{ (tel.knockRisk * 100) | number:0 }}%</strong></div>
          <div class="uecu-kv"><span>{{ tr('compRet') }}</span><strong>{{ tel.compRetPct | number:1 }}%</strong></div>
        </div>

        <div class="uecu-kv" style="border:none; padding:2px 0;">
          <span>{{ tr('wearRateLabel') }}</span>
          <div style="display:flex; gap:4px;">
            <button class="uecu-pill-btn" ng-repeat="rm in wearRateModes"
                    ng-class="{active: ecu.wear.wearRateMode === rm}"
                    ng-click="setWearRate(rm)">{{ tr('wrate_' + rm) }}</button>
          </div>
        </div>
      </div>

      <!-- 2. OIL SYSTEM & OIL BURNING (BLUE SMOKE & STARVATION) -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('oilSysTitle') }}</span>
          <span class="uecu-badge red" ng-if="tel.oilLevelPct < 32">{{ tr('oilLowBadge') }}</span>
          <span class="uecu-badge amber" ng-if="tel.oilLevelPct >= 32 && tel.oilBurnSeverity >= 0.16">{{ tr('oilSmokeBadge') }}</span>
          <span class="uecu-badge green" ng-if="tel.oilLevelPct >= 32 && tel.oilBurnSeverity < 0.16">{{ tel.oilBurnLPer1000Km | number:2 }} L/1000km</span>
        </div>

        <div class="uecu-comp-row">
          <div class="uecu-comp-top">
            <span>{{ tr('oilLevel') }}</span>
            <strong ng-style="{color: healthBarColor(tel.oilLevelPct)}">{{ tel.oilLevelPct | number:1 }}%</strong>
          </div>
          <div class="uecu-bar" style="height:6px;"><div class="uecu-bar-fill" ng-style="{width: clampPct(tel.oilLevelPct) + '%', background: healthBarColor(tel.oilLevelPct)}"></div></div>
        </div>

        <div class="uecu-comp-row">
          <div class="uecu-comp-top">
            <span>{{ tr('oilQuality') }}</span>
            <strong ng-style="{color: healthBarColor(tel.oilQualityPct)}">{{ tel.oilQualityPct | number:1 }}%</strong>
          </div>
          <div class="uecu-bar" style="height:6px;"><div class="uecu-bar-fill" ng-style="{width: clampPct(tel.oilQualityPct) + '%', background: healthBarColor(tel.oilQualityPct)}"></div></div>
        </div>

        <div class="uecu-kv-grid">
          <div class="uecu-kv"><span>{{ tr('oilBurnRate') }}</span><strong ng-class="{'neg': tel.oilBurnLPer1000Km >= 0.45}">{{ tel.oilBurnLPer1000Km | number:2 }} L/1000km</strong></div>
          <div class="uecu-kv"><span>{{ tr('oil') }}</span><strong>{{ tel.oilTemp | number:0 }} &deg;C</strong></div>
        </div>

        <div class="uecu-kv" style="border:none; padding:2px 0;">
          <span>{{ tr('oilViscosity') }}</span>
          <div style="display:flex; gap:4px;">
            <button class="uecu-pill-btn" ng-class="{active: ecu.wear.oilGrade === '5w30'}" ng-click="setOilGrade('5w30')">5W-30</button>
            <button class="uecu-pill-btn" ng-class="{active: ecu.wear.oilGrade === '5w40'}" ng-click="setOilGrade('5w40')">5W-40</button>
            <button class="uecu-pill-btn" ng-class="{active: ecu.wear.oilGrade === '10w60'}" ng-click="setOilGrade('10w60')">10W-60</button>
          </div>
        </div>
      </div>

      <!-- 3. MAINTENANCE, TARGETED REPAIRS & REAL FAULT SIMULATOR -->
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('repairsTitle') }}</span>
        </div>
        <div class="uecu-btn-row">
          <button class="uecu-btn" ng-click="changeOil()">{{ tr('changeOilBtn') }}</button>
          <button class="uecu-btn" ng-click="serviceIgnition()">{{ tr('repairPlugsBtn') }}</button>
          <button class="uecu-btn" ng-click="serviceRingsAndSeals()">{{ tr('repairRingsBtn') }}</button>
        </div>
        <button class="uecu-btn primary" ng-click="serviceEngine()">{{ tr('serviceBtn') }}</button>

        <div style="font-size:9.5px; color:#8d9eb8; font-weight:700; margin-top:3px;">{{ tr('simTestLabel') }}</div>
        <div class="uecu-btn-row">
          <button class="uecu-pill-btn" style="flex:1;" ng-click="applyWearPreset('fresh')">{{ tr('simFresh') }}</button>
          <button class="uecu-pill-btn" style="flex:1;" ng-click="applyWearPreset('high_mileage')">{{ tr('simHighMile') }}</button>
          <button class="uecu-pill-btn" style="flex:1;" ng-click="applyWearPreset('oil_burner')">{{ tr('simOilBurn') }}</button>
          <button class="uecu-pill-btn" style="flex:1;" ng-click="applyWearPreset('neglected')">{{ tr('simLowOil') }}</button>
          <button class="uecu-pill-btn" style="flex:1;" ng-click="applyWearPreset('bad_fuel_knock')">{{ tr('simBadFuel') }}</button>
        </div>
      </div>

    </div>

    <!-- ==================== TAB: SYSTEM (SAVED PROFILES & HOTKEY) ==================== -->
    <div ng-if="ui.tab === 'system'" style="display:flex; flex-direction:column; gap:8px;">
      <div class="uecu-panel">
        <div class="uecu-panel-hdr">
          <span>{{ tr('profilesTitle') }} ({{ savedProfiles.length }})</span>
          <button class="uecu-pill-btn" ng-click="saveProfile()">{{ tr('saveProfile') }}</button>
        </div>
        <div ng-if="savedProfiles.length === 0" style="color:#8b9cb5; font-size:10px; padding:4px 0;">
          {{ tr('noProfiles') }}
        </div>
        <div style="display:flex; flex-direction:column; gap:4px; max-height:140px; overflow-y:auto;">
          <div class="uecu-profile-item" ng-repeat="p in savedProfiles" ng-class="{mine: p.profileKey === ecu.vehicleInfo.profileKey}">
            <div style="min-width:0;">
              <div style="font-weight:700; color:#fff; font-size:11px; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">
                {{ p.vehicleModel | uppercase }}
                <span class="uecu-badge" style="margin-left:4px;">{{ p.activeStageId | uppercase }}</span>
                <span class="uecu-badge green" style="margin-left:3px;" ng-if="p.profileKey === ecu.vehicleInfo.profileKey">{{ tr('activeProfile') }}</span>
              </div>
              <div style="font-size:9px; color:#8b9cb5;">{{ p.enginePart }}</div>
            </div>
            <button class="uecu-pill-btn" ng-click="deleteSavedProfile(p.profileKey)">&times;</button>
          </div>
        </div>
      </div>

      <div class="uecu-panel">
        <div class="uecu-kv" style="border:none; padding:1px 0;">
          <span>{{ tr('uiHotkeyLabel') }}</span>
          <span class="uecu-badge cyan">ALT + E</span>
        </div>
      </div>
    </div>

  </div>
</div>`,
    link: function (scope, element) {
      scope.ui = {
        tab: 'stages',
        compact: false,
        hidden: false,
        selectedEngine: 'mainEngine'
      };

      scope.prefs = {
        lang: 'en',
        unitPressure: 'psi',
        unitPower: 'hp',
        unitTemp: 'c',
        compact: false
      };

      scope.revStyles = ['oem_soft', 'oem_fuel', 'fast_rally', 'slow_chop', 'gunshot_flames', 'popcorn_diesel', 'bee_r_stutter', 'limiter_delete'];
      scope.valveModes = ['closed', 'comfort', 'auto', 'sport', 'open', 'manual'];
      scope.valveTones = ['oem', 'deep', 'raspy', 'straight'];
      scope.wearRateModes = ['off', 'realistic', 'fast', 'extreme'];
      scope.allFuelQualities = ['clean', 'aged', 'contaminated', 'water_mixed'];
      scope.degradedQualities = ['aged', 'contaminated', 'water_mixed'];
      scope.perfFuels = [];
      scope.normalFuels = [];
      scope.poorFuels = [];
      scope.stageFuels = [];
      scope.degradedFuels = [];

      const REV_DEFAULTS = {
        oem_soft: { cutRateHz: 10, rpmDrop: 60 },
        oem_fuel: { cutRateHz: 9, rpmDrop: 200 },
        fast_rally: { cutRateHz: 18, rpmDrop: 110 },
        slow_chop: { cutRateHz: 6, rpmDrop: 360 },
        gunshot_flames: { cutRateHz: 13, rpmDrop: 180 },
        popcorn_diesel: { cutRateHz: 15, rpmDrop: 85 },
        bee_r_stutter: { cutRateHz: 22, rpmDrop: 95 },
        limiter_delete: { cutRateHz: 10, rpmDrop: 60 }
      };

      scope.ecu = {
        supported: false,
        engines: [],
        vehicleInfo: {},
        calibration: { factors: {}, limits: {}, presets: {} },
        activeConfig: { stageId: 'stock', label: 'Stock' },
        customConfig: {},
        comparison: { stock: {}, current: {}, delta: {} },
        wear: {
          wearPercent: 0, healthPercent: 100, powerCoef: 100,
          ringWearPct: 0, bearingWearPct: 0, ignitionWearPct: 0, fiWearPct: 0,
          oilLevelPct: 100, oilQualityPct: 100, oilGrade: '5w40', oilBurnLPer1000Km: 0,
          wearRateMode: 'realistic', activeFaults: []
        },
        revLimiter: { config: { style: 'oem_fuel', soundBank: 'auto', cutRateHz: 16, rpmDrop: 180, flameIntensityPct: 45, soundVolumePct: 85 } },
        exhaustValve: { config: { mode: 'comfort', tone: 'oem', manualPct: 50, autoOpenRPM: 3400, autoOpenThrottlePct: 62 }, openPct: 25 },
        coldStart: { config: { enabled: true, startColdOnSpawn: false, ambientMode: 'auto', coldProtection: true, loudCatWarmup: true }, phase: 'warm' },
        raceFuel: { fuelId: 'pump_95', qualityId: 'clean', activeSource: 'stage', profile: { label: '95 RON Standard', rating: '95 RON', stoichAfr: 14.7, boostBonusPSI: 0, burnRatePct: 0, coolingPct: 0, knockResist: 1.0 }, available: [] },
        durability: { indestructibleEngine: false, indestructibleClutch: false }
      };

      scope.tel = {
        hp: 0, kw: 0, torqueNm: 0, rpm: 0, maxRPM: 6000,
        boostPSI: 0, boostBar: 0, gearIndex: 0, gearName: 'N',
        speedKmh: 0, throttlePct: 0, engineLoadPct: 0,
        fuelRateLph: 0, fuelRateL100: 0, fuelRemainingPct: 100, estimatedAfr: 14.7,
        coolantTemp: 80, oilTemp: 80, exhaustTemp: 80, cylWallTemp: 80, turboTemp: 240,
        extraHeatWatts: 0, wearPercent: 0, healthPercent: 100,
        ringWearPct: 0, bearingWearPct: 0, ignitionWearPct: 0, fiWearPct: 0,
        oilLevelPct: 100, oilQualityPct: 100, oilBurnLPer1000Km: 0, oilBurnSeverity: 0,
        oilStarvationSeverity: 0, fiBoostLossPct: 0, compRetPct: 100, knockRetardPct: 0,
        misfirePct: 0, activeFaults: [],
        stressRate: 0, knockRisk: 0, protectionStatus: 'normal', protectionReason: '', boostDeratePct: 0,
        benchmarks: {},
        revCutting: false, valveOpenPct: 25, valveFlowBonusPct: 0,
        coldPhase: 'warm', coldFactor: 0, coldTargetIdleRPM: 800, coldAmbientC: 20
      };

      scope.customDraft = {};
      scope.gearDraft = { enabled: false, values: {} };
      scope.revDraft = angular.copy(scope.ecu.revLimiter.config);
      scope.valveDraft = angular.copy(scope.ecu.exhaustValve.config);
      scope.coldDraft = angular.copy(scope.ecu.coldStart.config);
      scope.gearIndices = [1, 2, 3, 4, 5, 6];
      scope.savedProfiles = [];

      // Integrated Universal Anti-Lag System (ALS) live state
      scope.als = {
        connected: false,
        launchRpmDraft: 4000,
        data: {
          hasCombustion: false,
          hasTurbo: false,
          isDiesel: false,
          isEnabled: false,
          mode: 'off',
          modeLabel: 'OFF',
          selectedMode: 'sport',
          state: 'off',
          launchEnabled: false,
          launchRPM: 4000,
          launchRPMMin: 1500,
          launchRPMMax: 7000,
          manualHold: false,
          rollingRPM: 0,
          boostPSI: 0,
          maxBoostPSI: 15,
          targetBoostPSI: 0,
          turboRPM: 0,
          exhaustTemp: 80,
          antilagCoef: 0,
          cooldownRemaining: 0,
          thermalLoad: 0
        },
        view: {
          boostPSI: 0,
          boostBar: 0,
          boostPercent: 0,
          targetPercent: 0,
          turboRpmK: '0',
          modeLabel: 'SPORT',
          egtColor: '#e6ecf5',
          dotColor: '#64748b',
          dotGlow: 'none',
          badgeBg: 'rgba(100,116,139,0.18)',
          badgeColor: '#94a3b8',
          badgeBorder: 'rgba(100,116,139,0.35)',
          barGradient: 'linear-gradient(90deg, #0284c7, #38bdf8)'
        }
      };

      let lastSyncedAlsLaunchRpm = null;

      function refreshAlsView() {
        const d = scope.als.data;
        const v = scope.als.view;
        const maxPsi = Math.max(d.maxBoostPSI || 15, 5);
        const psi = Math.max(d.boostPSI || 0, 0);
        v.boostPSI = psi;
        v.boostBar = psi * 0.0689476;
        v.boostPercent = Math.min(Math.max((psi / maxPsi) * 100, 0), 100);
        v.targetPercent = Math.min(Math.max(((d.targetBoostPSI || 0) / maxPsi) * 100, 0), 100);
        v.turboRpmK = ((d.turboRPM || 0) / 1000).toFixed(0);
        v.modeLabel = String(d.selectedMode || 'sport').toUpperCase();
        const incomingLaunchRpm = Number(d.launchRPM || 4000);
        if (incomingLaunchRpm !== lastSyncedAlsLaunchRpm) {
          lastSyncedAlsLaunchRpm = incomingLaunchRpm;
          scope.als.launchRpmDraft = incomingLaunchRpm;
        }

        if ((d.exhaustTemp || 0) > 700) v.egtColor = '#ff4d4d';
        else if ((d.exhaustTemp || 0) > 520) v.egtColor = '#ffab2e';
        else v.egtColor = '#e6ecf5';

        const st = d.state || 'off';
        if (st === 'active') {
          v.dotColor = '#ff5722'; v.dotGlow = '0 0 8px #ff5722';
          v.badgeBg = 'rgba(255,87,34,0.22)'; v.badgeColor = '#ff784e'; v.badgeBorder = 'rgba(255,87,34,0.65)';
          v.barGradient = 'linear-gradient(90deg, #ff9800, #ff3d00)';
        } else if (st === 'launch') {
          v.dotColor = '#ffb300'; v.dotGlow = '0 0 8px #ffb300';
          v.badgeBg = 'rgba(255,179,0,0.22)'; v.badgeColor = '#ffd54f'; v.badgeBorder = 'rgba(255,179,0,0.65)';
          v.barGradient = 'linear-gradient(90deg, #ffc107, #ff5722)';
        } else if (st === 'rolling') {
          v.dotColor = '#ff1744'; v.dotGlow = '0 0 10px #ff1744';
          v.badgeBg = 'rgba(255,23,68,0.25)'; v.badgeColor = '#ff5252'; v.badgeBorder = 'rgba(255,23,68,0.75)';
          v.barGradient = 'linear-gradient(90deg, #ff5252, #ff1744)';
        } else if (st === 'manual') {
          v.dotColor = '#ff6d00'; v.dotGlow = '0 0 8px #ff6d00';
          v.badgeBg = 'rgba(255,109,0,0.22)'; v.badgeColor = '#ff9e40'; v.badgeBorder = 'rgba(255,109,0,0.65)';
          v.barGradient = 'linear-gradient(90deg, #ff9100, #ff3d00)';
        } else if (st === 'armed') {
          v.dotColor = '#22c55e'; v.dotGlow = '0 0 6px #22c55e';
          v.badgeBg = 'rgba(34,197,94,0.18)'; v.badgeColor = '#4ade80'; v.badgeBorder = 'rgba(34,197,94,0.5)';
          v.barGradient = 'linear-gradient(90deg, #0ea5e9, #22c55e)';
        } else if (st === 'standby') {
          v.dotColor = '#38bdf8'; v.dotGlow = 'none';
          v.badgeBg = 'rgba(56,189,248,0.15)'; v.badgeColor = '#7dd3fc'; v.badgeBorder = 'rgba(56,189,248,0.4)';
          v.barGradient = 'linear-gradient(90deg, #0284c7, #38bdf8)';
        } else if (st === 'cooldown') {
          v.dotColor = '#60a5fa'; v.dotGlow = '0 0 6px #60a5fa';
          v.badgeBg = 'rgba(96,165,250,0.2)'; v.badgeColor = '#93c5fd'; v.badgeBorder = 'rgba(96,165,250,0.5)';
          v.barGradient = 'linear-gradient(90deg, #3b82f6, #60a5fa)';
        } else if (st === 'noturbo') {
          v.dotColor = '#64748b'; v.dotGlow = 'none';
          v.badgeBg = 'rgba(100,116,139,0.2)'; v.badgeColor = '#94a3b8'; v.badgeBorder = 'rgba(100,116,139,0.4)';
          v.barGradient = '#475569';
        } else {
          v.dotColor = '#64748b'; v.dotGlow = 'none';
          v.badgeBg = 'rgba(100,116,139,0.18)'; v.badgeColor = '#94a3b8'; v.badgeBorder = 'rgba(100,116,139,0.35)';
          v.barGradient = 'linear-gradient(90deg, #0284c7, #38bdf8)';
        }
      }

      scope.alsHeaderBadgeText = function () {
        const d = scope.als && scope.als.data;
        if (!d) return '';
        const st = d.state || 'off';
        const speedKmh = Number(scope.tel && scope.tel.speedKmh) || 0;
        if (st === 'launch' || st === 'manual') return scope.tr('alsHdr_launch');
        if (st === 'rolling' || st === 'active') return scope.tr('alsHdr_active');
        if (d.manualHold) return speedKmh >= 12 ? scope.tr('alsHdr_active') : scope.tr('alsHdr_launch');
        if (st === 'cooldown') return scope.tr('alsHdr_cooldown');
        if (st === 'armed') return scope.tr('alsHdr_armed');
        if (st === 'standby') return scope.tr('alsHdr_standby');
        if (st === 'noturbo') return scope.tr('alsHdr_noturbo');
        if (d.launchEnabled) return scope.tr('alsHdr_launchArmed');
        return scope.tr('alsHdr_armed');
      };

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
        if (n > 0) return '+' + val;
        return String(val);
      };

      scope.formatHeatKw = function (watts) {
        const kw = (Number(watts) || 0) / 1000;
        const s = kw.toFixed(1);
        return kw > 0.05 ? '+' + s : s;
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

      scope.healthBarColor = function (pct) {
        const n = Number(pct);
        if (!Number.isFinite(n)) return '#22c55e';
        if (n >= 70) return '#22c55e';
        if (n >= 40) return '#f59e0b';
        return '#ef4444';
      };

      scope.healthBadgeClass = function (pct) {
        const n = Number(pct);
        if (!Number.isFinite(n) || n >= 70) return 'green';
        if (n >= 40) return 'amber';
        return 'red';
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

      scope.fuelCategory = function () {
        const rf = scope.ecu && scope.ecu.raceFuel;
        if (!rf) return 'normal';
        const fid = rf.fuelId || 'pump_95';
        const qid = rf.qualityId || 'clean';
        if (qid !== 'clean' || rf.activeSource === 'wear' || (rf.profile && rf.profile.tier === 'degraded')) {
          return 'poor';
        }
        if (fid === 'pump_95' || fid === 'diesel_std') {
          return 'normal';
        }
        return 'perf';
      };

      scope.fuelBadgeClass = function () {
        const cat = scope.fuelCategory();
        if (cat === 'perf') return 'blue';
        if (cat === 'poor') return 'red';
        return 'green';
      };

      scope.fuelTabDotClass = function () {
        const cat = scope.fuelCategory();
        if (cat === 'perf') return 'fuel-perf-dot';
        if (cat === 'poor') return 'fuel-poor-dot';
        return 'fuel-normal-dot';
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
        const baseTarget = scope.ecu.comparison && scope.ecu.comparison.current
          ? (scope.ecu.comparison.current.boostPSI || 0)
          : (scope.ecu.vehicleInfo.stockBoostPSI || 0);
        return scope.formatBoost(baseTarget * pct) + ' ' + scope.prefs.unitPressure.toUpperCase();
      };

      let customEditingUntil = 0;
      let gearEditingUntil = 0;
      let revEditingUntil = 0;
      let valveEditingUntil = 0;
      let customLiveTimer = null;
      let customCommitTimer = null;
      let gearLiveTimer = null;
      let gearCommitTimer = null;
      let revLiveTimer = null;
      let revCommitTimer = null;
      let valveLiveTimer = null;
      let valveCommitTimer = null;
      let alsRpmTimer = null;

      function clearEditingLocks() {
        customEditingUntil = 0;
        gearEditingUntil = 0;
        revEditingUntil = 0;
        valveEditingUntil = 0;
      }

      function syncDraftsFromState() {
        if (!scope.ecu.supported) return;
        const now = Date.now();
        scope.ui.selectedEngine = scope.ecu.engineName || 'mainEngine';
        if (now > customEditingUntil) {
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
        }

        const maxG = Math.max(1, Math.min(18, Number(scope.ecu.vehicleInfo.maxGearIndex) || 6));
        scope.gearIndices = [];
        for (let g = 1; g <= maxG; g++) {
          scope.gearIndices.push(g);
        }
        if (now > gearEditingUntil) {
          scope.gearDraft.enabled = !!(scope.ecu.activeConfig && scope.ecu.activeConfig.gearBoostEnabled);
          scope.gearDraft.values = {};
          const gb = (scope.ecu.activeConfig && scope.ecu.activeConfig.gearBoostPct) || {};
          for (let g = 1; g <= maxG; g++) {
            scope.gearDraft.values[g] = Number(gb[g] !== undefined ? gb[g] : (gb[String(g)] !== undefined ? gb[String(g)] : 100));
          }
        }

        if (now > revEditingUntil && scope.ecu.revLimiter && scope.ecu.revLimiter.config) {
          scope.revDraft = angular.copy(scope.ecu.revLimiter.config);
          scope.revDraft.cutRateHz = scope.revDraft.cutRateHz !== undefined ? Number(scope.revDraft.cutRateHz) : 16;
          scope.revDraft.rpmDrop = scope.revDraft.rpmDrop !== undefined ? Number(scope.revDraft.rpmDrop) : 180;
          scope.revDraft.flameIntensityPct = scope.revDraft.flameIntensityPct !== undefined ? Number(scope.revDraft.flameIntensityPct) : 0;
          scope.revDraft.soundVolumePct = scope.revDraft.soundVolumePct !== undefined ? Number(scope.revDraft.soundVolumePct) : 85;
        }
        if (now > valveEditingUntil && scope.ecu.exhaustValve && scope.ecu.exhaustValve.config) {
          scope.valveDraft = angular.copy(scope.ecu.exhaustValve.config);
          scope.valveDraft.manualPct = scope.valveDraft.manualPct !== undefined ? Number(scope.valveDraft.manualPct) : 50;
          scope.valveDraft.autoOpenRPM = scope.valveDraft.autoOpenRPM !== undefined ? Number(scope.valveDraft.autoOpenRPM) : 3400;
          scope.valveDraft.autoOpenThrottlePct = scope.valveDraft.autoOpenThrottlePct !== undefined ? Number(scope.valveDraft.autoOpenThrottlePct) : 62;
        }
        if (scope.ecu.coldStart && scope.ecu.coldStart.config) {
          scope.coldDraft = angular.copy(scope.ecu.coldStart.config);
        }
        const avail = (scope.ecu.raceFuel && Array.isArray(scope.ecu.raceFuel.available)) ? scope.ecu.raceFuel.available : [];
        scope.stageFuels = avail.filter(f => f.tier !== 'degraded');
        scope.degradedFuels = avail.filter(f => f.tier === 'degraded');
        scope.perfFuels = avail.filter(f => f.tier !== 'degraded' && f.id !== 'pump_95' && f.id !== 'diesel_std');
        scope.normalFuels = avail.filter(f => f.id === 'pump_95' || f.id === 'diesel_std');
        scope.poorFuels = avail.filter(f => f.tier === 'degraded');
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

        ctx.strokeStyle = 'rgba(255,255,255,0.07)';
        ctx.lineWidth = 1;
        ctx.font = '9px Roboto Mono, monospace';
        for (let i = 0; i <= 4; i++) {
          const y = pad.top + (plotH * i) / 4;
          ctx.beginPath();
          ctx.moveTo(pad.left, y);
          ctx.lineTo(w - pad.right, y);
          ctx.stroke();

          ctx.fillStyle = '#38e2ff';
          ctx.textAlign = 'right';
          ctx.fillText(String(Math.round(maxTq * (1 - i / 4))), pad.left - 4, y + 3);

          ctx.fillStyle = '#ff8c3a';
          ctx.textAlign = 'left';
          ctx.fillText(String(Math.round(maxHP * (1 - i / 4))), w - pad.right + 4, y + 3);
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

        plotLine(stockPts, p => p.torque, maxTq, 'rgba(56, 226, 255, 0.42)', true, 1.5);
        plotLine(stockPts, p => p.power * pwMult, maxHP, 'rgba(255, 106, 0, 0.45)', true, 1.5);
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
        if (tab === 'dyno') $timeout(drawStaticDyno, 40);
      };

      scope.refreshVehicle = function () {
        runGeLua('if extensions.universalEcuManager then extensions.universalEcuManager.requestManagerData() end');
        runVlua('if extensions.universalEcu then extensions.universalEcu.requestState() end');
        runVlua('if extensions.antiLagSystem then extensions.antiLagSystem.requestState() end');
      };

      // ==================== INTEGRATED ALS ACTIONS ====================
      scope.refreshAls = function () {
        runVlua('if extensions.antiLagSystem then extensions.antiLagSystem.requestState() end');
      };

      scope.toggleAls = function () {
        runVlua('if extensions.antiLagSystem then extensions.antiLagSystem.toggleEnabled() end');
      };

      scope.cycleAlsMode = function () {
        runVlua('if extensions.antiLagSystem then extensions.antiLagSystem.cycleMode() end');
      };

      scope.setAlsMode = function (modeId) {
        runVlua(`if extensions.antiLagSystem then extensions.antiLagSystem.setMode(${JSON.stringify(modeId)}) end`);
      };

      scope.toggleAlsLaunch = function () {
        runVlua('if extensions.antiLagSystem then extensions.antiLagSystem.toggleLaunchControl() end');
      };

      scope.changeAlsRpm = function (delta) {
        runVlua(`if extensions.antiLagSystem then extensions.antiLagSystem.changeLaunchRPM(${Number(delta) || 0}) end`);
      };

      scope.applyAlsLaunchRpm = function () {
        const rpm = Number(scope.als.launchRpmDraft);
        if (!Number.isFinite(rpm)) return;
        runVlua(`if extensions.antiLagSystem then extensions.antiLagSystem.setLaunchRPM(${rpm}, true) end`);
        if (alsRpmTimer) $timeout.cancel(alsRpmTimer);
        alsRpmTimer = $timeout(function () {
          const finalRpm = Number(scope.als.launchRpmDraft);
          if (Number.isFinite(finalRpm)) {
            runVlua(`if extensions.antiLagSystem then extensions.antiLagSystem.setLaunchRPM(${finalRpm}, false) end`);
          }
        }, 260);
      };

      scope.selectEngine = function () {
        clearEditingLocks();
        runVlua(`if extensions.universalEcu then extensions.universalEcu.selectEngine(${JSON.stringify(scope.ui.selectedEngine)}) end`);
      };

      scope.selectStage = function (stageId) {
        clearEditingLocks();
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setStage(${JSON.stringify(stageId)}, true) end`);
      };

      scope.toggleIndestructibleEngine = function () {
        if (!scope.ecu.durability) scope.ecu.durability = { indestructibleEngine: false, indestructibleClutch: false };
        const nextVal = !scope.ecu.durability.indestructibleEngine;
        scope.ecu.durability.indestructibleEngine = nextVal;
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setDurabilityConfig({indestructibleEngine=${nextVal ? 'true' : 'false'}}, true) end`);
      };

      scope.toggleIndestructibleClutch = function () {
        if (!scope.ecu.durability) scope.ecu.durability = { indestructibleEngine: false, indestructibleClutch: false };
        const nextVal = !scope.ecu.durability.indestructibleClutch;
        scope.ecu.durability.indestructibleClutch = nextVal;
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setDurabilityConfig({indestructibleClutch=${nextVal ? 'true' : 'false'}}, true) end`);
      };

      function formatCustomFieldToast(field) {
        const u = scope.prefs.unitPressure.toUpperCase();
        const d = scope.customDraft;
        if (field === 'torqueLowPct') return `MAP: ${scope.tr('torqueLow')} → ${Number(d.torqueLowPct).toFixed(1)}%`;
        if (field === 'torqueMidPct') return `MAP: ${scope.tr('torqueMid')} → ${Number(d.torqueMidPct).toFixed(1)}%`;
        if (field === 'torqueHighPct') return `MAP: ${scope.tr('torqueHigh')} → ${Number(d.torqueHighPct).toFixed(1)}%`;
        if (field === 'globalTorquePct') return `MAP: ${scope.tr('globalTrim')} → ${Number(d.globalTorquePct).toFixed(1)}%`;
        if (field === 'turboTargetPSI') return `MAP: ${scope.tr('targetBoost')} → ${scope.formatBoost(d.turboTargetPSI)} ${u}`;
        if (field === 'turboSpoolGainPct') return `MAP: ${scope.tr('spoolGain')} → ${Number(d.turboSpoolGainPct)}%`;
        if (field === 'scPulleyRatioPct') return `MAP: ${scope.tr('scPulley')} → ${Number(d.scPulleyRatioPct)}%`;
        if (field === 'scBypassPSI') return `MAP: ${scope.tr('scBypass')} → ${scope.formatBoost(d.scBypassPSI)} ${u}`;
        if (field === 'revLimiterRPM') return `MAP: ${scope.tr('revLimiter')} → ${Number(d.revLimiterRPM)} RPM`;
        if (field === 'throttleResponsePct') return `MAP: ${scope.tr('throttleResp')} → ${Number(d.throttleResponsePct)}%`;
        if (field === 'fuelEnrichmentPct') return `MAP: ${scope.tr('fuelEnrich')} → ${scope.signed(d.fuelEnrichmentPct)}%`;
        return 'MAP';
      }

      scope.seedCustom = function (presetId) {
        const p = scope.ecu.calibration && scope.ecu.calibration.presets && scope.ecu.calibration.presets[presetId];
        if (!p) return;
        customEditingUntil = 0;
        scope.customDraft = angular.copy(p);
        scope.customDraft.stageId = 'custom';
        const msg = scope.prefs.lang === 'tr'
          ? `MAP: ${String(presetId).toUpperCase()} tabanı uygulandı`
          : `MAP: Applied ${String(presetId).toUpperCase()} base`;
        scope.applyCustomDraft(true, msg);
      };

      scope.setAfterfireLevel = function (lvl) {
        scope.customDraft.afterfireLevel = Number(lvl) || 0;
        const labels = [scope.tr('afterfireOff'), scope.tr('afterfireMild'), scope.tr('afterfireSport'), scope.tr('afterfireRace')];
        const msg = `MAP: ${scope.tr('afterfire')} → ${labels[scope.customDraft.afterfireLevel] || lvl}`;
        scope.applyCustomDraft(true, msg);
      };

      scope.onCustomSliderChange = function (field) {
        customEditingUntil = Date.now() + 700;
        if (customLiveTimer) $timeout.cancel(customLiveTimer);
        if (customCommitTimer) $timeout.cancel(customCommitTimer);
        customLiveTimer = $timeout(function () {
          scope.applyCustomDraft(false, false);
        }, 80);
        customCommitTimer = $timeout(function () {
          customEditingUntil = Date.now() + 250;
          scope.applyCustomDraft(true, formatCustomFieldToast(field));
        }, 280);
      };

      scope.copyCurrentToCustom = function () {
        clearEditingLocks();
        const curId = (scope.ecu.activeConfig && scope.ecu.activeConfig.stageId) || 'stage1';
        if (curId !== 'custom') {
          runVlua(`if extensions.universalEcu then extensions.universalEcu.copyPresetToCustom(${JSON.stringify(curId)}) end`);
        }
        scope.ui.tab = 'custom';
      };

      scope.applyCustomDraft = function (saveToDisk, toastMsg) {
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
          throttleResponsePct: Number(scope.customDraft.throttleResponsePct),
          fuelEnrichmentPct: Number(scope.customDraft.fuelEnrichmentPct),
          afterfireLevel: Number(scope.customDraft.afterfireLevel || 0),
          gearBoostEnabled: !!scope.gearDraft.enabled,
          gearBoostPct: scope.gearDraft.values,
          thermalProtectionMode: scope.ecu.activeConfig.thermalProtectionMode || 'balanced'
        };
        const shouldSave = saveToDisk !== false;
        const luaToast = (typeof toastMsg === 'string' && toastMsg.length > 0)
          ? JSON.stringify(toastMsg)
          : (toastMsg === false ? 'false' : 'true');
        runVlua(`if extensions.universalEcu then extensions.universalEcu.applyCustomMap(${jsToLua(payload)}, ${shouldSave ? 'true' : 'false'}, ${luaToast}) end`);
      };

      scope.toggleGearBoostEnabled = function () {
        gearEditingUntil = 0;
        scope.gearDraft.enabled = !scope.gearDraft.enabled;
        const msg = scope.prefs.lang === 'tr'
          ? `Vites Bazlı Boost: ${scope.gearDraft.enabled ? 'AÇIK' : 'KAPALI'}`
          : `Per-Gear Boost: ${scope.gearDraft.enabled ? 'ON' : 'OFF'}`;
        scope.applyGearDraft(msg);
      };

      scope.applyGearPreset = function (mode) {
        gearEditingUntil = 0;
        scope.gearDraft.enabled = true;
        for (const g of scope.gearIndices) {
          if (mode === 'flat') scope.gearDraft.values[g] = 100;
          else if (mode === 'wet') scope.gearDraft.values[g] = g === 1 ? 55 : (g === 2 ? 70 : (g === 3 ? 85 : 100));
          else if (mode === 'street') scope.gearDraft.values[g] = g === 1 ? 75 : (g === 2 ? 88 : (g === 3 ? 96 : 100));
          else if (mode === 'drag') scope.gearDraft.values[g] = g === 1 ? 85 : (g === 2 ? 95 : 105);
        }
        const presetNames = {
          wet: scope.tr('gearRampWet'),
          street: scope.tr('gearRampStreet'),
          drag: scope.tr('gearRampDrag'),
          flat: scope.tr('gearRampFlat')
        };
        const msg = `${scope.tr('gearBoostEnable')}: ${presetNames[mode] || mode}`;
        scope.applyGearDraft(msg);
      };

      scope.onGearSliderChange = function (g) {
        gearEditingUntil = Date.now() + 700;
        if (gearLiveTimer) $timeout.cancel(gearLiveTimer);
        if (gearCommitTimer) $timeout.cancel(gearCommitTimer);
        gearLiveTimer = $timeout(function () {
          scope.applyGearDraft(false);
        }, 80);
        gearCommitTimer = $timeout(function () {
          gearEditingUntil = Date.now() + 250;
          const pct = Number(scope.gearDraft.values[g] || 100);
          const msg = scope.prefs.lang === 'tr'
            ? `Vites Boost G${g} → %${pct} (${scope.gearTargetBoostText(g)})`
            : `Gear Boost G${g} → ${pct}% (${scope.gearTargetBoostText(g)})`;
          scope.applyGearDraft(msg);
        }, 280);
      };

      scope.applyGearDraft = function (toastMsg) {
        const cleanGears = {};
        for (const g of scope.gearIndices) {
          cleanGears[g] = Number(scope.gearDraft.values[g] || 100);
        }
        const luaToast = (typeof toastMsg === 'string' && toastMsg.length > 0)
          ? JSON.stringify(toastMsg)
          : (toastMsg === false ? 'false' : 'nil');
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setGearBoost(${scope.gearDraft.enabled ? 'true' : 'false'}, ${jsToLua(cleanGears)}, ${luaToast}) end`);
      };

      // ==================== v1.0 PRO ACTIONS (LIVE AUTO-APPLY) ====================
      scope.pickRevStyle = function (styleId) {
        revEditingUntil = 0;
        scope.revDraft.style = styleId;
        if (REV_DEFAULTS[styleId]) {
          scope.revDraft.cutRateHz = REV_DEFAULTS[styleId].cutRateHz;
          scope.revDraft.rpmDrop = REV_DEFAULTS[styleId].rpmDrop;
        }
        let msg;
        if (styleId === 'limiter_delete') {
          msg = scope.prefs.lang === 'tr'
            ? 'Devir Kesici: LIMITER DELETE (Kesici İptal)'
            : 'Rev Limiter: LIMITER DELETE (No Cut)';
        } else {
          msg = scope.prefs.lang === 'tr'
            ? `Devir Kesici: ${scope.tr('rev_' + styleId)} (${scope.revDraft.cutRateHz} Hz)`
            : `Rev Limiter: ${scope.tr('rev_' + styleId)} (${scope.revDraft.cutRateHz} Hz)`;
        }
        scope.applyRevDraft(true, msg);
      };

      scope.onRevBankChange = function () {
        revEditingUntil = 0;
        const msg = `${scope.tr('revSoundBank')}: ${String(scope.revDraft.soundBank || 'auto').toUpperCase()}`;
        scope.applyRevDraft(true, msg);
      };

      scope.onRevSliderChange = function (field) {
        revEditingUntil = Date.now() + 700;
        if (revLiveTimer) $timeout.cancel(revLiveTimer);
        if (revCommitTimer) $timeout.cancel(revCommitTimer);
        revLiveTimer = $timeout(function () {
          scope.applyRevDraft(false, null);
        }, 80);
        revCommitTimer = $timeout(function () {
          revEditingUntil = Date.now() + 250;
          let msg = '';
          if (field === 'cutRateHz') msg = `${scope.tr('revCutRate')}: ${scope.revDraft.cutRateHz} Hz`;
          else if (field === 'rpmDrop') msg = `${scope.tr('revRpmBounce')}: ${scope.revDraft.rpmDrop} RPM`;
          else if (field === 'flameIntensityPct') msg = `${scope.tr('revFlame')}: ${scope.revDraft.flameIntensityPct}%`;
          else if (field === 'soundVolumePct') msg = `${scope.tr('revVol')}: ${scope.revDraft.soundVolumePct}%`;
          scope.applyRevDraft(true, msg);
        }, 280);
      };

      scope.applyRevDraft = function (showToast, toastMsg) {
        const payload = {
          style: String(scope.revDraft.style || 'oem_fuel'),
          soundBank: String(scope.revDraft.soundBank || 'auto'),
          cutRateHz: scope.revDraft.cutRateHz !== undefined ? Number(scope.revDraft.cutRateHz) : 16,
          rpmDrop: scope.revDraft.rpmDrop !== undefined ? Number(scope.revDraft.rpmDrop) : 180,
          flameIntensityPct: scope.revDraft.flameIntensityPct !== undefined ? Number(scope.revDraft.flameIntensityPct) : 0,
          soundVolumePct: scope.revDraft.soundVolumePct !== undefined ? Number(scope.revDraft.soundVolumePct) : 85
        };
        const luaToast = (typeof toastMsg === 'string' && toastMsg.length > 0) ? JSON.stringify(toastMsg) : 'nil';
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setRevLimiterConfig(${jsToLua(payload)}, ${showToast !== false ? 'true' : 'false'}, ${luaToast}) end`);
      };

      scope.pickValveMode = function (mode) {
        valveEditingUntil = 0;
        scope.valveDraft.mode = mode;
        const msg = scope.prefs.lang === 'tr'
          ? `Egzoz Valfi: ${scope.tr('vmode_' + mode)}`
          : `Exhaust Valve: ${scope.tr('vmode_' + mode)}`;
        scope.applyValveDraft(true, msg);
      };

      scope.pickValveTone = function (tone) {
        valveEditingUntil = 0;
        scope.valveDraft.tone = tone;
        const msg = `${scope.tr('valveTone')}: ${scope.tr('vtone_' + tone)}`;
        scope.applyValveDraft(true, msg);
      };

      scope.onValveSliderChange = function (field) {
        valveEditingUntil = Date.now() + 700;
        if (valveLiveTimer) $timeout.cancel(valveLiveTimer);
        if (valveCommitTimer) $timeout.cancel(valveCommitTimer);
        valveLiveTimer = $timeout(function () {
          scope.applyValveDraft(false, null);
        }, 80);
        valveCommitTimer = $timeout(function () {
          valveEditingUntil = Date.now() + 250;
          let msg = '';
          if (field === 'manualPct') msg = `${scope.tr('valveManualPct')}: ${scope.valveDraft.manualPct}%`;
          else if (field === 'autoOpenRPM') msg = `${scope.tr('valveAutoRpm')}: ${scope.valveDraft.autoOpenRPM} RPM`;
          else if (field === 'autoOpenThrottlePct') msg = `${scope.tr('valveAutoThr')}: ${scope.valveDraft.autoOpenThrottlePct}%`;
          scope.applyValveDraft(true, msg);
        }, 280);
      };

      scope.applyValveDraft = function (showToast, toastMsg) {
        const payload = {
          mode: String(scope.valveDraft.mode || 'comfort'),
          tone: String(scope.valveDraft.tone || 'oem'),
          manualPct: scope.valveDraft.manualPct !== undefined ? Number(scope.valveDraft.manualPct) : 50,
          autoOpenRPM: scope.valveDraft.autoOpenRPM !== undefined ? Number(scope.valveDraft.autoOpenRPM) : 3400,
          autoOpenThrottlePct: scope.valveDraft.autoOpenThrottlePct !== undefined ? Number(scope.valveDraft.autoOpenThrottlePct) : 62
        };
        const luaToast = (typeof toastMsg === 'string' && toastMsg.length > 0) ? JSON.stringify(toastMsg) : 'nil';
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setExhaustValveConfig(${jsToLua(payload)}, ${showToast !== false ? 'true' : 'false'}, ${luaToast}) end`);
      };

      scope.selectRaceFuel = function (fuelId) {
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setRaceFuel(${JSON.stringify(fuelId)}, true) end`);
      };

      scope.selectFuelQuality = function (qualityId) {
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setFuelQuality(${JSON.stringify(qualityId)}, true) end`);
      };

      scope.toggleDegradedFuel = function (fuelId) {
        if (scope.ecu.raceFuel && scope.ecu.raceFuel.fuelId === fuelId && scope.ecu.raceFuel.qualityId === 'clean') {
          scope.clearDegradedFuel();
          return;
        }
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setRaceFuel(${JSON.stringify(fuelId)}, true) end`);
      };

      scope.toggleFuelQuality = function (qualityId) {
        const nextQ = (scope.ecu.raceFuel && scope.ecu.raceFuel.qualityId === qualityId) ? 'clean' : qualityId;
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setFuelQuality(${JSON.stringify(nextQ)}, true) end`);
      };

      scope.clearDegradedFuel = function () {
        runVlua('if extensions.universalEcu then extensions.universalEcu.clearDegradedFuel() end');
      };

      scope.setWearRate = function (mode) {
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setWearConfig({wearRateMode=${JSON.stringify(mode)}}) end`);
      };

      scope.setOilGrade = function (grade) {
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setWearConfig({oilGrade=${JSON.stringify(grade)}}) end`);
      };

      scope.changeOil = function () {
        runVlua('if extensions.universalEcu then extensions.universalEcu.changeOil() end');
      };

      scope.serviceIgnition = function () {
        runVlua('if extensions.universalEcu then extensions.universalEcu.serviceIgnition() end');
      };

      scope.serviceRingsAndSeals = function () {
        runVlua('if extensions.universalEcu then extensions.universalEcu.serviceRingsAndSeals() end');
      };

      scope.applyWearPreset = function (presetId) {
        runVlua(`if extensions.universalEcu then extensions.universalEcu.applyWearPreset(${JSON.stringify(presetId)}) end`);
      };

      scope.toggleColdField = function (field) {
        scope.coldDraft[field] = !scope.coldDraft[field];
        const fieldKeys = {
          enabled: 'coldEnable',
          startColdOnSpawn: 'coldOnSpawn',
          coldProtection: 'coldGuard',
          loudCatWarmup: 'coldBark'
        };
        const label = scope.tr(fieldKeys[field] || 'coldTitle');
        const stateTxt = scope.coldDraft[field]
          ? (scope.prefs.lang === 'tr' ? 'AÇIK' : 'ON')
          : (scope.prefs.lang === 'tr' ? 'KAPALI' : 'OFF');
        scope.applyColdDraft(`Cold Start: ${label} → ${stateTxt}`);
      };

      scope.setColdAmbient = function (mode) {
        scope.coldDraft.ambientMode = mode;
        const labels = { auto: 'AUTO', mild: '16°C', chilly: '4°C', freezing: '-10°C' };
        scope.applyColdDraft(`Cold Start (${scope.tr('coldClimate')}): ${labels[mode] || mode}`);
      };

      scope.applyColdDraft = function (toastMsg) {
        const payload = {
          enabled: !!scope.coldDraft.enabled,
          startColdOnSpawn: !!scope.coldDraft.startColdOnSpawn,
          ambientMode: String(scope.coldDraft.ambientMode || 'auto'),
          coldProtection: !!scope.coldDraft.coldProtection,
          loudCatWarmup: !!scope.coldDraft.loudCatWarmup
        };
        const luaToast = (typeof toastMsg === 'string' && toastMsg.length > 0) ? JSON.stringify(toastMsg) : 'nil';
        runVlua(`if extensions.universalEcu then extensions.universalEcu.setColdStartConfig(${jsToLua(payload)}, ${luaToast}) end`);
      };

      scope.triggerColdStart = function (stopEngine) {
        runVlua(`if extensions.universalEcu then extensions.universalEcu.triggerColdStart(${stopEngine ? 'true' : 'false'}) end`);
      };

      // ==================== HEALTH / PROFILE ACTIONS ====================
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
        clearEditingLocks();
        runVlua('if extensions.universalEcu then extensions.universalEcu.resetProfileToFactory() end');
      };

      scope.deleteSavedProfile = function (key) {
        runGeLua(`if extensions.universalEcuManager then extensions.universalEcuManager.deleteProfile(${JSON.stringify(key)}) end`);
      };

      scope.toggleCompactMenu = function () {
        scope.ui.compact = !scope.ui.compact;
        scope.prefs.compact = scope.ui.compact;
        const msg = scope.ui.compact
          ? (scope.prefs.lang === 'tr' ? 'ECU: Alt menü kapatıldı (kompakt HUD)' : 'ECU: Menu collapsed (compact HUD)')
          : (scope.prefs.lang === 'tr' ? 'ECU: Alt menü açıldı' : 'ECU: Menu expanded');
        runGeLua(`if extensions.universalEcuManager then extensions.universalEcuManager.setUiPrefs(${jsToLua(scope.prefs)}, ${JSON.stringify(msg)}, "cogs") end`);
        if (!scope.ui.compact && scope.ui.tab === 'dyno') $timeout(drawStaticDyno, 40);
      };

      scope.toggleLang = function () {
        scope.prefs.lang = scope.prefs.lang === 'en' ? 'tr' : 'en';
        const msg = scope.prefs.lang === 'tr' ? 'ECU Dil: Türkçe (TR)' : 'ECU Language: English (EN)';
        runGeLua(`if extensions.universalEcuManager then extensions.universalEcuManager.setUiPrefs(${jsToLua(scope.prefs)}, ${JSON.stringify(msg)}, "cogs") end`);
      };

      scope.toggleUnits = function () {
        if (scope.prefs.unitPressure === 'psi') {
          scope.prefs.unitPressure = 'bar';
          scope.prefs.unitPower = 'kw';
        } else {
          scope.prefs.unitPressure = 'psi';
          scope.prefs.unitPower = 'hp';
        }
        const unitStr = `${scope.prefs.unitPressure.toUpperCase()} / ${scope.prefs.unitPower.toUpperCase()}`;
        const msg = scope.prefs.lang === 'tr' ? `ECU Birimler: ${unitStr}` : `ECU Units: ${unitStr}`;
        runGeLua(`if extensions.universalEcuManager then extensions.universalEcuManager.setUiPrefs(${jsToLua(scope.prefs)}, ${JSON.stringify(msg)}, "cogs") end`);
        if (scope.ui.tab === 'dyno') $timeout(drawStaticDyno, 20);
      };

      // ==================== BEAMNG EVENT LISTENERS ====================
      scope.$on('UniversalEcuState', function (_, data) {
        scope.$evalAsync(function () {
          if (!data) return;
          scope.ecu = data;
          if (data.benchmarks) scope.tel.benchmarks = data.benchmarks;
          if (data.wear) {
            scope.tel.wearPercent = data.wear.wearPercent;
            scope.tel.healthPercent = data.wear.healthPercent;
            scope.tel.ringWearPct = data.wear.ringWearPct || 0;
            scope.tel.bearingWearPct = data.wear.bearingWearPct || 0;
            scope.tel.ignitionWearPct = data.wear.ignitionWearPct || 0;
            scope.tel.fiWearPct = data.wear.fiWearPct || 0;
            scope.tel.oilLevelPct = data.wear.oilLevelPct !== undefined ? data.wear.oilLevelPct : 100;
            scope.tel.oilQualityPct = data.wear.oilQualityPct !== undefined ? data.wear.oilQualityPct : 100;
            scope.tel.oilBurnLPer1000Km = data.wear.oilBurnLPer1000Km || 0;
            scope.tel.oilBurnSeverity = data.wear.oilBurnSeverity || 0;
            scope.tel.fiBoostLossPct = data.wear.fiBoostLossPct || 0;
            scope.tel.compRetPct = data.wear.powerCoef !== undefined ? data.wear.powerCoef : 100;
            scope.tel.activeFaults = data.wear.activeFaults || [];
          }
          if (data.exhaustValve) scope.tel.valveOpenPct = data.exhaustValve.openPct;
          if (data.coldStart) scope.tel.coldPhase = data.coldStart.phase;
          syncDraftsFromState();
          if (scope.ui.tab === 'dyno') $timeout(drawStaticDyno, 25);
        });
      });

      scope.$on('UniversalEcuTelemetry', function (_, data) {
        scope.$evalAsync(function () {
          if (!data) return;
          Object.assign(scope.tel, data);
          if (scope.ui.tab === 'dyno') drawLiveRpmCursor();
        });
      });

      scope.$on('UniversalEcuPrefs', function (_, data) {
        scope.$evalAsync(function () {
          if (data && typeof data === 'object') {
            Object.assign(scope.prefs, data);
            if (typeof data.compact === 'boolean') {
              scope.ui.compact = data.compact;
            }
            if (!scope.ui.compact && scope.ui.tab === 'dyno') $timeout(drawStaticDyno, 25);
          }
        });
      });

      scope.$on('UniversalEcuUiVisibility', function (_, data) {
        scope.$evalAsync(function () {
          if (data && typeof data.hidden === 'boolean') {
            scope.ui.hidden = data.hidden;
            if (!scope.ui.hidden && scope.ui.tab === 'dyno') {
              $timeout(drawStaticDyno, 40);
            }
          }
        });
      });

      scope.$on('UniversalEcuProfiles', function (_, data) {
        scope.$evalAsync(function () {
          scope.savedProfiles = (data && Array.isArray(data.profiles)) ? data.profiles : [];
        });
      });

      scope.$on('AntiLagSystemState', function (_, payload) {
        scope.$evalAsync(function () {
          if (!payload) return;
          scope.als.connected = true;
          Object.assign(scope.als.data, payload);
          refreshAlsView();
        });
      });

      scope.$on('VehicleFocusChanged', function () {
        clearEditingLocks();
        scope.als.connected = false;
        $timeout(scope.refreshVehicle, 80);
      });

      scope.$on('VehicleChange', function () {
        clearEditingLocks();
        scope.als.connected = false;
        $timeout(scope.refreshVehicle, 120);
      });

      scope.$on('app:resized', function () {
        if (scope.ui.tab === 'dyno') $timeout(drawStaticDyno, 30);
      });

      scope.$on('$destroy', function () {
        const timers = [customLiveTimer, customCommitTimer, gearLiveTimer, gearCommitTimer, revLiveTimer, revCommitTimer, valveLiveTimer, valveCommitTimer, alsRpmTimer];
        for (const t of timers) {
          if (t) $timeout.cancel(t);
        }
      });

      $timeout(scope.refreshVehicle, 150);
    }
  };
}]);
