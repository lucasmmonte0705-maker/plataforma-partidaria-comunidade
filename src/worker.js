const JSON_HEADERS = { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' };
const UFS = new Set('AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO'.split(' '));
const json = (data, status=200, headers={}) => new Response(JSON.stringify(data), {status, headers:{...JSON_HEADERS,...headers}});
const err = (message,status=400) => json({error:message},status);
const id = () => crypto.randomUUID();
const code = () => 'BR-' + Array.from(crypto.getRandomValues(new Uint8Array(6)), b => 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'[b % 32]).join('').match(/.{1,4}/g).join('-');
const now = () => new Date().toISOString();
async function body(req){ try{return await req.json()}catch{return {}} }
async function audit(env, actor, action, type=null, target=null, details={}) {
 await env.DB.prepare('INSERT INTO audit_log(id,actor_user_id,action,target_type,target_id,details_json) VALUES(?,?,?,?,?,?)').bind(id(),actor||null,action,type,target,JSON.stringify(details)).run();
}
async function sign(value, secret){
 const key=await crypto.subtle.importKey('raw',new TextEncoder().encode(secret),{name:'HMAC',hash:'SHA-256'},false,['sign']);
 const sig=await crypto.subtle.sign('HMAC',key,new TextEncoder().encode(value));
 return btoa(String.fromCharCode(...new Uint8Array(sig))).replace(/\+/g,'-').replace(/\//g,'_').replace(/=+$/,'');
}
const hex = bytes => Array.from(new Uint8Array(bytes), b=>b.toString(16).padStart(2,'0')).join('');
async function hashPassword(password,salt){
 const key=await crypto.subtle.importKey('raw',new TextEncoder().encode(password),'PBKDF2',false,['deriveBits']);
 return hex(await crypto.subtle.deriveBits({name:'PBKDF2',hash:'SHA-256',salt:new TextEncoder().encode(salt),iterations:100000},key,256));
}
async function makeSession(user,env){
 const payload=btoa(unescape(encodeURIComponent(JSON.stringify({sub:user.id,email:user.email,exp:Date.now()+Number(env.SESSION_DAYS||7)*86400000})))).replace(/\+/g,'-').replace(/\//g,'_').replace(/=+$/,'');
 return payload+'.'+await sign(payload,env.SESSION_SECRET);
}
async function currentUser(req,env){
 const token=(req.headers.get('cookie')||'').split(';').map(x=>x.trim()).find(x=>x.startsWith('session='))?.slice(8);
 if(!token||!env.SESSION_SECRET)return null;
 const [payload,sig]=token.split('.'); if(!payload||!sig||await sign(payload,env.SESSION_SECRET)!==sig)return null;
 try{const p=JSON.parse(decodeURIComponent(escape(atob(payload.replace(/-/g,'+').replace(/_/g,'/')))));if(p.exp<Date.now())return null;return await env.DB.prepare('SELECT * FROM users WHERE id=?').bind(p.sub).first();}catch{return null;}
}
const safeUser = u => ({id:u.id,email:u.email,name:u.display_name,uf:u.uf,ideology:u.ideology,avatarUrl:u.avatar_url,status:u.status,role:u.role|| (u.is_admin?'admin':'member'),isAdmin:['owner','admin'].includes(u.role)||(!!u.is_admin),isOwner:u.role==='owner',verificationCode:u.verification_code,youtubeChannel:u.youtube_channel});
async function requireApproved(req,env){const u=await currentUser(req,env);if(!u)return {response:err('Faça login para continuar.',401)};if(u.status!=='approved'&&!u.is_admin)return {response:err('Seu perfil ainda não foi aprovado.',403)};return {user:u};}
async function requireAdmin(req,env){const u=await currentUser(req,env);if(!u)return {response:err('Faça login.',401)};if(!['owner','admin'].includes(u.role|| (u.is_admin?'admin':'member')))return {response:err('Acesso restrito à administração.',403)};return {user:u};}
async function requireOwner(req,env){const u=await currentUser(req,env);if(!u)return {response:err('Faça login.',401)};if(u.role!=='owner')return {response:err('Somente o proprietário pode gerenciar administradores.',403)};return {user:u};}
async function verifyTurnstile(token,ip,env){if(!env.TURNSTILE_SECRET)return true;if(!token)return false;const f=new FormData();f.set('secret',env.TURNSTILE_SECRET);f.set('response',token);if(ip)f.set('remoteip',ip);const r=await fetch('https://challenges.cloudflare.com/turnstile/v0/siteverify',{method:'POST',body:f});const d=await r.json();return !!d.success;}

const OFFICIAL_PARTIES = [
 ['MDB','MOVIMENTO DEMOCRÁTICO BRASILEIRO','15'],['PDT','PARTIDO DEMOCRÁTICO TRABALHISTA','12'],['PT','PARTIDO DOS TRABALHADORES','13'],['PCdoB','PARTIDO COMUNISTA DO BRASIL','65'],['PSB','PARTIDO SOCIALISTA BRASILEIRO','40'],['PSDB','PARTIDO DA SOCIAL DEMOCRACIA BRASILEIRA','45'],['AGIR','AGIR','36'],['MOBILIZA','MOBILIZAÇÃO NACIONAL','33'],['CIDADANIA','CIDADANIA','23'],['PV','PARTIDO VERDE','43'],['AVANTE','AVANTE','70'],['PP','PROGRESSISTAS','11'],['PSTU','PARTIDO SOCIALISTA DOS TRABALHADORES UNIFICADO','16'],['PCB','PARTIDO COMUNISTA BRASILEIRO','21'],['PRTB','PARTIDO RENOVADOR TRABALHISTA BRASILEIRO','28'],['DC','DEMOCRACIA CRISTÃ','27'],['PCO','PARTIDO DA CAUSA OPERÁRIA','29'],['PODE','PODEMOS','20'],['REPUBLICANOS','REPUBLICANOS','10'],['PSOL','PARTIDO SOCIALISMO E LIBERDADE','50'],['PL','PARTIDO LIBERAL','22'],['PSD','PARTIDO SOCIAL DEMOCRÁTICO','55'],['SOLIDARIEDADE','SOLIDARIEDADE','77'],['NOVO','PARTIDO NOVO','30'],['REDE','REDE SUSTENTABILIDADE','18'],['DEMOCRATA','DEMOCRATA','35'],['UP','UNIDADE POPULAR','80'],['UNIÃO','UNIÃO BRASIL','44'],['PRD','PARTIDO RENOVAÇÃO DEMOCRÁTICA','25'],['MISSÃO','PARTIDO MISSÃO','14']
];
async function seedOfficialParties(env, ownerId){
 for (const [acronym,name,number] of OFFICIAL_PARTIES) {
  await env.DB.prepare("INSERT OR IGNORE INTO parties(id,name,acronym,description,created_by,status,is_official,official_number) VALUES(?,?,?,?,?,'active',1,?)")
   .bind('official-'+acronym.toLowerCase().replace(/[^a-z0-9]/g,''),name,acronym,'Partido político registrado no TSE. Número de legenda: '+number,ownerId,number).run();
 }
}

async function route(req,env){
 const url=new URL(req.url), path=url.pathname, method=req.method;
 if(path==='/api/health')return json({ok:true,app:env.APP_NAME||'Comunidade Política'});
 if(path==='/api/config'&&method==='GET')return json({turnstileSiteKey:env.TURNSTILE_SITE_KEY||'',appName:env.APP_NAME||'Comunidade Política'});
 if(path==='/api/public/summary'&&method==='GET'){const [p,e,u]=await Promise.all([env.DB.prepare("SELECT COUNT(*) AS n FROM parties WHERE status='active'").first(),env.DB.prepare("SELECT COUNT(*) AS n FROM elections WHERE status NOT IN ('draft','cancelled')").first(),env.DB.prepare("SELECT COUNT(*) AS n FROM users WHERE status='approved'").first()]);return json({parties:p?.n||0,elections:e?.n||0,approvedUsers:u?.n||0});}
 if(path==='/api/public/users'&&method==='GET'){
  const q=(url.searchParams.get('q')||'').trim().slice(0,60);if(q.length<2)return json({users:[]});
  const {results}=await env.DB.prepare("SELECT id,display_name,uf,ideology,avatar_url FROM users WHERE status='approved' AND display_name LIKE ? ORDER BY display_name LIMIT 20").bind('%'+q+'%').all();return json({users:results});
 }
 const publicUser=path.match(/^\/api\/public\/users\/([^/]+)$/);if(publicUser&&method==='GET'){
  const u=await env.DB.prepare("SELECT id,display_name,uf,ideology,avatar_url,created_at FROM users WHERE id=? AND status='approved'").bind(publicUser[1]).first();if(!u)return err('Perfil não encontrado.',404);
  const party=await env.DB.prepare("SELECT p.id,p.name,p.acronym,m.role FROM party_memberships m JOIN parties p ON p.id=m.party_id WHERE m.user_id=? AND m.status='active' LIMIT 1").bind(u.id).first();
  const {results}=await env.DB.prepare("SELECT id,content,created_at FROM posts WHERE user_id=? AND status='published' ORDER BY created_at DESC LIMIT 20").bind(u.id).all();return json({user:u,party,posts:results});
 }
 if(path==='/api/public/feed'&&method==='GET'){
  const viewer=await currentUser(req,env);const {results}=await env.DB.prepare("SELECT p.id,p.content,p.created_at,u.id AS user_id,u.display_name,u.avatar_url,u.uf,pt.acronym,(SELECT COUNT(*) FROM post_likes l WHERE l.post_id=p.id) AS like_count,(SELECT COUNT(*) FROM post_comments c WHERE c.post_id=p.id) AS comment_count,CASE WHEN ? IS NOT NULL AND EXISTS(SELECT 1 FROM post_likes l2 WHERE l2.post_id=p.id AND l2.user_id=?) THEN 1 ELSE 0 END AS liked FROM posts p JOIN users u ON u.id=p.user_id LEFT JOIN party_memberships pm ON pm.user_id=u.id AND pm.status='active' LEFT JOIN parties pt ON pt.id=pm.party_id WHERE p.status='published' AND u.status='approved' GROUP BY p.id ORDER BY p.created_at DESC LIMIT 60").bind(viewer?.id||null,viewer?.id||null).all();return json({posts:results});
 }
 const postComments=path.match(/^\/api\/public\/posts\/([^/]+)\/comments$/);if(postComments&&method==='GET'){
  const {results}=await env.DB.prepare("SELECT c.id,c.content,c.created_at,u.id AS user_id,u.display_name,u.avatar_url FROM post_comments c JOIN users u ON u.id=c.user_id WHERE c.post_id=? ORDER BY c.created_at ASC LIMIT 100").bind(postComments[1]).all();return json({comments:results});
 }
 if(path==='/api/public/parties'&&method==='GET'){const {results}=await env.DB.prepare("SELECT p.id,p.name,p.acronym,p.description,p.logo_url,p.color_hex,p.is_official,p.official_number,p.created_at,u.display_name AS president_name,(SELECT COUNT(*) FROM party_memberships m WHERE m.party_id=p.id AND m.status='active') AS member_count FROM parties p LEFT JOIN users u ON u.id=p.president_user_id WHERE p.status='active' ORDER BY p.name").all();return json({parties:results});}
 if(path==='/api/public/elections'&&method==='GET'){const {results}=await env.DB.prepare("SELECT e.id,e.title,e.description,e.election_type,e.party_id,e.starts_at,e.ends_at,e.candidacy_deadline,e.status,e.created_at,p.name AS party_name,p.acronym AS party_acronym FROM elections e LEFT JOIN parties p ON p.id=e.party_id WHERE e.status NOT IN ('draft','cancelled') ORDER BY e.starts_at DESC").all();return json({elections:results});}
 const publicResults=path.match(/^\/api\/public\/elections\/([^/]+)\/results$/);if(publicResults&&method==='GET'){const e=await env.DB.prepare("SELECT id,title,status,ends_at FROM elections WHERE id=? AND status NOT IN ('draft','cancelled')").bind(publicResults[1]).first();if(!e)return err('Eleição não encontrada.',404);if(e.status!=='closed'&&new Date(e.ends_at)>new Date())return err('Os resultados serão publicados após o encerramento da votação.',403);const {results}=await env.DB.prepare("SELECT c.id,c.statement,u.display_name,p.acronym,COUNT(v.id) AS votes FROM candidacies c JOIN users u ON u.id=c.user_id LEFT JOIN parties p ON p.id=c.party_id LEFT JOIN votes v ON v.candidacy_id=c.id AND v.election_id=c.election_id WHERE c.election_id=? AND c.status='approved' GROUP BY c.id ORDER BY votes DESC,u.display_name").bind(e.id).all();const total=results.reduce((n,x)=>n+Number(x.votes||0),0);return json({election:e,candidates:results.map(x=>({...x,percentage:total?Math.round(Number(x.votes)*10000/total)/100:0})),totalVotes:total});}
 if((path==='/api/auth/register'||path==='/api/auth/login')&&method==='POST'){
  const b=await body(req);if(!env.SESSION_SECRET)return err('Login ainda não configurado.',503);
  if(!await verifyTurnstile(b.turnstileToken,req.headers.get('CF-Connecting-IP'),env))return err('Verificação anti-robô não concluída.',403);
  const username=String(b.username||'').trim().toLowerCase(), password=String(b.password||'');
  if(!/^[a-z0-9._-]{3,30}$/.test(username))return err('O usuário deve ter de 3 a 30 caracteres: letras sem acento, números, ponto, hífen ou _.');
  if(password.length<8||password.length>128)return err('A senha deve ter de 8 a 128 caracteres.');
  const key='local:'+username;let u=await env.DB.prepare('SELECT * FROM users WHERE google_sub=?').bind(key).first();
  if(path==='/api/auth/register'){
   if(u)return err('Esse nome de usuário já existe.',409);
   const salt=hex(crypto.getRandomValues(new Uint8Array(16)));const uid=id();
   try{await env.DB.prepare('INSERT INTO users(id,google_sub,email,display_name,uf,youtube_channel,verification_code,status,is_admin,password_hash,password_salt) VALUES(?,?,?,?,?,?,?,?,?,?,?)').bind(uid,key,username,username,'CE','',code(),'profile_incomplete',0,await hashPassword(password,salt),salt).run();}catch{return err('Não foi possível criar a conta. Tente outro nome de usuário.',409);}
   u=await env.DB.prepare('SELECT * FROM users WHERE id=?').bind(uid).first();
  }else{
   if(u&&u.locked_until>Date.now())return err('Muitas tentativas. Aguarde 15 minutos.',429);
   if(!u||await hashPassword(password,u.password_salt)!==u.password_hash){
    if(u){const n=(u.failed_logins||0)+1;await env.DB.prepare('UPDATE users SET failed_logins=?,locked_until=? WHERE id=?').bind(n>=5?0:n,n>=5?Date.now()+900000:0,u.id).run();}
    return err('Usuário ou senha incorretos.',401);
   }
   await env.DB.prepare('UPDATE users SET failed_logins=0,locked_until=0 WHERE id=?').bind(u.id).run();
  }
  if(u.role==='owner')await seedOfficialParties(env,u.id);const cookie=await makeSession(u,env);return json({user:safeUser(u),needsProfile:u.status==='profile_incomplete'},200,{'set-cookie':`session=${cookie}; HttpOnly; Secure; SameSite=Lax; Path=/; Max-Age=${Number(env.SESSION_DAYS||7)*86400}`});
 }
 if(path==='/api/auth/me'&&method==='GET'){const u=await currentUser(req,env);return json({user:u?safeUser(u):null});}
 if(path==='/api/auth/logout'&&method==='POST')return json({ok:true},200,{'set-cookie':'session=; HttpOnly; Secure; SameSite=Lax; Path=/; Max-Age=0'});
 if(path==='/api/profile'&&method==='POST'){
  const u=await currentUser(req,env);if(!u)return err('Faça login.',401);const b=await body(req);
  if(!b.name?.trim()||!UFS.has(b.uf)||!b.youtubeChannel?.trim())return err('Informe nome, UF e canal do YouTube.');
  const youtube=String(b.youtubeChannel).trim();if(!/^https:\/\/(www\.)?(youtube\.com|m\.youtube\.com)\//i.test(youtube)&&!/^@[\w.-]{3,}$/i.test(youtube))return err('Informe um link válido do YouTube ou @identificador.');
  await env.DB.prepare("UPDATE users SET display_name=?,uf=?,ideology=?,avatar_url=?,youtube_channel=?,status='pending',rejection_reason=NULL WHERE id=?").bind(b.name.trim().slice(0,80),b.uf,b.ideology||null,b.avatarUrl||null,youtube,u.id).run();
  if(b.partyId){try{await env.DB.prepare("INSERT INTO party_memberships(id,party_id,user_id,status) VALUES(?,?,?,'pending')").bind(id(),b.partyId,u.id).run();}catch{}}const updated=await env.DB.prepare('SELECT * FROM users WHERE id=?').bind(u.id).first();await audit(env,u.id,'profile_submitted','user',u.id);return json({user:safeUser(updated),message:'Perfil enviado. Publique o código de verificação no canal informado e aguarde a análise administrativa.'});
 }
 if(path==='/api/parties'&&method==='GET'){const {results}=await env.DB.prepare("SELECT p.id,p.name,p.acronym,p.description,p.logo_url,p.color_hex,p.is_official,p.official_number,p.created_at,u.display_name AS president_name,(SELECT COUNT(*) FROM party_memberships m WHERE m.party_id=p.id AND m.status='active') AS member_count FROM parties p LEFT JOIN users u ON u.id=p.president_user_id WHERE p.status='active' ORDER BY p.name").all();return json({parties:results});}
 if(path==='/api/parties'&&method==='POST'){
  const {response,user}=await requireAdmin(req,env);if(response)return response;const b=await body(req);if(!b.name?.trim()||!b.acronym?.trim())return err('Informe nome e sigla.');
  const pid=id();const logo=String(b.logoUrl||'').trim();if(logo&&!/^https:\/\//i.test(logo))return err('O logotipo precisa usar HTTPS.');const color=String(b.colorHex||'').trim();if(color&&!/^#[0-9a-fA-F]{6}$/.test(color))return err('Informe uma cor hexadecimal válida.');try{await env.DB.prepare('INSERT INTO parties(id,name,acronym,description,logo_url,color_hex,created_by,president_user_id) VALUES(?,?,?,?,?,?,?,?)').bind(pid,b.name.trim().slice(0,100),b.acronym.trim().toUpperCase().slice(0,12),b.description||'',logo||null,color||null,user.id,user.id).run();await env.DB.prepare("INSERT INTO party_memberships(id,party_id,user_id,role,status,decided_at,decided_by) VALUES(?,?,?,'president','active',?,?)").bind(id(),pid,user.id,now(),user.id).run();await audit(env,user.id,'party_created','party',pid);return json({id:pid},201);}catch{return err('Não foi possível criar o partido. Verifique se a sigla já existe.');}
 }
 const partyBrand=path.match(/^\/api\/admin\/parties\/([^/]+)\/branding$/);if(partyBrand&&method==='POST'){
  const {response,user}=await requireAdmin(req,env);if(response)return response;const b=await body(req);const logo=String(b.logoUrl||'').trim();const color=String(b.colorHex||'').trim();if(logo&&!/^https:\/\//i.test(logo))return err('O logotipo precisa usar HTTPS.');if(color&&!/^#[0-9a-fA-F]{6}$/.test(color))return err('Informe uma cor hexadecimal válida.');const result=await env.DB.prepare('UPDATE parties SET logo_url=?,color_hex=? WHERE id=?').bind(logo||null,color||null,partyBrand[1]).run();if(!result.meta?.changes)return err('Partido não encontrado.',404);await audit(env,user.id,'party_branding_updated','party',partyBrand[1]);return json({ok:true});
 }
 const join=path.match(/^\/api\/parties\/([^/]+)\/join$/);if(join&&method==='POST'){
  const {response,user}=await requireApproved(req,env);if(response)return response;const active=await env.DB.prepare("SELECT id FROM party_memberships WHERE user_id=? AND status='active'").bind(user.id).first();if(active)return err('Você já possui filiação ativa. Solicite a saída antes de pedir outra.');
  try{await env.DB.prepare("INSERT INTO party_memberships(id,party_id,user_id,status) VALUES(?,?,?,'pending')").bind(id(),join[1],user.id).run();return json({message:'Solicitação de filiação enviada.'},201);}catch{return err('Já existe uma solicitação ou não foi possível localizar o partido.');}
 }
 if(path==='/api/posts'&&method==='POST'){
  const {response,user}=await requireApproved(req,env);if(response)return response;const b=await body(req);const content=String(b.content||'').trim();if(!content||content.length>3000)return err('A publicação deve ter entre 1 e 3.000 caracteres.');const pid=id();await env.DB.prepare("INSERT INTO posts(id,user_id,content,status) VALUES(?,?,?,'published')").bind(pid,user.id,content).run();await audit(env,user.id,'post_created','post',pid);return json({id:pid},201);
 }
 const like=path.match(/^\/api\/posts\/([^/]+)\/like$/);if(like&&method==='POST'){
  const {response,user}=await requireApproved(req,env);if(response)return response;const p=await env.DB.prepare("SELECT id FROM posts WHERE id=? AND status='published'").bind(like[1]).first();if(!p)return err('Publicação não encontrada.',404);const existing=await env.DB.prepare('SELECT id FROM post_likes WHERE post_id=? AND user_id=?').bind(p.id,user.id).first();if(existing)await env.DB.prepare('DELETE FROM post_likes WHERE id=?').bind(existing.id).run();else await env.DB.prepare('INSERT INTO post_likes(id,post_id,user_id) VALUES(?,?,?)').bind(id(),p.id,user.id).run();return json({liked:!existing});
 }
 const comment=path.match(/^\/api\/posts\/([^/]+)\/comments$/);if(comment&&method==='POST'){
  const {response,user}=await requireApproved(req,env);if(response)return response;const b=await body(req);const content=String(b.content||'').trim();if(!content||content.length>1000)return err('O comentário deve ter entre 1 e 1.000 caracteres.');const p=await env.DB.prepare("SELECT id FROM posts WHERE id=? AND status='published'").bind(comment[1]).first();if(!p)return err('Publicação não encontrada.',404);await env.DB.prepare('INSERT INTO post_comments(id,post_id,user_id,content) VALUES(?,?,?,?)').bind(id(),p.id,user.id,content).run();return json({ok:true},201);
 }
 if(path==='/api/messages/users'&&method==='GET'){
  const {response}=await requireApproved(req,env);if(response)return response;const q=(url.searchParams.get('q')||'').trim().slice(0,60);if(q.length<2)return json({users:[]});const {results}=await env.DB.prepare("SELECT id,display_name,uf,avatar_url FROM users WHERE status='approved' AND display_name LIKE ? ORDER BY display_name LIMIT 20").bind('%'+q+'%').all();return json({users:results});
 }
 const dm=path.match(/^\/api\/messages\/([^/]+)$/);if(dm&&method==='GET'){
  const {response,user}=await requireApproved(req,env);if(response)return response;const other=await env.DB.prepare("SELECT id,display_name,avatar_url FROM users WHERE id=? AND status='approved'").bind(dm[1]).first();if(!other)return err('Usuário não encontrado.',404);if(other.id===user.id)return err('Não é possível conversar consigo mesmo.');const pair=[user.id,other.id].sort().join(':');let conv=await env.DB.prepare('SELECT id FROM conversations WHERE pair_key=?').bind(pair).first();if(!conv){const cid=id();await env.DB.prepare('INSERT OR IGNORE INTO conversations(id,pair_key) VALUES(?,?)').bind(cid,pair).run();conv=await env.DB.prepare('SELECT id FROM conversations WHERE pair_key=?').bind(pair).first();await env.DB.prepare('INSERT OR IGNORE INTO conversation_members(conversation_id,user_id) VALUES(?,?)').bind(conv.id,user.id).run();await env.DB.prepare('INSERT OR IGNORE INTO conversation_members(conversation_id,user_id) VALUES(?,?)').bind(conv.id,other.id).run();}const allowed=await env.DB.prepare('SELECT 1 AS ok FROM conversation_members WHERE conversation_id=? AND user_id=?').bind(conv.id,user.id).first();if(!allowed)return err('Conversa indisponível.',403);const {results}=await env.DB.prepare('SELECT m.id,m.sender_id,m.content,m.created_at,u.display_name FROM messages m JOIN users u ON u.id=m.sender_id WHERE m.conversation_id=? ORDER BY m.created_at ASC LIMIT 200').bind(conv.id).all();return json({conversationId:conv.id,other,messages:results});
 }
 if(dm&&method==='POST'){
  const {response,user}=await requireApproved(req,env);if(response)return response;const other=await env.DB.prepare("SELECT id FROM users WHERE id=? AND status='approved'").bind(dm[1]).first();if(!other||other.id===user.id)return err('Destinatário inválido.');const b=await body(req);const content=String(b.content||'').trim();if(!content||content.length>2000)return err('A mensagem deve ter entre 1 e 2.000 caracteres.');const pair=[user.id,other.id].sort().join(':');let conv=await env.DB.prepare('SELECT id FROM conversations WHERE pair_key=?').bind(pair).first();if(!conv){await env.DB.prepare('INSERT OR IGNORE INTO conversations(id,pair_key) VALUES(?,?)').bind(id(),pair).run();conv=await env.DB.prepare('SELECT id FROM conversations WHERE pair_key=?').bind(pair).first();await env.DB.prepare('INSERT OR IGNORE INTO conversation_members(conversation_id,user_id) VALUES(?,?)').bind(conv.id,user.id).run();await env.DB.prepare('INSERT OR IGNORE INTO conversation_members(conversation_id,user_id) VALUES(?,?)').bind(conv.id,other.id).run();}await env.DB.prepare('INSERT INTO messages(id,conversation_id,sender_id,content) VALUES(?,?,?,?)').bind(id(),conv.id,user.id,content).run();return json({ok:true},201);
 }
 if(path==='/api/elections'&&method==='GET'){const {results}=await env.DB.prepare("SELECT e.*,p.name AS party_name,p.acronym AS party_acronym FROM elections e LEFT JOIN parties p ON p.id=e.party_id WHERE e.status NOT IN ('draft','cancelled') ORDER BY e.starts_at DESC").all();return json({elections:results});}
 if(path==='/api/elections'&&method==='POST'){
  const {response,user}=await requireAdmin(req,env);if(response)return response;const b=await body(req);if(!b.title||!b.startsAt||!b.endsAt||!b.candidacyDeadline||!['general','internal'].includes(b.type))return err('Preencha nome, tipo e prazos.');if(new Date(b.endsAt)<=new Date(b.startsAt)||new Date(b.candidacyDeadline)>new Date(b.startsAt))return err('Confira os prazos da eleição.');if(b.type==='internal'&&!b.partyId)return err('Eleição interna exige um partido.');const eid=id();await env.DB.prepare('INSERT INTO elections(id,title,description,election_type,party_id,starts_at,ends_at,candidacy_deadline,rules_json,status,created_by) VALUES(?,?,?,?,?,?,?,?,?,?,?)').bind(eid,b.title,b.description||'',b.type,b.partyId||null,b.startsAt,b.endsAt,b.candidacyDeadline,JSON.stringify(b.rules||{}),'scheduled',user.id).run();await audit(env,user.id,'election_created','election',eid);return json({id:eid},201);
 }
 const cands=path.match(/^\/api\/public\/elections\/([^/]+)\/candidates$/);if(cands&&method==='GET'){const {results}=await env.DB.prepare("SELECT c.id,c.statement,u.display_name,p.acronym FROM candidacies c JOIN users u ON u.id=c.user_id JOIN elections e ON e.id=c.election_id LEFT JOIN parties p ON p.id=c.party_id WHERE c.election_id=? AND c.status='approved' AND e.status NOT IN ('draft','cancelled') ORDER BY u.display_name").bind(cands[1]).all();return json({candidates:results});}
 const candidacy=path.match(/^\/api\/elections\/([^/]+)\/candidacies$/);if(candidacy&&method==='POST'){
  const {response,user}=await requireApproved(req,env);if(response)return response;const e=await env.DB.prepare('SELECT * FROM elections WHERE id=?').bind(candidacy[1]).first();if(!e)return err('Eleição não encontrada.',404);if(new Date()>new Date(e.candidacy_deadline))return err('Prazo de candidaturas encerrado.');const m=await env.DB.prepare("SELECT party_id FROM party_memberships WHERE user_id=? AND status='active'").bind(user.id).first();if(!m)return err('É necessário estar filiado a um partido para se candidatar.');if(e.election_type==='internal'&&m.party_id!==e.party_id)return err('Você não pertence ao partido desta eleição.');const b=await body(req);try{const cid=id();await env.DB.prepare("INSERT INTO candidacies(id,election_id,user_id,party_id,statement) VALUES(?,?,?,?,?)").bind(cid,e.id,user.id,m.party_id,b.statement||'').run();return json({id:cid,message:'Candidatura enviada para análise.'},201);}catch{return err('Você já possui candidatura nesta eleição ou não foi possível concluir.');}
 }
 const vote=path.match(/^\/api\/elections\/([^/]+)\/vote$/);if(vote&&method==='POST'){
  const {response,user}=await requireApproved(req,env);if(response)return response;const b=await body(req);const e=await env.DB.prepare("SELECT * FROM elections WHERE id=? AND status NOT IN ('draft','cancelled','closed')").bind(vote[1]).first();if(!e||new Date()<new Date(e.starts_at)||new Date()>new Date(e.ends_at))return err('Esta votação não está aberta.');const rules=JSON.parse(e.rules_json||'{}');if(rules.allowedUFs?.length&&!rules.allowedUFs.includes(user.uf))return err('Seu estado não está habilitado para esta votação.',403);if(e.election_type==='internal'){const m=await env.DB.prepare("SELECT party_id FROM party_memberships WHERE user_id=? AND status='active'").bind(user.id).first();if(!m||m.party_id!==e.party_id)return err('Esta votação é restrita aos filiados do partido.');}const c=await env.DB.prepare("SELECT id FROM candidacies WHERE id=? AND election_id=? AND status='approved'").bind(b.candidacyId,e.id).first();if(!c)return err('Candidatura inválida.');try{await env.DB.prepare('INSERT INTO votes(id,election_id,voter_user_id,candidacy_id) VALUES(?,?,?,?)').bind(id(),e.id,user.id,c.id).run();return json({message:'Voto registrado.'},201);}catch{return err('Você já votou nesta eleição.');}
 }
 if(path==='/api/admin/pending-users'&&method==='GET'){
  const {response}=await requireAdmin(req,env);if(response)return response;const {results}=await env.DB.prepare("SELECT id,email,display_name,uf,ideology,avatar_url,youtube_channel,verification_code,created_at FROM users WHERE status='pending' ORDER BY created_at").all();return json({users:results});
 }
 const review=path.match(/^\/api\/admin\/users\/([^/]+)\/(approve|reject)$/);if(review&&method==='POST'){
  const {response,user}=await requireAdmin(req,env);if(response)return response;const b=await body(req);const status=review[2]==='approve'?'approved':'rejected';await env.DB.prepare('UPDATE users SET status=?,reviewed_at=?,reviewed_by=?,rejection_reason=? WHERE id=?').bind(status,now(),user.id,status==='rejected'?(b.reason||'') : null,review[1]).run();await audit(env,user.id,'user_'+status,'user',review[1],{reason:b.reason||''});return json({ok:true,status});
 }
 const pm=path.match(/^\/api\/parties\/([^/]+)\/memberships\/([^/]+)\/(approve|reject)$/);if(pm&&method==='POST'){
  const {response,user}=await requireApproved(req,env);if(response)return response;const party=await env.DB.prepare('SELECT * FROM parties WHERE id=?').bind(pm[1]).first();if(!party)return err('Partido não encontrado.',404);if(party.president_user_id!==user.id&&!user.is_admin)return err('Somente a presidência do partido pode decidir filiações.',403);const m=await env.DB.prepare("SELECT * FROM party_memberships WHERE id=? AND party_id=? AND status='pending'").bind(pm[2],pm[1]).first();if(!m)return err('Solicitação não encontrada.',404);if(pm[3]==='approve'){const active=await env.DB.prepare("SELECT id FROM party_memberships WHERE user_id=? AND status='active'").bind(m.user_id).first();if(active)return err('Este usuário já possui filiação ativa.');await env.DB.prepare("UPDATE party_memberships SET status='active',decided_at=?,decided_by=? WHERE id=?").bind(now(),user.id,m.id).run();}else await env.DB.prepare("UPDATE party_memberships SET status='rejected',decided_at=?,decided_by=? WHERE id=?").bind(now(),user.id,m.id).run();await audit(env,user.id,'membership_'+pm[3],'membership',m.id);return json({ok:true});
 }
 if(path==='/api/admin/memberships'&&method==='GET'){
  const {response}=await requireAdmin(req,env);if(response)return response;const {results}=await env.DB.prepare("SELECT m.*,p.name AS party_name,p.acronym,u.display_name,u.email FROM party_memberships m JOIN parties p ON p.id=m.party_id JOIN users u ON u.id=m.user_id WHERE m.status='pending' ORDER BY m.requested_at").all();return json({memberships:results});
 }
 const mr=path.match(/^\/api\/admin\/memberships\/([^/]+)\/(approve|reject)$/);if(mr&&method==='POST'){
  const {response,user}=await requireAdmin(req,env);if(response)return response;const m=await env.DB.prepare("SELECT * FROM party_memberships WHERE id=? AND status='pending'").bind(mr[1]).first();if(!m)return err('Solicitação não encontrada.',404);if(mr[2]==='approve'){const active=await env.DB.prepare("SELECT id FROM party_memberships WHERE user_id=? AND status='active'").bind(m.user_id).first();if(active)return err('Este usuário já possui filiação ativa.');await env.DB.prepare("UPDATE party_memberships SET status='active',decided_at=?,decided_by=? WHERE id=?").bind(now(),user.id,m.id).run();}else await env.DB.prepare("UPDATE party_memberships SET status='rejected',decided_at=?,decided_by=? WHERE id=?").bind(now(),user.id,m.id).run();await audit(env,user.id,'membership_'+mr[2],'membership',m.id);return json({ok:true});
 }
 if(path==='/api/admin/candidacies'&&method==='GET'){
  const {response}=await requireAdmin(req,env);if(response)return response;const {results}=await env.DB.prepare("SELECT c.*,e.title AS election_title,u.display_name,p.acronym FROM candidacies c JOIN elections e ON e.id=c.election_id JOIN users u ON u.id=c.user_id LEFT JOIN parties p ON p.id=c.party_id WHERE c.status='pending' ORDER BY c.submitted_at").all();return json({candidacies:results});
 }
 const cr=path.match(/^\/api\/admin\/candidacies\/([^/]+)\/(approve|reject)$/);if(cr&&method==='POST'){
  const {response,user}=await requireAdmin(req,env);if(response)return response;await env.DB.prepare('UPDATE candidacies SET status=?,decided_at=? WHERE id=? AND status=\'pending\'').bind(cr[2]==='approve'?'approved':'rejected',now(),cr[1]).run();await audit(env,user.id,'candidacy_'+cr[2],'candidacy',cr[1]);return json({ok:true});
 }
 const pr=path.match(/^\/api\/admin\/parties\/([^/]+)\/president$/);if(pr&&method==='POST'){
  const {response,user}=await requireAdmin(req,env);if(response)return response;const b=await body(req);const target=await env.DB.prepare("SELECT id FROM party_memberships WHERE party_id=? AND user_id=? AND status='active'").bind(pr[1],b.userId).first();if(!target)return err('O novo presidente precisa ser filiado ativo ao partido.');await env.DB.prepare('UPDATE parties SET president_user_id=? WHERE id=?').bind(b.userId,pr[1]).run();await env.DB.prepare("UPDATE party_memberships SET role=CASE WHEN user_id=? THEN 'president' ELSE 'member' END WHERE party_id=? AND status='active'").bind(b.userId,pr[1]).run();await audit(env,user.id,'party_president_changed','party',pr[1],{newPresident:b.userId});return json({ok:true});
 }
 if(path==='/api/admin/staff'&&method==='GET'){const {response}=await requireOwner(req,env);if(response)return response;const {results}=await env.DB.prepare("SELECT id,email,display_name,uf,status,role,created_at FROM users WHERE status='approved' ORDER BY CASE role WHEN 'owner' THEN 0 WHEN 'admin' THEN 1 WHEN 'moderator' THEN 2 ELSE 3 END,display_name").all();return json({staff:results});}
 const staffRole=path.match(/^\/api\/admin\/staff\/([^/]+)\/role$/);if(staffRole&&method==='POST'){const {response,user}=await requireOwner(req,env);if(response)return response;const b=await body(req);if(!['admin','member'].includes(b.role))return err('Cargo inválido.');if(staffRole[1]===user.id)return err('O proprietário não pode alterar o próprio cargo.');const target=await env.DB.prepare('SELECT id,role FROM users WHERE id=?').bind(staffRole[1]).first();if(!target)return err('Usuário não encontrado.',404);if(target.role==='owner')return err('A propriedade principal não pode ser alterada por este painel.',403);await env.DB.prepare('UPDATE users SET role=?,is_admin=? WHERE id=?').bind(b.role,b.role==='admin'?1:0,staffRole[1]).run();await audit(env,user.id,'staff_role_changed','user',staffRole[1],{role:b.role});return json({ok:true,role:b.role});}
 if(path==='/api/admin/audit'&&method==='GET'){
  const {response}=await requireAdmin(req,env);if(response)return response;const {results}=await env.DB.prepare('SELECT a.*,u.display_name AS actor_name FROM audit_log a LEFT JOIN users u ON u.id=a.actor_user_id ORDER BY a.created_at DESC LIMIT 200').all();return json({events:results});
 }
 return err('Rota não encontrada.',404);
}
export default { async fetch(req,env){try{if(new URL(req.url).pathname.startsWith('/api/'))return await route(req,env);return env.ASSETS.fetch(req);}catch(e){return json({error:'Erro interno do servidor.'},500);}}};
