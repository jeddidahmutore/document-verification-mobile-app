// Takes phone sized screenshots of every page of the web build.
// Usage: node tool/screenshots.mjs http://localhost:8080 docs/screenshots
import { chromium } from "playwright";

const [base, out] = process.argv.slice(2);
const pages = [
  ["01_home", "/"],
  ["02_verify", "/verify"],
  ["03_verify_authentic", "/verify/valid"],
  ["04_verify_revoked", "/verify/revoked"],
  ["05_verify_not_found", "/verify/unknown"],
  ["06_issue", "/issue"],
  ["07_records", "/records"],
  ["08_settings", "/settings"],
];

const browser = await chromium.launch();
const context = await browser.newContext({ viewport: { width: 412, height: 915 }, deviceScaleFactor: 2 });
for (const [name, route] of pages) {
  const page = await context.newPage();
  await page.goto(`${base}/#${route}`, { waitUntil: "networkidle" });
  await page.waitForTimeout(4000);
  await page.screenshot({ path: `${out}/${name}.png` });
  console.log("saved", name);
  await page.close();
}
await browser.close();
