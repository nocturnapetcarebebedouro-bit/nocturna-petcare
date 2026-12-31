import { createClient } from "npm:@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods": "POST, OPTIONS" };
const sai = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const token = (req.headers.get("Authorization") ?? "").replace("Bearer ", "");
  const { data: { user } } = await admin.auth.getUser(token);
  if (!user) return sai({ erro: "Faça login novamente." }, 401);
  const { data: eu } = await admin.from("profiles").select("papel").eq("id", user.id).single();
  if (eu?.papel !== "adm") return sai({ erro: "Só o administrador pode fazer isso." }, 403);

  const { acao, id, nome, email, senha, papel } = await req.json();
  if (!senha || senha.length < 8) return sai({ erro: "A senha precisa de 8 caracteres ou mais." }, 400);
  if (acao === "senha") {
    const { error } = await admin.auth.admin.updateUserById(id, { password: senha });
    return error ? sai({ erro: error.message }, 400) : sai({ ok: true });
  }
  if (!["ajudante", "dona", "adm"].includes(papel)) return sai({ erro: "Permissão inválida." }, 400);
  const { data, error } = await admin.auth.admin.createUser({ email, password: senha, email_confirm: true });
  if (error) return sai({ erro: error.message }, 400);
  const r = await admin.from("profiles").update({ nome, papel }).eq("id", data.user.id);
  return r.error ? sai({ erro: r.error.message }, 400) : sai({ ok: true });
});
