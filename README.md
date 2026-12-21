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
| **Inner Chamber** | Everyone, students, Sifu | **Public:** the Training Hall, a searchable roster with sash colors, shown as tiles or as a rank ladder. It also shows a **Hall of Achievements**: each active student's first name and last initial, sash, and awards and certificates with dates (nothing else). **Student (QR link):** a private, read-only dossier. **Sifu:** the full dossier editor plus the Roster Manager. |
| **Study** | Everyone | The open-book Black Sash Written Exam (20 questions) with a "look here" button to the matching lineage or curriculum page, a place for each student's own notes (saved only on their device), and a printable copy. Sifu can add, edit, reorder, hide, or delete questions and add study notes. **Terminology** adds a searchable glossary of kung fu terms (family titles, stances, the five animals, forms), a "who's who in our family" card, flashcards, and a quiz. Sifu can add, edit, hide, or delete terms. |
| **Verify** | Everyone | Enter a Verification ID (or follow a `?verify=ID` link or QR code) to see VERIFIED or NOT FOUND. |

### Three kinds of access

- **Public visitors:** the lineage, the curriculum, the roster (first name, last initial, sash), and certificate verification.
- **Students:** open their own read-only dossier through a personal, unguessable QR link (`?student=TOKEN`). Students never create accounts.
- **Sifu / admin:** sign in with the 🔐 button (Supabase Auth, email and password) to write everything.

### Sifu tools

- **Manage Roster:** set each student's sash, exam-ready flag, and active status; rename students; or tick several students and set their sash in one step. Changes save instantly.
- **Promote / Pass Exam:** records an exam, updates the sash, and issues a numbered certificate (`TKF-YYYY-NNN`).
- **Dossier editing:** curriculum progress (not started / in progress / mastered), star ratings, chronicle notes, and QR-link copying.
- **Sifu Toolbox (in each dossier):** record an exam (Physical Examination or the 20-question Written Examination), add merit points, record a stat, give an award or form certificate, add a credential, or write a chronicle note.
- **Editable profile:** click the stance, hand-set (of 10), and sparring boxes to set them; toggle exam readiness; mark a student Youth or Adult. Youth/Adult is never shown on the public roster.
- **Edit anything:** every exam, chronicle entry, award, certificate, stat reading, credential, and merit entry has a ✎ button to edit or delete it. Awards and certificates also have a "Show on the public Hall of Achievements" switch. **✎ Edit Student** changes the name and start date, or deletes the student.
- **Team and uniform flags:** mark a student as Demonstration Team, Lion Dance Team, and whether they have a Traditional Uniform, on the profile or in Manage Roster (which can also filter by these, by exam readiness, and by Youth/Adult).
- **Edit The Path (signed in as Sifu):** on The Path tab, edit each sash's focus and review line; add, rename, reorder, or delete groups and items; and define the "to be defined" placeholders. Items you define become trackable in student dossiers.
- **Import monthly export (Manage Roster):** choose the CSV from your school system. It is read in the browser and matched to students by first name and last initial. It saves each student's classes toward the next test, days at level, readiness, last grading date, and clubs, and can optionally update Youth/Adult, "Training since", the Demo Team and Lion Dance flags, and sash and stripes. **Birthdates and last names are never saved.** Re-importing the same file never double-counts attendance points.
- **Start dates and records:** every student in Manage Roster has an editable **Training since** date. Dates that look like placeholders are outlined in red, and a filter shows only those. Sort by newest or oldest start. **⬇ Export CSV** downloads the roster (name, sash, stripes, start date, flags, readiness) as a backup or record. The import can also add students who are new in the school system (tick the option and check the names first).
- **Stripes and readiness:** each profile shows the official stripes (0 to 3) on the belt, plus classes and days toward the next test. Manage Roster can filter for students who are test-ready (100%) or almost ready (75 to 99%).
- **Points and titles:** points come from months of training (time) plus merit points (classes attended from each import, tournaments, service). Titles are earned at point totals. Sifu edits the titles and point rates with **🏆 Titles & Points**.
- **Edit the terminology:** on the Study tab's Terminology view, **＋ Add term** and the ✎ next to each term let you add, edit, hide, or delete terms and choose their group. The flashcards and quiz use whatever terms are visible.
- **Edit the Study tab:** on the Study tab, add or edit questions, write optional study notes that students will see, choose the "look here" button for each question, reorder or hide questions, and set the exam's intro text and due date. Record a student's grade with **📝 Record Exam → Written Examination** (correct answers out of 20).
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
index.html                  The entire app (markup, styles, scripts)
manifest.json               Install-as-app settings (name, colors, icons)
sw.js                       Minimal service worker (makes the app installable; caches nothing)
icon-192.png, icon-512.png  App icons
icon-192-maskable.png, icon-512-maskable.png   Android adaptive icons
og-image.jpg                Share-preview image (1200×630) for texts and social media
package.json                Vite dev scripts
```

The portraits and the family-tree chart are embedded in `index.html` as base64 images.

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
| `certificates` | Issued certificates (sash promotions and form certifications) |
| `student_stats` | Personal stats over time (for example, horse-stance hold) |
| `award_catalog` | The list of annual awards, special recognition, and form certifications |
| `student_awards` | Awards given to each student |
| `merit_events` | Merit points (attendance, tournaments, service) that earn stripes |
| `credentials` | Memberships such as USAWKF Lifetime Member |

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

Create the tables and security rules in the Supabase **SQL Editor**. The database SQL is kept privately by the school and is intentionally **not** stored in this public repository.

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
3. Your site appears at `https://ridgebeam.github.io/Lineage/` after a minute or two.

---

## App icons & share preview

**Installing:** on Android, use the Chrome menu → **Install app**. On iPhone, use Share → **Add to Home Screen**.

**Changing the icons:** replace the four icon files keeping the same names, then bump the `?v=` number in `manifest.json` and in the icon links in `index.html`. Android caches installed icons, so remove the old home-screen icon, clear the site's data in Chrome, and install again. `chrome://webapks` in Android Chrome shows the update status of installed apps.

**Changing the share preview:** replace `og-image.jpg` (1200×630, keep it under 300 KB so WhatsApp shows it) and bump the `?v=` on the `og:image` and `twitter:image` tags in `index.html`. Apps cache link previews. To refresh Facebook and most others, paste the link into the [Facebook Sharing Debugger](https://developers.facebook.com/tools/debug/) and click **Scrape Again**. Text messages may keep an old preview for a while.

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

## Roadmap / to-do

- Sash-by-sash curriculum section: ideas for more interactivity
- Study guides for each exam: games, interactive media, and printable reading
- Written exam: question bank and in-app practice (the 20-question score is recorded today)
- Define the prerequisites for each form certification
- Tune the merit point values and the stripe threshold (currently 100 points per stripe)
- Automatic attendance check-in that awards points
- More personal stats beyond the horse-stance hold
- Decide where the USAWKF Lifetime Member credentials appear on the public site
- Other Kong's Siu Lum Pai branches worldwide sharing the lineage (a future idea)
- Fill in the Blue to Brown combinations, drills, and QiGong that are still "to be defined"
- Recommended training timeframes for each sash
- Role levels beyond "signed in = full access"

## Credits

Hung Gar lineage of **Sifu Ray Hildreth** and **Sifu Kelan Hightower**, descending from Buck Sam Kong, Lam Jo, and Lam Sai Wing. The family-tree chart is courtesy of Kong's Siu Lum Pai Kung Fu Association, Inc.
