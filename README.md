# TradClavier
Clavier français multilingue pour iPhone sous iOS 18 ou ultérieur.
Le brouillon reste dans le clavier jusqu’à l’insertion. Changer de clavier peut le supprimer.

## Compilation
Le workflow IPA démarre à chaque push. Dans Actions, ouvrir la compilation puis télécharger TradClavier-unsigned dans Artifacts. L’IPA doit être signée avec des profils adaptés à l’application et à son extension avant installation. Sur Mac, utiliser XcodeGen puis ouvrir TradClavier.xcodeproj et configurer la signature des deux cibles dans Xcode.

## Essai sur iPhone
Ouvrir TradClavier et préparer les langues. Ajouter TradClavier dans Réglages → Général → Clavier → Claviers. Dans un champ vide de Notes, choisir TradClavier avec le globe, saisir « Bonjour, votre commande est prête ! » puis toucher Insérer. Vérifier que seul le résultat anglais apparaît. Refaire le test dans Discord et vérifier le texte avant l’envoi.

## Langues
Choisir et préparer chaque langue dans l’app, puis la sélectionner dans le menu du clavier. La liste dépend des paires prises en charge par iOS depuis le français. L’arabe standard et la darija marocaine sont séparés. En l’absence du code ary, la darija fonctionne uniquement par expressions prédéfinies. Ouvrir Phrases avec le brouillon vide pour en sélectionner une.

## Version 1.1
Le clavier démarre en Darija · 123 (83 expressions phonétiques). La bulle affiche les phrases correspondant au début du brouillon. Une sélection remplace le brouillon. Les 12 lexiques complémentaires proposent chacun 8 réponses si iOS ne traduit pas déjà la langue. Pour la traduction libre, préparez la langue dans l’app. Après une pause de frappe de 260 ms, le clavier vérifie la disponibilité et prépare un aperçu. La flèche insère le résultat dans le champ actif. En cas d’erreur, utilisez la zone de traduction de l’app et sélectionnez le résultat pour le copier.

## Version 1.2
Le clavier démarre en anglais. Le raccourci Darija active les expressions phonétiques. Le menu … permet de désactiver la correction française, de vider le brouillon ou de corriger le message externe quand le brouillon est vide. Une suppression après une correction automatique restaure le mot. Le double espace ajoute un point. Pour utiliser le clavier Apple, sélectionnez le texte déjà écrit dans Discord, changez de clavier puis touchez Traduire la sélection. Cette fonction dépend de la sélection transmise par l’application hôte. Insérer remplace la sélection après vérification. L’envoi reste manuel.
