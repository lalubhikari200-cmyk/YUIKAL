# YUIKAL Backend Setup (free tier)

Isme koi paid cheez nahi hai. Dashboard ke button ke naam time ke saath thode badal sakte hain.

## 1. Free Supabase project banao

1. https://supabase.com par account banao.
2. Ek **Free** plan organization banao. Card add karne ya upgrade karne ki zaroorat nahi.
3. **New project** dabao. Naam: `yuikal`.
4. Strong database password banao aur password manager me save karo. Ye password app, chat ya Git me kabhi mat daalo.
5. Region apne users ke paas wala chuno (India ke liye Mumbai, agar list me ho).
6. Agar project banate waqt "automatically expose new tables" jaisa option dikhe, to use **off** rakho. Migration khud zaroori permissions deta hai.

**Naya, alag project use karo.** Kisi doosri app ke database par ye migration mat chalao.

Free plan limits (November 2026 me check kiye, https://supabase.com/pricing):

| Cheez | Limit |
|---|---|
| Active projects | 2 |
| Database size | 500 MB per project |
| Monthly active users | 50,000 |
| Inactivity | 1 hafte baad project pause ho jata hai (dashboard se resume karo) |
| Automatic backups | Nahi milte |

## 2. Migration chalao

1. Dashboard me **SQL Editor** kholo, **New query** dabao.
2. `supabase/migrations/001_initial_schema.sql` ka **poora** content paste karo.
3. **Run** dabao. "Success" aana chahiye.

Dhyan rakho:

- Ye file **sirf ek baar** chalti hai. Dobara chalane par `already exists` error aayega aur kuch change nahi hoga.
- Poori file ek transaction hai: error aaye to aadha schema nahi banta.
- Baad ke changes ke liye nayi file banao (`002_...sql`). Chal chuki 001 ko edit mat karo.
- `supabase/tests/` ki files **Supabase par kabhi mat chalao**. Wo sirf local throwaway database ke liye hain.

Optional (Supabase CLI wale): CLI migration files ke naam `<timestamp>_name.sql` format me expect karta hai, isliye `001_initial_schema.sql` ko `db push` se pehle rename karna padega. SQL Editor wale tareeke me ye zaroorat nahi.

## 3. Verify karo (SQL Editor me)

```sql
-- 8 rows aani chahiye, sab me rowsecurity = true
select tablename, rowsecurity from pg_tables
where schemaname = 'public' order by tablename;

-- 25 aana chahiye
select count(*) from pg_policies where schemaname = 'public';

-- 0 rows aani chahiye (signed-out user ko koi access nahi)
select table_name, privilege_type from information_schema.role_table_grants
where table_schema = 'public' and grantee = 'anon';
```

Phir dashboard me **Advisors -> Security Advisor** chalao aur har warning padho.

**Do users wala test (zaroor karo):** **Authentication -> Users -> Add user** se do test users banao. `profiles` aur `user_preferences` me dono ki rows apne aap aani chahiye. SQL Editor admin ke roop me chalta hai aur RLS bypass karta hai, isliye wahan ka normal `select` security test nahi hai. Ek user ki tarah test karne ke liye (`USER_A_UUID` badlo):

```sql
begin;
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"USER_A_UUID","role":"authenticated"}', true);
select id from public.profiles;  -- sirf USER_A ki ek row
rollback;
```

## 4. Authentication settings

**Authentication** section me:

- **Email** provider on rakho.
- **Confirm email** on rakho.
- **Anonymous sign-ins** off rakho (anonymous users bhi `authenticated` role paate hain).
- Minimum password length kam se kam 8 rakho.

**Email ki important limit:** Supabase ka default email service sirf aapki organization team ke email addresses par bhejta hai, aur bahut kam rate limit hai (abhi 2 per hour). Asli users ke signup ke liye launch se pehle custom SMTP lagana hoga (kisi provider ka free tier, uski limits check karke), ya Google sign-in. Source: https://supabase.com/docs/guides/auth/auth-smtp

## 5. Keys aur `.env`

1. `.env.example` ko copy karke `.env` banao.
2. Dashboard ke **Connect** button se Project URL aur **publishable key** (`sb_publishable_...`) copy karo.
3. **Secret key / service_role key** kabhi app, `.env`, Git ya screenshot me mat daalo. Wo RLS bypass karti hai.

`.env` `.gitignore` me hai. Flutter integration agle phase me hoga.

## 6. Data model

| Table | Kya store karta hai | Client kya kar sakta hai (sirf apni rows) |
|---|---|---|
| `profiles` | username, display name, avatar URL, bio | read, update |
| `user_preferences` | app/subtitle/audio language, title language, theme, notifications, adult content | read, update |
| `watchlist_entries` | status, favorite, rewatch count, dates | read, add, update, delete |
| `episode_progress` | episode, completed, playback position | read, add, update, delete |
| `anime_reviews` | rating 1-10, review text, spoiler flag | read, add, update, delete |
| `collections` | custom list ka naam, description | read, add, update, delete |
| `collection_items` | collection ke andar anime, order | read, add, update, delete |
| `user_achievements` | achievement key, earned time | sirf read |

### Anime IDs (Flutter phase ke liye important)

- `provider = 'jikan'`: `provider_anime_id` = MyAnimeList `mal_id`.
- `provider = 'anilist'`: `provider_anime_id` = AniList media `id`.
- Database ko pata nahi ki do providers ki IDs same anime hain. Duplicate se bachne ke liye ek rule rakho: AniList response me `idMal` ho to `('jikan', idMal)` save karo, warna `('anilist', id)`.
- Titles aur posters store nahi hote. App unhe provider se laayega aur device par cache karega. Provider ki rate limits aur usage terms (khaas kar paisa kamane wali app ke liye) launch se pehle padho.

### Likhte waqt

- Signup par profile aur preferences apne aap bante hain. App unhe **update** kare, insert/upsert nahi.
- `user_id` insert par apne aap logged-in user ka ho jata hai.
- Upsert conflict columns: watchlist aur reviews `user_id,provider,provider_anime_id`; episodes me `episode_number` bhi; collection items `collection_id,provider,provider_anime_id`.
- `created_at` aur `updated_at` server set karta hai.

## 7. Abhi kya nahi hai (launch se pehle)

- **Achievements award karne ka logic:** table hai, par app khud rows nahi likh sakti. Baad me database trigger ya Edge Function se award karna hoga.
- **Account deletion:** auth user delete hone par uska saara data delete ho jata hai, par app ke andar "Delete my account" flow banana baaki hai. Google Play accounts wali apps se ye maangta hai.
- **Public profiles / shared reviews:** sab private hai. Public karna ho to nayi migration me soch samajh ke policy banao.
- **Abuse limits:** text length limited hai, par ek user ki rows ki ginti limited nahi. Koi 500 MB bhar sakta hai.
- **Backups:** free plan me automatic nahi. Time time par `pg_dump` ya `supabase db dump` se khud lo.

## 8. Local test dobara chalana (optional)

PostgreSQL 15+ chahiye, aur ek **naya khaali local cluster** (stub roles banata hai):

```bash
createdb yk_test
psql -v ON_ERROR_STOP=1 -d yk_test -f supabase/tests/local_supabase_stub.sql
psql -v ON_ERROR_STOP=1 -d yk_test -f supabase/migrations/001_initial_schema.sql
psql -v ON_ERROR_STOP=1 -d yk_test -f supabase/tests/rls_test.sql
```

Har line `PASS` honi chahiye.
