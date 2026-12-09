# Media Kuppiya LMS

Responsive Next.js starter for **Media Kuppiya – Lahiru K. Madhushan**, a Sinhala-medium G.C.E. A/L Communication & Media Studies learning platform.

## Included

- Responsive branded public landing page with classes, instructor profile, notices, reviews placeholder, CTA and FAQ.
- Student login and registration screens, including Google OAuth button and manual signup fields (name, WhatsApp, NIC, district, batch, email and password).
- Student dashboard shell for enrolled classes, videos, Zoom, PDFs and quizzes.
- Admin console shell with protected role check and management module navigation.
- Supabase PostgreSQL schema with RLS policies for profiles, batches, enrollments, payments, content, quizzes, notices, reviews, FAQs, settings and device sessions.
- PayHere notification signature verification endpoint skeleton.
- Environment variable template.

## Run locally

1. Install Node.js 20+.
2. Copy `.env.example` to `.env.local` and fill in your Supabase project values.
3. In Supabase SQL Editor, run `supabase/schema.sql`.
4. Enable Email/Password and Google providers in Supabase Auth. Configure the Google OAuth redirect URLs for your local and production domains.
5. Install and start:

```bash
npm install
npm run dev
```

Open `http://localhost:3000`.

## Before production launch — required work

This is a runnable application foundation, not a fully audited production deployment. The following integrations must be completed and tested with real provider credentials:

- **Admin bootstrap:** manually promote the trusted owner profile to `admin` in Supabase SQL. Never allow public self-registration as admin.
- **Student profile validation:** add server-side NIC validation and ensure duplicate NIC registration produces a friendly error. Do not expose NIC values in public pages or logs.
- **Device lock:** implement an authenticated server-side RPC/session design with rotating secure HttpOnly cookies, session expiry, atomic replacement, and admin reset. Browser fingerprints alone are not reliable identity proof. Current API route intentionally returns 501 until configured.
- **PayHere:** create payment orders server-side, store expected amount/currency/order ownership, validate the notification signature, enforce idempotency, and atomically activate enrollment only after a verified successful notification. Configure the PayHere notify URL and test sandbox transactions. The included route verifies the signature but deliberately does not unlock courses until the order/RPC logic is added.
- **Bank slips:** create a private Supabase Storage bucket and signed upload flow. Restrict file type/size and only allow the owner and admins to read slips.
- **YouTube:** implement authenticated server-side lesson authorization before returning video metadata. A YouTube unlisted embed is not DRM; users may screen-record. Use a visible moving watermark as a deterrent, not a guarantee.
- **Quizzes:** answer keys are stored separately in an admin-only table. Score answers on the server through a secure RPC/API; never expose answer keys to student clients.
- **Admin CRUD:** connect the admin modules to server actions or authenticated API routes with admin checks. The current admin console is a protected shell, not yet a CRUD interface.
- **Content security:** add rate limits, audit logs, email verification, password reset, CSRF/origin protections where applicable, backups, monitoring and a privacy policy/terms.
- **Legal/privacy:** NIC is sensitive personal data. Collect only what is necessary, restrict staff access, define retention/deletion procedures, and obtain appropriate consent under applicable Sri Lankan law.

## Contact and brand settings

- WhatsApp: `0702762848`
- Email: `mediakuppiyalmk@gmail.com`
- Social links, image assets, PayHere credentials and OAuth credentials should be configured in the admin settings / environment after the corresponding modules are implemented.

## Main routes

- `/` public landing page
- `/login` student login
- `/register` student registration
- `/dashboard` student workspace
- `/admin` admin console

## Design notes

Palette: Royal Navy `#0A192F`, Vibrant Blue `#1D4ED8`, Gold `#F59E0B`, Amber Yellow `#FDE047`. Google Fonts load Inter and Noto Sans Sinhala. Replace the instructor portrait placeholder with an approved portrait in site settings when the asset manager is connected.
