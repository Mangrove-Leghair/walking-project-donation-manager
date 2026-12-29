# Walking Project donation reports

A single-file web app that combines Razorpay and Danamojo exports into donation reports for the CA. It runs in the browser, works offline and sends no data anywhere.

**To use it:** download `Walking Project Donation Reports.html` and double-click it. Add the Razorpay payments report and the Danamojo donation details, both as CSV.

## What it does

- Reports by month, quarter, tax year (April to March) or custom dates, as Excel or CSV.
- Form 113 ZIP (Form 10BD for donations up to 31 March 2026): a Summary file for the tax portal and a Details file for records.
- Holds back donations with a problem, such as a missing address or an invalid PAN, and prepares an email asking the donor for the details. Held-back donations are not in the report totals; the Excel file lists them separately and adds back to the full amount received.

Cash, cheque, direct bank and in-kind donations are not in these exports. Add them separately.

## Donor data

Never commit exports or reports: they contain PANs and addresses. `.gitignore` blocks CSV, Excel, ZIP and PDF files.

## Changing the app

Edit `src/app.js` (logic) or `src/shell.html` (page and styles), then run `python3 build.py` to rebuild the HTML file.

Includes [ExcelJS](https://github.com/exceljs/exceljs) 4.4.0 (MIT) and [Open Sans](https://fonts.google.com/specimen/Open+Sans) (SIL Open Font License).
