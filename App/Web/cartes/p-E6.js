/* Cartes de révision : [clé, type, recto, verso]. Ne jamais changer une clé : la progression en dépend. */
(window.CARTES=window.CARTES||{})["p-E6"]=[
 ["001", "def", "Que signifient les lettres ALI ?", "Amplificateur linéaire intégré.<br><small>Il a deux entrées, notées \\(+\\) et \\(-\\), et une sortie.</small>"],
 ["002", "def", "Quelles sont les hypothèses d’un ALI idéal sur les courants et le gain ?", "Les courants d’entrée sont nuls : \\(i^+=i^-=0\\). Le gain est infini."],
 ["003", "thm", "Quelle relation vérifie un ALI idéal en régime linéaire ?", "\\(V^+=V^-\\)"],
 ["004", "def", "Que vaut la sortie d’un ALI idéal en régime saturé ?", "\\(+V_{sat}\\) si \\(V^+\\gt V^-\\), \\(-V_{sat}\\) si \\(V^+\\lt V^-\\).<br><small>\\(V_{sat}\\) est environ \\(15\\ \\mathrm V\\).</small>"],
 ["005", "piege", "Comment sait-on si un ALI peut fonctionner en régime linéaire ?", "Il faut une rétroaction entre la sortie et l’entrée \\(-\\). Avec seulement une rétroaction sur l’entrée \\(+\\), il est saturé."],
 ["006", "piege", "Pourquoi ne peut-on pas écrire la loi des nœuds à la sortie d’un ALI ?", "Le courant de sortie n’est pas connu : l’alimentation le fournit."],
 ["007", "formule", "Quel est le gain d’un montage suiveur ?", "\\(1\\) : \\(s=e\\)."],
 ["008", "def", "À quoi sert un montage suiveur ?", "À relier deux circuits sans que le second perturbe le premier : son impédance d’entrée est infinie et son impédance de sortie nulle."],
 ["009", "formule", "Quel est le gain d’un amplificateur non inverseur, avec \\(R_1\\) entre l’entrée \\(-\\) et la masse, et \\(R_2\\) entre la sortie et l’entrée \\(-\\) ?", "\\(\\dfrac se=1+\\dfrac{R_2}{R_1}\\)"],
 ["010", "formule", "Quel est le gain d’un amplificateur inverseur, avec \\(R_1\\) entre \\(e\\) et l’entrée \\(-\\), et \\(R_2\\) entre la sortie et l’entrée \\(-\\) ?", "\\(\\dfrac se=-\\dfrac{R_2}{R_1}\\)"],
 ["011", "exo", "Quelle est l’impédance d’entrée d’un amplificateur inverseur ?", "\\(R_1\\), car l’entrée \\(-\\) est au potentiel de la masse."],
 ["012", "def", "Qu’est-ce qu’un comparateur simple ?", "Un ALI sans rétroaction : la sortie indique par son signe laquelle des deux entrées est la plus grande."],
 ["013", "def", "Qu’est-ce qu’un comparateur à hystérésis ?", "Un montage à deux seuils, qui dépendent de l’état de la sortie.<br><small>Il évite les basculements dus au bruit.</small>"],
 ["014", "def", "Que signifie la saturation en courant et la vitesse limite de balayage d’un ALI réel ?", "Le courant de sortie est limité (environ \\(20\\ \\mathrm{mA}\\)), et la sortie ne peut pas varier trop vite, en \\(\\mathrm{V\\cdot\\mu s^{-1}}\\)."],
 ["015", "methode", "Quelles sont les étapes d’un calcul avec un ALI idéal en régime linéaire ?", "<ol><li>On vérifie la rétroaction sur l’entrée \\(-\\).</li><li>On écrit \\(V^+=V^-\\) et \\(i^+=i^-=0\\).</li><li>Loi des nœuds ou pont diviseur aux entrées.</li></ol>"],
 ["016", "cl", "<b>Exercice classique</b><br>Établir le gain de l’amplificateur inverseur.", "<ol><li>\\(V^+=0\\), donc \\(V^-=0\\).</li><li>Loi des nœuds à l’entrée \\(-\\) : \\(\\dfrac e{R_1}+\\dfrac s{R_2}=0\\).</li><li>\\(s=-\\dfrac{R_2}{R_1}e\\).</li></ol>"],
 ["017", "cl", "<b>Exercice classique</b><br>Établir la relation d’un montage intégrateur : \\(R\\) entre \\(e\\) et l’entrée \\(-\\), \\(C\\) entre la sortie et l’entrée \\(-\\), entrée \\(+\\) à la masse.", "<ol><li>\\(V^-=V^+=0\\).</li><li>Loi des nœuds : \\(\\dfrac eR+C\\dfrac{\\mathrm ds}{\\mathrm dt}=0\\).</li><li>\\(s(t)=s(0)-\\dfrac1{RC}\\int_0^te\\,\\mathrm dt'\\).</li></ol>"],
 ["018", "cl", "<b>Exercice classique</b><br>Établir la sortie d’un sommateur inverseur : \\(e_1\\) et \\(e_2\\) reliées à l’entrée \\(-\\) par \\(R\\), rétroaction par \\(R\\).", "<ol><li>\\(V^-=0\\).</li><li>Loi des nœuds : \\(\\dfrac{e_1}R+\\dfrac{e_2}R+\\dfrac sR=0\\).</li><li>\\(s=-(e_1+e_2)\\).</li></ol>"],
 ["019", "cl", "<b>Exercice classique</b><br>Un comparateur à hystérésis a \\(e\\) sur l’entrée \\(-\\), et l’entrée \\(+\\) reliée à la masse par \\(R_1\\) et à la sortie par \\(R_2\\). Quels sont les seuils ?", "<ol><li>L’ALI est saturé : \\(s=\\pm V_{sat}\\).</li><li>\\(V^+=\\dfrac{R_1}{R_1+R_2}s\\).</li><li>La sortie bascule quand \\(e\\) atteint \\(\\pm\\dfrac{R_1}{R_1+R_2}V_{sat}\\).</li></ol>"]
];
