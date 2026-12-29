# Walking Project donation reports

A single-file web app that combines Razorpay and Danamojo exports into donation reports for the CA. It runs in the browser, works offline and sends no data anywhere.

**To use it:** download `Walking Project Donation Reports.html` and double-click it. Add the Razorpay payments report and the Danamojo donation details, both as CSV.

## What it does

- Reports by month, quarter, tax year (April to March) or custom dates, as Excel or CSV.
- Form 113 ZIP (Form 10BD for donations up to 31 March 2026): a Summary file for the tax portal and a Details file for records.
- Holds back donations with a problem, such as a missing address or an invalid PAN, and prepares an email asking the donor for the details. Held-back donations are not in the report totals; the Excel file lists them separately and adds back to the full amount received.

- Direct donations: cash, cheque, bank transfer, UPI and in-kind gifts, entered by hand or from a sheet.
- A filing record, so a second Form 113 in a year lists only new donations.
- Numbered PDF receipts for Razorpay and direct donations. They are marked SAMPLE until the CA approves the wording.
- Bank matching, using a bank statement and Razorpay's settlement report (both CSV).
- Password-locked backups, reminder emails, monthly donor checks and donor insights.

## Putting it on a public page

Open `Lock the app for the web.html`, choose the app file and set a strong password. It makes a locked `index.html`. Publish only that file, from a separate public repository. Do not publish this repository: it holds the unlocked app.

## Donor data

Never commit exports or reports: they contain PANs and addresses. `.gitignore` blocks CSV, Excel, ZIP and PDF files.

## Changing the app

Edit `src/app.js` or `src/extra.js` (logic) or `src/shell.html` (page and styles), then run `python3 build.py` to rebuild the HTML file. For a new release, change the number in `VERSION` and add a note to `CHANGELOG.md` first.

Includes [ExcelJS](https://github.com/exceljs/exceljs) 4.4.0 (MIT), [jsPDF](https://github.com/parallax/jsPDF) 4.2.1 (MIT) and [Open Sans](https://fonts.google.com/specimen/Open+Sans) (SIL Open Font License).
