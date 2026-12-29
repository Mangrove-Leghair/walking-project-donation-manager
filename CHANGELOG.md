# Changelog

## 2.1.1 (29 December 2026)

- If a Razorpay or Danamojo report is missing a column the app relies on, the file is held and the missing columns are named, with a choice to add it anyway.
- A warning when no donation in a report has a PAN, name or address, which can mean the donation form has changed.
- Access screen: "Email instructions" now shows for everyone who has not signed in yet.

## 2.1.0 (29 December 2026)

- Two-step sign-in can use a code sent by email. An authenticator app still works.
- "First time here, or forgot your password?" on the sign-in screen, so people set and reset their own passwords.
- Access screen for admins: give, change and remove access without opening Supabase.
- A bar at the top shows how far the Razorpay and Danamojo reports go, month by month, and when to add a new one.
- The online version asks for files only while the database is empty.
- Fixed an error when opening the account screen before the records had loaded.

## 2.0.0 (29 December 2026)

- Now a donor management tool: donor profiles with gifts, notes, tags, tasks and history, and combining duplicate donors.
- Online version with a shared Supabase database: access by invitation, two-step sign-in, and admin, editor and view-only roles.
- A record of who changed what.
- Follow-up tracking for held-back donors: not emailed, waiting, no reply for 7 days, reply received, settled.
- Email buttons open Gmail, with a choice of account. The computer's mail app is still available.
- Receipt numbers are given out by the database online, so two people never issue the same one.
- The offline version is still included.

## 1.1.0 (29 December 2026)

- Direct donations: cash, cheque, bank transfer, UPI and in-kind gifts, by hand or from a sheet.
- Filing record, so a later Form 113 lists only new donations.
- Numbered PDF receipts, marked SAMPLE until the CA approves them.
- Bank matching with a bank statement and Razorpay's settlement report.
- Password-locked backups, reminder emails, monthly donor checks and donor insights.
- `Lock the app for the web.html`, which makes a password-locked page for public hosting.
- Held back now says clearly how many donors and how many donations.
- The version number is shown in the app.

## 1.0.0 (29 December 2026)

- Combined Razorpay and Danamojo reports by month, quarter, tax year and custom dates.
- Form 113 and Form 10BD ZIP, donor checks, held-back donations and donor emails.
