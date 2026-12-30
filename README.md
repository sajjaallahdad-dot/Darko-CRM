# DARCO CRM

Independent customer relationship management platform for Darco.

## Stack
- React + TypeScript + Vite
- Tailwind CSS
- Supabase Auth + PostgreSQL
- Vercel

## MVP
Customer records, role-aware access, sales pipeline, activity timeline, tasks and follow-ups, CSV import/export, and management dashboard.

## Setup
1. `npm install`
2. Copy `.env.example` to `.env.local` and set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`.
3. `npm run dev`

Database migrations are in `supabase/migrations`.

Never commit service-role keys or real customer data.