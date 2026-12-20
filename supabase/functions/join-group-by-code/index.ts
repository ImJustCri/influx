import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const knownErrors: Record<string, { status: number; message: string }> = {
  Unauthorized: { status: 401, message: "Unauthorized" },
  "Invalid invite code": { status: 400, message: "Invalid invite code" },
  "Group not found": { status: 404, message: "Group not found" },
  "Cannot join an active group": {
    status: 409,
    message: "Cannot join an active group",
  },
  "Group has reached its member limit": {
    status: 409,
    message: "Group has reached its member limit",
  },
  "Too many join attempts": {
    status: 429,
    message: "Too many join attempts. Please try again later.",
  },
};

function json(
  body: unknown,
  status = 200,
  additionalHeaders: Record<string, string> = {},
) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
      ...additionalHeaders,
    },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return json({ error: "Method not allowed" }, 405);
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) {
    return json({ error: "Unauthorized" }, 401);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseKey = Deno.env.get("SUPABASE_PUBLISHABLE_KEY") ??
    Deno.env.get("SUPABASE_ANON_KEY");

  if (!supabaseUrl || !supabaseKey) {
    return json({ error: "Server configuration error" }, 500);
  }

  const supabase = createClient(supabaseUrl, supabaseKey, {
    global: { headers: { Authorization: authHeader } },
    auth: {
      persistSession: false,
      autoRefreshToken: false,
      detectSessionInUrl: false,
    },
  });

  const token = authHeader.replace(/^Bearer\s+/i, "").trim();
  if (!token) {
    return json({ error: "Unauthorized" }, 401);
  }

  const { data: { user }, error: userError } = await supabase.auth.getUser(
    token,
  );
  if (userError || !user) {
    return json({ error: "Unauthorized" }, 401);
  }

  const body = await req.json().catch(() => null) as { code?: unknown } | null;
  const code = typeof body?.code === "string" ? body.code.trim() : "";

  if (!/^\d{6}$/.test(code)) {
    return json({ error: "Invalid invite code" }, 400);
  }

  const { data, error } = await supabase.rpc("join_group_by_code", {
    p_code: code,
  });

  if (error) {
    const knownError = knownErrors[error.message];
    if (knownError) {
      return json(
        { error: knownError.message },
        knownError.status,
        knownError.status === 429 ? { "Retry-After": "60" } : {},
      );
    }

    console.error("Group join RPC failed", error.code);
    return json({ error: "Unable to join group" }, 500);
  }

  return json({ ok: true, membership: data });
});
