const fs=require('fs')
function tracks(path){
 const fd=fs.openSync(path,'r')
 function read(p,n){const b=Buffer.alloc(n);if(fs.readSync(fd,b,0,n,p)!==n)throw Error(path);return b}
 function boxes([p,end],name){
 let a=[]
 while(p+8<=end){let b=read(p,8),n=b.readUInt32BE(),h=8
 if(n===1){h=16;n=Number(read(p+8,8).readBigUInt64BE())}
 if(!n)n=end-p
 if(n<h||p+n>end)throw Error('MP4 incompleto')
 if(b.toString('ascii',4)===name)a.push([p+h,p+n])
 p+=n}
 return a}
 const one=(p,t)=>boxes(p,t)[0],u=p=>read(p,4).readUInt32BE()
 const r={}
 for(let t of boxes(one([0,fs.fstatSync(fd).size],'moov'),'trak')){
 let m=one(t,'mdia'),type=read(one(m,'hdlr')[0]+8,4).toString()
 if(!['vide','soun'].includes(type))continue
 let k=one(t,'tkhd')[1],d=one(m,'mdhd')[0],v=read(d,1)[0],p=d+(v?20:12)
 let sec=(v?Number(read(p+4,8).readBigUInt64BE()):u(p+4))/u(p)
 let frames=u(one(one(one(m,'minf'),'stbl'),'stsz')[0]+8)
 if(r[type])throw Error('Varias pistas de '+type)
 const codec=read(one(one(one(m,'minf'),'stbl'),'stsd')[0]+12,4).toString()
 r[type]={sec,frames,codec,w:u(k-8)/65536,h:u(k-4)/65536};if(!u(k-44)&&u(k-40))[r[type].w,r[type].h]=[r[type].h,r[type].w]
 }
 fs.closeSync(fd);return r
}
let [src,dest,w,h]=process.argv.slice(2),a=tracks(src);if(!dest){
 const {w:x,h:y,frames,sec}=a.vide
 if(!frames||!Number.isFinite(sec)||sec<=0||Math.min(x,y)<2)throw Error('Video no compatible')
 const scale=Math.min(1,1920/Math.max(x,y),1080/Math.min(x,y))
 const even=n=>Math.max(2,Math.round(n*scale/2)*2)
 console.log(JSON.stringify({w:even(x),h:even(y),copy:scale===1,audio:a.soun?.codec||'none'}))
 process.exit(0)
}
const b=tracks(dest)
console.log(a,b)
if(b.vide.w!=w||b.vide.h!=h||a.vide.frames!==b.vide.frames||Math.abs(a.vide.sec-b.vide.sec)>.1||!!a.soun!==!!b.soun||a.soun&&Math.abs(a.soun.sec-b.soun.sec)>.15)process.exit(1)

