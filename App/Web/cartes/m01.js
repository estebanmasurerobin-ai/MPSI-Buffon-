/* Cartes de révision : [clé, type, recto, verso]. Ne jamais changer une clé : la progression en dépend. */
(window.CARTES=window.CARTES||{}).m01=[
 ["001", "def", "Quelle est la contraposée de \\(p\\Rightarrow q\\) ?", "\\(\\neg q\\Rightarrow\\neg p\\)<br><small>Elle a toujours la même valeur de vérité que \\(p\\Rightarrow q\\).</small>"],
 ["002", "def", "Quelle est la négation de \\(p\\Rightarrow q\\) ?", "\\(p\\wedge\\neg q\\)"],
 ["003", "piege", "La proposition \\(p\\) est fausse.<br>Que peut-on dire de \\(p\\Rightarrow q\\) ?", "Elle est vraie, quelle que soit \\(q\\)."],
 ["004", "piege", "« \\(q\\) est une condition nécessaire pour \\(p\\) »<br>Quelle implication cela traduit-il ?", "\\(p\\Rightarrow q\\)"],
 ["005", "exo", "Soit \\(f:\\mathbb R\\to\\mathbb R\\). Quelle est la négation de<br>\\(\\forall M\\in\\mathbb R,\\ \\exists x\\in\\mathbb R,\\ f(x)\\gt M\\) ?", "\\(\\exists M\\in\\mathbb R,\\ \\forall x\\in\\mathbb R,\\ f(x)\\leqslant M\\)<br><small>Autrement dit, \\(f\\) est majorée.</small>"],
 ["006", "piege", "Laquelle de ces propositions implique toujours l’autre ?<br>① \\(\\forall x\\in E,\\ \\exists y\\in F,\\ P(x,y)\\)<br>② \\(\\exists y\\in F,\\ \\forall x\\in E,\\ P(x,y)\\)", "② implique ①.<br><small>Dans ②, le même \\(y\\) convient à tous les \\(x\\). Dans ①, \\(y\\) peut dépendre de \\(x\\).</small>"],
 ["007", "piege", "Soit \\(E\\) un ensemble. À quelle condition a-t-on \\(A\\in\\mathcal P(E)\\) ?", "\\(A\\subset E\\)"],
 ["008", "piege", "Quels sont les éléments de \\(\\mathcal P(\\varnothing)\\) ?", "Un seul : \\(\\varnothing\\).<br><small>Donc \\(\\mathcal P(\\varnothing)=\\{\\varnothing\\}\\), qui n’est pas vide.</small>"],
 ["009", "methode", "On veut montrer que \\(A\\subset B\\).<br>Comment commence la rédaction ?", "« Soit \\(x\\in A\\). Montrons que \\(x\\in B\\). »"],
 ["010", "def", "Qu’est-ce qu’une partition d’un ensemble \\(E\\) ?", "Un ensemble de parties de \\(E\\) :<ol><li>toutes non vides,</li><li>deux à deux disjointes,</li><li>dont la réunion est \\(E\\).</li></ol>"],
 ["011", "def", "Soient \\(A\\) et \\(B\\) deux parties de \\(E\\).<br>Écrire \\(A\\setminus B\\) comme une intersection.", "\\(A\\cap\\overline B\\)"],
 ["012", "def", "Soit \\((A_i)_{i\\in I}\\) une famille de parties de \\(E\\).<br>Quel est le complémentaire de \\(\\displaystyle\\bigcap_{i\\in I}A_i\\) ?", "\\(\\displaystyle\\bigcup_{i\\in I}\\overline{A_i}\\)"],
 ["013", "demo", "<b>Démontrer</b><br>\\(A\\cup B=B\\iff A\\subset B\\)", "<ol><li>Sens direct : si \\(x\\in A\\), alors \\(x\\in A\\cup B=B\\).</li><li>Sens réciproque : \\(B\\subset A\\cup B\\) est toujours vraie.</li><li>Pour l’autre inclusion, on prend \\(x\\in A\\cup B\\) et on distingue \\(x\\in A\\) et \\(x\\in B\\).</li></ol>"],
 ["014", "hp", "<small>Hors programme</small><br>Quels éléments contient la différence symétrique \\(A\\,\\triangle\\,B\\) ?", "Ceux qui sont dans un seul des deux ensembles.<br><small>\\(A\\,\\triangle\\,B=(A\\cup B)\\setminus(A\\cap B)\\)</small>"]
];
