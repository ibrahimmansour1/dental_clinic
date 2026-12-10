# App flows and dental-fit review

Written from the code as of commit `0d1577f` (Dec 2026). Arabic UI labels in parentheses.
**Review caveat:** the "Dental fit" notes come from general dental-practice knowledge and how other dental apps work (Dentolize, Curve, Dentrix, Open Dental). They are *not* a dentist's sign-off. Items marked **ASK DENTIST** need the client's answer.

Legend: ✅ fits well · ⚠️ works but is weak for a dentist · ❌ missing

---

## 0. Screen map

Bottom tabs (admin can hide some): **Today** · **Patients** · **Cases** · **Portfolio** · **Statistics** · **Settings**.

```
Today ──► appointment ──► Case ──► Visit sheet
Patients ──► Patient ──► [Diagnosis (chart + work in progress) | Cases (plan + cases) | File]
                    └──► tooth sheet ──► new case / open case
Cases (log) ──► Case
Portfolio ──► case items / ready photos ──► PDF
Statistics ──► month / overall ──► ad campaign
Settings ──► language · theme · sync · clinics · assistants · admin panel
```

Core data: **Patient** → teeth records, medical history, first diagnosis, impression, documents → **Case** (a procedure, one or more teeth, agreed price) → **Sessions** (visits: steps done, time, paid, materials, next appointment) + X-rays, photos, complications, canals, final photos.

---

## F1. Open the day (Today)

1. Open app → **Today**. Greeting, three tiles (owed by patients, collected this month, active cases).
2. A 14-day strip shows an appointment count per day; pick a day.
3. The day's appointments appear in time order. Each card: patient, procedure, teeth, clinic, stage, balance, and a tag **Next / Overdue / Visited**.
4. Per card: **Start visit**, **Reschedule**, **Call**, **WhatsApp reminder**.
5. Bottom: top 5 patients who owe money.

**Dental fit:** ✅ Schedule-first start of day, one-tap reminder, debtors list. ⚠️ Appointments only exist as "next visit" typed at the end of a session. There is no way to book a new patient or a consultation directly, no appointment length, no clash warning, no hour-by-hour day view. An appointment can be cancelled, but the app does not record why (cancelled vs no-show). **ASK DENTIST:** does he book consultations/new patients by phone and need them on this list?

## F2. Register a new patient

1. Patients → **+ New patient** → form: name, age, gender, phone, national ID, clinic, dentition (adult / child).
2. Save → patient opens on the tooth chart.

**Dental fit:** ✅ Short, the essentials. ⚠️ Age is stored, not date of birth, so it goes stale. No address, referral source, or guardian (important for children). No consent capture at registration (a consent document can be added later under File).

## F3. Medical history and alerts

1. Patient → File → **Medical history → Edit**: pick conditions (diabetes, hypertension, heart, blood thinners, pregnancy, drug allergy, asthma, kidney, liver, infectious, smoking). Each has a note and a "since" date. Pregnancy asks for the month (1–9).
2. Conditions show as red tags in the patient header on every patient screen.

**Dental fit:** ✅ The right conditions, always visible. ⚠️ **Drug allergy is just a tag + free note**, with no structured list (penicillin, local anaesthetic, latex), and nothing warns when planning anaesthesia, extraction or prescribing. No current-medications field. Blood thinners do not trigger a warning before extraction. **ASK DENTIST:** which allergies/conditions must block or warn?

## F4. First exam and diagnosis

1. Patient → Diagnosis → **First diagnosis** (text + date), below the chart.
2. Tap a tooth on the **chart** (adult 16/16 or child 10/10) → sheet: set status (healthy, caries, filling, needs RCT, RCT done, crown, fracture, implant, missing), add a diagnosis note.
3. Multi-select mode sets one status for many teeth.

**Dental fit:** ✅ Chart-first, quick status per tooth, fast multi-select. ⚠️ Status is **per whole tooth**: no surfaces (MOD/DO/B/L), so a filling cannot say which surface. No periodontal charting (pockets, mobility, bleeding), no occlusion, no tooth numbering system choice (the app uses quadrant + 1–8). No mixed dentition (child + adult teeth). **ASK DENTIST:** which numbering system (Palmer-style quadrant 1–8 vs FDI) does he use?

## F5. Plan treatment (treatment plan)

1. Patient → Cases → **+ New procedure** (or tap a tooth → new procedure).
2. Choose type (filling, root canal, extraction, fixed prosthesis, removable prosthesis, scaling & polishing, or custom), pick teeth on a chart, agreed price, clinic, note.
3. Switch on **Add to plan only (not started)** → item appears in the **Treatment plan** card with a plan total. It owes nothing until its first visit.
4. Plan item → **Start** → visit sheet.

**Dental fit:** ✅ Plan → do → pay matches how other apps work; price agreed up front. ⚠️ No phases/priority (urgent, disease control, rehab), no options (crown vs implant), no patient-facing printout for acceptance, no per-tooth multi-procedure shortcut. Missing procedure types out of the box: **implant, orthodontics, whitening, pulpotomy/paediatric, surgical/impaction, periodontal treatment**. They can only be added as a custom type, which has **no stage steps**.

## F6. Run a visit (Start visit)

1. Today → **Start visit** (or Patient → Work in progress → Start visit, or Case → **+ Session**).
2. The sheet opens with today's date and the **next required step pre-ticked**.
3. Set steps done, notes, minutes (quick chips), **amount paid** (with a **Pay remaining** chip), assistant, materials used (name + cost), and the **next appointment**.
4. Save. If the last required step is recorded the case completes automatically and the tooth chart is updated.

**Dental fit:** ✅ A couple of taps for a normal visit; stage steps per procedure type follow real sequences (root canal: access → orifice → working length → mechanical 1–3 → obturation → restoration; extraction; crown; denture; scaling). ⚠️ No **clinical note template** (chief complaint / findings / done / plan), no anaesthesia record (agent, dose, number of carpules), no medications prescribed, no post-op instructions record. Money is "paid per visit" only: no discount, installment schedule, refund, or **receipt**. **ASK DENTIST:** does he need a printed receipt or payment plan?

## F7. Root canal specifics

1. Root canal case → **Canals** card: pre-filled canal names by tooth (e.g. molar: MB, DB, palatal), length in mm, quick notes (narrow, calcified, curved...).
2. **Complications**: broken file, ledge, bypass, perforation, wall build-up; tooth, canal, handling, outcome, before/after photos.
3. X-ray stages: pre-op, working length, master cone, post-obturation, follow-up, panoramic.

**Dental fit:** ✅ Genuinely strong. Canal lengths, working-length film, and complication log are what endodontists record. ⚠️ No canal curvature/apex locator reading, no irrigant or intracanal medicament record, no obturation technique.

## F8. Photos, X-rays, documents

1. Case → X-rays per stage, before/after/other photos, final photos (max 2).
2. Patient → File → documents (ID, consent/signature, medical report, other).

**Dental fit:** ✅ Per-stage X-ray slots, before/after galleries. ⚠️ Not tested on a real phone yet (camera and photo picker). No DICOM/sensor import. Photos are compressed (max 1280 px), so they are fine for records but **too small for diagnosis review**. No tooth-tagged photos on the chart.

## F9. Close a case and report

1. Case status toggle: Planned / In progress / Done (also automatic on the last step).
2. **Preview & export PDF**: case, stages, canals, sessions, photo gallery; option to hide patient name and phone; private impression is never included.

**Dental fit:** ✅ Useful for referrals and the portfolio. ⚠️ Not an invoice or a treatment-plan quote. No recall/maintenance schedule is generated on completion (e.g. scaling every 6 months, RCT follow-up X-ray at 6/12 months). **ASK DENTIST:** which recalls does he want?

## F10. Money and statistics

1. Per case: agreed total, paid, remaining. Patient tab totals.
2. Statistics (optional): monthly/overall, collected, **my share %** per clinic, materials, lab fee (prostheses), ad spend → net profit; per-clinic cards; ad campaigns with cost per case.

**Dental fit:** ✅ Fits a dentist working in several clinics for a percentage. ⚠️ Cash basis only (no outstanding or forecast), no tax or VAT, no supplier/lab payables tracking beyond one lab fee.

## F11. Portfolio

Portfolio tab: completed cases and ready photos, title and caption, order, enable/disable, full PDF.

**Dental fit:** ✅ Good for marketing/before-after. ⚠️ **Privacy:** before/after photos of patients need patient consent. The app has a consent *document* slot but no per-patient "photo release" flag that gates the portfolio. **ASK DENTIST.**

## F12. Settings and admin

Language (Arabic / English / mixed), theme, light/dark/auto, offline simulation, sync card, clinics, assistants, custom procedure types, admin panel (password): show/hide features, hide procedure types, edit every option list, change password.

**Dental fit:** ✅ Configurable lists suit different practices. ⚠️ The admin password is a client-side gate only.

## F13. Data safety (cross-cutting): out of scope by decision

**Decision (Dec 2026):** the doctor uses the app to keep patient data and to schedule. Advanced sync, backup, PIN and biometric lock are **not wanted**, so they are not planned.
Known consequences, accepted: data lives only on the device; the "sync" card is a placeholder that always reports success and uploads nothing, so losing or resetting the phone loses the records; national ID and medical history are stored unencrypted. Consider hiding or relabelling the sync card (Settings, admin feature `sync`) so it does not suggest a backup exists.

---

## Priority list of gaps (revised: patient data + scheduling)

| # | Gap | Why it matters | Effort |
|---|-----|----------------|--------|
| 1 | **Book an appointment directly** (consultation, new patient, no case yet), with length and clash warning, plus record cancelled / no-show (F1) | Scheduling is the core use; today appointments only exist as a follow-up typed at the end of a session | Medium |
| 2 | **Day / week schedule view by hour** (F1) | Needed to see gaps and avoid double-booking | Medium |
| 3 | **Allergy / blood-thinner warnings** (F3) | Patient safety, small change | Small |
| 4 | **Patient details**: date of birth, guardian for children, address, referral source (F2) | Complete patient data | Small |
| 5 | **Tooth surfaces** for fillings (F4) | Charting completeness | Medium |
| 6 | **More procedure types with steps**: implant, ortho, whitening, pulpotomy, surgical, periodontal (F5) | Currently steps-less custom types | Medium |
| 7 | **Recall reminders** after completion (F9) | Fills the schedule, follow-up X-rays | Medium |
| 8 | **Receipt / treatment-plan printout** (F5, F6) | Patients expect it | Medium |
| 9 | **Clinical note template + anaesthesia record** (F6) | Record of the visit | Small–Medium |
| 10 | **Photo-release flag** gating the portfolio (F11) | Consent | Small |
| – | ~~Backup/export, app lock~~ | Declined (F13) | – |

## Questions for the dentist (only he can answer)

1. Tooth numbering system (Palmer-style 1–8 per quadrant or FDI two-digit)?
2. Which allergies/conditions must block or warn?
3. Does he book consultations and new patients, and does he want no-show tracking?
4. Does he need printed receipts, installment plans, or a quote the patient signs?
5. Which recalls (scaling, follow-up X-ray) should the app schedule?
6. Which procedures does he actually do that are not in the list (implant, ortho, whitening, kids)?
7. Does he work with a dental assistant who enters data, or only himself (affects roles and app lock)?
