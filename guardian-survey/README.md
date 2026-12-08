# Insurance Pulse: awareness survey

A static, animated web survey with a password-protected results area (responses, insights, detailed analysis, downloads).

- `index.html`: the whole app (no build step)
- `config.js`: set `SUPABASE_URL` and `SUPABASE_ANON_KEY` (blank = local demo mode)
- `supabase/schema.sql`: table, RLS (public can only INSERT) and the `admin_get_responses(p_password)` RPC. The admin password is stored only as a bcrypt hash, and responses can be read only through that function.
- `vercel.json`: deploy the `guardian-survey` folder as a static site on Vercel.

Admin password: `ADMIN` (change it with `update survey_admin set password_hash = crypt('NEW', gen_salt('bf'));`).

## Version 2: editing the survey, test data

Run `supabase/schema_v2.sql` once (after `schema.sql`) in the Supabase SQL editor. It adds:

- an **Edit survey** button in the admin area: change the welcome page, the thank-you page, the wording of every question, and add, reorder or remove your own questions (pick one, pick several, short answer). Built-in questions keep their answer choices so results stay comparable.
- **test data**: "Add 20 test responses" and "Delete test data" buttons. Test rows are flagged and never mixed up with real ones.

The page still works before the SQL is run: it falls back to the original wording and the edit and test-data buttons show a message.
