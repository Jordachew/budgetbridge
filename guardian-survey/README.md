# Insurance Pulse: awareness survey

A static, animated web survey with a password-protected results area (responses, insights, detailed analysis, downloads).

- `index.html`: the whole app (no build step)
- `config.js`: set `SUPABASE_URL` and `SUPABASE_ANON_KEY` (blank = local demo mode)
- `supabase/schema.sql`: table, RLS (public can only INSERT) and the `admin_get_responses(p_password)` RPC. The admin password is stored only as a bcrypt hash, and responses can be read only through that function.
- `vercel.json`: deploy the `guardian-survey` folder as a static site on Vercel.

Admin password: `ADMIN` (change it with `update survey_admin set password_hash = crypt('NEW', gen_salt('bf'));`).
