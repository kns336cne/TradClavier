# Dwi • iPhone, iOS 16 ou plus

Le bouton central inverse les langues. Pour traduire une réponse reçue, copie-la, colle-la dans Dwi, sélectionne Darija → Français et touche Traduire. Essaie « 3lach majawbtinich lbare7 ? ». Inverser les langues conserve la saisie.

## Compiler avec GitHub Actions

Décompresse le ZIP et place le contenu à la racine d’un dépôt GitHub, y compris le dossier caché .github. Avec l’interface web, si le dossier caché manque, utilise Add file → Create new file et saisis .github/workflows/ipa.yml comme nom, puis copie le contenu du fichier YAML fourni. Ne publie aucune clé. Vérifie le quota des runners macOS avant le premier envoi.

Chaque push déclenche IPA. Dans Actions → IPA, ouvre l’exécution réussie et télécharge TradClavier-unsigned sous Artifacts. Décompresse cet artefact pour obtenir TradClavier-unsigned.ipa. GitHub compile sans signature. Pour installer sur iPhone, il faut signer l’app ET ses deux extensions avec des profils compatibles en conservant le préfixe commun des identifiants.

Sur Mac, installe XcodeGen, lance xcodegen generate puis ouvre TradClavier.xcodeproj. Choisis ton équipe dans Signing & Capabilities pour les trois cibles, personnalise les trois identifiants et lance Dwi sur l’iPhone avec Xcode.

## Traduction

31 expressions français ↔ darija fonctionnent sans réseau. Les autres textes et les six autres langues utilisent https://openrouter.ai/openrouter/free avec une clé personnelle, sous réserve de disponibilité, des conditions du service et des quotas. Les modèles peuvent changer et la qualité de l’arabizi varie. Le texte transmis peut être traité et conservé par des fournisseurs externes. Évite les messages sensibles.

La clé est temporaire, séparée pour l’app et le clavier. Dans le clavier, active l’accès complet uniquement pour le réseau ou le collage. Utilise 🔑 pour coller la clé puis efface-la du presse-papiers en copiant autre chose. Le clavier utilise un brouillon interne. Il ne lit pas la conversation. Traduire affiche un aperçu, Insérer trad. le place au curseur. L’envoi reste manuel. Certaines apps peuvent interdire les claviers tiers.

## Dwi 2 • Répondre
Dans Photos, partage une capture vers Dwi ou ouvre Répondre dans l’app et choisis Scanner. Le clavier propose aussi Répondre → Scanner copie pour une image copiée. Le collage remplace le brouillon. Pour modifier ce texte dans le clavier, reviens au brouillon. La lecture Vision est locale, optimisée pour l’alphabet latin. Vérifie les rôles estimés (droite = moi), retire identifiants, heures et messages privés. Le clavier ne lit pas les conversations en arrière-plan.

Choisis la langue, le ton et éventuellement ton style dans l’app. Générer envoie le texte à OpenRouter. La clé doit être saisie séparément dans chaque extension. Les trois suggestions incluent leur traduction française. Copie ou insère celle que tu veux, puis envoie-la toi-même. Aucun apprentissage permanent. Le nom technique TradClavier conserve la compatibilité avec le workflow du dépôt.
