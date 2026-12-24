# Prépa Buffon — app iPhone, iPad et Mac

L'appli de révision MPSI en vraie app Apple. L'interface est la même que dans Claude (`App/Web/index.html`) ; Swift lui ajoute ce qu'une page web ne peut pas faire :

- **Calendrier et Rappels** (EventKit) : tes 4 prochains événements et tes listes de Rappels (Devoirs, À faire, Programmer…) sur l'Accueil, rappels cochables ; « Planifier une révision » ajoute directement l'événement (sans alerte) dans le calendrier choisi en Réglages (par défaut « Langue »).
- **Widgets** (écran d'accueil, écran verrouillé, bureau du Mac) : Aujourd'hui, Vocabulaire (boutons Je savais / À revoir), Citation du jour, Reprendre, Une matière, Matières.
- **PDF hors ligne** : chaque document est téléchargé depuis son site la première fois, puis gardé sur l'appareil.
- **Tes données** (erreurs, vocabulaire, citations, progression) restent sur l'appareil et survivent aux mises à jour.

## Installer sur ton Mac

1. Installe **Xcode 16 ou plus récent** (App Store) et **XcodeGen** : `brew install xcodegen`
2. Dans ce dossier : `xcodegen` puis ouvre `PrepaMPSI.xcodeproj`.
3. Cible **PrepaMPSI** puis **PrepaWidgets** > *Signing & Capabilities* : choisis ton équipe (ton identifiant Apple suffit). Si Xcode dit que l'identifiant est pris, remplace `fr.prepa-mpsi` par autre chose dans `project.yml` et dans `Shared/Partage.swift` (`groupeApp`), puis relance `xcodegen`.
4. Choisis la destination (ton iPhone, ton iPad ou « My Mac ») et lance avec ⌘R.

Avec un compte Apple gratuit, l'app installée sur l'iPhone expire au bout de 7 jours (il suffit de la relancer depuis Xcode). Avec le programme développeur, elle reste et tu peux passer par TestFlight.

## Récupérer tes données de l'appli dans Claude

Dans l'appli Claude : Réglages > Données > **Exporter**. Dans l'app : Réglages > Données > **Importer** et choisis le fichier. Rien n'est écrasé : les éléments sont fusionnés.

## Mettre à jour l'interface

Remplace `App/Web/index.html` par la dernière version, puis relance. Tes données sont conservées.

## Cartes de révision
Un fichier par chapitre dans `App/Web/cartes/` (texte original, rien de recopié), et le nombre de cartes dans `CARTN` (`index.html`). Ne jamais changer la clé d'une carte : la progression en dépend.

## Ce qui attend une prochaine version

- Scanner IA : il utilise Claude dans l'appli web. Dans l'app native il faudra Apple Intelligence (Foundation Models) ou une clé d'API (voir le plan `ARCHITECTURE`).
- Synchronisation iCloud entre iPhone, iPad et Mac (aujourd'hui : sauvegarde / restauration).

## Licences

KaTeX (formules) : licence MIT (`App/Web/katex/LICENSE`). Police Fraunces : SIL Open Font License (`Shared/Fonts/OFL.txt`). Les documents de cours restent ceux de leurs auteurs : l'app ne les contient pas, elle les télécharge depuis leurs sites.
