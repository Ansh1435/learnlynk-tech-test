// LearnLynk Tech Test - Task 3: Edge Function create-task



import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

// Service-role Supabase client
const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
  global: { fetch },
});

type CreateTaskPayload = {
  application_id: string;
  task_type: string;
  due_at: string;
};

const VALID_TYPES = ["call", "email", "review"] as const;

function jsonResponse(
  body: Record<string, unknown>,
  status = 200,
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

serve(async (req: Request) => {
  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  try {
    const body = (await req.json()) as Partial<CreateTaskPayload>;
    const { application_id, task_type, due_at } = body;

    // ---- Validation ----

    if (!application_id || typeof application_id !== "string") {
      return jsonResponse(
        { error: "application_id is required and must be a string" },
        400,
      );
    }

    if (!task_type || typeof task_type !== "string") {
      return jsonResponse(
        { error: "task_type is required and must be a string" },
        400,
      );
    }

    if (!VALID_TYPES.includes(task_type as (typeof VALID_TYPES)[number])) {
      return jsonResponse(
        { error: "task_type must be one of: call, email, review" },
        400,
      );
    }

    if (!due_at || typeof due_at !== "string") {
      return jsonResponse(
        { error: "due_at is required and must be a string" },
        400,
      );
    }

    const dueDate = new Date(due_at);
    if (isNaN(dueDate.getTime())) {
      return jsonResponse(
        { error: "due_at must be a valid ISO 8601 datetime string" },
        400,
      );
    }

    const now = new Date();
    if (dueDate <= now) {
      return jsonResponse(
        { error: "due_at must be in the future" },
        400,
      );
    }

  

    const { data, error } = await supabase
      .from("tasks")
      .insert({
        related_id: application_id,
        type: task_type,
        due_at: dueDate.toISOString(),
      })
      .select("id")
      .single();

    if (error || !data) {
      console.error("Error inserting task:", error);
      return jsonResponse(
        { error: "Failed to create task" },
        500,
      );
    }

    const taskId = data.id as string;

    // ---- Supabase Realtime broadcast: "task.created" ----
    try {
      const channel = supabase.channel("tasks");

      await channel.send({
        type: "broadcast",
        event: "task.created",
        payload: {
          task_id: taskId,
          application_id,
          task_type,
          due_at: dueDate.toISOString(),
        },
      });
    } catch (broadcastErr) {
      // Do not fail the request if broadcast fails; just log.
      console.error("Failed to broadcast task.created:", broadcastErr);
    }

    // ---- Success response ----

    return jsonResponse(
      {
        success: true,
        task_id: taskId,
      },
      200,
    );
  } catch (err) {
    console.error(err);
    return jsonResponse(
      { error: "Internal server error" },
      500,
    );
  }
});
