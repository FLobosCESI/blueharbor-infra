# Lab 10.2 — Access matrix

Scope: GitHub organisation `bh-fl-org` (repository `bh-runbooks`) and Supabase project
`bh-trackit-dev` (`https://eundcddowlikatafamgr.supabase.co`). Date: 2026-12-21.

| Role | Platform | Permission | Scope | How it is granted | How it is removed |
|---|---|---|---|---|---|
| Anonymous customer | Supabase PostgREST, publishable key | `select` on `public.shipments`; `insert`, `update`, `delete` refused by RLS | `public.shipments`, every row | Policy `anyone can read shipments`, `for select to anon using (true)`; the publishable key is shipped to TrackIt | `drop policy "anyone can read shipments" on public.shipments;` then rotate the publishable key |
| viewer | Supabase Auth, `viewer@blueharbor.test` | Authenticated session, read only: `insert` and `update` refused by RLS | `public.shipments`, every row | User created in Authentication > Users with Auto Confirm; no `role` key in `raw_app_meta_data`; no policy targets `authenticated` for writes | Delete the user in Authentication > Users |
| ops | Supabase Auth, `ops@blueharbor.test` | `insert` and `update` on `public.shipments` | `public.shipments`, every row | `raw_app_meta_data = {"role":"ops"}` plus policies `ops can insert shipments` and `ops can update shipments`, checking `auth.jwt() -> 'app_metadata' ->> 'role' = 'ops'` | `update auth.users set raw_app_meta_data = raw_app_meta_data - 'role' where email = 'ops@blueharbor.test';` then drop both policies; tokens already issued keep the claim until they expire |
| auditor | GitHub, `bh-fl-org/bh-runbooks` | Read: clone, read files, open issues; `git push` refused | Repository `bh-runbooks` | Team `auditors` with the Read role on the repository, membership by invitation | Remove the member from the team, or delete the team |
| CI pipeline | GitHub Actions, `GITHUB_TOKEN` | Read the repository, run `test` and `policy`; no write to `main` | One workflow run, repository scope | Default `GITHUB_TOKEN`, limited by the `permissions:` block; branch ruleset on `main` requires a pull request and the two status checks | Set `permissions: contents: read`, delete the workflow, or delete the ruleset |
| Terraform | Vercel and Supabase management APIs | Create, update and destroy the project, its environment variables and its database | Organisation and project `bh-trackit-dev` | `VERCEL_API_TOKEN` and `SUPABASE_ACCESS_TOKEN` stored as Codespaces secrets, read by the providers | Delete the token in Vercel and in Supabase, update the Codespaces secret, restart the Codespace |

## Evidence

Insert attempt, one token per iteration, body `{"id":"BH-2<RANDOM>","status":"created","hub":"Lille"}`:

| Token | HTTP | Body |
|---|---|---|
| viewer | 403 | `{"code":"42501","details":null,"hint":null,"message":"new row violates row-level security policy for table \"shipments\""}` |
| ops | 201 | empty |

Row created by ops, read back with the publishable key: `BH-231923` / `created` / `Lille` / `2026-12-21T17:42:13.874206+00:00`.

Policies on the table, from `pg_policies`:

| policyname | cmd | roles | qual |
|---|---|---|---|
| anyone can read shipments | SELECT | {anon} | true |
| ops can insert shipments | INSERT | {authenticated} | NULL (condition in `with_check`) |
| ops can update shipments | UPDATE | {authenticated} | `((auth.jwt() -> 'app_metadata'::text) ->> 'role'::text) = 'ops'` |

Token claims: `ops` carries `app_metadata.role = ops` (815 characters), `viewer` does not (802 characters).
