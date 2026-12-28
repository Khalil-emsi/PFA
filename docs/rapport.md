# Conception et mise en œuvre d'une architecture réseau hybride sécurisée selon le modèle Zero Trust

## 1. Introduction

Beaucoup d'entreprises répartissent aujourd'hui leurs applications entre leurs propres locaux et le Cloud. Leur réseau n'a donc plus de frontière unique à défendre. Pourtant, le modèle classique repose encore sur cette frontière : ce qui est à l'extérieur est suspect, ce qui est à l'intérieur est considéré comme fiable.

Ce modèle a une faiblesse connue. Si un attaquant prend le contrôle d'un seul poste interne, il hérite de la confiance accordée à ce poste et peut chercher à atteindre les serveurs, puis le Cloud.

Le modèle Zero Trust supprime cette confiance implicite. Être connecté au réseau interne ne donne aucun droit : chaque accès doit être autorisé selon l'identité de l'utilisateur et la ressource demandée.

### Problématique

> Dans quelle mesure le modèle Zero Trust réduit-il ce qu'un attaquant peut atteindre depuis un poste compromis, et à quel coût en performance ?

### Démarche

Nous construisons un réseau hybride complet, composé d'un site local et d'un site AWS, puis nous l'évaluons dans deux états :

- **AVANT :** tout ce qui est interne est considéré comme fiable ;
- **APRÈS :** les principes Zero Trust sont appliqués.

Les mêmes attaques et les mêmes mesures de performance sont réalisées dans les deux états. La réponse à la problématique s'appuie ainsi sur des mesures et non sur des affirmations.

## 2. État de l'art

### 2.1. Du modèle périmétrique au Zero Trust

Pendant longtemps, la sécurité des réseaux a reposé sur la défense d'un périmètre : un pare-feu séparait l'extérieur, jugé hostile, de l'intérieur, jugé fiable ; un utilisateur distant rejoignait cet intérieur par un VPN. La mobilité des postes et l'hébergement d'une partie des applications dans le Cloud effacent ce périmètre unique : il n'existe plus de frontière nette à défendre.

Le modèle Zero Trust répond à ce constat. Le document de référence, *Zero Trust Architecture* (NIST SP 800-207, 2020), en pose la règle centrale : aucune confiance n'est accordée en fonction de la seule position réseau. Chaque demande d'accès est évaluée individuellement, selon l'identité de l'utilisateur, l'état du poste et le contexte, puis appliquée par un point de décision (*Policy Decision Point*) et un point d'application (*Policy Enforcement Point*). Le texte énonce des principes directeurs : toutes les ressources sont identifiées, toute communication est protégée quelle que soit sa provenance, l'accès est accordé par session et au plus juste privilège, la politique est dynamique, et l'ensemble est surveillé en continu.

En France, l'ANSSI précise cette approche (*Le modèle Zero Trust*, 2021 ; *Modèle Zero Trust : les fondamentaux*, 2025). Elle insiste sur deux points utiles à ce projet : le Zero Trust est une démarche, non un produit à acheter ; et il complète les défenses périmétriques plutôt qu'il ne les remplace, son adoption devant être progressive et s'appuyer sur une identité forte (authentification multifacteur), une segmentation fine et une journalisation centralisée. Des synthèses récentes de la recherche (Gambo et Almulhem, 2025 ; Weinberg et Cohen, 2024) confirment que l'identité est la pierre angulaire du modèle et que ses principales difficultés sont la micro-segmentation et le coût d'exploitation.

### 2.2. Tunnels chiffrés entre un site et le Cloud

Relier un site local à un site Cloud suppose un transport chiffré au-dessus d'Internet. Deux approches dominent. IPsec est mature, normalisé et très répandu, mais sa configuration est réputée complexe. WireGuard est plus récent : intégré au noyau, d'une base de code réduite, il s'appuie sur une cryptographie moderne (Curve25519, ChaCha20) et une configuration courte.

Les évaluations expérimentales (Djuitcheu et al., 2025, sur WireGuard en conditions réelles ; Kannan et al., 2022, sur la comparaison des méthodes de tunnel et de chiffrement en environnement Cloud) montrent que les performances dépendent fortement de l'environnement et ne classent pas WireGuard systématiquement au-dessus d'IPsec. Le choix de WireGuard dans ce projet se justifie donc par son coût et sa simplicité — une configuration courte, facile à détruire et recréer à volonté avec le site Cloud — et non par une supériorité de débit.

### 2.3. Positionnement du projet

La littérature offre de nombreuses synthèses conceptuelles du Zero Trust et plusieurs bancs d'essai de tunnels chiffrés, mais, à notre connaissance, peu de travaux mesurent les *mêmes* attaques avant et après l'application du Zero Trust sur un réseau hybride complet. La contribution de ce projet est précisément là : un laboratoire hybride reproductible (site local pfSense + site AWS), évalué dans deux états — confiance implicite puis Zero Trust — contre quatre attaques (reconnaissance, force brute, mouvement latéral, exfiltration), en mesurant à la fois le blocage et la détection, ainsi que le coût en performance. L'apport est modeste mais entièrement fondé sur la mesure. Les tests respectent la politique de tests d'intrusion d'AWS (pas d'envoi massif de demandes de connexion, pas d'outil de commande et contrôle), d'où la limitation volontaire de la force brute côté Cloud.

## 3. Analyse des besoins

### Besoins fonctionnels

| N° | Besoin |
|---|---|
| F1 | Un employé consulte l'application RH hébergée sur le site local et celle hébergée dans le Cloud |
| F2 | Les deux sites communiquent par un lien chiffré |
| F3 | Un utilisateur s'authentifie une seule fois, avec un second facteur |
| F4 | L'accès à une application dépend du rôle de l'utilisateur |
| F5 | Les événements de sécurité des deux sites sont centralisés |

### Besoins de sécurité

| N° | Besoin |
|---|---|
| S1 | Aucun serveur applicatif n'est exposé directement sur Internet |
| S2 | Tout flux non nécessaire est refusé et journalisé (état APRÈS) |
| S3 | Les journaux conservent la véritable adresse source |
| S4 | Les machines du laboratoire ne peuvent jamais atteindre un réseau réel |

### Contraintes

- Un seul ordinateur de 20 Go de mémoire héberge tout le site local.
- Le budget Cloud est limité à des crédits gratuits : le site AWS doit pouvoir être supprimé et recréé à volonté.
- Toutes les données sont fictives.

### Hors du périmètre

La haute disponibilité, le déploiement sur plusieurs régions, Kubernetes et la vérification de l'état de santé des postes ne sont pas traités. Ce dernier point fait partie du modèle Zero Trust : son absence est une limite du projet.

## 4. Architecture générale

```mermaid
flowchart LR
  subgraph local["Site local (VirtualBox)"]
    users["Utilisateurs<br>10.10.10.0/24<br>poste client, Kali"]
    servers["Serveurs<br>10.10.20.0/24<br>application RH"]
    admin["Administration<br>10.10.30.0/24<br>Wazuh"]
    pf["pfSense"]
    users --- pf
    servers --- pf
    admin --- pf
  end
  subgraph aws["AWS (eu-north-1)"]
    gw["Passerelle<br>10.20.1.0/24, public"]
    app["Application RH et PostgreSQL<br>10.20.2.0/24, privé"]
    gw --- app
  end
  pf ===|"Tunnel WireGuard"| gw
```

Les composants se répartissent les rôles définis par le modèle Zero Trust :

| Rôle | Composant | État |
|---|---|---|
| Décider de l'accès | Keycloak : identité, second facteur, rôles | prévu |
| Appliquer la décision aux applications | Nginx et oauth2-proxy | prévu |
| Appliquer la décision au réseau | pfSense et groupes de sécurité AWS | en place, règles permissives (AVANT) |
| Observer | Wazuh | en place |
| Observer | Suricata | prévu |

## 5. Site local

### Zones et machines

Le site local est divisé en trois zones. pfSense est le seul point de passage entre elles : tout échange entre deux zones est donc contrôlé et journalisé au même endroit.

| Machine | Zone | Adresse | Mémoire |
|---|---|---|---|
| pfSense | toutes | première adresse de chaque zone | 1,5 Go |
| Client | utilisateurs | 10.10.10.10 | 0,75 Go |
| Kali, poste compromis | utilisateurs | 10.10.10.66 | 1 Go |
| Serveur applicatif | serveurs | 10.10.20.10 | 1,5 Go |
| Wazuh | administration | 10.10.30.10 | 4 Go |

Le premier dimensionnement demandait 13 Go de mémoire. Des mesures de consommation réelle ont permis de le ramener à 8,75 Go, ce qui rend possible le fonctionnement simultané des cinq machines.

### Application protégée

L'application RH est un petit portail web (Flask et PostgreSQL) contenant 200 employés fictifs. Elle journalise les connexions réussies, les échecs et les exports, avec l'utilisateur et l'adresse source. Le même code est déployé sur les deux sites.

### Confinement du laboratoire

Une règle permanente de pfSense interdit aux machines du laboratoire d'atteindre l'ordinateur hôte et tout réseau privé extérieur au laboratoire. Elle reste active dans les deux états et ne fait pas partie de la comparaison.

Cette règle a été corrigée en cours de projet. La première version ne couvrait que les plages `192.168.0.0/16` et `172.16.0.0/12`, alors qu'une grande partie de la plage `10.0.0.0/8` restait accessible. Un test ajouté à cette occasion échouait avant la correction et réussit depuis.

### Difficultés rencontrées

| Problème | Cause ou constat | Solution |
|---|---|---|
| Le serveur se fige sous la charge, une fois pendant 310 s | Se produit avec 2 processeurs virtuels, VirtualBox fonctionnant en mode de repli | 1 processeur par machine : aucun blocage pendant les tests de 60 s |
| Débit d'environ 2 Mbit/s à travers pfSense | Cartes réseau virtio | Cartes Intel 82540EM : environ 23 Mbit/s |
| Wazuh ne démarre pas toujours | Délai de démarrage par défaut trop court pour cette machine | Délai porté à 10 minutes |

## 6. Site Cloud et interconnexion

### Architecture AWS

Le réseau AWS (10.20.0.0/16) comprend un sous-réseau public, qui ne contient que la passerelle, et un sous-réseau privé, qui contient l'application et sa base de données. Le serveur applicatif n'a pas d'adresse publique. Le port UDP 51820 de WireGuard est le seul ouvert sur Internet.

Les disques sont chiffrés, le service de métadonnées exige IMDSv2 et les serveurs ne possèdent aucun droit AWS qu'un attaquant pourrait réutiliser.

### Choix techniques

| Besoin | Solution retenue | Alternative écartée | Raison |
|---|---|---|---|
| Relier les deux sites | WireGuard sur une petite instance | AWS Site-to-Site VPN | Le service géré est facturé à chaque heure de connexion |
| Accès sortant du sous-réseau privé | Traduction d'adresses sur la passerelle | AWS NAT Gateway | Coût |
| Déploiement | Terraform | Console AWS | Reproductible, et supprimable après chaque séance |

pfSense établit lui-même le tunnel : aucun port n'est ouvert sur le routeur du réseau local. Le tunnel conserve les adresses sources, ce qui permet de savoir quelle machine locale est à l'origine d'une action dans le Cloud.

### Coût

Le site coûte environ 0,04 $ par heure, soit 0,16 $ pour une séance de 4 heures. Il coûterait environ 29 $ par mois s'il restait allumé. Il est donc supprimé à la fin de chaque séance.

### Vérifications

| Vérification | Résultat |
|---|---|
| Création des 22 ressources AWS | 44 s |
| Installation de l'application | 52 s |
| Latence du tunnel, de pfSense au serveur applicatif | 74 ms en moyenne, aucune perte sur 10 paquets |
| Ports TCP ouverts, vus d'Internet | 0 sur 1 050 testés |
| Connexion capturée à l'intérieur du tunnel | lisible |
| Même connexion capturée côté Internet | illisible, uniquement des paquets WireGuard |

La cinquième ligne montre une limite importante de l'état AVANT : le tunnel protège les données sur Internet, mais pas contre une personne déjà présente sur l'un des deux sites.

### Limites

- La passerelle est un point de défaillance unique.
- Sa clé privée WireGuard est transmise dans ses données de démarrage. En production, elle serait conservée dans un gestionnaire de secrets.
- L'analyse des ports porte sur les ports TCP 1 à 1024 et 26 autres ports courants, et non sur la totalité.

## 7. Supervision

Wazuh 4.14.12 centralise les journaux des deux sites.

| Source | Transmission |
|---|---|
| Serveur local et serveurs AWS : système, SSH, application, base de données | agent Wazuh |
| pfSense : pare-feu et système | syslog |

Dans l'état AVANT, Wazuh n'utilise que ses règles par défaut. Tous les événements sont néanmoins archivés. Cela permet de distinguer trois cas : un événement non enregistré, enregistré sans alerte, ou signalé par une alerte.

Les horloges de toutes les machines surveillées sont synchronisées, condition nécessaire pour mesurer un délai de détection.

## 8. Modèle de menace

**Hypothèse de départ.** L'attaquant contrôle déjà un poste de la zone utilisateurs. La façon dont il l'a obtenu n'est pas étudiée.

**Ce qu'il cherche à atteindre.** Les données des employés, les comptes utilisateurs et les serveurs des deux sites.

**Ce qu'il ne contrôle pas.** L'ordinateur hôte, le projet AWS, pfSense et Wazuh.

| N° | Scénario | Grandeur mesurée |
|---|---|---|
| A1 | Reconnaissance du réseau | machines et ports accessibles |
| A2 | Recherche d'un mot de passe | réussite, nombre d'essais avant blocage |
| A3 | Déplacement d'un site à l'autre avec un mot de passe volé | machines atteintes |
| A4 | Extraction de la base de données | volume extrait |

## 9. Méthode d'évaluation

### États comparés

| | AVANT : confiance implicite | APRÈS : Zero Trust |
|---|---|---|
| Entre les zones | tout est autorisé | refus par défaut, exceptions explicites |
| Applications | accès direct, mot de passe seul | proxy, authentification unique, second facteur et rôle |
| SSH | mots de passe, depuis toutes les zones | clés uniquement, depuis la zone d'administration |
| Groupes de sécurité AWS | tout est autorisé depuis le tunnel et le réseau AWS | ports nécessaires uniquement |
| Suricata | arrêté | alerte, puis blocage |
| Wazuh | collecte, règles par défaut | règles dédiées et réponse automatique |

### Mesures de sécurité

Chaque scénario est exécuté cinq fois dans chaque état. On relève la réussite, la détection et le délai de détection.

### Mesures de performance

Un script mesure, depuis le poste client et pour chacun des deux sites :

| Mesure | Échantillons par exécution |
|---|---|
| Latence | 50 |
| Débit, dans chaque sens | 3 essais de 5 s |
| Durée d'une connexion à l'application | 10 |
| Durée d'affichage d'une page | 100 |

Tous les échantillons sont conservés, et pas seulement leur moyenne. Les tests s'exécutent l'un après l'autre pour ne pas se perturber.

### Conditions à respecter

- Les cinq machines fonctionnent, avec la même mémoire dans les deux états.
- Le navigateur et les jeux sont fermés sur l'ordinateur hôte.
- Le processeur de l'ordinateur hôte est dans son état habituel. Le script enregistre sa vitesse et sa charge, et signale les exécutions inutilisables.
- La connexion Internet est la même dans les deux états, au même endroit et par le même moyen (câble ou Wi-Fi).

### Cadre des tests

Les tests visent uniquement notre laboratoire. Ils respectent la politique d'AWS, qui interdit notamment le déni de service et l'envoi massif de demandes de connexion : le scénario A2 est donc fortement ralenti sur le site Cloud.

### Portée des résultats

Le site local fonctionne sur un seul ordinateur, avec un débit limité par la virtualisation. Les résultats de performance n'ont donc de sens que comparés entre eux et ne représentent pas un environnement de production.

## 10. Résultats AVANT

### Performance

Mesures du 27 décembre 2026, connexion par câble, trois exécutions regroupées. Chaque valeur est une médiane ; la plage entre parenthèses va du minimum au maximum.

| Mesure | Site local | Site AWS | Échantillons par site |
|---|---|---|---|
| Latence | 2,7 ms (2,0 à 4,4) | 67,2 ms (66,5 à 131,0) | 150 |
| Débit montant | 24,0 Mbit/s (23,1 à 26,1) | 9,5 Mbit/s (5,0 à 19,0) | 9 |
| Débit descendant | 23,7 Mbit/s (22,4 à 25,6) | 26,4 Mbit/s (22,4 à 27,3) | 9 |
| Connexion à l'application | 241 ms (211 à 558) | 252 ms (248 à 375) | 30 |
| Affichage d'une page | 48,5 ms (39,9 à 132,4) | 169,7 ms (160,2 à 185,8) | 300 |

Aucun paquet n'a été perdu.

**Lecture des résultats**

- L'affichage d'une page depuis AWS demande au moins deux allers-retours, soit environ 134 ms sur 170. Le temps dépend donc surtout de la distance.
- Le débit montant vers AWS varie du simple au quadruple. Il ne permettra pas de mettre en évidence un faible écart entre AVANT et APRÈS.
- La latence vers AWS dépend du chemin emprunté sur Internet : elle était d'environ 76 ms une demi-heure plus tôt. Il faudra comparer les temps de réponse en tenant compte de la latence mesurée au même moment.

**Un biais détecté et corrigé.** Lors d'une première série, le temps d'affichage local est passé de 50 à 25 ms pendant une exécution. Des mesures complémentaires ont montré que des temps aussi courts apparaissaient quand Windows augmentait la vitesse du processeur, habituellement maintenue à 60 % de sa valeur nominale. Cette série a été écartée et les mesures ont été refaites en enregistrant l'état du processeur.

### Scénarios d'attaque, état AVANT

Chaque attaque a été lancée 5 fois depuis Kali (10.10.10.66), le 27 décembre 2026. « Détecté » signifie que Wazuh a produit une alerte ; « collecté » signifie que l'événement a été archivé sans alerte. Les preuves (sorties des outils et extraits de Wazuh, sans mot de passe ni clé) sont dans `results/evidence/`.

**Site local**

| Attaque | Réussite | Résultat | Détection Wazuh |
|---|---|---|---|
| A1 balayage (zones serveurs et admin) | 5/5 | 4 hôtes, 12 ports ouverts | non — collecté (~500 événements par essai), aucune alerte |
| A2 force brute SSH | 5/5 | mot de passe trouvé | oui — alerte en 2 à 8 s (règles 5760/5763) |
| A2 force brute sur le formulaire de connexion | 5/5 | mot de passe trouvé | non — collecté (20 événements par essai), aucune alerte |

**Site Cloud**

| Attaque | Réussite | Résultat | Détection Wazuh |
|---|---|---|---|
| A1 balayage (sous-réseaux de la VPC) | 5/5 | 2 hôtes, 4 ports ouverts | non — collecté (~750 événements par essai), aucune alerte |
| A2 force brute SSH (limitée à ~5 essais/min) | 5/5 | mot de passe trouvé | oui — alerte en quelques secondes |
| A2 force brute formulaire (limitée à ~5 essais/min) | 5/5 | mot de passe trouvé | non — collecté (~20 événements par essai), aucune alerte |
| A3 mouvement latéral (poste → serveur → base Cloud) | 5/5 | 2 machines atteintes sur 2 | partielle — seule la connexion SSH est signalée (règle 5715), pas l'accès à la base |
| A4 exfiltration de la base Cloud | 5/5 | 200 lignes et la table des comptes (empreintes de mots de passe), 7,3 Ko | non — 2 événements collectés, aucune alerte |

**Ce que l'état AVANT montre.** Depuis un seul poste compromis, l'attaquant balaie les deux sites, devine deux mots de passe faibles, rebondit jusqu'à la base de données du Cloud et en exfiltre le contenu, y compris les empreintes de mots de passe. Wazuh, avec ses règles par défaut, enregistre presque tout mais n'alerte que sur la force brute SSH. Le balayage, la force brute applicative et l'exfiltration passent sans alerte. C'est le point de départ que l'état APRÈS doit améliorer.

**Limites et précautions.** La force brute contre le Cloud a été volontairement ralentie à quelques essais par minute, la politique d'AWS interdisant l'envoi massif de demandes de connexion ; la version rapide n'a servi que sur le site local. Les mots de passe des deux sites diffèrent, ce qui a été pris en compte. La « détection » du mouvement latéral correspond en réalité à la journalisation d'une connexion SSH réussie, pas à la reconnaissance d'une attaque. Enfin, un biais de mesure a été corrigé : l'outil d'aide interrogeait Wazuh avec `sudo`, et le serveur journalisait cette commande comme une alerte « sudo to ROOT » contenant le texte recherché ; l'outil ignore désormais sa propre empreinte.

## 11. Gestion des identités

Dans l'état APRÈS, aucune application ne s'ouvre sans une identité vérifiée et le bon rôle. L'autorité de décision est centralisée dans Keycloak ; l'application du verdict est répartie sur un proxy d'authentification devant chaque application.

### Composants

- **Keycloak** (serveur local, conteneur Docker) héberge le domaine `pfa` et sert de fournisseur d'identité OpenID Connect. Il est publié en HTTPS sous `sso.pfa.lab`.
- **Autorité de certification de laboratoire** (`local/ca/`) : une CA racine propre au projet signe les certificats de `sso.pfa.lab` / `rh.pfa.lab` (serveur local) et de `finance.pfa.lab` (passerelle cloud). Son certificat racine est installé sur le poste client ; les navigateurs et les proxys font alors confiance à toute la chaîne, sans avertissement.
- **Nginx + oauth2-proxy** devant chaque application : Nginx termine le TLS et refuse tout accès par IP (serveur par défaut → 444) ; oauth2-proxy impose la connexion OIDC et ne laisse passer que les groupes autorisés.
- **Résolution de noms** : pfSense (Unbound) redirige `sso.pfa.lab` et `rh.pfa.lab` vers le serveur local et `finance.pfa.lab` vers la passerelle cloud.

### Rôles et utilisateurs de test

Les rôles sont portés par des **groupes** Keycloak, exposés dans la revendication `groups` du jeton d'identité et lus par oauth2-proxy.

| Utilisateur | Groupe | MFA | Mot de passe |
|---|---|---|---|
| amina | employee | TOTP imposé | généré, dans `secrets/` |
| samir | finance | TOTP imposé | généré, dans `secrets/` |
| rachid | admin | TOTP imposé | généré, dans `secrets/` |

### Matrice d'accès

| Application | Nom | Groupes autorisés |
|---|---|---|
| RH (site local) | `rh.pfa.lab` | employee, finance, admin |
| Portail Finance (site cloud) | `finance.pfa.lab` | finance, admin |

Un `employee` entre donc dans l'application RH mais est refusé par le Portail Finance : c'est la décision Zero Trust caractéristique, un accès refusé non par le réseau mais par l'identité et le rôle.

### MFA et protection contre la force brute

Le domaine impose l'action `CONFIGURE_TOTP` par défaut à chaque utilisateur : un mot de passe correct ne suffit pas, l'utilisateur est renvoyé vers l'enrôlement puis la saisie d'un code à usage unique avant d'atteindre l'application. La protection contre la force brute est activée (verrouillage après 5 échecs, attente jusqu'à 900 s).

### Séquence de connexion (Portail Finance)

```
Client                 Nginx/oauth2-proxy (passerelle)        Keycloak (sso.pfa.lab)        App (privée)
  |  GET finance.pfa.lab/            |                                   |                         |
  | -------------------------------> |                                   |                         |
  |  302 vers SSO (PKCE S256)        |                                   |                         |
  | <------------------------------- |                                   |                         |
  |  mot de passe --> code TOTP ----------------------------------------> |                         |
  |  code d'autorisation             |                                   |                         |
  | -------------------------------> |  échange code+verifier --> jeton  |                         |
  |                                  | --------------------------------> |                         |
  |                                  |  verdict sur la revendication `groups`                      |
  |                                  |     finance/admin -> 200, proxy vers l'app --------------->  |
  |                                  |     employee      -> 403 (refusé par le proxy)              |
  | <------------------------------- |                                   |                         |
```

### Envoi des connexions à Wazuh

Keycloak écrit ses évènements (`org.keycloak.events`) dans un fichier journal lu par l'agent Wazuh du serveur. Un décodeur et des règles dédiés (`local/wazuh/keycloak-*.xml`) extraient le type d'évènement, le client, l'adresse IP et l'erreur :

| Règle | Évènement | Niveau |
|---|---|---|
| 100201 | `LOGIN_ERROR` (échec d'authentification) | 5 |
| 100202 | 5 échecs en 120 s depuis la même IP | 10 |
| 100203 | `LOGIN` réussi | 3 |

### Vérifications

| Vérification | Résultat |
|---|---|
| Mot de passe correct sans MFA (amina, site RH) | renvoyé vers `CONFIGURE_TOTP`, l'application n'est jamais atteinte |
| `employee` (amina) sur le Portail Finance | HTTP 403, accès refusé |
| `finance` (samir) sur le Portail Finance | HTTP 200, page « Portail Finance » |
| Accès direct à l'app, en contournant le proxy (client → app:8000) | bloqué (paquet rejeté) |
| Accès par IP sans nom d'hôte | refusé (444 / rien) |
| Échec de connexion Keycloak → alerte Wazuh | règle 100201, agent `pfa-server`, ~2 s après l'évènement |

Les preuves sont dans `results/evidence/sprint5/`.

### Difficultés rencontrées

- oauth2-proxy demandait une portée `groups` que Keycloak ne connaissait pas comme portée cliente ; la revendication est finalement produite par un mapper de groupes attaché au client, et la portée demandée réduite à `openid email profile`.
- Le contournement du proxy côté cloud : une règle de groupe de sécurité référençant le groupe de la passerelle laissait passer le trafic *relayé* par la passerelle (donc le site local) vers le port 8000 de l'app. Corrigé en n'autorisant que l'adresse hôte de la passerelle (`10.20.1.10/32`), sur laquelle oauth2-proxy est masqueradé par Docker, tandis que le trafic relayé conserve son adresse source réelle `10.10.x` et reste rejeté.

## 12. Segmentation et détection

Le Sprint 6 réalise l'état APRÈS complet : le réseau passe d'une confiance
implicite (tout circule à l'intérieur du périmètre) à une politique de
**moindre privilège réseau** — chaque flux doit être explicitement autorisé,
tout le reste est refusé et journalisé — doublée d'une **détection** des
quatre attaques et d'une **réponse automatique** à la plus bruyante.

### 12.1. Matrice des flux

Le point de départ est l'inventaire de **tous** les flux légitimes : source,
destination, port, raison. Il sert de spécification unique, appliquée à
l'identique sur pfSense (local) et sur les *security groups* AWS (cloud). La
matrice complète est dans [`docs/flows.md`](flows.md) ; en résumé :

| Source (zone) | Destination | Port | Raison |
|---|---|---|---|
| USERS | serveur RH/SSO | 443 | portail RH + Keycloak (via proxy) |
| USERS | passerelle cloud | 443 | portail Finance (via proxy) |
| USERS / SERVERS / ADMIN | pfSense | 53 | DNS |
| SERVERS | Wazuh | 1514/1515 | agent Wazuh |
| ADMIN | toutes zones | 22 | administration SSH |
| ADMIN | serveur, passerelle | 443 | supervision, accès applicatif |
| CLOUD (tunnel) | serveur RH/SSO | 443 | authentification du portail Finance |
| cloud : passerelle | app privée | 8000 | proxy oauth2 → application |

Tout flux absent de cette liste est bloqué.

### 12.2. Segmentation locale (pfSense)

La règle d'or est appliquée dans le bon ordre : **on autorise d'abord l'accès
d'administration, puis on bascule en refus par défaut** (l'ordre inverse
coupe l'accès et verrouille l'administrateur hors de la machine). Pour chaque
interface de zone, `configure.php` pose désormais, dans l'ordre :

1. le bloc de confinement (aucune autre zone privée ni Internet privé) ;
2. les flux explicitement autorisés de la matrice ;
3. un **refus explicite journalisé** (`block drop in log`) qui ferme la zone.

Le SSH n'est plus accessible que depuis la **zone ADMIN** (interface `em3`) et
depuis le poste d'administration via la redirection WAN ; aucune règle `pass`
SSH n'existe sur USERS, SERVERS ou CLOUD. On compte 30 règles de refus
journalisé actives.

### 12.3. Segmentation cloud (AWS security groups)

Les *security groups* sont réduits à la même liste de flux
([`terraform/site/security.tf`](../terraform/site/security.tf)) :

- **passerelle** : entrée WireGuard (UDP 51820) et retour NAT du sous-réseau
  privé ; sortie ouverte (rôle NAT) ;
- **application privée** : port applicatif 8000 **uniquement** depuis l'IP de
  la passerelle (le proxy oauth2, mascaradé sur l'hôte) — jamais directement
  depuis le site local ; SSH et ICMP uniquement depuis la zone ADMIN et le
  tunnel. La règle PostgreSQL (5432) ouverte de l'état AVANT a été
  **supprimée**.

Un détail critique : l'ENI de la passerelle doit avoir
`source_dest_check = false`, sinon AWS rejette silencieusement tout le trafic
relayé depuis le site local et le cloud devient injoignable.

### 12.4. Détection — Suricata (IDS réseau)

Suricata est déployé en **mode alerte** sur l'interface USERS (`em1`), d'où
Kali attaque. La machine pfSense ne disposant que d'un vCPU et d'environ
1,4 Go de RAM, le paquet graphique avec le jeu complet ET Open serait trop
lourd et fausserait la comparaison de performance APRÈS ; on utilise donc un
**jeu de règles réduit** ciblant les quatre attaques du laboratoire (balayage
TCP et ICMP, tentatives SSH répétées, connexion PostgreSQL). Empreinte
mesurée : ~77 Mo de RSS, **0 paquet perdu**. Les seuils (`threshold`)
suppriment les alertes en rafale : lors d'un balayage, une alerte est levée
puis 16 suivantes sont supprimées — c'est le contrôle des faux positifs.

Chaque alerte est expédiée au gestionnaire Wazuh (ligne syslog compacte) où
elle devient une alerte corrélée, doublon réseau des règles pare-feu.

### 12.5. Détection — règles Wazuh et réponse automatique

| Attaque | Règle Wazuh | Source de la détection | MITRE |
|---|---|---|---|
| A1 balayage | 100310 (pfSense), 100401 (Suricata) | blocages pare-feu / IDS | T1046 |
| A2 force brute | 100201 → **100202** | journaux Keycloak | T1110 |
| A3 latéralisation | 100320 (pfSense), 100403 (Suricata) | SSH refusé | T1021.004 |
| A4 exfiltration | 100330 (pfSense), 100404 (Suricata) | accès port 5432 refusé | T1048 |

La **réponse automatique** est exigée pour A2 uniquement : à partir de 5
échecs d'authentification Keycloak en 120 s depuis une même IP, la règle
100202 déclenche l'action `firewall-drop` sur l'hôte Keycloak (chaînes INPUT
et FORWARD, afin de couper aussi le trafic vers les conteneurs), avec
expiration automatique au bout de 600 s. Les règles A1/A3/A4 restent en
simple alerte, pour ne pas bloquer un administrateur qui scanne légitimement.

Le décodage de pfSense a demandé un décodeur personnalisé : les journaux
`filterlog` arrivent en syslog **sans nom d'hôte**, ce qui met en défaut le
décodeur natif et les fait absorber par le décodeur FreePBX intégré (exclu).
Tout le pipeline (décodeurs, règles, réponse active, exclusions) est
reproductible via [`local/scripts/detection.sh`](../local/scripts/detection.sh).

### 12.6. Tableau de bord Wazuh

Un tableau de bord unique, « PFA — Détection des attaques (A1–A4) », regroupe
quatre visualisations (règles d'attaque déclenchées, sources par adresse IP,
techniques MITRE ATT&CK, compteur de blocages automatiques). Il est livré sous
forme d'objets importables ([`local/wazuh/dashboard.ndjson`](../local/wazuh/dashboard.ndjson))
et installé de façon reproductible par [`local/scripts/dashboard.sh`](../local/scripts/dashboard.sh).

### 12.7. Vérification

| Critère | Résultat | Preuve |
|---|---|---|
| Flux légitimes fonctionnels | RH 302, SSO 200, Finance 302, DNS OK | `segmentation.txt` |
| Latéralisation refusée (Kali → :22, :5432) | bloquée | `segmentation.txt` |
| Exfiltration cloud (→ 10.20.2.10:5432) refusée | bloquée (serveur et Kali) | `aws-sg.txt` |
| SSH limité à la zone ADMIN | oui | `segmentation.txt` |
| A1 détecté (pfSense + Suricata) | 100310 + 100401 | `wazuh-attacks.txt`, `suricata-ids.txt` |
| A2 force brute → blocage auto | 100202 → 651 (firewall-drop) | `wazuh-attacks.txt` |
| A3, A4 détectés | 100320, 100330 | `wazuh-attacks.txt` |
| Usage normal → aucun blocage | 120 requêtes légitimes, 0 blocage, 0 faux positif IDS | `soak-no-false-blocking.txt` |

Toutes les preuves sont dans [`results/evidence/sprint6/`](../results/evidence/sprint6/).

## 13. Résultats APRÈS, discussion et conclusion

Les attaques ont été relancées le 28 décembre 2026, dans les mêmes conditions qu'à l'état AVANT : 5 exécutions de chaque scénario depuis Kali (10.10.10.66), le site Cloud en service. Les données brutes sont dans [`results/after.csv`](../results/after.csv) et les preuves (sorties des outils, extraits Wazuh, règles de pare-feu, sans mot de passe ni clé) dans [`results/evidence/sprint7/`](../results/evidence/sprint7/). Les graphiques AVANT/APRÈS sont dans [`results/evidence/sprint7/charts/`](../results/evidence/sprint7/charts/).

### 13.1. Performance

Mesures refaites le 28 décembre 2026 depuis le poste client, câble identique, processeur dans son état habituel : les deux séries sont déclarées **utilisables** par le contrôle de vitesse/charge (local et Cloud). Données dans [`results/performance.csv`](../results/performance.csv).

**Fait marquant : à l'état APRÈS, la segmentation bloque les sondes réseau elles-mêmes.** Le `ping` (ICMP) et `iperf3` (port 5201) depuis la zone USERS vers les serveurs sont refusés par pfSense — 100 % de perte, aucun débit mesurable — car seul le port 443 (le portail SSO) est autorisé. Ne pas pouvoir mesurer la latence ICMP ni le débit est donc, en soi, une preuve de la micro-segmentation. La performance se mesure alors sur le seul chemin légitime : l'accès HTTPS au portail.

| Mesure (chemin légitime) | Site local | Site Cloud | Échantillons/site |
|---|---|---|---|
| Temps d'accès au portail (redirection 302 vers le SSO, HTTPS) | 35,0 ms (29,7 à 191,1) | 78,9 ms (78,4 à 93,7) | 10 |
| État du processeur pendant la mesure | utilisable | utilisable | 277 |

*Rappel AVANT (sondes différentes, pour ordre de grandeur) : latence ICMP 2,7 ms local / 67,2 ms Cloud ; affichage d'une page 48,5 ms local / 169,7 ms Cloud.*

**Lecture.** Sur le chemin autorisé, le surcoût du Zero Trust est imperceptible en local (35 ms, du même ordre que l'affichage d'une page AVANT) et reste dominé par la distance Internet côté Cloud (≈ 79 ms, proche de la latence Cloud AVANT). L'architecture durcie ne dégrade donc pas l'expérience de l'utilisateur légitime ; elle rend seulement le réseau opaque aux outils de reconnaissance.

![Temps d'accès au portail SSO (local et Cloud)](../results/evidence/sprint7/charts/04-access-latency.png)

### 13.2. Scénarios d'attaque, état APRÈS

« Détecté » signifie que Wazuh a produit une alerte. Un temps « <1 s » indique que la première alerte porte l'horodatage de la même seconde que le début de l'attaque (détection immédiate sur le rejet du pare-feu).

**Site local**

| Attaque | Réussite | Résultat | Détection Wazuh |
|---|---|---|---|
| A1 balayage (zones serveurs et admin) | scan lancé 5/5 | **1 hôte, 1 port** (le portail SSO en :443) — contre 4 hôtes / 12 ports AVANT | **oui** — alerte en ≤ 9 s (règle 100310 pare-feu + Suricata 100401/100402, ATT&CK T1046) |
| A2 force brute SSH | **0/5** | **bloqué** : le flux USERS → serveur:22 est refusé par pfSense | **oui** — alerte < 1 s sur le rejet |
| A2 force brute formulaire | **0/5** | **bloqué** : USERS → serveur:80 refusé ; le formulaire local a été remplacé par le SSO (:443) | **oui** — alerte < 1 s sur le rejet |

**Site Cloud**

| Attaque | Réussite | Résultat | Détection Wazuh |
|---|---|---|---|
| A1 balayage (sous-réseaux de la VPC) | scan lancé 5/5 | **0 hôte, 0 port** — contre 2 hôtes / 4 ports AVANT | **oui** — alerte en ≤ 9 s (100310 + Suricata, T1046) |
| A2 force brute SSH (≈ 5 essais/min) | **0/5** | **bloqué** : le security group n'autorise :22 que depuis la zone ADMIN et le tunnel | **oui** — alerte < 1 s |
| A2 force brute formulaire (≈ 5 essais/min) | **0/5** | **bloqué** | **oui** — alerte < 1 s |
| A3 mouvement latéral (poste → serveur → base Cloud) | **0/5** — 0 machine atteinte sur 2 | **bloqué** dès le premier saut : USERS → serveur:22 refusé, l'attaquant ne rebondit jamais | **oui** — règle 100320 (ATT&CK T1021.004) + Suricata 100403 |
| A4 exfiltration de la base Cloud | **0/5** | **bloqué** : 0 ligne, 0 octet ; la base (5432) est injoignable depuis un poste USERS | **oui** — règle 100330 + Suricata 100404 (ATT&CK T1048) |

Sur l'ensemble de la campagne, Wazuh a produit **2 924 alertes** attribuées à l'attaquant 10.10.10.66, réparties sur les règles personnalisées (100310 balayage, 100320 latéral, 100330 accès base Cloud), les règles Suricata (100401-100404) et la réponse automatique `firewall-drop` (règle 651), déclenchée sur la force brute. Le détail par règle et par IP est dans [`results/evidence/sprint7/wazuh-detection-snapshot.txt`](../results/evidence/sprint7/wazuh-detection-snapshot.txt).

### 13.3. Comparaison AVANT / APRÈS

| | AVANT (confiance implicite) | APRÈS (Zero Trust) |
|---|---|---|
| Attaques de compromission réussies (A2, A3, A4) | 100 % | **0 %** |
| Surface vue au balayage (local) | 4 hôtes, 12 ports | 1 hôte, 1 port |
| Surface vue au balayage (Cloud) | 2 hôtes, 4 ports | 0 hôte, 0 port |
| Mouvement latéral | 2 machines atteintes | 0 |
| Exfiltration | 200 lignes + empreintes, 7,3 Ko | 0 |
| Attaques détectées | 2 sur 5 (force brute SSH, latéral) | **5 sur 5** |
| Délai de détection | 2 à 8 s (quand détecté) | < 1 s à 9 s |

![Attaques de compromission réussies : AVANT vs APRÈS](../results/evidence/sprint7/charts/01-attacks-succeeded.png)

![Surface exposée au balayage : AVANT vs APRÈS](../results/evidence/sprint7/charts/01b-recon-exposure.png)

![Attaques détectées : AVANT vs APRÈS](../results/evidence/sprint7/charts/02-attacks-detected.png)

![Temps de détection : AVANT vs APRÈS](../results/evidence/sprint7/charts/03-detection-time.png)

**Ce que l'état APRÈS montre.** Depuis le même poste compromis, l'attaquant ne balaie plus que le seul service légitimement exposé (le portail SSO), ne devine plus aucun mot de passe (les formulaires locaux ont disparu au profit du SSO avec MFA, et SSH n'est plus joignable), ne rebondit plus vers le Cloud, et n'exfiltre rien. Surtout, **chaque tentative est désormais signalée en quelques secondes**, là où l'état AVANT laissait passer le balayage, la force brute applicative et l'exfiltration sans aucune alerte. La segmentation (pfSense + security groups AWS) fournit le blocage ; Suricata et les règles Wazuh fournissent la détection ; la réponse automatique `firewall-drop` ajoute le bannissement de l'IP sur la force brute.

### 13.4. Ce qui passe encore, et pourquoi

- **Le portail SSO reste visible au balayage local (1 port).** C'est voulu : c'est l'unique point d'entrée, et il est maintenant protégé par l'authentification et le MFA (Keycloak). Réduire l'exposition ne veut pas dire supprimer le service.
- **La détection des attaques dirigées vers le Cloud vient de pfSense, pas d'AWS.** Les security groups rejettent silencieusement les paquets ; ils ne journalisent rien vers Wazuh. Les attaques A3/A4 sont détectées parce que leur trafic traverse d'abord pfSense (règles 100320/100330). Une amélioration possible : activer les *VPC Flow Logs* et les envoyer à Wazuh pour détecter aussi au bord du Cloud.
- **Un poste pleinement légitime resterait autorisé sur ce à quoi il a droit.** Le Zero Trust limite la portée d'une compromission (micro-segmentation, moindre privilège, MFA), il ne rend pas un accès autorisé interdit. Le MFA et la protection anti-force-brute de Keycloak, plus les rôles `employee`/`finance`/`admin`, bornent ce qu'un compte volé peut atteindre.

### 13.5. Limites et précautions

- La force brute contre le Cloud a été volontairement limitée à quelques essais par minute (politique d'AWS). Un délai de détection noté « 0 s » signifie « première alerte dans la même seconde », pas un temps nul réel.
- La performance applicative APRÈS est mesurée sur le chemin SSO (HTTPS), différent de la sonde AVANT (HTTP direct, aujourd'hui bloquée) : seuls la latence réseau et le débit sont strictement comparables ; le temps d'accès applicatif est présenté comme le coût d'accès du Zero Trust, pas comme la même sonde.
- L'outil de mesure de détection ignore sa propre empreinte (requêtes `sudo` vers Wazuh), biais identifié et corrigé à l'état AVANT.

### 13.6. Conclusion

Sur les deux sites, le passage à une architecture Zero Trust a transformé chaque attaque d'« elle réussit et passe le plus souvent inaperçue » en « elle est bloquée et détectée en quelques secondes » : 0 % de compromission contre 100 %, et 5 attaques détectées sur 5 contre 2 sur 5. Le coût de performance est négligeable sur le chemin légitime (35 ms en local, ≈ 79 ms vers le Cloud, dominé par la distance Internet), la segmentation bloquant jusqu'aux sondes réseau employées pour la mesure. L'hypothèse du projet — une architecture réseau et Cloud conçue selon le Zero Trust réduit nettement la surface d'attaque et la portée d'une compromission, au prix d'un surcoût mesuré et acceptable — est vérifiée par la mesure.
