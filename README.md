# Walking Project donor management

Donors, donations, follow-ups and tax reports in one place, from Razorpay, Danamojo and direct gifts. There are two versions, built from the same source:

| | Online (`index.html`) | Offline (`Walking Project Donation Reports.html`) |
|---|---|---|
| Where records are kept | A private Supabase database | Only in the browser, or in a locked backup file |
| Who can use it | Invited people, with a password and a 6-digit code from email or an authenticator app | Anyone with the file |
| Good for | A team, and a CA with view-only access | One person, or working without internet |

## What it does

- **Donors:** a profile for each person with gifts, notes, tags, tasks and history. Combine duplicates.
- **Held back:** donations with a problem (missing address, invalid PAN, donor may be abroad) stay out of reports. Email the donor from Gmail and track who has replied.
- **Report bar:** how far the Razorpay and Danamojo reports go, and when to add a new one. It asks after 7 days without a new report, or when the newest donation is over a month old. New files add to what is there, and rows already there are refreshed.
- **Column check:** a report with missing columns is held, not quietly read as blanks.
- **Tasks:** what needs doing, by whom and by when.
- **Reports:** by month, quarter, tax year or custom dates, as Excel or CSV.
- **Form 113** (Form 10BD up to 31 March 2026), with a filing record so nothing is reported twice.
- **Receipts**, marked SAMPLE until the CA approves the wording, **bank matching** and **insights**.

## Setting up the online version

1. Create a **new** Supabase project, only for this. Choose the Mumbai region.
2. Open `supabase-setup.sql`, change `you@example.org` near the end to your email, and run it in the SQL Editor. Then run each file in `supabase-updates/`, in order.
3. Edge Functions: create a function named `people` from `supabase-functions/people/index.ts`, with "Verify JWT" off. The function checks the caller itself, and only lets in an admin who has passed both sign-in steps.
4. Authentication > Sign In / Providers: turn **off** "Allow new users to sign up". Under Email, set "Email OTP expiration" to 600 seconds.
5. Authentication > Emails > SMTP Settings: add your own email sender, such as Brevo. Without it, Supabase only emails members of your Supabase organisation, and only a few times an hour.
6. Authentication > Emails > Templates > Magic link or OTP: paste `email-templates/magic-link-or-otp.html`.
7. Authentication > Users > Add user: create your own sign-in with the same email as step 2. Tick "Auto Confirm User". Everyone else is added from the app.
8. Put the project URL and the **publishable** key in `config.json`, then run `python3 build.py`. This makes `index.html`.
9. Publish `index.html` with GitHub Pages.

The publishable key is meant to be public: the database rules decide what each person can see. **Never put a secret key, SMTP key or the database password in this repository.** The build refuses secret keys.

Upgrading: run the files in `supabase-updates/` that are newer than your version, then do steps 3 to 6 if you are coming from 2.0.0.

### People

Admins use the **Access** screen to give someone access, change their role or remove them. "Email instructions" opens an email that tells them how to start.

- **Admin:** everything, and who has access
- **Editor:** add and change
- **View only:** look and download, for the CA

People set their own password with "First time here, or forgot your password?". Someone who loses their authenticator app can choose "Email me a code instead".

An emailed code is only as safe as the inbox it goes to: anyone who can read that inbox can also reset the password. Use personal inboxes, not shared ones, or use an authenticator app.

### Deleting a donor for good

Removing something in the app clears its details from the database. To erase one donor completely, use the SQL Editor on `public.records` and `public.activity`, and remember any backups.

## Donor data

Never commit exports, reports or backups. `.gitignore` blocks CSV, Excel, ZIP, PDF and backup files, but not files dragged in on GitHub's website.

## Changing the app

Edit the files in `src/`, then run `python3 build.py`. For a release, change `VERSION` and add to `CHANGELOG.md` first.

`Lock the app for the web.html` makes a password-locked copy of the offline version. The online version does not need it.

Includes [ExcelJS](https://github.com/exceljs/exceljs) 4.4.0, [jsPDF](https://github.com/parallax/jsPDF) 4.2.1 and [supabase-js](https://github.com/supabase/supabase-js) 2.121.0 (MIT), and [Open Sans](https://fonts.google.com/specimen/Open+Sans) (SIL Open Font License).
