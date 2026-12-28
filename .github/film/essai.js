setTimeout(()=>{const j=(d,h,m=0)=>{const x=new Date();x.setHours(0,0,0,0);x.setDate(x.getDate()-((x.getDay()+6)%7)+d);x.setHours(h,m);return x.getTime()};
const M=[['Mathématiques','#5b9bf0'],['Physique','#e98a4e'],['Informatique','#4fc08d'],['Anglais','#7aa2ff'],['Français-philosophie','#c05b7c']],S=[];
for(let w=0;w<4;w++)for(let d=0;d<5;d++){const e=(a,z,k)=>S.push({t:M[k%5][0],c:M[k%5][1],d:j(w*7+d,a),f:j(w*7+d,z),j:false,lieu:'Salle 214',cal:'Cours'});e(8,10,d);e(10,12,d+1);if(d!==2)e(14,16,d+2)}
S.push({t:'Khôlle de mathématiques',c:'#ef5350',d:j(1,15),f:j(1,16,30),j:false,lieu:'B12',cal:'Cours'},{t:'Férié (essai)',c:'#b57ae0',d:j(3,0),f:j(4,0),j:true,lieu:'',cal:'Cours'});S.sort((a,b)=>a.d-b.d);
const T=['Lire un rapport de jury','Dernier chapitre','Regarder les DM','Ajouter du vocabulaire','Fiches de vocabulaire','Apprendre une leçon','DM 7','Relire'];
const A={evenements:S.filter(e=>e.f>Date.now()).slice(0,60),semaines:S,listes:{Devoirs:T.map((t,i)=>({id:'d'+i,t,d:j(i-2,8)})),'À faire':[{id:'z',t:'Relire le cours'}]},calendriers:['Cours'],tousCalendriers:['Cours'],listesRappels:['Devoirs','À faire']};
window.prepaNative.agenda(A);const v=window.prepaNative.agenda;window.prepaNative.agenda=()=>v(A)},4000);
