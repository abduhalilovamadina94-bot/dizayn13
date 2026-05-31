# DigNets

DigNets is a realtime social messenger MVP with a Telegram-style chat core and Instagram-style creator feed, redesigned with a dark DN brand interface.

## Run locally

```bash
npm start
```

Open:

```text
http://localhost:5177
```

## Run as a public app without GitHub

On Windows PowerShell:

```powershell
.\start-dignets-public.ps1
```

It creates a public Cloudflare Quick Tunnel URL, so other people can open DigNets from phone or laptop and message through your running server.

Demo account:

```text
username: madina
password: demo12345
```

## Included features

- Sign in and sign up with username, email, phone and password.
- Mobile-first dark DN design inspired by the provided UI flow.
- Home, stories, feed, reels/explore, search, profile, contacts, messages, calls, notifications and settings.
- Realtime chat through Server-Sent Events.
- Direct chats and group chats.
- Image/video upload for posts.
- Likes, saves and comments.
- Local JSON database for demo use.
- PWA manifest and service worker.
- Deploy config for Render Node hosting.
- GitHub-free public tunnel launcher.

## Public internet messaging

Localhost works only on your own computer. For Telegram-like messaging between different users in different places, deploy this same project to a public server.

See:

```text
DEPLOY_PUBLIC_SERVER_UZ.md
```

## Production upgrade path

- Replace JSON database with PostgreSQL.
- Replace local uploads with S3, Cloudflare R2 or Supabase Storage.
- Add Web Push or Firebase Cloud Messaging.
- Add WebRTC TURN server for real audio/video calls.
- Add official Telegram Bot API / Mini App integration.
- Add official Instagram Graph API integration after Meta app review.

## Render note

Do not create a `Dockerfile` in the repository unless you intentionally deploy with Docker. This project is configured as a Render Node service through `render.yaml`.

## Fix GitHub without Git

If your Render deploy shows `unknown instruction: node_modules`, run:

```powershell
.\fix-github-render.ps1
```

The script removes the broken `Dockerfile` from GitHub and uploads the correct DigNets files through the GitHub API.
