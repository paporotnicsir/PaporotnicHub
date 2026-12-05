local Runtime=require("./launcher_runtime")
local PNG="\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\001\000\000\000\001\008\006\000\000\000\031\021\196\137\000\000\000\013\073\068\065\084\120\156\099\144\051\178\249\015\000\002\138\001\140\251\041\030\219\000\000\000\000\073\069\078\068\174\066\096\130"
local count=0;local function test(name,fn)fn();count+=1;print('PASS '..name)end
local function setup(options)
 options=options or {};local alive=true;local global={};local now=0;local timers={};local tasks={};local files={};local requests,writes=0,0;local BASE='https://example.invalid/';local LAYERED_FILES={fernLogo='fern-logo.png',heroBanner='hero.png'};local PREMIUM_ASSETS={}
 local EmbeddedLogo={decode=function()return PNG end,decodeBase64=function(encoded)assert(encoded=='fixture');return PNG end}
 local getcustomasset=not options.noAPI and function(path)assert(files[path]);return 'local:'..path end or nil
 local function readfile(path)assert(files[path]);return files[path]end
 local function writefile(path,data)writes+=1;files[path]=data end
 local function premiumImageId()return nil end
 local function ensureDataFolder()end
 local game={HttpGet=function(_,url)if url:sub(-4)=='.b64' then if options.ascii then requests+=1;return 'fixture' end;return 'unavailable' end;requests+=1;if options.hang then coroutine.yield()end;if options.nativeFail then return 'bad'end;if options.failOnce and requests==1 then return 'bad'end;return PNG end}
 local request=options.requester and function()return {StatusCode=200,Body=PNG}end or nil
 local task={delay=function(dt,fn)table.insert(timers,{at=now+dt,fn=fn})end,spawn=function(fn)local co=coroutine.create(fn);table.insert(tasks,co);local ok,why=coroutine.resume(co);assert(ok,why)end}
 local function connect(signal,fn)table.insert(signal,fn)end
local imageSpecs={
 heroBanner={bytes=260364,w=1000,h=342},infiniteYield={bytes=55205,w=500,h=500},
 infiniteYieldCard={bytes=85432,w=988,h=494},fernLogo={bytes=55934,w=256,h=256},
 fernCorners={bytes=1267638,w=1332,h=750},wallpaper={bytes=934935,w=1332,h=750}
}
local imageStates={}
local graphicCache,graphicWaiters,graphicBusy={},{},{}
local customAssetFn=(type(getcustomasset)=='function'and getcustomasset)
 or(type(getsynasset)=='function'and getsynasset)
 or(type(global.getcustomasset)=='function'and global.getcustomasset)
 or(type(global.getsynasset)=='function'and global.getsynasset)
local imageRead=(type(readfile)=='function'and readfile)or global.readfile
local imageWrite=(type(writefile)=='function'and writefile)or global.writefile
local function imageState(key,status,reason)imageStates[key]={status=status,reason=reason}end
local function imageURI(path)
 local ok,uri=pcall(customAssetFn,path)
 return ok and type(uri)=='string'and #uri>0 and uri or nil
end
local function resolveLayeredImage(key,valid)
 local function active()return alive and(not valid or valid())end
 local direct=premiumImageId(PREMIUM_ASSETS[key]);if direct then return direct end
 local fileName=LAYERED_FILES[key]
 if not fileName then return nil,'unknown image'end
 if type(customAssetFn)~='function'then return nil,'local image API unavailable'end
 -- Preserve the v0.2.39 executor bridge: a registered local PNG does not
 -- require readfile to return exactly the same bytes as the downloaded file.
 local existsFn=(type(isfile)=='function'and isfile)or global.isfile
 for _,prefix in ipairs({'art_v033_'})do
  local path='PaporotnicHub/'..prefix..fileName;local existing=false
  if type(existsFn)=='function'then local ok,value=pcall(existsFn,path);existing=ok and value==true
  elseif type(imageRead)=='function'then local ok,value=pcall(imageRead,path);existing=ok and type(value)=='string'and #value>8 end
  if existing then local uri=imageURI(path);if uri then return uri end end
 end
 if type(imageWrite)~='function'then return nil,'image write API unavailable'end
 local body
 if key=='fernLogo'then body=EmbeddedLogo.decode()
 else
  -- ASCII transport avoids executor corruption or rejection of binary HTTP bodies.
  local textOK,encoded=pcall(function()return game:HttpGet(BASE..'assets/'..fileName..'.b64')end)
  if textOK and type(encoded)=='string'and #encoded<=3000000 then
   local decoded,data=pcall(EmbeddedLogo.decodeBase64,encoded,imageSpecs[key].bytes)
   if decoded then body=data end
  end
  local ok,value=false,nil
  if not body then ok,value=pcall(function()return game:HttpGet(BASE..'assets/'..fileName)end)end
  if ok and type(value)=='string'and #value>64 and #value<3000000 and value:sub(1,8)=='\137PNG\r\n\26\n' then body=value end
  if not body then
   local requester=(syn and syn.request)or http_request or request
   if type(requester)=='function'then
    local fetched,response=pcall(requester,{Url=BASE..'assets/'..fileName,Method='GET',Timeout=12})
    if fetched and type(response)=='table'and tonumber(response.StatusCode or response.Status)==200 then
     local data=response.Body
     if type(data)=='string'and #data>64 and #data<3000000 and data:sub(1,8)=='\137PNG\r\n\26\n' then body=data end
    end
   end
  end
 end
 if not body then return nil,'image download unavailable'end
 if not active()then return nil,'cancelled'end
 ensureDataFolder();local path='PaporotnicHub/art_v033_'..fileName
 local written,result=pcall(imageWrite,path,body)
 if not written or result==false then return nil,'image write failed'end
 if not active()then return nil,'cancelled'end
 local uri=imageURI(path);if uri then return uri end
 return nil,'image registration failed'
end

local function assignLayer(image,key,uri)
 image.Image=uri
 if image.IsLoaded then imageState(key,'loaded')end
 task.delay(10,function()
  if alive and image.Parent and image.Image==uri and not image.IsLoaded then imageState(key,'texture_pending','URI assigned; executor may not report IsLoaded')end
 end)
end
local function beginLayerLoad(key)
 if graphicBusy[key]or graphicCache[key]then return end
 local cycle={tries=0,pending=0};graphicBusy[key]=cycle
 local function valid()return alive and graphicBusy[key]==cycle and not graphicCache[key]end
 local attempt
 attempt=function()
  if not valid()then return end
  cycle.tries+=1;cycle.pending+=1;local number=cycle.tries;imageState(key,'loading','attempt '..number)
  task.delay(15,function()
   if not valid()then return end
   if cycle.tries==number then
    if number<3 then attempt()
    else imageState(key,'waiting','slow image response; late success is still accepted')end
   end
  end)
  task.spawn(function()
   local good,asset,reason=pcall(resolveLayeredImage,key,valid)
   cycle.pending-=1
   if not valid()then return end
   if not good then asset=nil;reason='image API raised an error'end
   if asset then
    graphicCache[key]=asset;imageState(key,'registered')
    for _,target in ipairs(graphicWaiters[key]or {})do if target.Parent then assignLayer(target,key,asset)end end
    graphicWaiters[key]=nil;graphicBusy[key]=nil
   else
    imageState(key,'unavailable',reason)
    if reason=='local image API unavailable'or reason=='image write API unavailable'then graphicBusy[key]=nil;graphicWaiters[key]=nil
    elseif cycle.pending==0 then
     if cycle.tries<3 then task.delay(2,function()if valid()and cycle.pending==0 then attempt()end end)
     else graphicBusy[key]=nil;graphicWaiters[key]=nil end
    end
   end
  end)
 end
 attempt()
end
local function attachLayer(image,key)
 connect(image:GetPropertyChangedSignal('IsLoaded'),function()
  if alive and image.Parent and image.Image~=''and image.IsLoaded then imageState(key,'loaded')end
 end)
 local direct=premiumImageId(PREMIUM_ASSETS[key])
 if direct then imageState(key,'registered');assignLayer(image,key,direct);return end
 if graphicCache[key]then assignLayer(image,key,graphicCache[key]);return end
 local waiting={}
 for _,target in ipairs(graphicWaiters[key]or {})do if target.Parent then table.insert(waiting,target)end end
 table.insert(waiting,image);graphicWaiters[key]=waiting
 beginLayerLoad(key)
end

 imageSpecs.fernLogo={bytes=#PNG,w=1,h=1};imageSpecs.heroBanner={bytes=#PNG,w=1,h=1}
 local function image()local events={};return {Parent=true,Image='',IsLoaded=false,GetPropertyChangedSignal=function()return events end}end
 local function advance(dt)
  now+=dt;local n=0;local again=true
  while again do again=false;for i=#timers,1,-1 do if timers[i].at<=now then local f=table.remove(timers,i);f.fn();again=true;n+=1;assert(n<1000)end end end
 end
 return {files=files,image=image,attach=function(o,key)attachLayer(o,key or 'heroBanner')end,resolve=function(key)return resolveLayeredImage(key or 'heroBanner')end,states=imageStates,advance=advance,resume=function(i)local ok,why=coroutine.resume(tasks[i or 1]);assert(ok,why)end,counts=function()return requests,writes end,stop=function()alive=false end}
end
test('new isolated artwork cache is reused with zero network requests',function()local x=setup();x.files['PaporotnicHub/art_v033_hero.png']=PNG;local o=x.image();x.attach(o);assert(o.Image=='local:PaporotnicHub/art_v033_hero.png');local n,w=x.counts();assert(n==0 and w==0)end)
test('embedded original logo needs no network download',function()local x=setup();local o=x.image();x.attach(o,'fernLogo');assert(o.Image=='local:PaporotnicHub/art_v033_fern-logo.png');local n,w=x.counts();assert(n==0 and w==1)end)
test('slow valid image is accepted after the old 15-second cutoff',function()local x=setup({hang=true});local o=x.image();x.attach(o);x.advance(16);assert(o.Image=='');x.resume(1);assert(o.Image=='local:PaporotnicHub/art_v033_hero.png')end)
test('transient failed download retries instead of being cached as false',function()local x=setup({failOnce=true});local o=x.image();x.attach(o);assert(o.Image=='');x.advance(2);assert(o.Image~='');local n=x.counts();assert(n==2)end)
test('a recreated Home page receives an in-flight image without another load',function()local x=setup({hang=true});local old=x.image();x.attach(old);old.Parent=nil;local current=x.image();x.attach(current);x.resume(1);assert(old.Image==''and current.Image~='')end)
test('unload during pending image load prevents later writes and assignment',function()local x=setup({hang=true});local o=x.image();x.attach(o);x.stop();x.resume(1);assert(o.Image=='');local _,w=x.counts();assert(w==0)end)
test('missing local image API is reported without invented logo',function()local x=setup({noAPI=true});local o=x.image();x.attach(o,'fernLogo');assert(o.Image==''and x.states.fernLogo.status=='unavailable')end)
test('new cache also works and texture IsLoaded uncertainty does not erase actual image',function()local x=setup();x.files['PaporotnicHub/art_v033_hero.png']=PNG;local o=x.image();x.attach(o);x.advance(11);assert(o.Image~=''and x.states.heroBanner.status=='texture_pending')end)
test('HTTP request fallback loads PNG when native HttpGet fails',function()local x=setup({requester=true,nativeFail=true});local o=x.image();x.attach(o);assert(o.Image~='');local n=x.counts();assert(n==1)end)
test('ASCII PNG transport loads when binary HTTP is unavailable',function()local x=setup({ascii=true,nativeFail=true});local o=x.image();x.attach(o);assert(o.Image=='local:PaporotnicHub/art_v033_hero.png');assert(x.files['PaporotnicHub/art_v033_hero.png']==PNG);local n,w=x.counts();assert(n==1 and w==1)end)
test('old unverified cache cannot shadow restored original artwork',function()local x=setup({ascii=true});x.files['PaporotnicHub/art_v027_hero.png']='corrupt';x.files['PaporotnicHub/art_v040_hero.png']='corrupt';local o=x.image();x.attach(o);assert(o.Image=='local:PaporotnicHub/art_v033_hero.png');assert(x.files['PaporotnicHub/art_v027_hero.png']=='corrupt');assert(x.files['PaporotnicHub/art_v033_hero.png']==PNG)end)
print('PASS '..count..' artwork checks')
