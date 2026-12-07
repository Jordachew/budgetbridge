# Handoff: Insurance Pulse survey (Guardian General awareness)

Paste this file into any new session to continue without re-explaining. Last updated 2026-12-07.

## 1. The ask (user's words, condensed)
- Turn `Non-Customer_Questionnaire.docx` into a **distributable questionnaire** that collects responses, **analyses them, and gives downloadable insights**.
- **Stack: Vercel (hosting) + Supabase (database).**
- Make it **attractive, animated, creative**.
- Add a **tab to see responses + detailed analysis + insights**, gated by the password **`ADMIN`**.
- **Drop the "Name" question** (privacy: survey is anonymous).

## 2. Source questionnaire ("General Insurance Questionnaire")
Purpose: gauge public knowledge of the company under review (Guardian General Insurance) and its products. Aimed at **non-customers**.
1. ~~Name~~ (dropped) / Gender / Parish
2. Which insurance do you currently have? (multi) Auto, Property, Commercial, None
3. Which companies come to mind for general insurance? Name three. (unaided recall)
4. What do you think Guardian is best known for? (free text)
5. How familiar are you with Guardian General Insurance? (single) know a lot / know little / recognise name only / never heard
6. In the past month, where have you seen/heard insurance ads? (multi) Newspaper, Radio, Social Media, Television, Email, Billboard, Transit, YouTube, Event, Nowhere

Calls I made (not confirmed by user): gender options = Male / Female / Prefer not to say; parish list = the 14 Jamaican parishes (assumes Jamaica); the welcome screen does **not** name Guardian so unaided recall (Q3) isn't biased; question order kept as in the document.

## 3. What is built (all in `guardian-survey/`, branch `jwi/zen-meitner-fwd6mw`, draft PR https://github.com/Jordachew/budgetbridge/pull/7)
| File | Purpose |
|---|---|
| `index.html` | Entire app, no build step. Survey wizard + admin dashboard. |
| `config.js` | `SUPABASE_URL`, `SUPABASE_ANON_KEY`. **Blank = local demo mode** (localStorage). |
| `supabase/schema.sql` | Table `survey_responses`, RLS (public may only INSERT), `survey_admin` (bcrypt hash of `ADMIN`), RPC `admin_get_responses(p_password)` (security definer, 1s delay on wrong password). |
| `vercel.json` | Static site config + basic headers. |
| `README.md` | Short usage. |

**Survey UX:** animated gradient blobs, glass cards, one question per screen with slide transitions, auto-advance on single-choice, exclusive "None"/"Nowhere" options, progress bar, confetti on submit.
**Admin (🔒 Results tab):** password `ADMIN` -> tabs: Overview (KPIs + animated bars), Insights (auto-generated findings), Detailed analysis (by parish / gender / ad channel / insured vs not, share of mind, keyword cloud, quotes), Responses (searchable table), Downloads (responses CSV, summary CSV, insights Markdown, printable HTML report, JSON). Demo mode has "Load 60 demo responses".
**Security model:** live mode checks the password **server-side** in Postgres; the browser never receives data without it; anon key can only insert. CSV export neutralises formula injection (`= + - @`). All user text is HTML-escaped.

## 4. Tested
Playwright (Chromium, page opened via `file://`): full survey flow, wrong password rejected, `ADMIN` unlocks, all 5 tabs render, all 5 downloads fire, no JS errors. **Not tested against a real Supabase project** (none created yet), so the REST insert and RPC path are unverified live.

## 5. NOT done / blocked (in priority order)
1. **Supabase project not created.** User's org `JPSFP-A` (id `eiysowcoruyvmumiltgy`) has 3 projects, all unrelated: `getthere-tutoring` (nzdsawdejlgmcnkhttnj), `jw-excel-academy` (jftbchpkltnzhxusyfiu), `JPS_FP&A` (bhrswnbenkvflpdjhfpa). I asked whether to create a new `guardian-survey` project (may cost money) or reuse one; **user has not answered**. Do not create without approval.
2. **Run `supabase/schema.sql`** in the chosen project, then fill `config.js` with the project URL + anon/publishable key (anon key is safe to ship in the page).
3. **Vercel deploy not done.** Vercel MCP `list_teams` returned **no teams**, so deploy from MCP may not work. Fallback: import the GitHub repo `Jordachew/budgetbridge` into Vercel with **Root Directory = `guardian-survey`**, Framework = Other, no build command.
4. After deploy: submit a real test response, unlock Results with `ADMIN`, confirm it appears and downloads work, then delete the test row.
5. Optional: change admin password (SQL in README), custom domain, QR code for distribution.

## 6. Environment gotchas seen
- Cloud sandbox **blocked starting a local web server** (`python3 -m http.server`); `file://` testing works.
- Playwright is preinstalled: run `node` with `require('playwright')`.
- PR #7 had a CodeQL "insecure randomness" alert (false positive: `Math.random` in demo seeding/confetti). Fixed by a crypto-backed `rnd()` helper (commit 3656da8). Re-check the scan result.
- Commits must end with the attribution lines required by the session; PRs are drafts.
- Several other MCP servers fail through the agent proxy (403); Supabase and Vercel MCPs do connect.

## 7. Other sessions checked
Listed the user's recent sessions: none relate to this survey. `Nia tutor` likely owns the `getthere-tutoring` Supabase project (unrelated). No reusable Vercel/Supabase setup was found. Only the 20 most recent sessions were seen.

## 8. Suggested next prompt
"Create a new Supabase project called guardian-survey (cost approved), apply `guardian-survey/supabase/schema.sql`, put the URL and anon key in `config.js`, and deploy `guardian-survey` to Vercel. Then verify end to end."
