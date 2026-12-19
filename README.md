# Road to Fall 2027

A college, scholarship and marching band tracker. The site is a single page (`index.html`) served by GitHub Pages. Progress, notes, the essay and audition videos are saved in a free Supabase database that only signed-in members can read or change.

**What's public and what's private.** Anyone with the link can see the page itself: the timeline, scholarship list, school contacts and email templates. Everything you type in (checkmarks, notes, GPA, aid offers, the essay, videos) lives in Supabase and only shows after a member signs in. Don't type private details into the page's code files, because the code is public.

## Setup (about 30 minutes, once)

### 1. Make a Supabase project
1. Go to [supabase.com](https://supabase.com) and create a free account.
2. Click **New project**. Pick any name and a strong database password (keep it in your password manager; the site doesn't need it).
3. Wait about two minutes for it to finish.

### 2. Create the database
1. In Supabase, open **SQL Editor** → **New query**.
2. Paste everything in `setup.sql` and click **Run**. It should say "Success".

### 3. Connect the site to the database
1. In Supabase, open **Project Settings** → **API** (or **Data API**).
2. Copy the **Project URL** and the **anon public** key.
3. On GitHub, open `config.js`, click the pencil icon, paste the two values in place of `YOUR-PROJECT` and `YOUR-ANON-KEY`, and click **Commit changes**.

The anon key is designed to be public. Never paste the **service_role** key anywhere in this repository.

### 4. Add who can sign in
In Supabase **SQL Editor**, run this with your real emails:

```sql
insert into public.members (email) values ('your-email@example.com'), ('his-email@example.com');
```

Run it again any time to add someone. To remove someone: `delete from public.members where email = 'their-email@example.com';`

### 5. Tell Supabase where the site lives
1. In Supabase, open **Authentication** → **URL Configuration**.
2. Set **Site URL** to the GitHub Pages address, e.g. `https://YOUR-GITHUB-NAME.github.io/road-to-fall-2027/`.
3. Add the same address under **Redirect URLs** and save.

### 6. Sign in
Open the site, type your email, and click the link Supabase emails you. Open the link on the same device. Pick **Student** or **Family** in "Updating as" so the activity feed shows who did what.

## Good to know
- **Free Supabase projects pause after about a week with no visits.** If the site stops loading progress, open the Supabase dashboard and click **Restore**. Nothing is lost.
- **Sign-in emails are limited** to a few per hour on the free plan. If one doesn't arrive, wait and try again; check spam.
- **Videos:** up to 50 MB a file (about 1–2 minutes of phone video). For longer takes, upload to YouTube as unlisted and paste the link. Free storage is 1 GB in total.

## How to change the site (for him)
Every change is saved in the repository's history (**Commits**), so nothing is ever truly lost.

1. On GitHub, open `index.html` and click the pencil icon (or press `.` to open the full web editor).
2. Find what you want to change. The content is in lists near the top of the `<script>` section:
   - `TASKS`: timeline steps. Each line is `["id","YYYY-MM-DD","Title","Details","link"]`.
   - `SCH`: scholarships. Each line is `[id, group, name, amount, deadline, GPA, who can apply, link]`. Group is `"open"`, `"soon"` or `"reach"`.
   - `SCHOOLS`: the four school cards and their email templates.
   - `DOCS`: the documents checklist.
   - `ESSAY`: the starting essay template (his own version is saved in the database once he edits it on the site).
   - Colors are at the top of the `<style>` section (`--org` is the orange, `--blu` the blue, `--gold` the gold).
3. Keep each `id` the same once it's in use; the saved checkmarks are attached to it. New items need new, unique ids.
4. Click **Commit changes**. GitHub Pages updates the live site in about a minute.

If a change breaks the page, open **Commits**, find the last good version, and restore that file, or ask Claude to fix it.
