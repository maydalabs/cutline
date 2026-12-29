const $ = id => document.getElementById(id)
const feature=$('feature'), ad=$('ad'), videoURLs=new Map(), chunks=new Map()
const subTrack=document.createElement('track')
Object.assign(subTrack,{kind:'captions',label:'English',srclang:'en',src:URL.createObjectURL(new Blob([subtitles],{type:'text/vtt'}))})
feature.append(subTrack)
$('watch').onclick=()=>{
  $('watch').hidden=true
  feature.controls=true
  feature.play().catch(()=>{})
}
feature.addEventListener('play',()=>ad.pause())
feature.addEventListener('ended',()=>{feature.controls=false; feature.load(); $('watch').hidden=false})
const lineB='Cold. Crisp. Citrus.'
const names=['Opening','Citrus','Voice','Chill','Offer']
const cardTimes=[1,4.2,6,10.3,13.5]
const onlyLine=k=>k==='29b'
const code=edit=>String(edit.price)+(edit.line===lineB?'b':'')
const pad=x=>String(Math.floor(x)).padStart(2,'0')
const clock=t=>'00:'+pad(t)
const setIcon=(id,ref,label)=>{
  $(id).querySelector('use').setAttribute('href','#'+ref)
  $(id).setAttribute('aria-label',label)
}
function getChunk(k){
  if(!chunks.has(k)){
    const str=atob(library.bank[k]), raw=new Uint8Array(str.length)
    for(let i=0;i<raw.length;i++) raw[i]=str.charCodeAt(i)
    chunks.set(k,raw)
  }
  return chunks.get(k)
}
function movie(key){
  if(!videoURLs.has(key)){
    const bits=library.recipes[key].map(getChunk)
    videoURLs.set(key,URL.createObjectURL(new Blob(bits,{type:'video/mp4'})))
  }
  return videoURLs.get(key)
}
function compare(key){
  return names.map((name,i)=>{
    const a=library.recipes['29'][i+1], b=library.recipes[key][i+1]
    const x=getChunk(a), y=getChunk(b)
    return {scene:i+1, name, identical:x.length===y.length && x.every((n,j)=>n===y[j]),
      original:library.sha256[a], edit:library.sha256[b], bytes:y.length}
  })
}
let queue, current='', target, quote, check, delivery, elapsed=0, frameToShow=13.5
let switching=false, wantPlay=false
const isPlaying=()=>switching?wantPlay:!ad.paused
const buttons=names.map((name,i)=>{
  const b=document.createElement('button')
  b.className='scene'
  b.innerHTML='<img alt=""><span>'+pad(i+1)+'</span><small></small>'
  b.onclick=()=>{seek(cardTimes[i]); if(i===2) playAd()}
  $('strip').append(b)
  return b
})
function sceneAt(t){
  const n=Math.min(4,Math.floor(t/3))
  buttons.forEach((b,i)=>b.setAttribute('aria-current',String(i===n)))
  $('time').textContent=clock(t)
  $('scrub').value=t
  $('scrub').setAttribute('aria-valuetext',clock(t)+' of 00:15, '+names[n])
}
function seek(t){
  frameToShow=t
  if(!switching) ad.currentTime=t
  $('toggleAd').classList.add('inspecting')
  sceneAt(t)
}
function playAd(){
  feature.pause()
  if(ad.ended || (!switching && ad.currentTime>=14.99)) seek(0)
  wantPlay=true
  ad.play().catch(err=>{if(err.name!=='AbortError') wantPlay=false})
}
function toggleAd(){
  if(isPlaying()){wantPlay=false;ad.pause()}else playAd()
}
ad.onloadedmetadata=()=>{
  switching=false
  ad.currentTime=frameToShow
  sceneAt(frameToShow)
}
ad.ontimeupdate=()=>{if(!switching) sceneAt(ad.currentTime)}
function syncButtons(){
  const playing=!ad.paused && !ad.ended
  const label=playing?'Pause ad':'Play ad'
  $('toggleAd').classList.toggle('playing',playing)
  setIcon('go',playing?'pause':'play',label)
  $('toggleAd').setAttribute('aria-label',label)
}
ad.onplay=()=>{feature.pause();syncButtons()}
ad.onpause=ad.oncanplay=ad.onemptied=syncButtons
ad.onended=()=>{$('toggleAd').classList.remove('inspecting')}
ad.onerror=()=>{$('hint').textContent='Playback unavailable. Open in a browser with H.264 and AAC support.'}
$('fromStart').onclick=()=>{seek(0);playAd()}
$('go').onclick=$('toggleAd').onclick=toggleAd
$('volume').onclick=()=>{ad.muted=!ad.muted}
ad.onvolumechange=()=>setIcon('volume',ad.muted?'mute':'sound',ad.muted?'Unmute':'Mute')
$('scrub').oninput=e=>seek(+e.target.value)
if(!ad.requestFullscreen && !ad.webkitEnterFullscreen) $('expand').hidden=true
$('expand').onclick=async()=>{
  if(ad.requestFullscreen){
    ad.controls=true
    try{await ad.requestFullscreen()}catch{ad.controls=false}
  }else ad.webkitEnterFullscreen()
}
document.addEventListener('fullscreenchange',()=>{ad.controls=document.fullscreenElement===ad})
function show(key,t,play){
  const changed=key!==current
  const editing=key!=='29'
  if(t===undefined) t=switching?frameToShow:Math.min(ad.currentTime,14.9583)
  if(play===undefined) play=isPlaying()
  if(changed){
    current=key
    ad.pause()
    switching=true
    frameToShow=t
    wantPlay=play
    ad.src=movie(key)
    syncButtons()
    if(play) playAd()
  }else{
    if(!play) {wantPlay=false;ad.pause()}
    seek(t)
    if(play)playAd()
  }
  $('v1').setAttribute('aria-pressed',String(!editing))
  $('v2').setAttribute('aria-pressed',String(editing))
  $('viewNote').textContent=(editing?'V2':'V1')+' / $'+key.slice(0,2)
  buttons.forEach((b,i)=>{
    const tag=library.recipes[key][i+1].replace(/b$/,'')
    b.querySelector('img').src=thumbs[tag]
    const dirty=quote.scenes.includes(i+1)
    const label=dirty?(editing?'Updated':'Rebuild'):'Keep'
    b.querySelector('small').textContent=label
    b.classList.toggle('dirty',dirty)
    b.classList.toggle('ready',editing&&dirty)
    b.setAttribute('aria-label',nameOf(i)+' · '+label)
    b.title=nameOf(i)
  })
  sceneAt(t)
}
const nameOf=i=>pad(i+1)+' '+names[i]+(i===2?' — replay voiceover':' — jump to shot')
$('v1').onclick=()=>{show('29');$('toggleAd').classList.add('inspecting')}
$('v2').onclick=()=>{if(queue.status==='ready')show(target);$('toggleAd').classList.add('inspecting')}
function updateTech(){
  const kept=check.filter(x=>x.identical)
  $('byteTitle').textContent=kept.length+' of 5 scenes match exactly.'
  $('byteText').textContent=target==='29'?'Both columns show the original cut. Select an edit to compare.':
    (onlyLine(target)?'Only scene 3 changes. The price card stays intact.':'Scenes 3 and 5 change. The other three reuse the original video samples.')
  const titles=['Scene','Original','Proposed','Result'].map(x=>'<span class="micro">'+x+'</span>').join('')
  $('comparison').innerHTML=titles+check.map(x=>'<span>'+x.name+'</span><span class="hash">'+x.original.slice(0,10)+'</span><span class="hash">'+x.edit.slice(0,10)+'</span><span class="badge '+(x.identical?'':'diff')+'">'+(x.identical?'Same':'New')+'</span>').join('')
  const parts=[['Source footage','clip'],['Voiceover','voice'],['Timed captions','captions'],['Price graphic','price'],['Scene composites','mix'],['Final export','export']]
  const credits=(list,prefix)=>list.filter(j=>j.id.startsWith(prefix)).reduce((sum,j)=>sum+j.cost,0)
  $('total').textContent=quote.cost+' of '+quote.fullCost+' simulated credits'
  $('rows').innerHTML='<span class="micro">Work</span><span class="micro num">Full</span><span class="micro num">Edit</span>'+parts.map(([title,id])=>'<span>'+title+'</span><span class="num">'+credits(catalog,id)+'</span><span class="num edited">'+credits(quote.jobs,id)+'</span>').join('')
  $('model').textContent='Model time: '+quote.seconds+'s for this edit vs '+quote.fullSeconds+'s for a full build. Independent jobs run in parallel. One successful pass, with no queue or transfer delays.'
}
let lastReport=null
function setPlan(){
  queue=new Queue()
  queue.edit({price:$('price').checked?24:29,line:$('line').checked?lineB:base.line})
  target=code(queue.target)
  quote=queue.plan
  check=compare(target)
  delivery=[]
  lastReport=null
  elapsed=0
  $('v2').disabled=true
  $('line').disabled=$('price').disabled=false
  $('late').disabled=true
  $('race').parentElement.parentElement.classList.remove('success')
  $('race').textContent='Finish an edit above, then send the original export back to the queue.'
  $('jump').hidden=true
  $('download').hidden=true
  $('download').removeAttribute('href')
  $('run').hidden=false
  $('run').disabled=!quote.cost
  $('run').querySelector('span').textContent=quote.cost?'Render changes':'No changes selected'
  $('amount').textContent=quote.cost
  $('saving').textContent=quote.cost?(100-quote.cost)+'% fewer credits':'Nothing to rebuild'
  $('meter').style.width=quote.cost+'%'
  $('msg').textContent=quote.cost?(quote.scenes.length===2?'2 scenes change':'1 scene changes')+' · All 5 source clips stay':'Choose a price or tagline change.'
  $('hint').textContent='Select a scene to jump to it. Tap 03 to hear the line.'
  show('29',onlyLine(target)?6.63:13.5,false)
  $('toggleAd').classList.add('inspecting')
  updateTech()
}
$('price').onchange=$('line').onchange=setPlan
$('reset').onclick=()=>{$('price').checked=true;$('line').checked=false;setPlan()}
const actions={price5:'Updating the price graphic',mix5:'Composing scene 5',voice3:'Replacing the voiceover',captions3:'Timing the captions',mix3:'Composing scene 3',export:'Assembling the MP4'}
function run(){
  if(!quote.cost || elapsed) return
  $('run').disabled=$('price').disabled=$('line').disabled=true
  const active=queue
  function advance(){
    if(queue!==active)return
    for(const token of queue.ready()){
      const job=quote.jobs.find(j=>j.id===token.id)
      if(job.end>elapsed) continue
      delivery.push({...token,seconds:elapsed,result:queue.complete(token)})
    }
    if(queue.status==='ready'){
      if(code(queue.live)!==target) throw Error('Wrong revision')
      $('line').disabled=$('price').disabled=false
      $('jump').hidden=false
      $('v2').disabled=false
      $('run').hidden=true
      $('download').href=movie(target)
      $('download').download='KITE-'+target+'.mp4'
      $('download').hidden=false
      $('late').disabled=false
      $('msg').textContent='V2 ready · 15 seconds · H.264 + AAC'
      $('race').textContent='Version 2 is current. Try delivering the earlier export now.'
      $('hint').textContent='Switch Original and Edited at the same frame. Tap 03 for voice, 05 for price.'
      show(target,onlyLine(target)?6.63:13.5,false)
      $('toggleAd').classList.add('inspecting')
      $('download').focus({preventScroll:true})
      if(matchMedia('(max-width:840px)').matches) $('lab').scrollIntoView({block:'start'})
      return
    }
    const next=quote.jobs.filter(j=>j.end>elapsed).sort((a,b)=>a.end-b.end)[0]
    $('run').querySelector('span').textContent=actions[next.id]+'…'
    $('msg').textContent='Queue simulation · 4× speed · '+elapsed+' / '+quote.seconds+'s'
    elapsed++
    setTimeout(advance,250)
  }
  advance()
}
$('run').onclick=run
$('late').onclick=()=>{
  const old={id:'export',rev:1,attempt:1}
  const result=queue.complete(old)
  lastReport={...old,result,currentRevision:queue.rev,live:queue.live}
  const ok=result==='stale'&&code(queue.live)===target
  $('race').textContent=ok?'Blocked. Revision 1 is stale. Revision 2 still says “'+queue.live.line+'” and shows $'+queue.live.price+'.':'Unexpected delivery. Reset and try again.'
  $('race').parentElement.parentElement.classList.toggle('success',ok)
  $('late').disabled=true
}
$('receipt').onclick=()=>{
  const receipt={demo:'Cutline / KITE',note:'Simulated jobs and credits. Encoded scene bytes compared locally. SHA-256 digests computed when packaging the assets.',original:base,proposed:queue.target,current:queue.live,stage:queue.status==='running'&&!elapsed?'preview':queue.status,scenes:check,fullBuild:catalog,edit:quote,jobResults:delivery,lateDelivery:lastReport}
  const a=document.createElement('a')
  a.href=URL.createObjectURL(new Blob([JSON.stringify(receipt,null,2)],{type:'application/json'}))
  a.download='KITE-'+target+'-comparison.json'
  a.click()
  setTimeout(()=>URL.revokeObjectURL(a.href),10000)
}
setPlan()
