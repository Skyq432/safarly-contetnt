# Safarly Content Approval Portal

A static, mobile-friendly weekly content workflow for Safarly Travels. The admin page uploads social content; the client-facing page lets the CEO review, approve, request edits, download media, copy captions and send general feedback.

## 1. Set up Supabase

1. Open the Supabase project.
2. Go to **SQL Editor** → **New query**.
3. Paste the complete contents of `database.sql`.
4. Click **Run**.

The SQL creates all tables, the public `media` storage bucket, the Safarly brand record and the link-accessible policies used by this portal.

## 2. Publish on GitHub Pages

1. Create a new GitHub repository.
2. Upload every file and folder in this project, preserving the structure.
3. Open **Settings** → **Pages**.
4. Under **Build and deployment**, choose **Deploy from a branch**.
5. Select the `main` branch and `/ (root)`, then save.

## URLs

- Client review portal: `https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/`
- Admin workspace: `https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/admin/`

The **Copy review link** button in the admin page automatically creates a link for the selected week.

## Supabase configuration

The browser-safe project URL and publishable key are stored in `config.js`.

The Supabase secret key is deliberately not included anywhere in the website. A static browser project only needs the publishable key.

## Main features

- Weekly content planner and date selector
- Images, videos, carousels and caption-only posts
- Full-screen media preview
- New content versions without losing history
- Per-post approval or edit request
- Approve or reject an entire week
- Caption copying and media download
- Client notes and meeting/call requests
- Admin feedback inbox and resolved status
- Safarly navy and gold branding

## Brand details used

- Navy: `#162F40`
- Gold: `#DEA253`
- Email: `admin@safarlytravels.com`
- WhatsApp: `+44 7440 618746`
- Social: `@safarly_travels`
