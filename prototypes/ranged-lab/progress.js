// Keep progress outside the shared HTML. Only generated filenames and status codes persist.
var tracker = (() => {
 const storageKey='vd.hero.progress.1'
 const states=['Chưa làm','Đã chép','Cần sửa','Đã xong']
 const symbols=['','•','↺','✓']
 const entries=new Map()
 let hide=false
 function decode(raw){
  const data=JSON.parse(raw)
  if(data?.version!==1||!Array.isArray(data.items)||data.items.length>80000||
    !data.items.every(x=>Array.isArray(x)&&x.length===2&&typeof x[0]==='string'&&
     /^(hero|combat)\/[\w.-]{1,180}$/.test(x[0])&&[1,2,3].includes(x[1])))throw Error('Invalid progress')
  return data
 }
 function encode(){return JSON.stringify({version:1,hidden:hide,items:[...entries]})}
 function persist(){
  try{localStorage.setItem(storageKey,encode());$('storeInfo').textContent='Đã lưu trên trình duyệt này.'}
  catch{$('storeInfo').textContent='Chỉ lưu tạm. Hãy tải tiến độ trước khi đóng trang.'}
 }
 try{
  const raw=localStorage.getItem(storageKey)
  if(raw){const data=decode(raw);hide=data.hidden===true;for(const [k,v] of data.items)entries.set(k,v)}
  $('storeInfo').textContent='Lưu trên trình duyệt này.'
 }catch{$('storeInfo').textContent='Không đọc được bộ nhớ. Hãy tải tiến độ trước khi đóng.'}
 function group(){
  if(!$('combat').hidden){
   const count=current(0).count
   return {index:cn,ids:Array.from({length:count},(_,n)=>'combat/'+current(n).tag)}
  }
  const d=$('dir').value,j=$('job').value,x=+$('extra').value
  const frames=!$('frames').hidden
  const count=frames?16:j==='idle'?(d==='back'?2:choices.idle.length):1
  return {index:frames?i-1:j==='idle'?x:0,ids:Array.from({length:count},(_,n)=>'hero/'+prompt(d,j,frames?n+1:i,j==='idle'?n:x).title)}
 }
 function active(){const g=group();return g.ids[g.index]}
 function show(){
  const anchor=$($('combat').hidden?'copy':'copyC')
  if(anchor.previousElementSibling!==$('tracker'))anchor.before($('tracker'))
  const {ids,index}=group(),key=ids[index],s=entries.get(key)||0
  const done=ids.filter(k=>entries.get(k)===3).length
  $('mark').value=String(s)
  $('trackName').textContent=key.split('/')[1]+'.png'
  $('trackCount').textContent=done+' / '+ids.length+' xong trong nhóm · '+[...entries.values()].filter(v=>v===3).length+' xong toàn bộ'
  $('trackBar').max=ids.length;$('trackBar').value=done
  $('pending').disabled=ids.length===done||ids.length===1
  $('trackDone').textContent=s===3?'Bỏ đánh dấu':'✓ Đã xong'
  $('hideText').textContent=hide?'Hiện prompt':'Ẩn prompt'
  for(const id of ['out','combatText','batch','save'])$(id).hidden=hide
  $('privacy').hidden=!hide
  if(!$('combat').hidden||!$('frames').hidden){
   const target=$('combat').hidden?'strip':'steps'
   $(target).innerHTML=ids.map((k,n)=>{
    const v=entries.get(k)||0
    return '<button title="'+states[v]+'" data-n="'+n+'" class="s'+v+(n===index?' on':'')+'">'+symbols[v]+'F'+pad(n+1)+'</button>'
   }).join('')
  }
 }
 function set(k,v){if(v)entries.set(k,v);else entries.delete(k);persist();show()}
 function jump(){
  const {ids,index}=group()
  for(let offset=1;offset<=ids.length;offset++){
   const n=(index+offset)%ids.length
   if(entries.get(ids[n])===3)continue
   if(!$('combat').hidden){cn=n;fill()}
   else{if($('frames').hidden)$('extra').value=String(n);else i=n+1;render()}
   break
  }
 }
 $('strip').onclick=e=>{if(e.target.dataset.n!=null){i=Number(e.target.dataset.n)+1;render()}}
 $('mark').onchange=()=>set(active(),Number($('mark').value))
 $('trackDone').onclick=()=>set(active(),entries.get(active())===3?0:3)
 $('pending').onclick=jump
 $('hideText').onclick=()=>{hide=!hide;persist();show()}
 for(const [button,box,feedback] of [['copy','out','msg'],['copyC','combatText','feedback']]){
  $(button).onclick=async()=>{
   const k=active(),text=$(box).value
   try{
    await navigator.clipboard.writeText(text)
    if(!entries.has(k))set(k,1)
    if(active()===k)$(feedback).textContent=' Đã chép'
   }catch{
    if(active()!==k)return
    if(!hide)$(box).select()
    $(feedback).textContent=hide?' Hãy hiện prompt để chép thủ công.':' Nhấn Ctrl+C'
   }
  }
 }
 $('backup').onclick=()=>{
  const a=document.createElement('a')
  a.href=URL.createObjectURL(new Blob([encode()],{type:'application/json'}))
  a.download='Hero-Lab-progress.json';a.click();setTimeout(()=>URL.revokeObjectURL(a.href),2000)
 }
 $('restore').onclick=()=>$('progressFile').click()
 $('progressFile').onchange=async e=>{
  const f=e.target.files[0];e.target.value=''
  if(!f)return
  try{
   if(f.size>8000000)throw Error()
   const data=decode(await f.text())
   let count=0
   for(const [k,v] of data.items)if(!entries.has(k)){entries.set(k,v);count++}
   persist();show();$('storeInfo').textContent+=' Đã thêm '+count+' mục, giữ nguyên dấu hiện có.'
  }catch{$('storeInfo').textContent='Tệp không hợp lệ. Tiến độ vẫn giữ nguyên.'}
 }
 show()
 return {show,active,decode,encode}
})()
