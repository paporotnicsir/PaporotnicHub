local Runtime=require("./launcher_runtime")
local PNG="\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\001\000\000\000\001\008\006\000\000\000\031\021\196\137\000\000\000\013\073\068\065\084\120\156\099\048\058\033\249\031\000\004\086\002\019\182\110\093\070\000\000\000\000\073\069\078\068\174\066\096\130"
local count=0;local function test(name,fn)fn();count+=1;print('PASS '..name)end
local function fixture(options)
 options=options or {};local alive=true;local states={};local files={};local requests,writes=0,0;local timers={};local children={};local BASE='https://example.invalid/';local global={};local PREMIUM_ASSETS={};local LAYERED_FILES={fernLogo='fern-logo.png'}
 local getcustomasset=not options.noAPI and function()if options.badURI then return ''end;return 'local:fern'end or nil
 local function readfile(p)assert(files[p]);return files[p]end
 local function writefile(p,s)writes+=1;files[p]=options.corruptWrite and 'corrupt'or s end
 local function ensureDataFolder()end
 local function premiumImageId()return nil end
 local game={HttpGet=function()requests+=1;if options.hang then coroutine.yield()end;return options.badDownload and 'not png'or PNG end}
 local function connect(signal,fn)table.insert(signal,fn);return {}end
 local pending
 local task={delay=function(_,fn)table.insert(timers,fn)end,spawn=function(fn)pending=coroutine.create(fn);local ok,why=coroutine.resume(pending);assert(ok,why)end}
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
local function imageState(key,status,reason)imageStates[key]={status=status,reason=reason}end
local function resolveLayeredImage(key,valid)
 local function active()return alive and(not valid or valid())end
 local direct=premiumImageId(PREMIUM_ASSETS[key]);if direct then return direct end
 local fileName,spec=LAYERED_FILES[key],imageSpecs[key]
 if not fileName or not spec then return nil,'unknown image'end
 if type(customAssetFn)~='function'or type(readfile)~='function'then return nil,'local image API unavailable'end
 local path='PaporotnicHub/art_v040_'..fileName
 local ok,body=pcall(readfile,path)
 if not ok or not Runtime.png(body,spec)then
  if type(writefile)~='function'then return nil,'image cache unavailable'end
  local fetched,data=pcall(function()return game:HttpGet(BASE..'assets/'..fileName)end)
  if not fetched or not Runtime.png(data,spec)then return nil,'downloaded PNG failed validation'end
  if not active()then return nil,'cancelled'end
  ensureDataFolder()
  local written,result=pcall(writefile,path,data)
  if not written or result==false then return nil,'image write failed'end
  local readOK,readback=pcall(readfile,path)
  if not readOK or readback~=data then return nil,'image readback failed'end
 end
 if not active()then return nil,'cancelled'end
 local registered,uri=pcall(customAssetFn,path)
 if not registered or type(uri)~='string'or #uri==0 then return nil,'image registration failed'end
 return uri
end
local function assignLayer(image,key,uri)
 image.Image=uri
 if image.IsLoaded then imageState(key,'loaded')end
 task.delay(10,function()
  if alive and image.Parent and image.Image==uri and not image.IsLoaded then imageState(key,'texture_timeout','URI registered; texture not loaded')end
 end)
end
local function attachLayer(image,key)
 local function observe()
  if not alive or not image.Parent then return end
  if image.Image~=''and image.IsLoaded then imageState(key,'loaded')end
 end
 connect(image:GetPropertyChangedSignal('IsLoaded'),observe)

 local direct=premiumImageId(PREMIUM_ASSETS[key])
 if direct then imageState(key,'registered');assignLayer(image,key,direct);observe();return end
 if graphicCache[key]then assignLayer(image,key,graphicCache[key]);observe();return end
 if graphicCache[key]==false then return end
 graphicWaiters[key]=graphicWaiters[key]or {};table.insert(graphicWaiters[key],image)
 if graphicBusy[key]then return end
 local attempt={};graphicBusy[key]=attempt;imageState(key,'loading')
 task.delay(15,function()
  if alive and graphicBusy[key]==attempt then
   graphicBusy[key]=nil;graphicWaiters[key]=nil;graphicCache[key]=false
   imageState(key,'fallback','image request timed out after 15 seconds')
  end
 end)
 task.spawn(function()
  local asset,reason=resolveLayeredImage(key,function()return graphicBusy[key]==attempt end)
  if not alive or graphicBusy[key]~=attempt then return end
  graphicCache[key]=asset or false;imageState(key,asset and 'registered'or 'fallback',reason)
  for _,target in ipairs(graphicWaiters[key]or {})do
   if target.Parent and asset then assignLayer(target,key,asset) end
  end
  graphicWaiters[key]=nil;graphicBusy[key]=nil
 end)
end

 imageSpecs.fernLogo={bytes=#PNG,w=1,h=1}
 local function image()
  local sig={};local o={Parent=true,Image='',IsLoaded=false,GetPropertyChangedSignal=function()return sig end}
  table.insert(children,o);return o
 end
 return {attach=function(o)attachLayer(o,'fernLogo')end,resolve=function()return resolveLayeredImage('fernLogo')end,files=files,states=imageStates,image=image,counts=function()return requests,writes end,timeouts=function()for _,fn in ipairs(timers)do fn()end end,stop=function()alive=false end,resume=function()local ok,why=coroutine.resume(pending);assert(ok,why)end}
end
test('valid PNG accepted and wrong size, dimensions or truncation rejected',function()
 assert(Runtime.png(PNG,{bytes=#PNG,w=1,h=1}));assert(not Runtime.png(PNG,{bytes=#PNG,w=2,h=1}));assert(not Runtime.png(PNG:sub(1,-2),{bytes=#PNG-1,w=1,h=1}));assert(not Runtime.png(PNG..'x',{bytes=#PNG+1,w=1,h=1}));assert(not Runtime.png('garbage',{bytes=7,w=1,h=1}))
end)
test('bad cache replaced with validated PNG and exact readback',function()local x=fixture();x.files['PaporotnicHub/art_v040_fern-logo.png']='bad';assert(x.resolve()=='local:fern');local n,w=x.counts();assert(n==1 and w==1 and x.files['PaporotnicHub/art_v040_fern-logo.png']==PNG)end)
test('valid cache reused without downloading or writing',function()local x=fixture();x.files['PaporotnicHub/art_v040_fern-logo.png']=PNG;assert(x.resolve()=='local:fern');local n,w=x.counts();assert(n==0 and w==0)end)
test('bad downloads, readback failure and empty asset URI report fallback',function()
 for _,opt in ipairs({{badDownload=true},{corruptWrite=true},{badURI=true},{noAPI=true}})do local x=fixture(opt);local o=x.image();x.attach(o);assert(o.Image==''and x.states.fernLogo.status=='fallback'and type(x.states.fernLogo.reason)=='string')end
end)
test('registered but unloaded texture times out while loaded texture succeeds',function()
 local x=fixture();local o=x.image();x.attach(o);assert(x.states.fernLogo.status=='registered');x.timeouts();assert(x.states.fernLogo.status=='texture_timeout');local y=fixture();local p=y.image();p.IsLoaded=true;y.attach(p);y.timeouts();assert(y.states.fernLogo.status=='loaded')
end)
test('unload during a pending image download causes no write or GUI assignment',function()local x=fixture({hang=true});local o=x.image();x.attach(o);x.stop();x.resume();assert(o.Image=='');local _,w=x.counts();assert(w==0)end)
test('pending image request times out and its late response is ignored',function()local x=fixture({hang=true});local o=x.image();x.attach(o);x.timeouts();assert(x.states.fernLogo.status=='fallback');x.resume();assert(o.Image=='');local _,w=x.counts();assert(w==0)end)
test('scope clears and releases all connection references',function()local scope=Runtime.scope();local stopped=0;for i=1,100 do scope:add({Disconnect=function()stopped+=1 end})end;scope:clear();assert(stopped==100 and #scope.items==0);scope:clear();assert(stopped==100)end)
test('scaled window remains bounded where viewport can fit it',function()for _,scale in ipairs({.48,.7,1})do local x,y=Runtime.window(9999,-9999,1600,1000,scale);assert(x+666*scale<=1592 and y-377*scale>=8)end end)
print('PASS '..count..' asset/lifecycle checks')
