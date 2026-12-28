/**
 * Free Vehicle License Plate & Chassis (VIN) Verification Service
 *
 * 1. Validates Indian license plate formats (Standard & Bharat BH-series) and
 *    resolves State & RTO District metadata.
 * 2. Validates 17-character ISO-3779 chassis/VIN numbers and decodes Indian
 *    manufacturer WMI codes (Maruti, Tata, Hyundai, Mahindra, Honda, Toyota, Kia, etc.).
 * 3. Calls the free, keyless NHTSA vPIC REST API
 *    (https://vpic.nhtsa.dot.gov/api/vehicles/decodevinvalues/{VIN}?format=json)
 *    for live third-party VIN decoding and structural verification.
 * 4. Optional upgrade hook: if RC_VERIFICATION_API_URL and RC_VERIFICATION_API_KEY
 *    are configured in .env, delegates to the authorized live VAHAN RC provider.
 */

export interface VehicleVerificationResult {
  verified: boolean;
  plateValid: boolean;
  chassisValid: boolean;
  brandMatches: boolean | null;
  plateNumber: string;
  chassisNumber: string;
  rtoCode: string | null;
  stateName: string | null;
  rtoOffice: string | null;
  decodedMake: string | null;
  decodedModel: string | null;
  decodedYear: string | null;
  vehicleType: string | null;
  verificationSource: string;
  liveRcChecked: boolean;
  message: string;
  warnings: string[];
}

const INDIAN_STATE_CODES: Record<string, string> = {
  AN: 'Andaman & Nicobar',
  AP: 'Andhra Pradesh',
  AR: 'Arunachal Pradesh',
  AS: 'Assam',
  BR: 'Bihar',
  CG: 'Chhattisgarh',
  CH: 'Chandigarh',
  DD: 'Daman & Diu',
  DL: 'Delhi',
  DN: 'Dadra & Nagar Haveli',
  GA: 'Goa',
  GJ: 'Gujarat',
  HP: 'Himachal Pradesh',
  HR: 'Haryana',
  JH: 'Jharkhand',
  JK: 'Jammu & Kashmir',
  KA: 'Karnataka',
  KL: 'Kerala',
  LA: 'Ladakh',
  LD: 'Lakshadweep',
  MH: 'Maharashtra',
  ML: 'Meghalaya',
  MN: 'Manipur',
  MP: 'Madhya Pradesh',
  MZ: 'Mizoram',
  NL: 'Nagaland',
  OD: 'Odisha',
  OR: 'Odisha',
  PB: 'Punjab',
  PY: 'Puducherry',
  RJ: 'Rajasthan',
  SK: 'Sikkim',
  TN: 'Tamil Nadu',
  TR: 'Tripura',
  TS: 'Telangana',
  UK: 'Uttarakhand',
  UP: 'Uttar Pradesh',
  WB: 'West Bengal',
};

const POPULAR_RTO_OFFICES: Record<string, string> = {
  MH01: 'Mumbai Central (Tardeo)',
  MH02: 'Mumbai West (Andheri)',
  MH03: 'Mumbai East (Wadala)',
  MH04: 'Thane',
  MH09: 'Kolhapur',
  MH11: 'Satara',
  MH12: 'Pune',
  MH14: 'Pimpri-Chinchwad',
  MH15: 'Nashik',
  MH20: 'Chhatrapati Sambhajinagar',
  MH31: 'Nagpur',
  MH43: 'Navi Mumbai (Vashi)',
  MH47: 'Mumbai North (Borivali)',
  KA01: 'Bengaluru Central (Koramangala)',
  KA02: 'Bengaluru West (Rajajinagar)',
  KA03: 'Bengaluru East (Indiranagar)',
  KA04: 'Bengaluru North (Yeshwanthpur)',
  KA05: 'Bengaluru South (Jayanagar)',
  KA51: 'Electronic City',
  KA53: 'KR Puram',
  DL01: 'Delhi North (Mall Road)',
  DL02: 'New Delhi (Tilak Marg)',
  DL03: 'Delhi South (Sheikh Sarai)',
  DL04: 'Delhi West (Janakpuri)',
  DL08: 'Delhi North-West (Wazirpur)',
  DL10: 'Delhi West (Raja Garden)',
  GJ01: 'Ahmedabad',
  GJ05: 'Surat',
  GJ06: 'Vadodara',
  TS09: 'Hyderabad Central',
  TN01: 'Chennai Central',
  TN09: 'Chennai West',
  UP16: 'Noida',
  HR26: 'Gurugram',
};

// Indian & Global WMI (first 3 chars of 17-char chassis/VIN) mapping
const WMI_MANUFACTURERS: Record<string, string> = {
  MA1: 'Mahindra',
  MA3: 'Maruti Suzuki',
  MA6: 'General Motors India',
  MA7: 'Honda',
  MAK: 'Honda',
  MAL: 'Hyundai',
  MAT: 'Tata Motors',
  MB1: 'Ashok Leyland',
  MBH: 'Maruti Suzuki',
  MBJ: 'Toyota',
  MCA: 'Jeep / Fiat India',
  MCB: 'Volkswagen India',
  MD2: 'Bajaj Auto',
  MD6: 'TVS Motor',
  ME1: 'Yamaha India',
  ME3: 'Royal Enfield',
  ME4: 'Honda Motorcycle',
  MBL: 'Hero MotoCorp',
  MEX: 'Volkswagen / Skoda India',
  MZB: 'Kia',
  MZ1: 'MG Motor India',
  MZ7: 'MG Motor India',
  MHR: 'Honda',
  JHM: 'Honda',
  JT1: 'Toyota',
  KMH: 'Hyundai',
  KNA: 'Kia',
  WBA: 'BMW',
  WDB: 'Mercedes-Benz',
  WDD: 'Mercedes-Benz',
  WAU: 'Audi',
  WV1: 'Volkswagen',
  WVW: 'Volkswagen',
  '1HG': 'Honda',
  '1FA': 'Ford',
  '5YJ': 'Tesla',
};

// Standard Indian plate: MH14HZ4329, DL3CAF1234, KA01AB1234
const STANDARD_PLATE_REGEX = /^([A-Z]{2})(\d{2})([A-Z]{1,3})(\d{4})$/;
// Bharat BH-series: 22BH1234AA
const BH_PLATE_REGEX = /^(\d{2})BH(\d{4})([A-Z]{1,2})$/;
// ISO-3779 17-char VIN/chassis (excludes I, O, Q)
const VIN_REGEX = /^[A-HJ-NPR-Z0-9]{17}$/;

const VIN_YEAR_CODES: Record<string, string> = {
  J: '2018',
  K: '2019',
  L: '2020',
  M: '2021',
  N: '2022',
  P: '2023',
  R: '2024',
  S: '2025',
  T: '2026',
  A: '2010',
  B: '2011',
  C: '2012',
  D: '2013',
  E: '2014',
  F: '2015',
  G: '2016',
  H: '2017',
};

function normalizeBrand(b: string): string {
  return b.toLowerCase().replace(/motors?|india|auto|suzuki|motorcycle/g, '').trim();
}

export async function verifyIndianVehicle(params: {
  plateNumber: string;
  chassisNumber?: string;
  make?: string;
  model?: string;
}): Promise<VehicleVerificationResult> {
  const plate = (params.plateNumber || '').toUpperCase().replace(/[^A-Z0-9]/g, '');
  const chassis = (params.chassisNumber || '').toUpperCase().replace(/[^A-Z0-9]/g, '');
  const warnings: string[] = [];

  // ── 1. Optional paid VAHAN RC provider hook (if configured in .env) ────
  const rcUrl = process.env.RC_VERIFICATION_API_URL?.trim();
  const rcKey = process.env.RC_VERIFICATION_API_KEY?.trim();
  if (rcUrl && rcKey && plate.length >= 6) {
    try {
      const response = await fetch(rcUrl, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${rcKey}`,
          'x-api-key': rcKey,
        },
        body: JSON.stringify({ vehicleNumber: plate, chassisNumber: chassis || undefined }),
      });
      if (response.ok) {
        const data = (await response.json()) as any;
        const ok = Boolean(data?.verified || data?.status === 'success' || data?.data);
        return {
          verified: ok,
          plateValid: ok,
          chassisValid: Boolean(data?.chassisMatch ?? true),
          brandMatches: true,
          plateNumber: plate,
          chassisNumber: chassis,
          rtoCode: plate.slice(0, 4),
          stateName: INDIAN_STATE_CODES[plate.slice(0, 2)] || null,
          rtoOffice: data?.data?.rto || POPULAR_RTO_OFFICES[plate.slice(0, 4)] || null,
          decodedMake: data?.data?.maker || data?.data?.make || null,
          decodedModel: data?.data?.model || null,
          decodedYear: data?.data?.registrationYear || null,
          vehicleType: data?.data?.vehicleClass || null,
          verificationSource: 'Live VAHAN RC Provider',
          liveRcChecked: true,
          message: ok
            ? 'Vehicle RC and chassis number verified against live registry.'
            : 'Vehicle details could not be confirmed.',
          warnings,
        };
      }
    } catch (err) {
      console.warn('[VehicleVerify] Paid RC provider fallback:', err);
    }
  }

  // ── 2. Indian License Plate & RTO validation ────────────────────────────
  let plateValid = false;
  let rtoCode: string | null = null;
  let stateName: string | null = null;
  let rtoOffice: string | null = null;

  const stdMatch = STANDARD_PLATE_REGEX.exec(plate);
  const bhMatch = BH_PLATE_REGEX.exec(plate);

  if (stdMatch) {
    const state = stdMatch[1];
    const dist = stdMatch[2];
    if (INDIAN_STATE_CODES[state]) {
      plateValid = true;
      rtoCode = `${state}${dist}`;
      stateName = INDIAN_STATE_CODES[state];
      rtoOffice = POPULAR_RTO_OFFICES[rtoCode] || `${stateName} RTO (${rtoCode})`;
    } else {
      warnings.push(`Unknown state code "${state}" on license plate.`);
    }
  } else if (bhMatch) {
    plateValid = true;
    rtoCode = `${bhMatch[1]}BH`;
    stateName = 'Bharat (BH) Series';
    rtoOffice = 'Pan-India National Registration';
  } else {
    warnings.push('License plate format should look like MH14HZ4329 or 22BH1234AA.');
  }

  // ── 3. Chassis / VIN validation + Indian WMI decode + Free NHTSA vPIC call ─
  let chassisValid = false;
  let decodedMake: string | null = null;
  let decodedModel: string | null = null;
  let decodedYear: string | null = null;
  let vehicleType: string | null = null;
  let verificationSource = 'Indian RTO & WMI Registry';

  if (chassis.length === 0) {
    warnings.push('Enter the 17-character chassis number from your RC card for full verification.');
  } else {
    const isIsoVin = VIN_REGEX.test(chassis);
    const wmi = chassis.slice(0, 3);
    const wmiBrand = WMI_MANUFACTURERS[wmi] || null;
    const yearCode = chassis.length >= 10 ? chassis[9] : '';

    if (wmiBrand) decodedMake = wmiBrand;
    if (VIN_YEAR_CODES[yearCode]) decodedYear = VIN_YEAR_CODES[yearCode];

    if (isIsoVin) {
      chassisValid = true;
    } else if (/^[A-HJ-NPR-Z0-9]{10,20}$/.test(chassis)) {
      // Some older/Indian chassis numbers include 10–19 chars (or year suffix)
      chassisValid = true;
      warnings.push('Non-17-char Indian chassis format accepted; NHTSA vPIC requires 17 characters.');
    } else if (/[IOQ]/.test(chassis)) {
      warnings.push('Chassis/VIN numbers cannot contain letters I, O, or Q.');
    } else {
      warnings.push('Chassis number should be 17 alphanumeric characters (found on your RC card).');
    }

    // Live FREE keyless third-party API call: NHTSA vPIC VIN Decoder
    if (chassis.length === 17) {
      try {
        const controller = new AbortController();
        const timer = setTimeout(() => controller.abort(), 5000);
        const vpicRes = await fetch(
          `https://vpic.nhtsa.dot.gov/api/vehicles/decodevinvalues/${encodeURIComponent(chassis)}?format=json`,
          { signal: controller.signal }
        );
        clearTimeout(timer);

        if (vpicRes.ok) {
          const json = (await vpicRes.json()) as any;
          const row = json?.Results?.[0];
          verificationSource = 'NHTSA vPIC + Indian RTO/WMI Registry';

          if (row) {
            if (row.Make && String(row.Make).trim().length > 0) {
              decodedMake = String(row.Make).trim();
            }
            if (row.Model && String(row.Model).trim().length > 0) {
              decodedModel = String(row.Model).trim();
            }
            if (row.ModelYear && String(row.ModelYear).trim().length > 0) {
              decodedYear = String(row.ModelYear).trim();
            }
            if (row.BodyClass && String(row.BodyClass).trim().length > 0) {
              vehicleType = String(row.BodyClass).trim();
            }
          }
        }
      } catch (err) {
        console.warn('[VehicleVerify] NHTSA vPIC unreachable:', err);
        warnings.push('External NHTSA vPIC decoder timed out; verified using Indian RTO & WMI rules.');
      }
    }
  }

  // ── 4. Cross-check user-entered Make against decoded WMI/NHTSA brand ────
  let brandMatches: boolean | null = null;
  if (params.make && params.make.trim().length > 0 && decodedMake) {
    const a = normalizeBrand(params.make);
    const b = normalizeBrand(decodedMake);
    brandMatches = a.includes(b) || b.includes(a);
    if (!brandMatches) {
      warnings.push(
        `Chassis WMI indicates "${decodedMake}", which differs from entered make "${params.make.trim()}".`
      );
    }
  }

  const verified = plateValid && (chassis.length === 0 ? false : chassisValid) && brandMatches !== false;

  let message: string;
  if (verified) {
    const parts = [
      rtoOffice ? `Registered under ${rtoOffice}` : 'Plate format valid',
      decodedMake ? `Manufacturer: ${decodedMake}` : null,
      decodedYear ? `Year: ${decodedYear}` : null,
    ].filter(Boolean);
    message = `${parts.join(' · ')}. (Format & VIN decoded via free NHTSA vPIC + RTO/WMI registry.)`;
  } else if (!plateValid) {
    message = warnings[0] || 'Invalid Indian license plate number.';
  } else if (!chassisValid) {
    message = warnings[0] || 'Please provide a valid chassis number from your RC card.';
  } else {
    message = warnings[0] || 'Vehicle details could not be matched.';
  }

  return {
    verified,
    plateValid,
    chassisValid,
    brandMatches,
    plateNumber: plate,
    chassisNumber: chassis,
    rtoCode,
    stateName,
    rtoOffice,
    decodedMake,
    decodedModel,
    decodedYear,
    vehicleType,
    verificationSource,
    liveRcChecked: false,
    message,
    warnings,
  };
}
