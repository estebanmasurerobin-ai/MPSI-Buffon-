/* Cartes de révision : [clé, type, recto, verso]. Ne jamais changer une clé : la progression en dépend. */
(window.CARTES=window.CARTES||{}).m00=[
 ["001", "methode", "Comment rédige-t-on la preuve d’une proposition « \\(\\forall x\\in E,\\ P(x)\\) » ?", "« Soit \\(x\\in E\\). » On prend un \\(x\\) quelconque, puis on montre \\(P(x)\\)."],
 ["002", "methode", "Comment prouve-t-on une proposition « \\(\\exists x\\in E,\\ P(x)\\) » de la façon la plus directe ?", "On donne un \\(x\\) précis de \\(E\\), puis on vérifie \\(P(x)\\)."],
 ["003", "methode", "Comment rédige-t-on la preuve directe de \\(p\\Rightarrow q\\) ?", "« Supposons \\(p\\). Montrons \\(q\\). »"],
 ["004", "methode", "En quoi consiste la preuve de \\(p\\Rightarrow q\\) par contraposition ?", "On suppose \\(q\\) fausse et on montre que \\(p\\) est fausse."],
 ["005", "methode", "En quoi consiste la preuve de \\(p\\) par l’absurde ?", "On suppose \\(p\\) fausse et on en déduit une contradiction."],
 ["006", "methode", "Comment démontre-t-on \\(p\\iff q\\) par double implication ?", "On montre \\(p\\Rightarrow q\\), puis \\(q\\Rightarrow p\\), séparément."],
 ["007", "methode", "Quelles sont les deux étapes d’un raisonnement par analyse-synthèse ?", "<ol><li>Analyse : on suppose que \\(x\\) est solution et on trouve la forme qu’il a forcément.</li><li>Synthèse : parmi ces candidats, on vérifie lesquels sont vraiment solutions.</li></ol>"],
 ["008", "piege", "Dans une analyse-synthèse, que démontre l’analyse quand elle aboutit à un seul candidat ?", "L’unicité de la solution, si elle existe.<br><small>L’existence vient de la synthèse.</small>"],
 ["009", "methode", "On veut montrer qu’il existe un unique \\(x\\) vérifiant \\(P(x)\\).<br>Comment prouve-t-on l’unicité ?", "On prend \\(x\\) et \\(x'\\) qui vérifient \\(P\\) et on montre que \\(x=x'\\)."],
 ["010", "methode", "Comment montre-t-on que « \\(p\\) ou \\(q\\) » est vraie ?", "On suppose que \\(p\\) est fausse et on montre \\(q\\)."],
 ["011", "def", "Que faut-il démontrer dans une récurrence double sur \\(\\mathbb N\\) ?", "<ol><li>\\(P(0)\\) et \\(P(1)\\).</li><li>Pour tout \\(n\\in\\mathbb N\\) : si \\(P(n)\\) et \\(P(n+1)\\) sont vraies, alors \\(P(n+2)\\) aussi.</li></ol>"],
 ["012", "def", "Dans une récurrence forte sur \\(\\mathbb N\\), que suppose-t-on pour montrer \\(P(n+1)\\) ?", "Que \\(P(0),P(1),\\dots,P(n)\\) sont toutes vraies."],
 ["013", "piege", "Où est l’erreur dans cette hypothèse de récurrence ?<br>« Supposons que pour tout \\(n\\in\\mathbb N\\), \\(P(n)\\) est vraie. »", "On suppose déjà ce qu’on veut démontrer.<br><small>Il faut écrire : « Soit \\(n\\in\\mathbb N\\) tel que \\(P(n)\\). »</small>"],
 ["014", "methode", "\\(u_{n+2}\\) est donné en fonction de \\(u_{n+1}\\) et \\(u_n\\).<br>Quel type de récurrence faut-il utiliser ?", "Une récurrence double."],
 ["015", "methode", "On veut montrer que tout entier \\(n\\geqslant2\\) est un produit de nombres premiers.<br>Quel type de récurrence faut-il utiliser ?", "Une récurrence forte.<br><small>Si \\(n=ab\\), l’hypothèse doit s’appliquer à \\(a\\) et à \\(b\\), pas seulement à \\(n-1\\).</small>"],
 ["016", "methode", "Comment montre-t-on qu’une proposition « \\(\\forall x\\in E,\\ P(x)\\) » est fausse ?", "On trouve un contre-exemple : un \\(x\\in E\\) pour lequel \\(P(x)\\) est fausse."],
 ["017", "piege", "En résolvant une équation, on a élevé les deux membres au carré.<br>Que faut-il faire à la fin ?", "Vérifier chaque solution trouvée.<br><small>\\(a=b\\) implique \\(a^2=b^2\\), mais la réciproque est fausse.</small>"],
 ["018", "piege", "Quelle est la différence entre « \\(f\\) » et « \\(f(x)\\) » ?", "\\(f\\) est une fonction. \\(f(x)\\) est sa valeur en \\(x\\), un nombre."],
 ["019", "piege", "Peut-on écrire « \\(p\\Rightarrow q\\) » à la place de « \\(p\\), donc \\(q\\) » ?", "Non. \\(p\\Rightarrow q\\) ne dit pas que \\(p\\) est vraie.<br><small>« Donc » affirme \\(p\\), puis en déduit \\(q\\).</small>"],
 ["020", "exo", "Soit \\(n\\in\\mathbb Z\\) tel que \\(n^2\\) est pair.<br>Quel raisonnement prouve vite que \\(n\\) est pair ?", "La contraposition : si \\(n=2k+1\\), alors \\(n^2=2(2k^2+2k)+1\\) est impair."],
 ["021", "demo", "<b>Démontrer</b><br>Toute fonction \\(f:\\mathbb R\\to\\mathbb R\\) s’écrit de façon unique comme somme d’une fonction paire et d’une fonction impaire.", "<ol><li>Analyse : si \\(f=p+i\\), on écrit \\(f(x)\\) et \\(f(-x)\\).</li><li>La demi-somme et la demi-différence donnent \\(p\\) et \\(i\\), donc l’unicité.</li><li>Synthèse : on vérifie que ces deux fonctions conviennent.</li></ol>"]
];
