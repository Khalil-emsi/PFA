# Fiche de révision — Soutenance PFA

**Architecture réseau hybride sécurisée selon le modèle Zero Trust**
Walid Benhachimi · Khalil Aaraba — Encadrée par Mme Loubna Chaibi — EMSI, 5CIR, 2026–2027

---

## 1. Le pitch (à savoir par cœur)

> On a construit un réseau hybride réaliste — un **site local (pfSense)** et un **site Cloud (AWS)** reliés par un tunnel — puis on l'a sécurisé selon le **Zero Trust**. On a **mesuré** la sécurité **AVANT** (confiance implicite) et **APRÈS** (Zero Trust) en rejouant **4 attaques** 5 fois chacune. Résultat : la compromission passe de **100 % à 0 %**, la détection de **2/5 à 5/5**, pour un surcoût d'accès légitime **négligeable (35 ms local, 79 ms Cloud)**.

**Devise Zero Trust :** « Ne jamais faire confiance, toujours vérifier » (NIST SP 800-207).

---

## 2. Problématique & hypothèse

- **Problème :** les SI sont hybrides (local + Cloud sur Internet) ; le modèle classique fait **confiance à tout ce qui est « à l'intérieur »**. Un seul poste compromis suffit alors à balayer les deux sites, deviner des mots de passe, rebondir et exfiltrer — souvent **sans alerte**.
- **Hypothèse :** une architecture conçue en Zero Trust **réduit fortement la surface d'attaque et la portée d'une compromission**, pour un **surcoût de performance acceptable**.
- **Méthode :** 4 scénarios (A1–A4) × 5 rejeux, mesurés AVANT puis APRÈS, sur les deux sites. Deux questions : **est-ce bloqué ? est-ce détecté — et en combien de temps ?**

---

## 3. Architecture

**Site local — pfSense (deny by default), 3 zones :**

| Zone | Réseau | Contenu |
|---|---|---|
| USERS | 10.10.10.0/24 | client · **Kali attaquant (10.10.10.66)** |
| SERVERS | 10.10.20.0/24 | app RH + **Keycloak** (SSO) |
| ADMIN | 10.10.30.0/24 | **Wazuh (SIEM)** + Suricata |

**Site Cloud — AWS VPC 10.20.0.0/16 (security groups) :**

| Sous-réseau | Réseau | Contenu |
|---|---|---|
| Public | 10.20.1.0/24 | gateway WireGuard + NAT (**seule IP publique**) |
| Privé | 10.20.2.0/24 | app Finance + base de données (**aucune IP publique**) |

**Liaison :** tunnel **WireGuard** chiffré entre le site local et la gateway Cloud.
**Transverse :** identité unifiée par **Keycloak (SSO + MFA)** ; détection centralisée dans **Wazuh**.

---

## 4. Le Zero Trust appliqué — qui fait quoi

| Rôle | Outils | Fonction |
|---|---|---|
| **DÉCIDER** | Keycloak | Identités, rôles (*employee / finance / admin*), **MFA (TOTP)**, anti-force-brute |
| **APPLIQUER** | pfSense · AWS SG · oauth2-proxy | Cloisonnement **deny-by-default** par zone, security groups minimaux, **SSO devant chaque appli** |
| **OBSERVER** | Suricata · Wazuh | IDS réseau + SIEM : règles A1–A4, mapping **MITRE ATT&CK**, **réponse auto (bannissement d'IP)** |

**Principes clés :** moindre privilège · micro-segmentation · vérification à chaque accès · SSH **uniquement depuis ADMIN**.

---

## 5. Les 4 attaques (toutes depuis Kali 10.10.10.66, ×5)

| # | Attaque | Description | MITRE |
|---|---|---|---|
| **A1** | Reconnaissance | Balayage réseau : cartographier hôtes et ports ouverts | T1046 |
| **A2** | Force brute | Essais de mots de passe sur **SSH** et sur le **formulaire** | T1110 |
| **A3** | Mouvement latéral | Rebond poste → serveur → base de données Cloud | T1021.004 |
| **A4** | Exfiltration | Extraction du contenu de la base de données Cloud | T1048 |

---

## 6. Résultats — AVANT → APRÈS (les chiffres à citer)

| Indicateur | AVANT | APRÈS |
|---|---|---|
| Attaques de compromission réussies (A2, A3, A4) | **100 %** | **0 %** |
| Attaques détectées | **2 / 5** | **5 / 5** |
| Exposition au balayage (local) | plusieurs hôtes / ports | **1 port** (portail SSO) |
| Exposition au balayage (Cloud) | hôtes / ports visibles | **0** |
| Alertes Wazuh attribuées à l'attaquant (APRÈS) | — | **≈ 2 924** |

**AVANT en détail :** A1 voit 4 hôtes/12 ports (local) + 2/4 (Cloud) ; A2-SSH et A2-formulaire → mot de passe trouvé ; A3 → 2 machines sur 2 ; A4 → 200 lignes + empreintes (7,3 Ko). **Seule A2-SSH déclenchait une alerte** (d'où le 2/5 : A2-SSH + A3 partielle).

**Règles Wazuh (APRÈS) :** A1 → 100310/100401 · A2 → 100202 · A3 → 100320 · A4 → 100330.

---

## 7. Détection & performance

- **Temps de détection :** **< 1 s** sur un rejet pare-feu, jusqu'à **~9 s** pour un balayage complet.
- **Coût d'accès légitime (HTTPS/SSO) :** **35 ms** en local, **≈ 79 ms** vers le Cloud (dominé par la **distance Internet**, pas par le Zero Trust).
- **Preuve indirecte du cloisonnement :** la segmentation **bloque jusqu'aux sondes réseau** (ping, iperf3) depuis USERS → ne plus pouvoir mesurer la latence ICMP ni le débit **est en soi une preuve** du verrouillage.

---

## 8. Limites & perspectives (honnêteté = points en plus)

1. **Le portail SSO reste visible au balayage** — c'est **voulu** : unique point d'entrée, protégé par authentification + MFA.
2. **La détection Cloud vient de pfSense** — les security groups rejettent **sans journaliser** ; amélioration : **VPC Flow Logs → Wazuh**.
3. **Un accès autorisé reste autorisé** — le Zero Trust limite la **portée** d'une compromission ; MFA et moindre privilège **bornent** un compte volé.

---

## 9. Définitions à maîtriser

- **Zero Trust (NIST SP 800-207)** : aucune confiance implicite ; chaque accès est authentifié, autorisé et vérifié, où que soit l'utilisateur.
- **SSO** : une seule authentification pour plusieurs applications (ici via Keycloak).
- **MFA / TOTP** : deuxième facteur (code à usage unique) en plus du mot de passe.
- **SIEM (Wazuh)** : collecte et corrèle les journaux, lève des alertes.
- **IDS (Suricata)** : détecte les attaques en analysant le trafic réseau.
- **Security Group (AWS)** : pare-feu virtuel au niveau de l'instance (deny par défaut).
- **Deny-by-default / micro-segmentation** : tout est interdit sauf les flux explicitement autorisés.
- **WireGuard** : VPN moderne, simple et chiffré (choisi pour son **coût et sa simplicité**, pas pour une vitesse supérieure).
- **oauth2-proxy** : place le SSO devant une application qui n'en a pas nativement.
- **MITRE ATT&CK** : référentiel standard des techniques d'attaque (les codes T1xxx).

---

## 10. Questions probables du jury (+ réponse courte)

- **Pourquoi WireGuard et pas IPsec ?** Plus simple à déployer et à auditer, chiffrement moderne ; on le justifie par le **coût/simplicité**, pas par la vitesse.
- **Zero Trust ≠ VPN ?** Le VPN donne un accès réseau ; le Zero Trust **vérifie chaque accès applicatif** (identité, rôle, MFA) même une fois « dans » le réseau.
- **Comment garantir que c'est le Zero Trust qui bloque, pas autre chose ?** Même lab, mêmes attaques, mêmes 5 rejeux, **seule la configuration change** entre AVANT et APRÈS → comparaison contrôlée.
- **Le MFA, où exactement ?** Au niveau de Keycloak, imposé par rôle (TOTP) ; l'oauth2-proxy force le passage par le SSO.
- **Et si l'attaquant vole un compte valide ?** Il reste limité par le **moindre privilège** et le **MFA** ; le Zero Trust réduit la **portée**, il ne rend pas invincible (cf. limite 3).
- **Pourquoi la latence Cloud est plus élevée ?** C'est la **distance Internet**, pas le surcoût Zero Trust (35 ms local le montre).
- **Faux positifs / charge des alertes ?** Les règles sont ciblées A1–A4 + MITRE ; la réponse auto ne bannit que sur signatures fiables (A2).
- **Reproductibilité ?** Tout est scripté (scripts `local/`, règles Wazuh, snapshots VM `before`/`after`, tags git `before`/`after`).

---

## 11. Déroulé de la démo (ordre conseillé)

1. Montrer l'**architecture** (schéma) et les deux sites.
2. État **AVANT** : lancer A1 → on voit les hôtes/ports ; A2-SSH → mot de passe trouvé.
3. Basculer **APRÈS** (snapshots `after`).
4. Relancer A1 → **plus rien** (sauf le portail SSO) ; A2 → bloqué + **alerte Wazuh** en direct + **IP bannie**.
5. Montrer le **dashboard Wazuh** (5/5 détectées) et l'**accès légitime** qui, lui, passe (SSO + MFA).

**Rappel :** répéter la démo **deux fois à blanc** avant le jour J ; AWS doit être **relancé** avant la démo (il est éteint entre les sessions).
