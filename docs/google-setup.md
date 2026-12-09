# Step 3 – Google Cloud, OAuth and n8n credentials (you do this)

Never paste a Client Secret, API key or password into the Claude chat. Each one goes straight into the
browser field named below.

**Before you start:** n8n must be running (open http://localhost:5678) and an Ubuntu window must be open.
If the mailbox belongs to someone else, they need to be there for part E, because they sign in themselves.

---

## Trial run: your personal Gmail first (recommended)

Do parts B–F with **your own** Google account. The differences:
- In **C3** choose **External**. In **C6**, add your own Gmail as a test user and still click **Publish app**.
- In **E**, **you** sign in with your personal Gmail. Name the credentials `Gmail – personal (test)` and `Sheets – personal (test)`.
- In **F**, create the sheet and labels in **your** account.

**Switching to the business later:** keep the same project and OAuth client (unless the business is on Workspace and
you want **Internal**, which needs a project created by the business account). Create two *new* credentials,
`Gmail – business` and `Sheets – business`, with the account owner signing in. Make the sheet and labels in the business
account. Then select the new credentials, sheet and labels in each node. Delete the personal credentials when you're done.

## A. Decide who owns the Google Cloud project

- **Business uses Google Workspace** (a custom domain like `info@theirbusiness.ca`): have the account owner sign in to
  console.cloud.google.com with the business account just long enough to do part B and choose **Internal** in C3.
  Internal apps never get the 7-day expiry and show no "unverified" warning.
- **Business uses a regular @gmail.com address**: do parts B and C with **your own** Google account and choose **External**.
  The account owner only signs in during part E. That way nobody shares a password.

## B. Create the project and enable the APIs

1. Go to https://console.cloud.google.com and accept the terms if this is your first time.
2. Click the **project picker** in the top bar (next to "Google Cloud"), then **New project**.
3. Project name: `email-digest`. Leave Location as is. Click **Create**.
4. When it's ready, open the project picker again and **select `email-digest`**. Check that the top bar shows it.
5. Open the **☰ menu**, then **APIs & Services** → **Library**.
6. Search **Gmail API**, open it and click **Enable**.
7. Go back to Library. Search **Google Sheets API**, then **Enable**.
8. Go back to Library. Search **Google Drive API**, then **Enable**. (n8n's Sheets node uses it to find spreadsheets.)

## C. OAuth consent screen ("Google Auth Platform")

1. Open the **☰ menu**, then **Google Auth Platform** (older UI: APIs & Services → OAuth consent screen). Click **Get started**.
2. **App information**: App name `Email Digest (private)`. User support email: your email. Click **Next**.
3. **Audience**: **Internal** if you're on Workspace (see A), otherwise **External**. Click **Next**.
4. **Contact information**: your email. Click **Next**.
5. Tick the box to agree to the Google API Services User Data Policy. Click **Continue**, then **Create**.
6. *External only.* In the left sidebar click **Audience**.
   - Under **Test users** click **Add users**, enter the business Gmail address, then **Save**.
   - Under **Publishing status: Testing** click **Publish app**, then **Confirm**. The status should now say **In production**.
     (Why: see "The 7-day trap" at the bottom.)
   - **Found on 2026-12-07:** Google greys out **Publish app** for External apps until **Branding** has an
     **Application home page** URL and an **Application privacy policy link**, on a domain listed under
     **Authorized domains**. Without those, stay in Testing (with yourself as a test user) and reconnect weekly,
     or use Internal if the business is on Workspace.
   - **Decision (2026-12-07):** the personal trial stays in **Testing**, with the personal Gmail as the only
     test user. When n8n says the Google credential failed (about every 7 days), open the credential in n8n
     and click **Reconnect**. Production gets sorted out at the business switch.
7. You do **not** need to add scopes under **Data Access**. n8n requests them itself when you sign in.

## D. Create the OAuth client (Client ID and Secret)

1. In the left sidebar click **Clients**, then **+ Create client**.
2. Application type: **Web application**. Name: `n8n local`.
3. Leave **Authorized JavaScript origins** empty.
4. Under **Authorized redirect URIs** click **+ Add URI** and type exactly:
   ```
   http://localhost:5678/rest/oauth2-credential/callback
   ```
   That's `http`, not https, with no trailing slash.
5. Click **Create**. A dialog shows the **Client ID** and **Client secret**.
   Newer projects show the secret only once. Leave this tab open and copy both values straight into n8n in part E.
   If you lose the secret, open the client and click **Add secret**.

## E. n8n credentials (the account owner signs in here)

1. Open http://localhost:5678. The first time, it asks you to **Set up owner account**. This is *your* n8n login,
   stored only on this laptop. Use a strong password and save it in a password manager. Skip the survey.
2. **Gmail**: click **+** (top left) → **Credential**, search **Gmail OAuth2 API**, then **Continue**.
   - Check that the **OAuth Redirect URL** shown is `http://localhost:5678/rest/oauth2-credential/callback`.
   - Paste the **Client ID** and **Client Secret** from part D.
   - Click **Sign in with Google**. A popup opens: **the account owner picks the business account** and signs in.
   - On *"Google hasn't verified this app"*, click **Advanced**, then **Go to Email Digest (private) (unsafe)**.
     This is expected, because you're the developer of this private app.
   - On the permissions screen, **tick every checkbox** (or "Select all"), then **Continue**.
   - The popup closes and n8n shows **Account connected**. Rename the credential (click its title) to
     `Gmail – business`, then **Save**.
3. **Google Sheets**: **+** → **Credential**, search **Google Sheets OAuth2 API**. Use the **same Client ID and Secret**,
   then **Sign in with Google** → the business account → Advanced → tick all → Continue.
   Rename it `Sheets – business`, then **Save**.
4. **Anthropic**:
   - At https://console.anthropic.com go to **Settings → Limits** and set a **monthly spend limit** (e.g. $5).
     Expected cost is well under $1/month for ~50 emails/day with Haiku.
   - Go to **API keys**, click **Create key**, name it `n8n-email-digest` and copy it.
   - In n8n: **+** → **Credential**, search **Anthropic**, paste the key into **API Key**, then **Save**
     (n8n tests it automatically). Rename it `Anthropic – digest`.

## F. Business account prep (account owner, about 3 minutes, in their own Gmail/Drive)

1. **Google Sheet**: in Google Sheets click **Blank spreadsheet**, name it `Email Triage Log`, and rename the
   first tab to `log`. Type this header row in row 1, one per column from A to J:
   ```
   received_at | message_id | thread_id | from | subject | category | urgency | summary | action_needed | gmail_link
   ```
   Copy the sheet's URL from the address bar. You'll select it in step 4. (A URL isn't a secret.)
2. **Gmail labels**: in Gmail open **Settings ⚙ → See all settings → Labels → Create new label**, and make
   `Triage`, then nested under it `High`, `Medium` and `Low` (tick "Nest label under: Triage" for each).

---

## The 7-day trap (and how you avoided it)

Google lets an OAuth app sit in **Testing** while you build it. In Testing, with an **External** audience,
every refresh token Google issues **expires after 7 days**. The refresh token is what lets n8n keep reading
Gmail without anyone signing in again. A week later, every Gmail and Sheets node fails with `invalid_grant`,
and the account owner has to sign in again. That's easy to miss on a system that runs unattended.

How to avoid it:
- **Internal** audience (Workspace only): tokens don't have the 7-day limit.
- **External + Publish app → In production** (what C6 does): tokens last until they're revoked. The cost is the
  one-time "unverified app" warning. Unverified apps are capped at 100 users, which is fine for one business account.
  You don't need Google's verification review for a private app like this.
- **If you signed in while still in Testing**, publish the app, then open each Google credential in n8n and click
  **Reconnect / Sign in with Google** again. Old tokens keep their 7-day clock.

Tokens can still be revoked if the account owner **changes their Google password**, removes the app at
myaccount.google.com → Security → Third-party connections, or doesn't use it for 6 months. If that happens,
reconnect the credential in n8n.

## Done when

- [ ] n8n → **Overview → Credentials** lists `Gmail – business`, `Sheets – business` and `Anthropic – digest`, with no red warnings
- [ ] The Google Auth Platform → Audience page says **In production** (or **Internal**)
- [ ] The `Email Triage Log` sheet with the header row and the Triage/* labels exist in the business account
