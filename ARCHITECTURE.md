# Prépa MPSI, version GitHub (app iPhone / iPad / Mac)

Plan de la version native, à partir de l'artifact « Prépa MPSI » v2.

## 1. Pile technique
- **SwiftUI, iOS 26 / iPadOS 26 / macOS 26**, design **Liquid Glass** natif (`.glassEffect()`, `GlassEffectContainer`, barre d'onglets flottante). Une couleur par matière comme dans l'artifact.
- **SwiftData** pour les données locales, synchronisées par **CloudKit** (iPhone ↔ iPad ↔ Mac, gratuit, rien à héberger).
- Modèles : `Chapitre`, `Document` (cours, TD, corrigé, DM), `Mot` (vocabulaire, boîte Leitner, erreurs), `Citation`, `Erreur` (chapitre, erreur, correction, conseil, source), `Progression`.
- Le catalogue des sources (chapitres et liens) est un fichier `catalogue.json` dans le dépôt, mis à jour sans toucher au code.

## 2. Documents (Bertault, Thibierge, Mathurin, ITC…)
Bertault et Thibierge autorisent les liens mais **interdisent d'héberger leurs PDF**. Donc :
- le dépôt GitHub ne contient **aucun PDF**, seulement les liens ;
- dans l'app, un bouton « Télécharger » récupère le PDF **directement depuis le site du prof vers l'appareil** (`URLSession`), puis il s'ouvre hors ligne dans un lecteur `PDFKit` (surlignage, annotations à l'Apple Pencil) ;
- option « Tout télécharger pour ce chapitre / cette matière ». C'est l'équivalent de « tout dans l'appli », sans redistribuer les fichiers.

## 3. Scanner IA (Apple Intelligence en priorité)
Chaîne sur l'appareil, sans réseau :
1. **Caméra** : `VNDocumentCameraViewController` (recadrage automatique, plusieurs pages).
2. **Lecture du texte** : Vision `RecognizeDocumentsRequest` (iOS 26, comprend les colonnes et tableaux, donc les listes « mot / traduction »).
3. **Tri intelligent** : framework **Foundation Models** (le modèle d'Apple Intelligence), avec des sorties guidées `@Generable` qui forcent le format exact :
```swift
@Generable struct EntreeVocab { var mot: String; var traduction: String; @Guide(description: "genre, exemple, faux ami, si écrit") var note: String? }
@Generable struct Citation { var texte: String; var auteur: String?; var oeuvre: String?; var page: String?; var idee: String? }
@Generable struct ErreurDS { var erreur: String; var correction: String; var conseil: String; @Guide(.anyOf(idsChapitres)) var chapitre: String }
```
   Les consignes sont celles déjà testées dans l'artifact (relever exactement, ne rien inventer, ignorer titres et numéros).
4. **Aperçu** avec cases à cocher avant d'enregistrer, comme dans l'artifact.

**Repli Claude** : si l'appareil n'a pas Apple Intelligence, ou pour une copie de DS manuscrite difficile (formules, annotations du prof), l'image part à l'API Claude (vision) avec la même consigne en JSON. Clé API saisie par l'utilisateur et gardée dans le Trousseau, jamais dans le dépôt.

## 3 bis. Choix de l'IA (Réglages)
Un protocole `FournisseurIA` (lire une image, répondre en JSON) avec plusieurs implémentations, choisies dans Réglages :
- **Apple Intelligence** (par défaut, sur l'appareil, gratuit) ;
- **Claude**, **ChatGPT**, **Gemini**, **Mistral** : clé API saisie par l'utilisateur, gardée dans le Trousseau ;
- **Autre service** : n'importe quelle API compatible OpenAI (adresse, nom du modèle, clé), ce qui couvre la plupart des IA et des serveurs locaux (Ollama, LM Studio).
- Option « Partager vers une autre app » : envoie la photo et la consigne à l'app de son choix (feuille de partage iOS), puis on recolle la réponse.
Dans l'artifact, seul Claude fonctionne (le bac à sable bloque les autres sites) ; la page Réglages y montre déjà ces choix.

## 4. Siri et raccourcis (App Intents)
- « Scanner mon vocabulaire dans Prépa », « Scanner une citation », « Scanner ma copie de DS » ouvrent directement la caméra.
- « Interroge-moi sur mon vocabulaire d'anglais » lance le quiz.
- Widgets (iPhone, iPad, Mac, une seule extension) : Aujourd'hui, Vocabulaire interactif, Citation du jour, Reprendre. Code prêt dans apple/PrepaWidgets/ (voir LISEZMOI.md).

## 5. Exercices
Tirage au hasard parmi les exercices enregistrés (index des 1 172 exercices corrigés en ligne : chapitre, partie, numéro, difficulté), avec filtre de niveau et de type (feuille, colle, oral). Les exercices ratés reviennent plus souvent et vont dans les erreurs. Pas d'exercices inventés par une IA.

## 6. Import depuis l'artifact
Bouton « Importer depuis l'artifact » : export JSON (vocab, citations, erreurs, progression) depuis l'artifact, puis import dans l'app.

## 7. Étapes
1. Dépôt GitHub + projet Xcode, catalogue.json, navigation Matières → Chapitre → Cours / Exercices / DM.
2. Téléchargement à la demande + lecteur PDF.
3. Vocabulaire, citations, erreurs (SwiftData + CloudKit).
4. Scanner Vision + Foundation Models, puis repli Claude.
5. App Intents, widgets, exercices IA.

## Liens externes et lecture intégrée (19/12)

Demande d’Estéban : rien ne doit s’ouvrir comme une page web, tout doit être intégré, sur iPhone, iPad ET Mac (une seule appli SwiftUI multiplateforme : PDFKit, URLSession et SwiftSoup marchent sur les trois).
- BibMath : à l'ouverture d'un exercice, l'appareil télécharge la page (URLSession), en extrait l'énoncé, l'indication et le corrigé (parseur HTML, SwiftSoup), et les affiche en SwiftUI natif : formules rendues (MathJax hors ligne dans une vue dédiée ou SwiftMath), indication et corrigé dans des volets dépliables. Cache local sur l'appareil seulement, rien n'est hébergé ni recopié à l'avance.
- PDF (Bertault, Thibierge, fiches envoyées) : téléchargés à la demande sur l'appareil et affichés avec PDFKit dans une liseuse aux couleurs de l'appli.
- Autres sites : même principe de mode lecture si la page s'y prête, sinon SFSafariViewController en dernier recours.

## Calendrier et Rappels d'Apple (24/12)
Estéban utilise uniquement les apps Apple. Version native : EventKit (apple/PrepaApp/Organisation.swift). Écran « Organiser » avec les 7 prochains jours de tous ses calendriers et ses rappels non faits (cochables). « Planifier une révision » sur chaque chapitre crée un événement sans alerte (lien prepa://c-<id>) dans le calendrier choisi en Réglages (par défaut « Langue »), en proposant le premier créneau libre. Les rappels (erreur à revoir, DM, rappel quotidien répété) vont dans la liste choisie en Réglages (par défaut « Langue »). Accueil : « À venir » (4 prochains événements de tous ses calendriers) + une carte par liste de Rappels choisie (par défaut Devoirs, À faire, Programmer), cochables. Fonctionne sur iPhone, iPad et Mac.
Appli web actuelle : elle ne peut ni lire son calendrier ni écrire dans Rappels. Elle crée des fichiers .ics (révision d'un chapitre, rappel quotidien répété) que Calendrier ajoute avec leur alerte.
