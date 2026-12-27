const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onRequest } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();


// ============================================================
// STATES
// ============================================================
//
// Exactly 14:
//
// Johor
// Kedah
// Kelantan
// Melaka
// Negeri Sembilan
// Pahang
// Perlis
// Pulau Pinang
// Perak
// Sabah
// Selangor
// Sarawak
// Terengganu
// Kuala Lumpur
//
// Putrajaya and Labuan are excluded.
// ============================================================

const STATES = {
  JHR: "Johor",
  KDH: "Kedah",
  KEL: "Kelantan",
  MLK: "Melaka",
  NSN: "Negeri Sembilan",
  PHG: "Pahang",
  PLS: "Perlis",
  PNG: "Pulau Pinang",
  PRK: "Perak",
  SAB: "Sabah",
  SEL: "Selangor",
  SRK: "Sarawak",
  TRG: "Terengganu",
  WLH: "Kuala Lumpur",
  WLP: "Labuan"
};


// ============================================================
// PUBLIC INFOBANJIR DATA ENDPOINT
// ============================================================

const DATA_URL =
  "https://publicinfobanjir.water.gov.my" +
  "/aras-air/data-paras-air/aras-air-data/";


// ============================================================
// REQUEST HEADERS
// ============================================================

const HEADERS = {
  "User-Agent":
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) " +
    "AppleWebKit/537.36 " +
    "(KHTML, like Gecko) " +
    "Chrome/151.0 Safari/537.36",

  "Accept":
    "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",

  "Accept-Language":
    "en-US,en;q=0.9"
};


// ============================================================
// HISTORY SETTINGS
// ============================================================

const MAX_HISTORY = 24;


// ============================================================
// FETCH STATE DATA
// ============================================================

async function fetchStateData(stateCode) {

  const url = new URL(DATA_URL);

  url.searchParams.set("state", stateCode);
  url.searchParams.set("district", "ALL");
  url.searchParams.set("station", "ALL");
  url.searchParams.set("lang", "en");

  console.log(
    `Fetching ${stateCode}: ${url.toString()}`
  );

  const response = await fetch(
    url.toString(),
    {
      method: "GET",
      headers: HEADERS
    }
  );

  if (!response.ok) {

    throw new Error(
      `HTTP ${response.status} ${response.statusText}`
    );
  }

  return await response.text();
}


// ============================================================
// CLEAN HTML TEXT
// ============================================================

function cleanText(value) {

  if (!value) {
    return "";
  }

  return value
    .replace(/<br\s*\/?>/gi, " ")
    .replace(/<[^>]*>/g, "")
    .replace(/&nbsp;/gi, " ")
    .replace(/&amp;/gi, "&")
    .replace(/&quot;/gi, '"')
    .replace(/&#39;/gi, "'")
    .replace(/&#x27;/gi, "'")
    .replace(/\s+/g, " ")
    .trim();
}


// ============================================================
// PARSE HTML TABLE
// ============================================================

function parseHTMLTable(html) {

  const tables = [];

  const tableMatches =
    html.match(
      /<table[\s\S]*?<\/table>/gi
    ) || [];


  for (const tableHTML of tableMatches) {

    const rows = [];

    const rowMatches =
      tableHTML.match(
        /<tr[\s\S]*?<\/tr>/gi
      ) || [];


    for (const rowHTML of rowMatches) {

      const cells = [];

      const cellRegex =
        /<(td|th)(?:\s[^>]*)?>([\s\S]*?)<\/\1>/gi;

      let match;

      while (
        (match = cellRegex.exec(rowHTML)) !== null
      ) {

        cells.push(
          cleanText(match[2])
        );
      }


      if (cells.length > 0) {
        rows.push(cells);
      }
    }


    if (rows.length > 0) {
      tables.push(rows);
    }
  }


  return tables;
}


// ============================================================
// FIND DATA TABLE
// ============================================================

function findDataTable(tables) {

  for (const table of tables) {

    const text =
      table
        .flat()
        .join(" ")
        .toLowerCase();


    if (
      text.includes("station id") &&
      text.includes("station name") &&
      text.includes("district") &&
      text.includes("water level") &&
      text.includes("threshold")
    ) {

      return table;
    }
  }


  return null;
}


// ============================================================
// PARSE NUMBER
// ============================================================

function parseNumber(value) {

  if (
    value === undefined ||
    value === null ||
    value === ""
  ) {
    return null;
  }


  const cleaned =
    String(value)
      .replace(/,/g, "")
      .replace(/[^\d.-]/g, "");


  if (!cleaned) {
    return null;
  }


  const number =
    Number.parseFloat(cleaned);


  if (!Number.isFinite(number)) {
    return null;
  }


  return number;
}


// ============================================================
// DETERMINE STATUS
// ============================================================

function determineStatus(
  waterLevel,
  threshold
) {

  if (waterLevel === null) {
    return "Unknown";
  }


  if (
    threshold.danger !== null &&
    waterLevel >= threshold.danger
  ) {
    return "Danger";
  }


  if (
    threshold.warning !== null &&
    waterLevel >= threshold.warning
  ) {
    return "Warning";
  }


  if (
    threshold.alert !== null &&
    waterLevel >= threshold.alert
  ) {
    return "Alert";
  }


  return "Normal";
}


// ============================================================
// PARSE STATIONS
// ============================================================

function parseStations(
  html,
  stateCode,
  stateName
) {

  const tables =
    parseHTMLTable(html);


  console.log(
    `${stateCode}: found ${tables.length} tables`
  );


  const table =
    findDataTable(tables);


  if (!table) {

    console.error(
      `No data table found for ${stateCode}`
    );

    return [];
  }


  console.log(
    `${stateCode}: table has ${table.length} rows`
  );


  console.log(
    `${stateCode} first rows:`,
    JSON.stringify(
      table.slice(0, 3)
    )
  );


  const stations = [];


  // ----------------------------------------------------------
  // Public InfoBanjir has a two-row header.
  //
  // Row 0:
  //
  // No.
  // Station ID
  // Station Name
  // District
  // Main Basin
  // Sub River Basin
  // Last Updated
  // Water Level
  // Threshold
  //
  // Row 1:
  //
  // Normal
  // Alert
  // Warning
  // Danger
  //
  // Actual station data starts at row 2.
  // ----------------------------------------------------------

  for (
    let i = 2;
    i < table.length;
    i++
  ) {

    const row =
      table[i];


    if (
      !row ||
      row.length < 8
    ) {
      continue;
    }


    // ------------------------------------------------------
    // Station ID
    // ------------------------------------------------------

    const stationId =
      row[1]
        ? row[1].trim()
        : "";


    if (!stationId) {
      continue;
    }


    if (
      stationId
        .toLowerCase()
        .includes("station id")
    ) {
      continue;
    }


    // ------------------------------------------------------
    // Station information
    // ------------------------------------------------------

    const stationName =
      row[2]
        ? row[2].trim()
        : "";


    const district =
      row[3]
        ? row[3].trim()
        : "Unknown";


    const mainBasin =
      row[4]
        ? row[4].trim()
        : "";


    const subRiverBasin =
      row[5]
        ? row[5].trim()
        : "";


    const lastUpdated =
      row[6]
        ? row[6].trim()
        : "";


    // ------------------------------------------------------
    // Water level
    // ------------------------------------------------------

    const waterLevel =
      parseNumber(row[7]);


    // ------------------------------------------------------
    // Threshold
    // ------------------------------------------------------

    const threshold = {

      normal:
        parseNumber(row[8]),

      alert:
        parseNumber(row[9]),

      warning:
        parseNumber(row[10]),

      danger:
        parseNumber(row[11])
    };


    // ------------------------------------------------------
    // Current status
    // ------------------------------------------------------

    const status =
      determineStatus(
        waterLevel,
        threshold
      );


    stations.push({

      stationId,

      stationName,

      stateCode,

      stateName,

      district,

      mainBasin,

      subRiverBasin,

      lastUpdated,

      waterLevel,

      status,

      threshold
    });
  }


  return stations;
}


// ============================================================
// CREATE HISTORY DOCUMENT ID
// ============================================================
//
// Example:
//
// "31/08/2026 04:15"
// becomes
//
// "2026-08-31_04-15"
//
// This makes the history document ID predictable and avoids
// creating duplicate records if the same reading is scraped
// more than once.
// ============================================================

function createHistoryId(lastUpdated) {

  if (!lastUpdated) {

    return `scrape_${Date.now()}`;
  }


  const match =
    lastUpdated.match(
      /^(\d{2})\/(\d{2})\/(\d{4})\s+(\d{2}):(\d{2})/
    );


  if (!match) {

    return `scrape_${Date.now()}`;
  }


  const [
    ,
    day,
    month,
    year,
    hour,
    minute
  ] = match;


  return (
    `${year}-${month}-${day}_${hour}-${minute}`
  );
}


// ============================================================
// SAVE CURRENT STATION + HISTORY
// ============================================================

async function saveStation(
  station
) {

  const stateRef =
    db
      .collection("states")
      .doc(station.stateCode);


  const districtRef =
    stateRef
      .collection("districts")
      .doc(station.district);


  const stationRef =
    districtRef
      .collection("stations")
      .doc(station.stationId);


  // ========================================================
  // CURRENT STATION DATA
  // ========================================================

  await stationRef.set(
    {

      stationId:
        station.stationId,

      stationName:
        station.stationName,

      district:
        station.district,

      stateCode:
        station.stateCode,

      stateName:
        station.stateName,

      mainBasin:
        station.mainBasin,

      subRiverBasin:
        station.subRiverBasin,

      waterLevel:
        station.waterLevel,

      status:
        station.status,

      threshold:
        station.threshold,

      // Time reported by Public InfoBanjir
      updatedAt:
        station.lastUpdated,

      // Time our scraper processed it
      scrapedAt:
        admin.firestore
          .FieldValue
          .serverTimestamp()
    },
    {
      merge: true
    }
  );


  // ========================================================
  // HISTORY
  // ========================================================

  const historyId =
    createHistoryId(
      station.lastUpdated
    );


  const historyRef =
    stationRef
      .collection("history")
      .doc(historyId);


  await historyRef.set(
    {

      stationId:
        station.stationId,

      stationName:
        station.stationName,

      waterLevel:
        station.waterLevel,

      status:
        station.status,

      updatedAt:
        station.lastUpdated,

      threshold:
        station.threshold,

      scrapedAt:
        admin.firestore
          .FieldValue
          .serverTimestamp()
    },
    {
      merge: true
    }
  );


  // ========================================================
  // REMOVE OLD HISTORY
  // ========================================================

  await removeOldHistory(
    stationRef
  );
}


// ============================================================
// REMOVE OLD HISTORY RECORDS
// ============================================================
//
// Keeps ONLY the newest 24 records.
//
// ============================================================

async function removeOldHistory(
  stationRef
) {

  const historyRef =
    stationRef
      .collection("history");


  const snapshot =
    await historyRef
      .orderBy(
        "scrapedAt",
        "desc"
      )
      .get();


  if (
    snapshot.size <= MAX_HISTORY
  ) {
    return;
  }


  const oldDocuments =
    snapshot.docs.slice(
      MAX_HISTORY
    );


  // Firestore batch maximum is 500 writes.

  const batch =
    db.batch();


  for (
    const doc of oldDocuments
  ) {

    batch.delete(
      doc.ref
    );
  }


  await batch.commit();


  console.log(
    `Deleted ${oldDocuments.length} old history records`
  );
}


// ============================================================
// SAVE STATE
// ============================================================

async function saveState(
  stateCode,
  stateName
) {

  const stateRef =
    db
      .collection("states")
      .doc(stateCode);


  await stateRef.set(
    {

      stateCode,

      stateName,

      updatedAt:
        admin.firestore
          .FieldValue
          .serverTimestamp()

    },
    {
      merge: true
    }
  );
}


// ============================================================
// SAVE DISTRICT
// ============================================================

async function saveDistrict(
  stateCode,
  districtName
) {

  if (!districtName) {
    return;
  }


  const districtRef =
    db
      .collection("states")
      .doc(stateCode)
      .collection("districts")
      .doc(districtName);


  await districtRef.set(
    {

      district:
        districtName,

      updatedAt:
        admin.firestore
          .FieldValue
          .serverTimestamp()

    },
    {
      merge: true
    }
  );
}


// ============================================================
// SCRAPE ONE STATE
// ============================================================

async function scrapeState(
  stateCode,
  stateName
) {

  console.log(
    "========================================"
  );


  console.log(
    `Scraping ${stateName} (${stateCode})`
  );


  console.log(
    "========================================"
  );


  const html =
    await fetchStateData(
      stateCode
    );


  console.log(
    `${stateCode}: received ${html.length} characters`
  );


  const stations =
    parseStations(
      html,
      stateCode,
      stateName
    );


  console.log(
    `${stateCode}: found ${stations.length} stations`
  );


  // ----------------------------------------------------------
  // IMPORTANT:
  //
  // If the website unexpectedly returns zero stations,
  // don't touch Firestore.
  // ----------------------------------------------------------

  if (
    stations.length === 0
  ) {

    console.warn(
      `${stateCode}: 0 stations, skipping`
    );

    return 0;
  }


  // ----------------------------------------------------------
  // Save state
  // ----------------------------------------------------------

  await saveState(
    stateCode,
    stateName
  );


  // ----------------------------------------------------------
  // Track districts so we don't repeatedly create them
  // ----------------------------------------------------------

  const districts =
    new Set();


  for (
    const station of stations
  ) {

    if (
      station.district
    ) {

      districts.add(
        station.district
      );
    }
  }


  // ----------------------------------------------------------
  // Save districts
  // ----------------------------------------------------------

  for (
    const district of districts
  ) {

    await saveDistrict(
      stateCode,
      district
    );
  }


  // ----------------------------------------------------------
  // Save stations
  // ----------------------------------------------------------

  for (
    const station of stations
  ) {

    await saveStation(
      station
    );
  }


  console.log(
    `${stateCode}: Saved ${stations.length} stations`
  );


  return stations.length;
}


// ============================================================
// SCRAPE ALL STATES
// ============================================================

async function scrapeAllStates() {

  let totalStations = 0;

  let successfulStates = 0;

  let failedStates = 0;


  for (
    const [stateCode, stateName]
    of Object.entries(STATES)
  ) {

    try {

      const count =
        await scrapeState(
          stateCode,
          stateName
        );


      if (count > 0) {

        successfulStates++;

        totalStations += count;
      }

    } catch (error) {

      failedStates++;


      console.error(
        `${stateCode} failed:`,
        error
      );
    }
  }


  console.log(
    "========================================"
  );


  console.log(
    "SCRAPING COMPLETE"
  );


  console.log(
    `Successful states: ${successfulStates}`
  );


  console.log(
    `Failed states: ${failedStates}`
  );


  console.log(
    `Total stations: ${totalStations}`
  );


  console.log(
    "========================================"
  );


  return {

    successfulStates,

    failedStates,

    totalStations
  };
}


// ============================================================
// MANUAL HTTP FUNCTION
// ============================================================

exports.scrapeWaterLevels =
  onRequest(
    {
      timeoutSeconds: 540,

      memory: "512MiB"
    },

    async (req, res) => {

      try {

        const result =
          await scrapeAllStates();


        res.status(200).json({

          success: true,

          message:
            "Water level scraping completed",

          ...result
        });

      } catch (error) {

        console.error(
          "Scraper failed:",
          error
        );


        res.status(500).json({

          success: false,

          error:
            error.message
        });
      }
    }
  );


// ============================================================
// SCHEDULED SCRAPER
// ============================================================
//
// Runs every 15 minutes.
//
// ============================================================

exports.scheduledWaterLevelScraper =
  onSchedule(
    {

      schedule:
        "0 * * * *",

      timeZone:
        "Asia/Kuala_Lumpur",

      timeoutSeconds:
        540,

      memory:
        "512MiB"
    },

    async () => {

      console.log(
        "Starting scheduled water-level scraper..."
      );


      const result =
        await scrapeAllStates();


      console.log(
        "Scheduled scraper finished:",
        result
      );
    }
  );