// MindEase account deletion is intentionally disabled.
// The Admin Portal must deactivate accounts instead of deleting them because
// profile foreign keys cascade to assessments, habits, appointments, and notes.
Deno.serve(async () => {
  return new Response(
    JSON.stringify({
      error: 'Permanent account deletion is disabled to preserve linked student records. Use account deactivation instead.'
    }),
    {
      status: 410,
      headers: { 'Content-Type': 'application/json' }
    }
  );
});
