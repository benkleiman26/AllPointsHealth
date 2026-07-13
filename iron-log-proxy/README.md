# iron-log-proxy

A tiny Vercel serverless function that forwards Iron Log's plan-generation
requests to the Claude Messages API. It exists for one reason: **keep the
Anthropic API key server-side** so the iOS app never embeds it.

It is **not** a data store — it holds no state and forwards to Claude only.

## Endpoint

`POST /api/claude`

Request body:

```json
{
  "intent": "regenerate_plan | incorporate_equipment | swap_for_limitation",
  "system": "optional system prompt string",
  "messages": [{ "role": "user", "content": "..." }],
  "max_tokens": 16000
}
```

Response:

```json
{ "text": "<assistant text>", "stop_reason": "end_turn", "usage": { ... } }
```

`intent` is validated against an allow-list so a leaked URL can't be used as an
open Claude relay. `max_tokens` is capped at 16000.

## Deploy

1. `cd iron-log-proxy && npm install`
2. Install the Vercel CLI if needed: `npm i -g vercel`
3. `vercel deploy` (first run links/creates the project)
4. In the Vercel dashboard → Project → Settings → Environment Variables, add:
   - `ANTHROPIC_API_KEY` = your Anthropic key
5. Redeploy so the env var takes effect: `vercel deploy --prod`
6. Copy the deployment URL and set it as `ClaudeProxyClient.baseURL` in the app
   (`IronLog/Networking/ClaudeProxyClient.swift`).

## Local dev

`vercel dev` runs the function locally at `http://localhost:3000/api/claude`.
Point the app's `baseURL` there while testing.

## Model

Uses `claude-opus-4-8` with adaptive thinking and `effort: high` — appropriate
for the intelligence-sensitive job of building a coherent, progressive training
plan from the user's equipment, limitations, and recent performance.
