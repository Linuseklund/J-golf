module.exports=async(req,res)=>{
 res.setHeader('Cache-Control','no-store')
 if(!['GET','POST'].includes(req.method))return res.status(405).end()
 const upstream=await fetch('https://j-golf-nordic18.eklund-linus.chatgpt.site/api/play?course='+Number(req.query.course||0),{method:req.method,headers:{'Content-Type':'application/json'},body:req.method==='POST'?JSON.stringify(req.body):undefined})
 res.status(upstream.status).json(await upstream.json())
}
