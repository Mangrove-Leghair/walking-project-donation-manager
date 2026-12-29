# Walking Project donor management

Donors, donations, follow-ups and tax reports in one place, from Razorpay, Danamojo and direct gifts. There are two versions, built from the same source:

| | Online (`index.html`) | Offline (`Walking Project Donation Reports.html`) |
|---|---|---|
| Where records are kept | A private Supabase database | Only in the browser, or in a locked backup file |
| Who can use it | Invited people, with a password and a 6-digit code | Anyone with the file |
| Good for | A team, and a CA with view-only access | One person, or working without internet |

## What it does

- **Donors:** a profile for each person with gifts, notes, tags, tasks and history. Combine duplicates.
- **Held back:** donations with a problem (missing address, invalid PAN, donor may be abroad) stay out of reports. Email the donor from Gmail and track who has replied.
- **Tasks:** what needs doing, by whom and by when.
- **Reports:** by month, quarter, tax year or custom dates, as Excel or CSV.
- **Form 113** (Form 10BD up to 31 March 2026), with a filing record so nothing is reported twice.
- **Receipts**, marked SAMPLE until the CA approves the wording, **bank matching** and **insights**.

## Setting up the online version

1. Create a **new** Supabase project, only for this. Choose the Mumbai region.
2. Open `supabase-setup.sql`, change `you@example.org` near the end to your email, and run it in the SQL Editor.
3. Authentication > Sign In / Providers: turn **off** "Allow new users to sign up".
4. Authentication > Users > Add user: create your sign-in with the same email. Tick "Auto Confirm User".
5. Put the project URL and the **publishable** key in `config.json`, then run `python3 build.py`. This makes `index.html`.
6. Publish `index.html` with GitHub Pages.

The publishable key is meant to be public: the database rules decide what each person can see. **Never put a secret key or the database password in this repository.** The build refuses secret keys.

### People

Admins add people from the round account button: enter an email and role, then create the sign-in in Supabase (step 4).

- **Admin:** everything, and who has access
- **Editor:** add and change
- **View only:** look and download, for the CA

If someone loses their phone, or forgets their password, delete their user in Supabase and add it again with the same email. Their role is kept.

### Deleting a donor for good

Removing something in the app clears its details from the database. To erase one donor completely, use the SQL Editor on `public.records` and `public.activity`, and remember any backups.

## Donor data

Never commit exports, reports or backups. `.gitignore` blocks CSV, Excel, ZIP, PDF and backup files, but not files dragged in on GitHub's website.

## Changing the app

Edit the files in `src/`, then run `python3 build.py`. For a release, change `VERSION` and add to `CHANGELOG.md` first.

`Lock the app for the web.html` makes a password-locked copy of the offline version. The online version does not need it.

Includes [ExcelJS](https://github.com/exceljs/exceljs) 4.4.0, [jsPDF](https://github.com/parallax/jsPDF) 4.2.1 and [supabase-js](https://github.com/supabase/supabase-js) 2.121.0 (MIT), and [Open Sans](https://fonts.google.com/specimen/Open+Sans) (SIL Open Font License).
