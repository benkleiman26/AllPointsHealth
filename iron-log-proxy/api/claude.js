// Iron Log — Claude proxy (Vercel serverless function).
//
// Holds the Anthropic API key server-side so the iOS app never embeds it.
// The app POSTs a small, constrained request; this function forwards it to the
// Claude Messages API and returns the assistant's text.
//
// Deploy: `vercel deploy` in the iron-log-proxy/ directory, with the env var
// ANTHROPIC_API_KEY set in the Vercel project settings. See README.md.

import Anthropic from "@anthropic-ai/sdk";

const anthropic = new Anthropic(); // reads ANTHROPIC_API_KEY from the environment

// Guardrails so a leaked endpoint URL can't be turned into an open Claude relay.
const MAX_OUTPUT_TOKENS = 16000;
const ALLOWED_INTENTS = new Set([
  "regenerate_plan",      // full workout-plan rebuild between cycles / on program change
  "incorporate_equipment",// fold a newly-available equipment item into the plan
  "swap_for_limitation",  // swap in an alternative exercise for an active limitation
]);

export default async function handler(req, res) {
  if (req.method !== "POST") {
    res.setHeader("Allow", "POST");
    return res.status(405).json({ error: "Method not allowed" });
  }

  try {
    const { intent, system, messages, max_tokens } = req.body ?? {};

    if (!intent || !ALLOWED_INTENTS.has(intent)) {
      return res.status(400).json({ error: "Unknown or missing intent" });
    }
    if (!Array.isArray(messages) || messages.length === 0) {
      return res.status(400).json({ error: "messages must be a non-empty array" });
    }

    const message = await anthropic.messages.create({
      model: "claude-opus-4-8",
      max_tokens: Math.min(max_tokens ?? MAX_OUTPUT_TOKENS, MAX_OUTPUT_TOKENS),
      thinking: { type: "adaptive" },
      output_config: { effort: "high" },
      system: typeof system === "string" ? system : undefined,
      messages,
    });

    // Return the concatenated text blocks; the app parses the plan JSON out of it.
    const text = message.content
      .filter((b) => b.type === "text")
      .map((b) => b.text)
      .join("");

    return res.status(200).json({
      text,
      stop_reason: message.stop_reason,
      usage: message.usage,
    });
  } catch (err) {
    const status = err?.status ?? 500;
    return res.status(status).json({ error: err?.message ?? "Proxy error" });
  }
}
