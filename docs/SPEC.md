# Dental Clinic App: Developer Specification (v1)

**Client:** a practising dentist (non-technical). **Target:** Flutter (Android + iOS), Arabic-first, offline-first.
**Source of truth:** `prototype/index.html` is a working single-file prototype (open it in Chrome on a phone-size window). Every behaviour below exists there; when this text and the prototype disagree, **ask the client**, but default to the prototype.
`data/*.json` holds every constant list exactly as the prototype uses it; `flutter_starter/lib/core/*` is generated from them.

## 1. Product summary
A private working tool for one dentist who works in several clinics. He records patients, a tooth chart, procedures ("cases") with sessions, root-canal details, X-rays and photos, payments, appointments, and (optionally) his own profit per clinic / month / ad campaign. It must work **fully offline** (photos included) and sync when the network returns. UI languages: Arabic, English, and **Mix**. 56 selectable themes. An admin panel hides features and edits option lists.

Out of scope for v1: multi-user roles beyond one admin, patient-facing app, online booking, e-prescription, insurance.

## 2. Screens and behaviour
Bottom tab bar (tabs can be hidden by admin): **Today · Patients · Cases · Portfolio · Statistics · Settings**. Large title bar, a sync chip (Synced / Syncing / Offline + pending count), floating tab bar, **bottom sheets for every form**. See `screens/` for pictures (teal = default light skin, gold = a luxe dark skin).

1. **Today**: greeting by time of day, day strip (7 days, badge = appointment count), list of appointments for the selected day (from `session.nextAppointment`), each appointment card has **Reschedule** (datetime picker + quick +1 day / +2 days / +1 week, or cancel the appointment), **Call** (`tel:`) and **WhatsApp** (`wa.me/<intl number>?text=<prefilled reminder>`; Egyptian numbers: leading 0 → 20). Rescheduling must also update the phone-calendar event and the local notification once those exist. Summary tiles (outstanding balances, collected this month, active cases). Demo banner when sample data is present.
2. **Patients**: search by name/phone, list (avatar initial, age, gender, clinic, medical-alert count), "+ New patient".
3. **Patient** (header card + 3 tabs):
   - header: name, age, gender, phone (tap to call), medical-condition tags, **"My impression of the patient"** (private tags + note, never in reports).
   - *File*: details (age, gender, phone, **national ID**, clinic, first visit), **Medical history** (conditions from an editable list; pregnancy shows a *month* 1-9; each condition has a note and a "since" date; plus free "other medical notes"), **Patient documents** (photos of ID, signed consent, reports, with a type chip).
   - *Diagnosis*: **First diagnosis** (text + date), **Dental chart**: adult 16/16 or child 10/10 teeth, tap a tooth -> sheet with status (healthy, caries, filling, needs RCT, RCT done, crown, fracture, implant, missing/extracted), free diagnosis text, the procedures already on that tooth, and "+ procedure on this tooth". **Multi-select mode** (toggle "Select multiple teeth" above the chart): tap any number of teeth (up to the whole mouth, with Select all / Clear), then in one tap apply a status to all of them (optionally with one diagnosis text), or save the diagnosis only, or create ONE procedure for all selected teeth (the new-procedure sheet opens with them pre-selected). After applying, the selection clears so the next group can be chosen. Tooth colours = status; ring = procedure in progress; dot = diagnosis written.
   - *Cases*: that patient's cases + totals (agreed, paid, remaining).
4. **New procedure sheet**: type (Filling, Root Canal, Extraction, Fixed Prosthesis, Removable Prosthesis, Scaling & Polishing, custom types, Other), tooth selection from a chart (multi-tooth allowed), agreed price, notes.
5. **Case screen** (top to bottom):
   hero (type, teeth, status toggle In progress/Completed, current stage chip + progress rail, tiles: sessions / time / canals-or-photos, patient + clinic, "Preview & export PDF") -> **Stages stepper** -> **Payment** (agreed total editable, paid/remaining bar) -> **Canals & lengths** (root canal only; per tooth: canal name from list, length mm, quick-note chips, free note) -> **Sessions** -> **X-rays** (grouped by stage, multiple images per stage, note per image) -> **Photos** (Before / After / Other; side-by-side comparison when both exist) -> **Complications** -> **Case notes** -> **Costs & profit** (private) -> delete case.
6. **Session sheet**: date, steps done (chips coloured by stage; steps done in another session are disabled and labelled "✓ session N"), notes, **minutes** (+ quick chips), **amount paid**, **materials used in this session (name + price, autocomplete from previous names)**, assistant, next appointment (datetime). Saving a session that completes the last stage auto-sets the case to Completed.
7. **Complications** (root canal: broken file, ledge, **bypass**, **root perforation**, wall build-up, other; extraction: root fracture, bleeding, other): tooth, canal, details, how it was handled, outcome (ongoing / bypassed / retrieved / left in canal), and **Before and After photos available inside the same form from the first moment** (multi-image).
8. **Cases log**: search + filter (All / Active / Completed / Has balance), totals, case cards (stage-coloured rail, money, next appointment).
8b. **Final photos + Portfolio** (feature flag `portfolio`): at the end of every case a card "Final photos" holds **1-2 final-result photos** (max 2) and a switch "In portfolio". New tab **Portfolio**: title + doctor/clinic name (cover), "Hide patient name" (default on), button "+ Add completed cases" (adds every completed case not yet listed), and an ordered list of items (thumbnails of the final photos, procedure + teeth, clinic/date, optional short caption). Each item: **drag handle to reorder** (long-press drag on mobile; also up/down buttons for accessibility), **enable/disable switch** (disabled items stay in the list but are excluded from the PDF), open case, remove. Button **Export full PDF**: A4 PDF = cover page + one block per *enabled* item in list order (title, date, clinic, caption, the 1-2 final photos large; patient name only if "Hide patient name" is off). The prototype can only preview this and try to open a print-ready page; the Flutter app must generate the file directly (`pdf` package), share/save it, and keep it working offline. Data: `Case.finals[]` (PhotoRef), `Portfolio{title,doctor,anon,items[{caseId,on,caption}]}` ordered.
9. **Statistics** (optional feature): Monthly/Overall toggle with month navigation; tiles Collected / My share / **Net profit**; breakdown; **per-clinic** cards (what procedures were done and how many, collected, share, expenses, net); **monthly net chart, last 6 months**; **Ads**: list of campaigns with net after ad spend -> campaign screen (spend, cases, net, cost per case, list of its cases).
10. **Settings**: Language (Arabic/English/Mix), Appearance (theme + light/dark/auto; luxe themes force dark), Statistics switch + my share % per clinic, Sync & offline, Clinics, Assistants, custom procedure types, per-clinic account table, Data (restore sample / wipe), **Admin panel** entry.
11. **PDF case report** (preview in prototype; real PDF in Flutter): case header, patient name/phone (toggle "hide patient name & phone"), stage table, canal table, sessions, photo gallery (before/after), optional amounts. **Never includes**: impression, medical history, costs/profit, patient documents.

## 3. Recommended stack (developer's call)
Flutter 3.x · Riverpod or Bloc · **drift (SQLite)** for local data · media as files on disk (never blobs in the DB) · `image_picker` + `flutter_image_compress` (max 1280 px, JPEG q≈82, same as prototype) · `pdf` + `printing` · `flutter_local_notifications` + `timezone` (appointment reminders) · `device_calendar` (optional: write appointments to the phone calendar) · `connectivity_plus` + `workmanager` (background sync) · `flutter_localizations` + `intl` · `local_auth` (app lock) · `flutter_secure_storage`. Font: IBM Plex Sans Arabic (bundle it). Backend for sync: Supabase/Firebase/own REST, the developer chooses.

## 4. Data model
Use uuid ids, `updatedAt` (epoch ms UTC), `deletedAt` (soft delete) on every row. See `lib/models/models.dart` and `data/demo_seed.json` (real example of every field).
- **Patient**: name, age, gender, phone, nationalId, clinic, dentition (adult|child), createdAt, firstDx{text,date}, impression{tags[],note}, conditions[{key,note,month?,since}], otherMedicalNotes, teeth{toothId:{status,dx}}, documents[PhotoRef(stage=doc type)].
- **Case**: patientId, type, teeth[], total, clinic, status, notes, canals{tooth:[{name,lengthMm,note}]}, share% (nullable), sourceCampaignId (nullable), lab{name,amount,date} (prosthesis only), sessions[], events[], photos[].
- **Session**: date, steps[], notes, minutes, paid, assistant, next (local datetime), materials[{name,amount}].
- **CaseEvent**: type, tooth, canal, detail, handling, outcome, before[], after[].
- **Campaign**: name, spend, date, note. **Settings** (per device/account): language, skin, mode, statsEnabled, clinic shares, feature flags, hidden types, editable option lists, admin password hash.
- **IMPORTANT:** the prototype stores Arabic display strings as keys (e.g. type `حشو عصب`). In Flutter store **language-neutral ids** (enums / slugs) and map to labels; this removes the need for the rename-propagation code the prototype has and makes Mix mode trivial. `data/option_lists.json` shows the canonical lists to turn into ids.

## 5. Business rules (must match prototype)
**Stages per procedure type**: `data/steps.json`. Root canal order: Access Cavity → Orifice Opener → Working Length → Mechanical 1 → *Mechanical 2 (optional)* → *Mechanical 3 (optional)* → Obturation → Composite Restoration. Optional steps may be skipped: a case can end after Mech 1, 2 or 3. A step done in one session cannot be ticked again in another. Stage colour = palette index `round(i*7/(n-1))` of 8 colours; the **last stage is green**; a finished case is green. Progress count uses only required steps + optional steps actually done.
**Case completes automatically** when the last step is recorded (user can also toggle manually).
**Money**: paid = Σ session.paid; remaining = max(0, total − paid); "overpaid" shown when negative.
**Statistics** (`lib/core/calc.dart`, cash basis, month = month of the event's own date):
`gross = Σ session.paid` · `mine = Σ paid × share%` · `materials = Σ session.materials` · `lab = lab.amount` · `net = mine − materials − lab − adSpend`.
share% = case override → clinic default (Settings) → 100. Ad spend is booked on the campaign's own date and is **not** allocated to clinics (per-clinic net is shown before ads; the campaign screen shows net after its spend).
**X-ray stages** (root canal): pre-op, working (files), master cone, post-obturation, follow-up, panoramic; others: pre-op, intra-op, post-op, follow-up. Photos: before / after / other.
**Offline**: every action works without network (see §7).

## 6. Internationalisation (3 modes)
- `ar`: all Arabic, RTL. `en`: all English, LTR (back arrow mirrored; phone/ID fields left-aligned). `mix`: Arabic UI + names, **medical terms in English**: procedure types, tooth names ("Molar 6 · Upper Right"), stage names, X-ray stage names, canal names (MB, DB, P…), medical conditions, complication types/outcomes, photo stages.
- Numbers are Western digits in all modes. Dates via `intl` with the matching locale. Money: `1,500 ج.م` / `1,500 EGP`.
- Patient names, notes and anything the doctor types are **never translated**.
- `lib/core/i18n_data.dart` has the 472 UI + 65 medical translations; `i18n_en.json` also lists the regex rules for dynamic strings (counts, "paid X of Y"...). Turn them into ARB/ICU plurals.

## 7. Offline-first and sync
Prototype only **simulates** this (IndexedDB + a counter + an "offline" switch). Real requirements:
1. All reads/writes hit local SQLite; UI never waits for network.
2. Each write also appends to an **outbox** (entity, id, op, payload, updatedAt). Sync chip shows pending count (data) and pending media (photos) separately.
3. Photos: saved to app storage immediately (compressed), uploaded later by a resumable queue; entity row keeps `uploaded=false` until done; deletion is soft until synced.
4. Conflict policy v1: last-write-wins per record by `updatedAt`; a single user, so conflicts are rare. Sessions/photos/costs are append-style children, merge by id.
5. Trigger sync on: connectivity regained, app foreground, manual "Sync now", periodic background task.
6. Show offline banner + counts exactly like the prototype.

## 8. Themes
`data/skins.json` → `lib/core/skins.dart` (56 skins): 14 classic (light+dark), 24 pastel/light (mix of white/yellow/peach/mint/… with matching dark variant), 18 **luxe** (black & gold, black & turquoise, navy & gold, …) that are **dark-only**. Tokens are derived from `(ink, surface, accent)`; see `lib/core/theme.dart`. Luxe adds a 1 px accent-tinted border on cards and a subtle accent gradient. Mode = auto/light/dark except luxe. Stage and tooth-status colours have light and dark variants (prototype CSS `--k0..k7`, `--s-*`).

## 9. Admin panel
Entry: Settings → Admin → password. **Prototype password is `12345` and is only a client-side demo.** In production: do not hardcode; store a salted hash (or authenticate against the backend with an admin role) and let the admin change it. Capabilities:
- **Show/hide 16 features** (flags in `data/feature_flags_and_admin_lists.json`). Hiding hides UI only; data stays.
- **Hide base procedure types** from the new-procedure picker.
- **Edit option lists** (add / rename / delete / restore defaults): clinics, assistants, medical conditions ("Pregnancy" is locked because of the month field), impression tags, canal names, quick canal notes, complication types (RCT, extraction), complication outcomes, patient-document types, quick session minutes.
- Change admin password; lock panel.
With id-based storage (see §4) renaming a label needs no data migration.

## 10. Security and privacy (health data)
Encrypt DB/media at rest (SQLCipher or OS file protection), optional app lock (biometric/PIN), TLS to backend, per-user cloud access rules, no patient data in logs/analytics, photo EXIF location stripping, backup/restore plan. Review applicable personal-data/health-data law for the clinic's country with the client.

## 11. Acceptance checklist
1. Whole flow works in airplane mode, including photos; sync completes on reconnect; counts reach 0.
2. Root-canal case can finish at Mech 1, Mech 2, or Mech 3; skipped steps display "skipped"; auto-complete works.
3. Complication form accepts before/after photos before first save; cancelling an empty draft leaves nothing.
4. Language switch ar/en/mix re-renders everything incl. date/number formats and direction; no stray Arabic in `en`, medical terms English in `mix`.
5. Per-session materials roll up into case, clinic, month and campaign nets exactly like `calc.dart` (verify with `data/demo_seed.json`: expected numbers are visible in the prototype Statistics tab).
6. All 56 skins render legibly (contrast ≥ 4.5:1 for body text) in each allowed mode.
7. PDF excludes private sections.
8. Admin flags hide/show features without data loss.

## 12. Known prototype limits / open questions for the client
- Prototype PDF is a preview only (browser sandbox). Real PDF layout needs a design pass.
- No reminders/calendar yet (notifications + phone calendar are specified, not built).
- Wording of English translations was machine-assisted: client should proof-read `i18n_en.json`.
- Decide backend and whether multiple doctors/assistants will log in (v1 assumes one account).
- Step/stage names are fixed in code (not admin-editable) in v1.

## 13. Files in this package
`prototype/index.html` · `screens/*.png` · `data/*.json` (constants, translations, demo seed) · `flutter_starter/` (theme, skins, steps, i18n, calc, models, repository contract; uncompiled) · this `SPEC.md`.

---
## 14. Portfolio: "ready photos" (added with the Flutter build)
Besides finished cases, the doctor can add **ready-made images** (not tied to any case): 1–4 images + title + caption.
Stored as `PortfolioItem(custom: true, images: [...])`; ordered / disabled / exported exactly like case items.
(HTML prototype does not have this yet; the Flutter app does — `PortfolioViewModel.addReady`.)

## 15. Flutter architecture (MVVM)
See README.md. Models (`lib/models`) → data layer (`lib/data`) → ViewModels (`lib/viewmodels`, `provider` + `ChangeNotifier`) → Views (`lib/views`).
