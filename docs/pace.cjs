const e=require(__dirname+'/../game'+'/data/economy.json')
for(let hz of [1,2,3]){
let time=0,b=0,tap=1,pass=0,rack=1
for(let [id,c,t,p] of [...e.equipment.slice(0,2),...e.staff.slice(0,1).map(([i,n,c,p])=>[i,c,0,p]),e.equipment[2],['lucia',1200,0,12],...e.equipment.slice(3),['cal',6000,0,30]]){
let rate=tap*rack*hz+pass
let dt=Math.max(0,Math.ceil((c-b)/rate));time+=dt;b+=dt*rate-c;tap+=t;pass+=p;if(id=='rack')rack=1.2
console.log(hz,id,time)
if(id=='packer'){dt=Math.ceil(200/hz);time+=dt;b+=dt*(tap*rack*hz+pass)+1500;console.log('contract',time)}
}}
