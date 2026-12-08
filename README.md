# JGM Live Captions

Live translated captions for Joshua Generation Ministries services. The pastor's audio is sent
to [Soniox](https://soniox.com), which transcribes and translates it in real time (usually
Malayalam or English into English). The captions go to people's phones, to Resolume on the
screens, and optionally to YouTube Live.

Live site: https://translate.joshuageneration.org

## Pages

| Route | What it is |
| --- | --- |
| `/` and `/audience` | Phone page for the congregation (`audience.html`) |
| `/client` | Admin page: audio input, Soniox connection, languages, settings (`client.html`) |
| `/captions` | Caption display for Resolume's browser source (`captions.html`) |
| `/transcript` | Transcript: review, edit and tag lines; exports with `?format=json`, `txt`, `csv` or `srt` |
| `/logs` | Server log, live |
| `/portal` | Transcribe a recorded talk (`portal.html`) |

## How it fits together

```
mic or tab audio → /client page ──(WebSocket, 16 kHz PCM)──→ ws-server.js ──→ Soniox
                                                                  │
          phones (/audience, SSE) ←── captions ───────────────────┤
          Resolume (/captions, WebSocket) ←───────────────────────┤
          YouTube Live (HTTP POST) ←──────────────────────────────┤
          /transcript and captions.log ←──────────────────────────┘
```

- `ws-server.js`: the server (Express, WebSockets, the Soniox connection, the transcript page).
- `segmenter.js`: turns Soniox's word stream into caption lines.
- `caption-queue.js`: optional review delay, so a line can be fixed or rejected before it's sent.
- `corrections.js`: "wrong → right" word fixes for the rest of a service.
- `follow-scroll.js`: auto-scroll shared by the phone page and the transcript (inlined by the server).

## Running it locally

Needs Node.js 22 or newer. The server and CI use Node.js 26.

```
npm install
npm start           # http://localhost:8080 (set PORT to change it)
npm test            # unit tests
npm run smoke       # starts the app and checks every page loads in headless Chrome
```

Running the server in this folder writes `server.log` and `captions.log` here.

## Settings (`.env`)

All optional. The Soniox key is normally typed into the admin page, and the languages are picked there.

| Setting | What it does |
| --- | --- |
| `PORT` | Port to listen on (8080 locally; 3000 in Docker) |
| `SONIOX_MASTER_API_KEY` | Fallback Soniox key for the server |
| `YOUTUBE_CAPTION_URL` | YouTube Live caption ingestion URL at startup. Starting a connection on the admin page replaces it with the page's YouTube field (empty turns YouTube off). |
| `LANGUAGE` | Caption language code sent to YouTube (default `en`) |
| `SONIOX_AUTO_HINTS` | Languages to expect when the source language is "auto" (default `ml,en,hi,ta,kn,te`) |
| `SONIOX_MAX_ENDPOINT_DELAY_MS` | How long Soniox waits before ending a sentence (500 to 3000, default 2000) |

The Soniox model is set in `ws-server.js` (`SONIOX_MODEL`), not in `.env`.

## Deploying

Merging to `main` deploys automatically (`.github/workflows/deploy.yml`):

1. Unit tests, the smoke check, and a check that the Docker image builds and starts.
2. Over SSH to the Linode server: pull `main`, then `docker compose up -d --build`.
3. Wait for the live site to answer.

On the server the app runs in Docker on port 3000, behind Caddy (which handles HTTPS). A deploy
restarts the server, which resets the service status to offline.

Every file the app needs must be listed in the `Dockerfile`'s `COPY` lines.
