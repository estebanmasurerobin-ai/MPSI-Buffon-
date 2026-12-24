/* Cartes de révision : [clé, type, recto, verso]. Ne jamais changer une clé : la progression en dépend. */
(window.CARTES=window.CARTES||{}).m14=[
 ["001", "def", "Qu’est-ce que la borne supérieure d’une partie \\(A\\) de \\(\\mathbb R\\) ?", "Le plus petit des majorants de \\(A\\)."],
 ["002", "thm", "Quelles parties de \\(\\mathbb R\\) ont une borne supérieure ?", "Toutes les parties non vides et majorées."],
 ["003", "thm", "Caractériser \\(S=\\sup A\\) avec \\(\\varepsilon\\), pour \\(A\\neq\\varnothing\\).", "\\(S\\) majore \\(A\\), et \\(\\forall\\varepsilon\\gt 0,\\ \\exists a\\in A,\\ S-\\varepsilon\\lt a\\)."],
 ["004", "piege", "La borne supérieure de \\(A\\) appartient-elle toujours à \\(A\\) ?", "Non.<br><small>\\(\\sup[0,1[\\,=1\\). Si elle est dans \\(A\\), c’est le maximum.</small>"],
 ["005", "methode", "\\(A\\) est non vide et majorée. Que suffit-il de montrer pour avoir \\(\\sup A\\leqslant M\\) ?", "Que \\(M\\) est un majorant de \\(A\\) : \\(\\forall a\\in A,\\ a\\leqslant M\\)."],
 ["006", "thm", "Caractériser \\(S=\\sup A\\) avec une suite, pour \\(A\\neq\\varnothing\\).", "\\(S\\) majore \\(A\\) et il existe une suite d’éléments de \\(A\\) qui tend vers \\(S\\)."],
 ["007", "exo", "Quels sont la borne supérieure et la borne inférieure de \\(\\left\\{\\dfrac1n\\mid n\\in\\mathbb N^*\\right\\}\\) ?", "\\(\\sup=1\\), atteinte pour \\(n=1\\), et \\(\\inf=0\\), non atteinte."],
 ["008", "thm", "\\(A\\) et \\(B\\) sont non vides et majorées. Que vaut \\(\\sup(A+B)\\) ?", "\\(\\sup A+\\sup B\\)"],
 ["009", "def", "Quelle propriété caractérise les intervalles parmi les parties \\(I\\) de \\(\\mathbb R\\) ?", "\\(\\forall x,y\\in I\\) avec \\(x\\leqslant y\\), \\([x,y]\\subset I\\)."],
 ["010", "def", "Quand dit-on que \\(A\\subset\\mathbb R\\) est dense dans \\(\\mathbb R\\) ?", "Quand tout intervalle ouvert non vide de \\(\\mathbb R\\) contient un élément de \\(A\\)."],
 ["011", "thm", "Traduire la densité de \\(A\\) dans \\(\\mathbb R\\) avec des suites.", "Tout réel est la limite d’une suite d’éléments de \\(A\\)."],
 ["012", "thm", "Citer deux parties usuelles denses dans \\(\\mathbb R\\), et disjointes.", "\\(\\mathbb Q\\) et \\(\\mathbb R\\setminus\\mathbb Q\\)"],
 ["013", "methode", "\\(f\\) et \\(g\\) sont continues sur \\(\\mathbb R\\) et égales sur \\(\\mathbb Q\\). Pourquoi sont-elles égales partout ?", "Tout réel \\(x\\) est limite d’une suite de rationnels \\((r_n)\\). On passe à la limite dans \\(f(r_n)=g(r_n)\\)."],
 ["014", "thm", "Énoncer la propriété d’Archimède.", "\\(\\forall x\\gt 0,\\ \\forall y\\in\\mathbb R,\\ \\exists n\\in\\mathbb N,\\ nx\\geqslant y\\)"],
 ["015", "def", "Quelle est l’approximation décimale par défaut de \\(x\\) à \\(10^{-n}\\) près ?", "\\(\\dfrac{\\lfloor10^nx\\rfloor}{10^n}\\)"],
 ["016", "def", "Que contient la boule ouverte de centre \\(a\\in\\mathbb C\\) et de rayon \\(r\\) ?", "Les \\(z\\in\\mathbb C\\) tels que \\(|z-a|\\lt r\\).<br><small>C’est un disque sans son bord.</small>"],
 ["017", "hp", "<small>Hors programme</small><br>Quand dit-on que \\(U\\subset\\mathbb R\\) est un ouvert ?", "\\(\\forall x\\in U,\\ \\exists r\\gt 0,\\ ]x-r,x+r[\\,\\subset U\\)"],
 ["018", "hp", "<small>Hors programme</small><br>Quand dit-on que \\(F\\subset\\mathbb R\\) est fermé, avec des suites ?", "Quand toute limite réelle d’une suite d’éléments de \\(F\\) appartient à \\(F\\)."],
 ["019", "hp", "<small>Hors programme</small><br>Quelles sont les parties compactes de \\(\\mathbb R\\) ?", "Les parties fermées et bornées.<br><small>Toute suite d’éléments d’un compact a une suite extraite qui converge dans ce compact.</small>"],
 ["020", "hp", "<small>Hors programme</small><br>Un sous-groupe de \\((\\mathbb R,+)\\) n’est pas de la forme \\(\\alpha\\mathbb Z\\). Que peut-on en dire ?", "Il est dense dans \\(\\mathbb R\\)."],
 ["021", "demo", "<b>Démontrer</b><br>\\(\\mathbb Q\\) est dense dans \\(\\mathbb R\\).", "<ol><li>On prend \\(x\\lt y\\) et un entier \\(q\\) tel que \\(q(y-x)\\gt 1\\).</li><li>Alors \\(]qx,qy[\\) contient un entier \\(p\\), par exemple \\(\\lfloor qx\\rfloor+1\\).</li><li>Donc \\(x\\lt \\frac pq\\lt y\\).</li></ol>"]
];
