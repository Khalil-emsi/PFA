const pptx = require("pptxgenjs");
const p = new pptx();
p.defineLayout({ name: "W", width: 13.333, height: 7.5 });
p.layout = "W";
p.theme = { headFontFace: "Cambria", bodyFontFace: "Calibri" };
p.author = "PFA"; p.company = "PFA";

// palette
const NAVY="1A2A52", NAVY2="26305C", MAROON="7A1C2B", TEAL="1C7293", GREEN="27AE60", RED="C0392B",
      AMBER="E08E0B", ICE="EAF1F5", WHITE="FFFFFF", GREY="5A6B74", TEXT="1A2A33", MUTE="6B7C85";
const HEAD="Cambria", BODY="Calibri";
const CH="X:/PFA/results/evidence/sprint7/charts/";
const EMSI_LOGO="X:/PFA/docs/assets/emsi.png", HON_LOGO="X:/PFA/docs/assets/honoris.png";

// ---- layouts ----
p.defineSlideMaster({ title:"COVER", background:{ color:WHITE } });
p.defineSlideMaster({ title:"CONTENT", background:{ color:WHITE }, objects:[
  { placeholder:{ options:{ name:"title", type:"title", x:0.6, y:0.42, w:12.1, h:0.95,
      fontFace:HEAD, fontSize:30, bold:true, color:NAVY, align:"left", valign:"middle" }, text:" " } },
  { text:{ text:"Architecture réseau hybride Zero Trust  ·  EMSI — PFA 2026-2027", options:{ x:0.6, y:7.02, w:10.5, h:0.35,
      fontFace:BODY, fontSize:9, color:MUTE, align:"left", isTextBox:true, margin:0 } } },
], slideNumber:{ x:12.6, y:7.02, w:0.6, h:0.35, fontFace:BODY, fontSize:9, color:MUTE, align:"right" }});
p.defineSlideMaster({ title:"DARK", background:{ color:NAVY }, objects:[
  { placeholder:{ options:{ name:"title", type:"title", x:0.6, y:0.42, w:12.1, h:0.95,
      fontFace:HEAD, fontSize:30, bold:true, color:WHITE, align:"left", valign:"middle" }, text:" " } },
], slideNumber:{ x:12.6, y:7.02, w:0.6, h:0.35, fontFace:BODY, fontSize:9, color:"9FB3BD", align:"right" }});

const tb = (o)=>Object.assign({ isTextBox:true, margin:0, fontFace:BODY }, o);
function bullets(items, o){ return items.map((t,i)=>({ text:t, options:{ bullet:{ indent:16 }, breakLine:true, paraSpaceAfter:8, ...o } })); }

// chips / cards
function chip(s,x,y,w,txt,fill,tc){ s.addText(txt,tb({x,y,w,h:0.34,fontSize:11,bold:true,color:tc||WHITE,align:"center",valign:"middle",fill:{color:fill},rectRadius:0.06,shape:p.ShapeType.roundRect})); }

// =================== S1 COVER (EMSI house style) ===================
let s = p.addSlide({ masterName:"COVER" });
s.addImage({ path:EMSI_LOGO, x:0.7, y:0.55, w:2.5, h:0.543 });
s.addImage({ path:HON_LOGO, x:10.93, y:0.49, w:1.7, h:0.66 });
s.addText("SOUTENANCE DE PROJET DE FIN D'ANNÉE",
  tb({ x:0.8, y:1.98, w:11.73, h:0.4, fontSize:15, bold:true, color:MAROON, align:"center", charSpacing:2 }));
s.addText("Cycle Ingénieur — 5ème année · Cybersécurité et Infrastructures Réseaux (5CIR)",
  tb({ x:0.8, y:2.44, w:11.73, h:0.4, fontSize:13, color:GREY, align:"center" }));
// boxed title (mirrors the rapport cover)
s.addShape(p.ShapeType.roundRect, { x:1.4, y:3.0, w:10.53, h:1.45, fill:{ color:WHITE }, line:{ color:NAVY, width:2 }, rectRadius:0.06 });
s.addText("Architecture réseau hybride sécurisée\nselon le modèle Zero Trust",
  tb({ x:1.6, y:3.0, w:10.13, h:1.45, fontFace:HEAD, fontSize:30, bold:true, color:NAVY, align:"center", valign:"middle", lineSpacingMultiple:1.0 }));
s.addText("La sécurité des architectures réseaux avancées et du Cloud",
  tb({ x:0.8, y:4.6, w:11.73, h:0.4, fontSize:14, italic:true, color:GREY, align:"center" }));
s.addText("Site local pfSense  ·  Cloud AWS  ·  Tunnel WireGuard  ·  Keycloak SSO/MFA  ·  Suricata + Wazuh",
  tb({ x:0.8, y:5.12, w:11.73, h:0.35, fontSize:11, color:MUTE, align:"center" }));
s.addText("Réalisé par", tb({ x:2.2, y:5.68, w:4.3, h:0.32, align:"center", bold:true, color:MAROON, fontSize:12 }));
s.addText("Walid Benhachimi\nKhalil Aaraba", tb({ x:2.2, y:6.02, w:4.3, h:0.7, align:"center", valign:"top", color:TEXT, fontSize:14, lineSpacingMultiple:1.1 }));
s.addText("Encadré par", tb({ x:6.83, y:5.68, w:4.3, h:0.32, align:"center", bold:true, color:MAROON, fontSize:12 }));
s.addText("Mme Loubna Chaibi", tb({ x:6.83, y:6.02, w:4.3, h:0.7, align:"center", valign:"top", color:TEXT, fontSize:14 }));
s.addText("EMSI — École Marocaine des Sciences de l'Ingénieur  ·  Honoris United Universities",
  tb({ x:0.8, y:6.82, w:11.73, h:0.32, fontSize:11, color:MUTE, align:"center" }));
s.addText("Année universitaire 2026 – 2027",
  tb({ x:0.8, y:7.12, w:11.73, h:0.3, fontSize:11, bold:true, color:NAVY, align:"center" }));
s.addNotes("Bonjour. Nous présentons notre PFA : une architecture réseau hybride sécurisée selon le modèle Zero Trust, mesurée avant et après contre quatre attaques.");

// =================== S2 Contexte ===================
s = p.addSlide({ masterName:"CONTENT" });
s.addText("Contexte et problématique", { placeholder:"title" });
s.addText(bullets([
  "Les systèmes d'information sont hybrides : un site local et des ressources dans le Cloud, reliés par Internet.",
  "Le modèle classique accorde une confiance implicite à tout ce qui est « à l'intérieur » du réseau.",
  "Conséquence : un seul poste compromis suffit à balayer les deux sites, deviner des mots de passe, rebondir et exfiltrer des données — souvent sans alerte.",
], { fontSize:16, color:TEXT }), tb({ x:0.6, y:1.7, w:7.1, h:3.8, valign:"top" }));
// stat card
s.addShape(p.ShapeType.roundRect, { x:8.2, y:1.9, w:4.5, h:3.3, fill:{ color:ICE }, line:{ color:ICE }, rectRadius:0.1 });
s.addText("1", tb({ x:8.2, y:2.15, w:4.5, h:1.3, fontFace:HEAD, fontSize:84, bold:true, color:RED, align:"center" }));
s.addText("poste compromis", tb({ x:8.2, y:3.5, w:4.5, h:0.5, fontSize:18, bold:true, color:NAVY, align:"center" }));
s.addText("= les deux sites exposés, de la reconnaissance à l'exfiltration",
  tb({ x:8.6, y:4.05, w:3.7, h:1.0, fontSize:13, color:GREY, align:"center" }));

// =================== S3 Hypothèse ===================
s = p.addSlide({ masterName:"CONTENT" });
s.addText("Hypothèse et objectifs", { placeholder:"title" });
s.addShape(p.ShapeType.roundRect, { x:0.6, y:1.65, w:12.1, h:1.25, fill:{ color:NAVY }, rectRadius:0.1, line:{ color:NAVY } });
s.addText([
  { text:"« Ne jamais faire confiance, toujours vérifier »", options:{ bold:true, color:WHITE } },
  { text:"   — modèle Zero Trust (NIST SP 800-207)", options:{ color:"9FB3BD" } },
], tb({ x:1.0, y:1.65, w:11.3, h:1.25, fontSize:18, valign:"middle" }));
s.addText(bullets([
  "Hypothèse : une architecture conçue selon le Zero Trust réduit nettement la surface d'attaque et la portée d'une compromission, pour un surcoût de performance acceptable.",
  "Méthode : quatre scénarios d'attaque (A1 à A4) rejoués 5 fois chacun, mesurés à l'état AVANT (confiance implicite) puis APRÈS (Zero Trust), sur le site local et le site Cloud.",
  "Deux questions : les attaques sont-elles bloquées ? sont-elles détectées — et en combien de temps ?",
], { fontSize:16, color:TEXT }), tb({ x:0.6, y:3.2, w:12.1, h:3.4, valign:"top" }));

// =================== S4 Architecture ===================
s = p.addSlide({ masterName:"CONTENT" });
s.addText("Architecture hybride", { placeholder:"title" });
// local box
s.addShape(p.ShapeType.roundRect, { x:0.6, y:1.8, w:5.2, h:4.6, fill:{ color:ICE }, line:{ color:TEAL, width:1.5 }, rectRadius:0.08 });
s.addText("SITE LOCAL — pfSense (deny by default)", tb({ x:0.8, y:2.0, w:4.8, h:0.4, fontSize:13, bold:true, color:NAVY }));
[["USERS 10.10.10.0/24","client · Kali (attaquant)",TEAL],
 ["SERVERS 10.10.20.0/24","app RH + Keycloak SSO",TEAL],
 ["ADMIN 10.10.30.0/24","Wazuh (SIEM) + Suricata",TEAL]].forEach((z,i)=>{
  const y=2.5+i*1.25;
  s.addShape(p.ShapeType.roundRect,{x:0.85,y,w:4.7,h:1.05,fill:{color:WHITE},line:{color:"C7D7DF"},rectRadius:0.06});
  s.addText(z[0],tb({x:1.05,y:y+0.12,w:4.3,h:0.35,fontSize:12,bold:true,color:NAVY2}));
  s.addText(z[1],tb({x:1.05,y:y+0.5,w:4.3,h:0.4,fontSize:11,color:GREY}));
});
// tunnel
s.addShape(p.ShapeType.roundRect,{x:6.05,y:3.65,w:1.25,h:1.0,fill:{color:GREEN},rectRadius:0.1,line:{color:GREEN}});
s.addText("Tunnel\nWireGuard\nchiffré",tb({x:6.05,y:3.72,w:1.25,h:0.9,fontSize:9.5,bold:true,color:WHITE,align:"center",valign:"middle"}));
// cloud box
s.addShape(p.ShapeType.roundRect, { x:7.55, y:1.8, w:5.2, h:4.6, fill:{ color:"EFF4EF" }, line:{ color:GREEN, width:1.5 }, rectRadius:0.08 });
s.addText("SITE CLOUD — AWS VPC (security groups)", tb({ x:7.75, y:2.0, w:4.8, h:0.4, fontSize:13, bold:true, color:NAVY }));
[["Sous-réseau public 10.20.1.0/24","gateway WireGuard + NAT (seul IP public)"],
 ["Sous-réseau privé 10.20.2.0/24","app Finance + base de données (aucun IP public)"]].forEach((z,i)=>{
  const y=2.5+i*1.35;
  s.addShape(p.ShapeType.roundRect,{x:7.8,y,w:4.7,h:1.15,fill:{color:WHITE},line:{color:"CBE0CB"},rectRadius:0.06});
  s.addText(z[0],tb({x:8.0,y:y+0.14,w:4.3,h:0.35,fontSize:12,bold:true,color:NAVY2}));
  s.addText(z[1],tb({x:8.0,y:y+0.52,w:4.3,h:0.5,fontSize:11,color:GREY}));
});
s.addText("Identité et accès unifiés par Keycloak (SSO + MFA) ; détection centralisée dans Wazuh.",
  tb({x:7.8,y:5.55,w:4.7,h:0.7,fontSize:11,italic:true,color:GREEN}));

// =================== S5 ZT appliqué ===================
s = p.addSlide({ masterName:"CONTENT" });
s.addText("Le modèle Zero Trust, appliqué", { placeholder:"title" });
const cols=[["DÉCIDER",TEAL,"Keycloak","Identités, rôles (employee / finance / admin), MFA imposé (TOTP), protection anti-force-brute."],
 ["APPLIQUER",NAVY,"pfSense · AWS SG · oauth2-proxy","Cloisonnement deny-by-default par zone, security groups minimaux, SSO devant chaque application."],
 ["OBSERVER",GREEN,"Suricata · Wazuh","IDS réseau + SIEM : règles A1–A4, mapping MITRE ATT&CK, réponse automatique (bannissement d'IP)."]];
cols.forEach((c,i)=>{
  const x=0.6+i*4.07;
  s.addShape(p.ShapeType.roundRect,{x,y:1.8,w:3.85,h:4.4,fill:{color:ICE},line:{color:"D5E2E8"},rectRadius:0.1});
  s.addShape(p.ShapeType.roundRect,{x:x+1.3,y:2.1,w:1.25,h:0.5,fill:{color:c[1]},rectRadius:0.1,line:{color:c[1]}});
  s.addText(c[0],tb({x:x+1.3,y:2.12,w:1.25,h:0.46,fontSize:12,bold:true,color:WHITE,align:"center",valign:"middle"}));
  s.addText(c[2],tb({x:x+0.25,y:2.85,w:3.35,h:0.9,fontFace:HEAD,fontSize:17,bold:true,color:NAVY,align:"center"}));
  s.addText(c[3],tb({x:x+0.3,y:3.85,w:3.25,h:2.1,fontSize:13,color:TEXT,align:"center",valign:"top"}));
});

// =================== S6 attaques ===================
s = p.addSlide({ masterName:"CONTENT" });
s.addText("Les quatre attaques", { placeholder:"title" });
s.addText("Toutes lancées depuis Kali (10.10.10.66, un poste USERS compromis), 5 fois chacune.",
  tb({x:0.6,y:1.45,w:12.1,h:0.4,fontSize:13,italic:true,color:GREY}));
const atk=[["A1","Reconnaissance","Balayage des réseaux pour cartographier hôtes et ports ouverts.","T1046"],
 ["A2","Force brute","Essais de mots de passe contre SSH et le formulaire de connexion.","T1110"],
 ["A3","Mouvement latéral","Rebond du poste vers le serveur, puis vers la base de données Cloud.","T1021.004"],
 ["A4","Exfiltration","Extraction du contenu de la base de données Cloud.","T1048"]];
atk.forEach((a,i)=>{
  const x=0.6+(i%2)*6.15, y=2.0+Math.floor(i/2)*2.25;
  s.addShape(p.ShapeType.roundRect,{x,y,w:5.9,h:2.0,fill:{color:ICE},line:{color:"D5E2E8"},rectRadius:0.08});
  s.addShape(p.ShapeType.roundRect,{x:x+0.25,y:y+0.3,w:0.95,h:0.95,fill:{color:NAVY},rectRadius:0.08,line:{color:NAVY}});
  s.addText(a[0],tb({x:x+0.25,y:y+0.3,w:0.95,h:0.95,fontFace:HEAD,fontSize:26,bold:true,color:WHITE,align:"center",valign:"middle"}));
  s.addText(a[1],tb({x:x+1.4,y:y+0.28,w:4.2,h:0.5,fontSize:17,bold:true,color:NAVY}));
  s.addText(a[2],tb({x:x+1.4,y:y+0.8,w:4.3,h:0.9,fontSize:12.5,color:GREY,valign:"top"}));
  chip(s,x+1.4,y+1.55,1.6,"MITRE "+a[3],RED);
});

// =================== S7 AVANT ===================
s = p.addSlide({ masterName:"CONTENT" });
s.addText("État AVANT — le point de départ", { placeholder:"title" });
const head=[{text:"Attaque",options:{bold:true,color:WHITE,fill:{color:NAVY}}},
 {text:"Résultat",options:{bold:true,color:WHITE,fill:{color:NAVY}}},
 {text:"Détection Wazuh",options:{bold:true,color:WHITE,fill:{color:NAVY}}}];
const rows=[["A1 balayage","4 hôtes / 12 ports (local), 2 / 4 (Cloud)","non — aucune alerte"],
 ["A2 force brute SSH","mot de passe trouvé","oui (seul cas détecté)"],
 ["A2 force brute formulaire","mot de passe trouvé","non — aucune alerte"],
 ["A3 mouvement latéral","2 machines atteintes sur 2","partielle (connexion SSH seulement)"],
 ["A4 exfiltration","200 lignes + empreintes, 7,3 Ko","non — aucune alerte"]];
const body=rows.map(r=>r.map((c,j)=>({text:c,options:{color:j==2&&c.startsWith("non")?RED:(j==2&&c.startsWith("oui")?GREEN:TEXT),fontSize:13,valign:"middle"}})));
s.addTable([head,...body], { x:0.6, y:1.75, w:12.1, colW:[3.3,5.0,3.8], rowH:0.62,
  border:{type:"solid",color:"DDE6EA",pt:1}, fontFace:BODY, align:"left", valign:"middle", fill:{color:WHITE} });
s.addText("L'attaquant réussit tout et passe presque inaperçu : seule la force brute SSH déclenche une alerte.",
  tb({x:0.6,y:5.9,w:12.1,h:0.6,fontSize:14,italic:true,bold:true,color:NAVY}));

// ---- chart slides ----
function chartSlide(title, img, caption, capColor){
  const sl = p.addSlide({ masterName:"CONTENT" });
  sl.addText(title, { placeholder:"title" });
  sl.addImage({ path:img, x:1.7, y:1.65, w:7.9, h:4.05 });  // 8x4.2 aspect
  sl.addShape(p.ShapeType.roundRect,{x:9.9,y:1.9,w:2.9,h:3.5,fill:{color:ICE},line:{color:"D5E2E8"},rectRadius:0.1});
  sl.addText(caption, tb({x:10.1,y:2.15,w:2.55,h:3.0,fontSize:14,color:capColor||NAVY,valign:"top"}));
  return sl;
}
// S8
chartSlide("État APRÈS — attaques bloquées", CH+"01-attacks-succeeded.png",
  "Compromission (A2, A3, A4) :\n100 % → 0 %.\n\nAucune attaque de compromission ne réussit après le passage au Zero Trust.", GREEN);
// S9
chartSlide("Surface d'attaque réduite", CH+"01b-recon-exposure.png",
  "Le balayage ne voit plus que le portail SSO (1 port en local), et plus rien côté Cloud (0).", TEAL);
// S10
let s10 = chartSlide("Détection — de 2/5 à 5/5", CH+"02-attacks-detected.png",
  "Les 5 attaques sont désormais détectées.\n\n2 924 alertes Wazuh attribuées à l'attaquant.", NAVY);
// S11
chartSlide("Temps de détection", CH+"03-detection-time.png",
  "Alerte en moins d'une seconde sur le rejet du pare-feu, jusqu'à ~9 s pour un balayage complet.", NAVY);
// S12 performance
s = p.addSlide({ masterName:"CONTENT" });
s.addText("Coût de performance", { placeholder:"title" });
s.addImage({ path:CH+"04-access-latency.png", x:1.1, y:1.75, w:6.2, h:4.2 });
s.addText(bullets([
  "Sur le chemin légitime (HTTPS/SSO), le surcoût est imperceptible : 35 ms en local, ≈ 79 ms vers le Cloud (dominé par la distance Internet).",
  "La segmentation bloque jusqu'aux sondes réseau (ping, iperf3) depuis la zone USERS.",
  "Ne pas pouvoir mesurer la latence ICMP ni le débit est, en soi, une preuve du cloisonnement.",
], { fontSize:15, color:TEXT }), tb({ x:7.6, y:2.0, w:5.1, h:4.0, valign:"top" }));

// =================== S13 limites ===================
s = p.addSlide({ masterName:"CONTENT" });
s.addText("Ce qui passe encore, et limites", { placeholder:"title" });
const lim=[["Le portail SSO reste visible au balayage","C'est voulu : c'est l'unique point d'entrée, désormais protégé par l'authentification et le MFA.",AMBER],
 ["La détection Cloud vient de pfSense","Les security groups rejettent sans journaliser ; amélioration future : VPC Flow Logs envoyés à Wazuh.",TEAL],
 ["Un accès autorisé reste autorisé","Le Zero Trust limite la portée d'une compromission ; MFA et moindre privilège bornent un compte volé.",NAVY]];
lim.forEach((l,i)=>{
  const y=1.8+i*1.5;
  s.addShape(p.ShapeType.roundRect,{x:0.6,y,w:12.1,h:1.3,fill:{color:ICE},line:{color:"D5E2E8"},rectRadius:0.08});
  s.addShape(p.ShapeType.roundRect,{x:0.85,y:y+0.3,w:0.7,h:0.7,fill:{color:l[2]},rectRadius:0.35,line:{color:l[2]}});
  s.addText(String(i+1),tb({x:0.85,y:y+0.3,w:0.7,h:0.7,fontFace:HEAD,fontSize:22,bold:true,color:WHITE,align:"center",valign:"middle"}));
  s.addText(l[0],tb({x:1.8,y:y+0.2,w:10.6,h:0.45,fontSize:16,bold:true,color:NAVY}));
  s.addText(l[1],tb({x:1.8,y:y+0.65,w:10.6,h:0.55,fontSize:13,color:GREY}));
});

// =================== S14 conclusion ===================
s = p.addSlide({ masterName:"DARK" });
s.addText("Conclusion", { placeholder:"title" });
s.addText("L'hypothèse est vérifiée par la mesure.", tb({x:0.6,y:1.6,w:12.1,h:0.6,fontFace:HEAD,fontSize:22,bold:true,color:WHITE}));
const stat=[["100 % → 0 %","attaques de compromission réussies",RED,GREEN],
 ["2/5 → 5/5","attaques détectées",GREY,GREEN],
 ["35 / 79 ms","coût d'accès légitime (local / Cloud)",TEAL,TEAL]];
stat.forEach((st,i)=>{
  const x=0.6+i*4.07;
  s.addShape(p.ShapeType.roundRect,{x,y:2.6,w:3.85,h:2.3,fill:{color:NAVY2},line:{color:"3C4A80"},rectRadius:0.1});
  s.addText(st[0],tb({x:x+0.1,y:2.85,w:3.65,h:1.0,fontFace:HEAD,fontSize:30,bold:true,color:st[3],align:"center"}));
  s.addText(st[1],tb({x:x+0.25,y:3.9,w:3.35,h:0.85,fontSize:13,color:"CFE0E8",align:"center"}));
});
s.addText("Ne jamais faire confiance, toujours vérifier — et le mesurer.",
  tb({x:0.6,y:5.5,w:12.1,h:0.6,fontSize:18,italic:true,bold:true,color:TEAL,align:"center"}));
s.addText("Merci de votre attention.", tb({x:0.6,y:6.3,w:12.1,h:0.5,fontSize:15,color:"9FB3BD",align:"center"}));

p.writeFile({ fileName:"X:/PFA/docs/soutenance.pptx" }).then(f=>console.log("WROTE",f));
