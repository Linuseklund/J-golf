const headers={'Content-Type':'application/json','Cache-Control':'no-store','Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'Content-Type','Access-Control-Allow-Methods':'GET, POST, OPTIONS'}
const reply=(obj,status=200)=>new Response(JSON.stringify(obj),{status,headers})
async function change(bucket,key,fn){
 for(let i=0;i<8;i++){
  const old=await bucket.get(key), next=fn(old?await old.json():null)
  if(next instanceof Response)return next
  const ok=await bucket.put(key,JSON.stringify(next),{onlyIf:old?{etagMatches:old.etag}:{etagDoesNotMatch:'*'}})
  if(ok)return next
 }
 return reply({error:'Försök igen'},409)
}
function safe(r){return {course:r.course||0,players:r.players.map(({id,...p})=>p)}}
export default {async fetch(req,env){
 const path=new URL(req.url).pathname
 if(path!='/api/play'){
 let n=path==='/'?'/index.html':path
 if(!files[n])return new Response('404',{status:404})
 return new Response(Uint8Array.from(atob(files[n]),c=>c.charCodeAt(0)),{headers:{'Content-Type':n.endsWith('.png')?'image/png':n.endsWith('.webmanifest')?'application/manifest+json':'text/html;charset=utf-8'}})
 }
 if(req.method==='OPTIONS')return new Response(null,{headers})
 const b=env.BUCKET
 if(!b)return reply({error:'Lagring saknas'},503)
 if(req.method==='GET'&&new URL(req.url).searchParams.get('course')==='4')return reply({course:4,rows:await (await b.get('tour-4'))?.json()||[]})
 if(req.method==='GET')return reply(await (await b.get(new URL(req.url).searchParams.get('course')==='3'?'board':'tour-'+([1,2].includes(+new URL(req.url).searchParams.get('course'))?+new URL(req.url).searchParams.get('course'):0)))?.json()||[])
 let d=await req.json().catch(()=>null)
 if(!d||!/^[-a-z0-9]{32,40}$/.test(d.id)||typeof d.name!=='string'||!/^[- ._\p{L}\p{N}]{1,14}$/u.test(d.name)||!d.name.trim()||!Array.isArray(d.scores)||d.scores.length>18||!d.scores.every((x,i)=>Number.isInteger(x)&&x>=1&&x<1000)||!Number.isInteger(d.n)||d.n<0||d.n>999)return reply({error:'Kontrollera namn och resultat'},400)
 let course=[1,2,4].includes(d.course)?d.course:0;let {name,id,scores,n,code,action}=d, total=scores.reduce((x,y)=>x+y,0)
 if(action==='finish'&&scores.length===18){
 const lengths=course===4?[477,378,144,334,248,464,151,296,324,135,128,473,300,316,332,343,324,146]:[345,148,464,312,177,396,507,270,355,378,164,480,327,202,411,284,526,368]
 if(scores.some((n,i)=>n*265<lengths[i]*[.87,1,1.08,1,1][course]-1))return reply({error:'Ogiltig score'},400)
 let rows=await change(b,'tour-'+course,old=>[...(old||[]).filter(p=>p.name.toLowerCase()!==name.toLowerCase()||p.total<total),{name,total}].sort((a,b)=>a.total-b.total).filter((p,i,l)=>l.findIndex(q=>q.name.toLowerCase()===p.name.toLowerCase())===i).slice(0,100))
 return rows instanceof Response?rows:reply(rows)
 }
 if(!/^[A-Z0-9]{6}$/.test(code))return reply({error:'Ange rumskoden'},400)
 let key='room/'+code
 const valid=r=>r&&Date.now()-r.time<86400000
 if(action==='read'){let r=await (await b.get(key))?.json();return valid(r)&&r.players.some(p=>p.id===id)?reply(safe(r)):reply({error:'Rummet är stängt'},404)}
 const room=await change(b,key,r=>{
 if(action==='create'){if(valid(r)&&r.players[0].id!==id)return reply({error:'Koden är upptagen'},409);r={course,time:Date.now(),players:[]}}
 if(!valid(r))return reply({error:'Rummet finns inte'},404)
 let p=r.players.find(p=>p.id===id)
 if(action==='leave'){r.players=r.players.filter(p=>p.id!==id);if(!r.players.length)r.time=0;return r}
 if(!p){
 if(!['create','join'].includes(action))return reply({error:'Gå med igen'},403)
 if(r.players.length>=4)return reply({error:'Rummet är fullt'},409)
 if(r.players.some(p=>p.name.toLowerCase()===name.toLowerCase()))return reply({error:'Namnet är upptaget'},409)
 p={id,name,scores:[],n:0};r.players.push(p)
 }
 if(scores.length>p.scores.length||scores.length===p.scores.length&&n>=p.n)Object.assign(p,{scores,n})
 return r
 })
 return room instanceof Response?room:reply(safe(room))
}}
