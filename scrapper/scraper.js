const axios = require("axios");
const cheerio = require("cheerio");

const { initializeApp, cert } = require("firebase-admin/app");
const { getDatabase } = require("firebase-admin/database");

const serviceAccount = require("./serviceAccountKey.json");

// --------------------------------------------------
// Firebase
// --------------------------------------------------

initializeApp({
  credential: cert(serviceAccount),
  databaseURL: "https://floodaid-flutter-default-rtdb.asia-southeast1.firebasedatabase.app/",
});

const db = getDatabase();

// --------------------------------------------------
// Public Infobanjir
// --------------------------------------------------

const URL =
  "https://publicinfobanjir.water.gov.my/aras-air/?lang=en";

async function scrapeStates() {
  console.log("Getting Public Infobanjir...");

  const response = await axios.get(URL, {
    timeout: 30000,
    headers: {
      "User-Agent": "Mozilla/5.0",
    },
  });

  const $ = cheerio.load(response.data);

  const states = {};

  $("tr[data-event='eventA']").each((index, element) => {
    const row = $(element);

    const stateCode = row
      .attr("data-href")
      ?.match(/state=([^&]+)/)?.[1];

    const stateElement = row.find("td[data-th='Nama Negeri']");

    const stateName = stateElement
  .text()
  .trim()
  .replace(/^wilayah persekutuan\s*/i, "");

    const status = stateElement.attr("id") || null;

    const updatedAt = row
      .find("td[data-th='datetime']")
      .text()
      .trim();

    if (!stateCode || !stateName) {
      return;
    }

    states[stateCode] = {
      state: stateName,
      status: status,
      updatedAt: updatedAt,
    };
  });

  return states;
}

// --------------------------------------------------
// Main
// --------------------------------------------------

async function main() {
  try {
    const states = await scrapeStates();

    console.log("\nScraped data:");
    console.log(JSON.stringify(states, null, 2));

    // Save to Firebase
    await db.ref("stateWaterLevels").set(states);

    console.log("\n✅ Firebase updated successfully!");
    console.log(
      `Saved ${Object.keys(states).length} states.`
    );

  } catch (error) {
    console.error("\n❌ ERROR:");
    console.error(error);
  }
}

main();