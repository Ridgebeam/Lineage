# Tulsa Kung Fu — Hung Gar Lineage & Credentials

A single-page web app for **Tulsa Kung Fu (Hung Gar)**. It shows the school's lineage, explains how students are taught and ranked, tracks student progress through the nine-sash curriculum, and lets anyone verify a certificate.

It is one `index.html` file backed by a [Supabase](https://supabase.com) database. There is no build step, so it can be hosted for free on GitHub Pages.

> **Privacy by design:** the app stores only a first name, last initial, sash rank, exam readiness, and training records. Billing, waivers, and other sensitive student data stay in Martialytics and are not duplicated here.

---

## What's in it

| Tab | Who sees it | What it does |
|---|---|---|
| **Lineage Scroll** | Everyone | An animated sealed gate that opens into a twelve-generation scroll, from the Shaolin Temple to the students of Tulsa. Click a master for their biography and portrait. A button opens the original family-tree chart. |
| **The Path** | Everyone | The school's progression philosophy (free exams, no failing, rank advancement options) and an interactive browser for all nine sashes and their curriculum. |
| **Inner Chamber** | Everyone, students, Sifu | **Public:** the Training Hall, a searchable roster with sash colors, shown as tiles or as a rank ladder. **Student (QR link):** a private, read-only dossier. **Sifu:** the full dossier editor plus the Roster Manager. |
| **Verify** | Everyone | Enter a Verification ID (or follow a `?verify=ID` link or QR code) to see VERIFIED or NOT FOUND. |

### Three kinds of access

- **Public visitors:** the lineage, the curriculum, the roster (first name, last initial, sash), and certificate verification.
- **Students:** open their own read-only dossier through a personal, unguessable QR link (`?student=TOKEN`). Students never create accounts.
- **Sifu / admin:** sign in with the 🔐 button (Supabase Auth, email and password) to write everything.

### Sifu tools

- **Manage Roster:** set each student's sash, exam-ready flag, and active status; rename students; or tick several students and set their sash in one step. Changes save instantly.
- **Promote / Pass Exam:** records an exam, updates the sash, and issues a numbered certificate (`TKF-YYYY-NNN`).
- **Dossier editing:** curriculum progress (not started / in progress / mastered), star ratings, chronicle notes, and QR-link copying.
- **Add Student:** adds a student with a starting sash.

---

## Tech stack

- Plain HTML, CSS, and JavaScript in a single `index.html` (no framework)
- [Supabase](https://supabase.com): Postgres, row-level security, and Auth
- Libraries from a CDN: `supabase-js` and `qrcodejs`
- Fonts from Google Fonts: Cinzel, Cormorant Garamond, Inter
- Vite is present only as a convenient local dev server (`npm run dev`)

## Project structure

```
index.html                    The entire app (markup, styles, scripts)
supabase/migrations/          SQL for the database, applied in filename order
.bolt/                        Project notes and config from the original scaffold
  memory.md                   Design intent, decisions, and open questions
package.json                  Vite dev scripts
```

The portraits and the family-tree chart are embedded in `index.html` as base64 images, so the app has no separate image files.

---

## Database

Seven tables, all with row-level security:

| Table | Purpose |
|---|---|
| `students` | First name, last initial, sash, exam readiness, active flag |
| `student_private` | Each student's secret QR token, star ratings, and dossier notes |
| `curriculum_items` | The nine-sash syllabus (sash, category, item) |
| `student_progress` | Per-student status for each curriculum item |
| `journal_entries` | The Sifu's chronicle notes |
| `exams` | Exam history (physical and written, with location) |
| `certificates` | Issued certificates and lineage records |

Database functions: `get_student_dossier(token)`, `verify_certificate(code)`, and `next_cert_code()`.

**Who can do what**

- Everyone can read the active roster and the curriculum.
- Certificates can only be checked through `verify_certificate`, never browsed.
- A student's QR token opens only that student's own dossier, through a function.
- All writes require a signed-in Sifu.

> **Important:** any signed-in user currently has full write access. Create only the Sifu account(s) you intend, and **turn off public sign-ups** in Supabase (Authentication → Providers → Email → disable "Allow new users to sign up"). Role levels for senior assistants have not been built yet.

---

## Setup

### 1. Create the Supabase project

Run each file in `supabase/migrations/` in filename order, using the Supabase **SQL Editor** (paste, then Run). Files already applied to your project do not need to be run again.

> Two migrations replace data: `curriculum_nov_2026` replaces the whole curriculum, which also clears saved progress ticks. Back up first if students already have progress.

### 2. Connect the app

Near the top of the script in `index.html`, set your project's values:

```js
const SUPABASE_URL  = 'https://YOUR-PROJECT.supabase.co';
const SUPABASE_ANON = 'YOUR-PUBLISHABLE-KEY';
```

The publishable (anon) key is designed to be public, and row-level security protects the data. **Never put the `service_role` key in this project.**

### 3. Create the Sifu login

In Supabase, go to **Authentication → Users → Add user** and create the Sifu's email and password. The Sifu then signs in with the 🔐 button on the site.

### 4. Run locally (optional)

```bash
npm install
npm run dev
```

Or simply open `index.html` in a browser.

### 5. Deploy to GitHub Pages

1. Push this folder to a GitHub repository.
2. In the repo, go to **Settings → Pages**, choose **Deploy from a branch**, then select your main branch and the root folder.
3. Your site appears at `https://YOUR-USERNAME.github.io/YOUR-REPO/` after a minute or two.

---

## Everyday tasks

**Update the site:** replace `index.html` in the repo (GitHub → Add file → Upload files → Commit). GitHub Pages republishes automatically. Do a hard refresh to see changes.

**Change the database:** add a new SQL file to `supabase/migrations/` and run it in the Supabase SQL Editor.

**Add or edit students:** sign in as Sifu → Inner Chamber → **Manage Roster** or **Add Student**.

**Edit the curriculum:** the syllabus lives in two places that must stay in sync.
1. The `CURR` object in `index.html` powers **The Path** tab.
2. The `curriculum_items` table powers the progress tracker in student dossiers.

Update both when the curriculum changes. Items marked "to be defined" appear on The Path but are not yet in the database.

**Edit lineage content:** the `GENERATIONS` list (names, roles, notes) and the `BIOS` object (biographies) are in the script in `index.html`.

### Handy links

- `?student=TOKEN`: a student's private dossier (the QR link)
- `?verify=ID`: pre-fills the Verify tab
- `?openlineage`: opens the lineage scroll automatically

---

## Roadmap / open items

- Fill in the Blue, Green, and Brown sash combinations, drills, and QiGong that are still "to be defined"
- Add recommended training timeframes for each sash
- Add role levels beyond "signed in = full access" (for example, senior assistants)
- Printable certificates and QR codes use the browser's print-to-PDF; there is no server-side PDF generation

## Credits

Hung Gar lineage of **Sifu Ray Hildreth** and **Sifu Kelan Hightower**, descending from Buck Sam Kong, Lam Jo, and Lam Sai Wing. The family-tree chart is courtesy of Kong's Siu Lum Pai Kung Fu Association, Inc.
