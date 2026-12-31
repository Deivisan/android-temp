// Teste estatico da WebUI atual (index.html unico inline + JS valido) e guarda do service.sh.
import { readFileSync } from "node:fs";
import { join } from "node:path";

const root = process.cwd(); // rodar da raiz do repo
const html = readFileSync(join(root, "module/ArchLinux/webroot/index.html"), "utf8");
const svc = readFileSync(join(root, "module/ArchLinux/service.sh"), "utf8");

function assert(cond, msg) {
  if (!cond) { console.error("FAIL:", msg); process.exit(1); }
}

const scripts = html.match(/<script\b[^>]*>/g) || [];
assert(scripts.length === 1, "esperado exatamente 1 <script>, tem " + scripts.length);
assert(!/<script\b[^>]*\bsrc\s*=/i.test(html), "script externo (src=) nao permitido");
assert(!/\b(?:src|href)\s*=\s*["']https?:/i.test(html), "asset externo http nao permitido");

for (const id of ["btn-install", "btn-shell", "inst-badge", "inst-bar", "inst-bar-fill", "inst-msg", "inst-steps", "inst-pct", "inst-sub", "inst-log", "inst-error", "btn-copy-diag", "btn-update", "upd-card", "upd-state", "upd-msg", "upd-log"]) {
  assert(html.includes('id="' + id + '"'), "falta id=" + id);
}
assert(html.includes("arch-install"), "falta arch-install no HTML");
assert(html.includes("arch-install.status"), "falta arch-install.status no HTML");
assert(html.includes("arch-update"), "falta arch-update no HTML");
assert(html.includes("arch-update.status"), "falta arch-update.status no HTML");
assert(html.includes("Rodin Linux"), "marca universal ausente");
assert(/@keyframes shimmer/.test(html) && /prefers-reduced-motion/.test(html), "animações acessíveis ausentes");

const m = html.match(/<script>([\s\S]*?)<\/script>/);
assert(m, "script inline nao encontrado");
try { new Function(m[1]); }
catch (e) { console.error("FAIL: JS inline invalido:", e.message); process.exit(1); }

// service.sh: guarda de chroot ausente antes de repair e do autoboot (archctl boot)
const gi = svc.indexOf("/data/arch/usr");
assert(gi >= 0, "service.sh sem guarda de /data/arch/usr");
assert(gi < svc.indexOf("repair --boot"), "guarda deve vir antes do archctl repair --boot");
assert(gi < svc.indexOf("archctl\" boot"), "guarda deve vir antes do archctl boot");
assert(svc.includes("autoboot"), "service.sh sem autoboot");

// Executa a ponte callback como no gerenciador. Não pode disparar o mesmo comando duas vezes.
const handlers = {}, nodes = {}, calls = [];
function el(id) {
  return nodes[id] ||= { style:{}, classList:{add(){},remove(){}}, addEventListener(event,cb){handlers[id+event]=cb;} };
}
const win = {ksu:{exec(cmd,opts,cb){
  calls.push(cmd);
  if (cb) win[cb](cmd.endsWith(" termux") ? 7 : 0, "{}", "");
}}};
const source = m[1].split("/* ---------- boot ---------- */")[0] + "})();";
new Function("window","document","setTimeout","clearTimeout","setInterval",source)(win,{querySelector:el},()=>1,()=>{},()=>1);
assert(!html.includes('id="btn-termux"'), "painel padrão não deve oferecer sideload de APK");
el("#cmd").value="id -u";
await handlers["#btn-runclick"]();
assert(calls.some(c=>c.includes("arch-enter") && c.includes("id -u")), "executar diretamente no Arch");
assert(!calls.some(c=>/com\.termux|arch-install termux|pm install/.test(c)), "painel deve funcionar sem Termux");
await handlers["#btn-logsclick"]();
assert(calls.some(c=>c.includes("install.log")), "Logs deve incluir a instalação");
win.ksu.exec = (cmd,opts,cb) => {
  calls.push(cmd);
  if (cmd.includes("cat /data/local/tmp/arch-install.status")) win[cb](0, "stage=error\npct=0\nmsg=download ou sha256 falhou\nrc=1\n", "");
  else win[cb](0, "{}", "");
};
await handlers["#btn-installclick"]();
assert(calls.some(c=>c.includes("nohup") && c.includes("install.log") && !c.includes(">/dev/null 2>&1")), "não descartar stderr do instalador");
assert(el("#inst-error").className.includes("show"), "erro deve exibir diagnóstico");
assert(el("#inst-error-hint").textContent.includes("internet"), "erro de download deve orientar rede");
assert(el("#inst-msg").textContent.includes("interrompida"), "status deve explicar interrupção");
console.log("PASS: webui v1.4.1 (1 script inline, ids do instalador, JS valido) + service.sh guarda");
