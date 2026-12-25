# Proposition de PFA

**Thème :** La sécurité des architectures réseaux avancées et du Cloud

**Titre proposé :** Conception et mise en œuvre d'une architecture réseau hybride sécurisée selon le modèle Zero Trust

## Problématique

Dans un réseau d'entreprise classique, une machine située à l'intérieur du périmètre est considérée comme fiable. Un attaquant qui compromet un seul poste peut alors se déplacer vers les serveurs, puis vers le Cloud.

**Dans quelle mesure le modèle Zero Trust réduit-il ce qu'un attaquant peut atteindre depuis un poste compromis, et à quel coût en performance ?**

## Solution envisagée

- **Site local virtualisé :** pare-feu pfSense et trois zones (utilisateurs, serveurs, administration)
- **Site Cloud AWS :** application et base de données dans un sous-réseau privé
- **Interconnexion :** tunnel chiffré WireGuard
- **Contrôle d'accès :** authentification unique, MFA et rôles avec Keycloak
- **Détection :** Suricata et Wazuh

## Méthode d'évaluation

Quatre attaques (scan, force brute, mouvement latéral, exfiltration) seront exécutées à l'identique avant et après la sécurisation. Nous comparerons le taux de réussite, le délai de détection et l'impact sur les performances.

Les tests porteront uniquement sur notre propre laboratoire, avec des données fictives et dans le respect de la politique de tests d'intrusion d'AWS.

## Livrables

Maquette fonctionnelle, code de déploiement, résultats comparatifs, rapport et démonstration.

## Limites du périmètre

La haute disponibilité, Kubernetes et le contrôle de conformité des terminaux ne sont pas traités.

## Points à valider

1. Le titre et la problématique conviennent-ils ?
2. Attendez-vous une démonstration en direct ?
3. Quelles sont les dates de remise du rapport et de soutenance ?
4. Y a-t-il des outils ou des normes à privilégier ?
