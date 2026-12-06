local setup=(function()
local function setup(source,options)
 options=options or {};local now=0;local timers={};local pending={};local objects={};local files={};local env={};local signals={}
 local function signal()
  local s={list={}};table.insert(signals,s)
  function s:Connect(fn)local c={Connected=true,fn=fn};function c:Disconnect()self.Connected=false end;table.insert(self.list,c);return c end
  function s:Fire(...)for _,c in ipairs(table.clone(self.list))do if c.Connected then c.fn(...)end end end
  function s:Wait()return end
  return s
 end
 local function enumNode(name)
  return setmetatable({Name=name},{__index=function(t,k)local v=enumNode(k);rawset(t,k,v);return v end})
 end
 local Enum=enumNode('Enum')
 local vmt={};vmt.__index=vmt
 local function vec(x,y,z)return setmetatable({X=x,Y=y,Z=z or 0},vmt)end
 vmt.__sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
 local cmt={};cmt.__index=cmt
 local function color(r,g,b)return setmetatable({R=r,G=g,B=b,_type='Color3'},cmt)end
 function cmt:Lerp(b,t)return color(self.R+(b.R-self.R)*t,self.G+(b.G-self.G)*t,self.B+(b.B-self.B)*t)end
 cmt.__eq=function(a,b)return a.R==b.R and a.G==b.G and a.B==b.B end
 local Color3={new=color,fromRGB=function(r,g,b)return color(r/255,g/255,b/255)end}
 local function udim(s,o)return {Scale=s,Offset=o}end
 local function udim2(xs,xo,ys,yo)return {X=udim(xs,xo),Y=udim(ys,yo)}end
 local UDim2={new=udim2,fromOffset=function(x,y)return udim2(0,x,0,y)end,fromScale=function(x,y)return udim2(x,0,y,0)end}
 local object
 object=function(class)
  local props={ClassName=class,Name=class,Visible=true,Enabled=true,IsLoaded=false,Image='',Position=udim2(0,0,0,0),Size=udim2(0,100,0,100),CanvasPosition=vec(0,0),AbsoluteSize=vec(1332,754)}
  local children={};local events={};local changes={};local methods={}
  local o
  function methods:GetChildren()return table.clone(children)end
  function methods:GetPropertyChangedSignal(k)changes[k]=changes[k]or signal();return changes[k]end
  function methods:IsA(c)return c==class end
  function methods:FindFirstChild(n)for _,c in ipairs(children)do if c.Name==n then return c end end end
  function methods:WaitForChild(n)return self:FindFirstChild(n)end
  function methods:Destroy()if props.Destroyed then return end;props.Destroyed=true;for _,c in ipairs(table.clone(children))do c:Destroy()end;for _,e in pairs(events)do for _,c in ipairs(e.list)do c:Disconnect()end end;for _,e in pairs(changes)do for _,c in ipairs(e.list)do c:Disconnect()end end;self.Parent=nil end
  o=setmetatable({}, {__index=function(_,k)
   if methods[k]then return methods[k]end
   if props[k]~=nil then return props[k]end
   if k=='Parent'then return nil end
   if k=='MouseButton1Click'or k=='InputBegan'or k=='MouseEnter'or k=='MouseLeave'or k=='FocusLost'then events[k]=events[k]or signal();return events[k]end
  end,__newindex=function(_,k,v)
   if k=='Parent'then if props.Parent then local old=props.Parent._children;local i=table.find(old,o);if i then table.remove(old,i)end end;if v then table.insert(v._children,o)end end
   props[k]=v;if changes[k]then changes[k]:Fire()end
  end})
  props._children=children;table.insert(objects,o);return o
 end
 local world=object('Workspace');local camera=object('Camera');camera.ViewportSize=vec(1600,1000);world.CurrentCamera=camera
 local player=object('Player');player.UserId=42;player.DisplayName='Tester';local pg=object('PlayerGui');pg.Name='PlayerGui';pg.Parent=player
 local input={InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal(),GetFocusedTextBox=function()return nil end}
 local catalog={version='0.1.0',games={{id='test',title='Test game',description='Test',enabled=true,placeIds={123},universeId=456,script='https://raw.githubusercontent.com/paporotnicsir/PaporotnicHub/refs/heads/main/hub.lua'}},auth={mode='server',verifyUrl='https://paporotnic.duckdns.org/v1/verify'}}
 if options.legacyOtherPlace then catalog.games[1].placeIds={999}end
 if options.emptyCatalog then catalog.games={}end
 local responses={};local writes=0;local warnings={}
 local http={JSONDecode=function(_,s)if s=='CATALOG'then return catalog end;assert(responses[s],'unknown JSON fixture');return responses[s]end,JSONEncode=function(_,v)return v end}
 local function resume(co,...)local ok,why=coroutine.resume(co,...);assert(ok,tostring(why))end
 local task={}
 function task.spawn(fn)local co=coroutine.create(fn);resume(co);return co end
 function task.defer(fn)return task.spawn(fn)end
 function task.delay(dt,fn)table.insert(timers,{at=now+dt,fn=fn})end
 function task.wait(dt)local co=coroutine.running();task.delay(dt or .01,function()resume(co)end);return coroutine.yield()end
 local tween={Create=function(_,target,_,values)return {Play=function()for k,v in pairs(values)do target[k]=v end end,Completed=signal()}end}
 local moduleTasks={};local moduleExecutions=0
 local game={PlaceId=options.placeId or 123,HttpGet=function(_,url)if url:find('catalog.json',1,true)then if options.catalogUnavailable then error('catalog offline')end;return 'CATALOG'end;if options.moduleHang and url:find('EdgeIY',1,true)then table.insert(moduleTasks,coroutine.running());coroutine.yield();return 'MODULE'end;error('unexpected external fetch')end}
 function game:GetService(n)return ({Players={LocalPlayer=player},UserInputService=input,HttpService=http,TweenService=tween,Lighting=object('Lighting')})[n]end
 local fake={game=game,workspace=world,Enum=Enum,getgenv=function()return env end,Instance={new=object},Vector2={new=vec},Color3=Color3,UDim={new=udim},UDim2=UDim2,typeof=function(v)return type(v)=='table'and v._type or type(v)end,TweenInfo={new=function()return {}end},task=task,print=function()end,warn=function(msg)table.insert(warnings,msg)end,os={clock=function()return now end}}
 for _,name in ipairs({'NumberSequence','ColorSequence','NumberSequenceKeypoint','ColorSequenceKeypoint'})do fake[name]={new=function(...)return {...}end}end
 fake.loadstring=function(code)if code=="MODULE"then return function()moduleExecutions+=1 end end;return loadstring(code)end
 local managedRows={};local moduleFetches={};local managedPending={}
 if options.logoAPI then fake.getcustomasset=function(path)assert(files[path]);return 'local:'..path end end
 fake.request=function(req)
  if options.logoAPI and req.Url:find('/assets/',1,true)then return {StatusCode=404,Body=''}end
  if req.Method=="GET"and req.Url:find("/v1/catalog",1,true)then
   if options.managedUnavailable then return{StatusCode=503,Body=''}end
   responses.CATALOG_MODULES={ok=true,schema=1,games=managedRows};return {StatusCode=200,Body="CATALOG_MODULES"}
  end
  if req.Url:find("/v1/modules/fetch",1,true)then
   table.insert(moduleFetches,req);if options.managedHang then table.insert(managedPending,coroutine.running());coroutine.yield()end;responses.MODULE_RESPONSE={ok=true,module_id=req.Body.module_id,sha256=string.rep('a',64),code='MODULE'};return {StatusCode=options.moduleDenied and 403 or 200,Body='MODULE_RESPONSE'}
  end
  table.insert(pending,{co=coroutine.running(),request=req});return coroutine.yield()
 end
 if options.files then fake.readfile=function(p)assert(files[p]);return files[p]end;fake.writefile=function(p,data)writes+=1;files[p]=data end;fake.makefolder=function()end;fake.delfile=function(p)files[p]=nil end end
 local fn=assert(loadstring(source));setfenv(fn,setmetatable(fake,{__index=getfenv()}));fn()
 local function named(name)for i=#objects,1,-1 do if not objects[i].Destroyed and objects[i].Name==name then return objects[i]end end;error('missing '..name)end
 local function advance(dt)
  now+=dt;local again=true;local n=0
  while again do again=false;for i=#timers,1,-1 do if timers[i].at<=now then local t=table.remove(timers,i);t.fn();again=true;n+=1;assert(n<10000)end end end
 end
 local function reply(i,status,data)local item=assert(pending[i]);local token='response'..i;responses[token]=data;resume(item.co,{StatusCode=status,Body=token})end
 local function activate()named('AccessKeyInput').Text='test-key';named('ActivateKeyButton').MouseButton1Click:Fire()end
 advance(.3)
 return {env=env,named=named,advance=advance,reply=reply,pending=pending,activate=activate,files=files,input=input,Enum=Enum,world=world,vec=vec,objects=objects,camera=camera,object=object,setManaged=function(rows)managedRows=rows end,fetches=moduleFetches,resumeManaged=function(i)resume(managedPending[i])end,moduleCount=function()return moduleExecutions end,resumeModule=function(i)resume(moduleTasks[i])end,stop=function()env.__PaporotnicLauncherStop();assert(#warnings==0,table.concat(warnings,"\n"))end,diagnostics=function()return env.__PaporotnicLauncherDiagnostics()end}
end
return setup

end)()
local count=0
local function test(name,fn)fn();count+=1;print("PASS "..name)end
local valid={ok=true,code="valid",hub="paporotnic-hub"}
test("full launcher starts at AUTH and keeps modules unexecuted",function()local x=setup(SOURCE);assert(x.diagnostics().phase=="AUTH"and not x.named("LayeredDashboardWindow").Visible);x.stop()end)
test("verification times out without accepting or clearing cached credentials",function()local x=setup(SOURCE,{files=true});x.files["PaporotnicHub/session.json"]="sentinel";x.activate();assert(x.diagnostics().verifying);x.advance(15);assert(not x.diagnostics().verifying and x.named("ActivateKeyButton").Active and x.diagnostics().phase=="AUTH"and x.files["PaporotnicHub/session.json"]=="sentinel");x.stop()end)
test("late old success cannot unlock a new attempt",function()local x=setup(SOURCE);x.activate();x.advance(15);x.activate();assert(#x.pending==2);x.reply(1,200,valid);assert(x.diagnostics().verifying and x.diagnostics().phase=="AUTH");x.reply(2,403,{code="invalid_key"});assert(not x.diagnostics().verifying and x.diagnostics().phase=="AUTH");x.stop()end)
test("old rejection cannot erase newer successful authorization",function()local x=setup(SOURCE);x.activate();x.advance(15);x.activate();x.reply(2,200,valid);x.advance(.5);assert(x.diagnostics().phase=="MAIN");x.reply(1,403,{code="revoked"});assert(x.diagnostics().phase=="MAIN"and x.named("LayeredDashboardWindow").Visible);x.stop()end)
test("valid response unlocks but wrong response shape does not",function()
 for _,data in ipairs({{valid=true},{ok=true,code="valid",hub="other"}})do local x=setup(SOURCE);x.activate();x.reply(1,200,data);assert(x.diagnostics().phase=="AUTH");x.stop()end
 local x=setup(SOURCE);x.activate();assert(x.pending[1].request.Method=="POST"and x.pending[1].request.Body.hub=="paporotnic-hub");x.reply(1,200,valid);x.advance(.5);assert(x.diagnostics().phase=="MAIN");x.advance(20);assert(x.diagnostics().phase=="MAIN");x.stop()
end)
test("page connections remain bounded across 100 navigations",function()local x=setup(SOURCE);x.activate();x.reply(1,200,valid);x.advance(.5);local permanent=x.diagnostics().connections.permanent
 for i=1,100 do x.named("Sidebar_settings").MouseButton1Click:Fire();assert(x.diagnostics().connections.page<100);x.named("Sidebar_home").MouseButton1Click:Fire();assert(x.diagnostics().connections.permanent==permanent and x.diagnostics().connections.page<100)end;x.stop();assert(not x.env.__PaporotnicLauncherDiagnostics)end)
test("stop ignores an in-flight successful response",function()local x=setup(SOURCE);x.activate();x.stop();x.reply(1,200,valid);x.advance(20);assert(not x.env.__PaporotnicLauncherStop and not x.env.__PaporotnicLauncherDiagnostics)end)
print("PASS "..count.." full-launcher checks")
local function unlock(x)x.activate();x.reply(1,200,valid);x.advance(.5)end
local function drag(x,dx,dy)
 local input={UserInputType=x.Enum.UserInputType.MouseButton1,Position=x.vec(300,100)}
 x.named('WindowDragHandle').InputBegan:Fire(input);x.input.InputChanged:Fire({UserInputType=x.Enum.UserInputType.MouseMovement,Position=x.vec(300+dx,100+dy)});x.input.InputEnded:Fire(input)
end
test('mouse dragging is bounded, release and focus loss stop movement',function()
 local x=setup(SOURCE);unlock(x);local root=x.named('LayeredDashboardWindow');local at=root.Position;drag(x,40,30);assert(root.Position.X.Offset==at.X.Offset+40 and root.Position.Y.Offset==at.Y.Offset+30)
 x.input.InputChanged:Fire({UserInputType=x.Enum.UserInputType.MouseMovement,Position=x.vec(900,900)});assert(root.Position.X.Offset==at.X.Offset+40)
 drag(x,9999,9999);assert(root.Position.X.Offset+666<=1592 and root.Position.Y.Offset+377<=992)
 local old=root.Position.X.Offset;local finger={UserInputType=x.Enum.UserInputType.MouseButton1,Position=x.vec(300,100)};x.named('WindowDragHandle').InputBegan:Fire(finger);x.input.WindowFocusReleased:Fire();x.input.InputChanged:Fire({UserInputType=x.Enum.UserInputType.MouseMovement,Position=x.vec(100,100)});assert(root.Position.X.Offset==old);x.stop()
end)
test('touch drag ignores other fingers, hidden GUI cancels drag',function()
 local x=setup(SOURCE);unlock(x);local root=x.named('LayeredDashboardWindow');local touch={UserInputType=x.Enum.UserInputType.Touch,Position=x.vec(300,100)};local before=root.Position.X.Offset;x.named('WindowDragHandle').InputBegan:Fire(touch)
 x.input.InputChanged:Fire({UserInputType=x.Enum.UserInputType.Touch,Position=x.vec(900,900)});assert(root.Position.X.Offset==before)
 touch.Position=x.vec(320,120);x.input.InputChanged:Fire(touch);assert(root.Position.X.Offset==before+20)
 x.named('PaporotnicUniversalLauncher').Enabled=false;x.named('PaporotnicUniversalLauncher').Enabled=true;touch.Position=x.vec(400,200);x.input.InputChanged:Fire(touch);assert(root.Position.X.Offset==before+20);x.stop()
end)
test('resize and camera replacement clamp a moved window and disconnect the old camera',function()
 local x=setup(SOURCE);unlock(x);drag(x,9999,9999);x.camera.ViewportSize=x.vec(1000,700);local root=x.named('LayeredDashboardWindow');assert(root.Position.X.Offset<1000 and root.Position.Y.Offset<700)
 local old=x.camera:GetPropertyChangedSignal('ViewportSize');local new=x.object('Camera');new.ViewportSize=x.vec(1400,900);x.world.CurrentCamera=new
 for _,c in ipairs(old.list)do assert(not c.Connected)end;x.stop();for _,c in ipairs(new:GetPropertyChangedSignal('ViewportSize').list)do assert(not c.Connected)end
end)
test('launcher never draws an invented fern even when image API is unavailable',function()
 local x=setup(SOURCE);for _,o in ipairs(x.objects)do assert(o.Name~='FernFallback')end;assert(x.named('RealFernLogo').ClassName=='ImageLabel');x.stop()
end)
test('module launch revalidates the key before any game code fetch',function()
 local x=setup(SOURCE);unlock(x);local launch
 for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='▶  LAUNCH'then launch=o end end
 assert(launch);launch.MouseButton1Click:Fire();assert(#x.pending==2 and x.diagnostics().verifying);x.reply(2,403,{code='revoked'});assert(not x.diagnostics().verifying);x.stop()
end)
test('transient failure allows retry without deleting saved keys',function()
 local x=setup(SOURCE,{files=true});x.files['PaporotnicHub/session.json']='sentinel';x.activate();x.reply(1,429,{code='rate_limited'});assert(not x.diagnostics().verifying and x.files['PaporotnicHub/session.json']=='sentinel');x.activate();x.reply(2,200,valid);x.advance(.5);assert(x.diagnostics().phase=='MAIN');x.stop()
end)
print('PASS '..count..' full-launcher checks')

test('old universal launch timer and fetch cannot reset or execute a later retry',function()
 local x=setup(SOURCE,{moduleHang=true});unlock(x);x.named('Sidebar_universal').MouseButton1Click:Fire();x.named('InfiniteYieldExecute').MouseButton1Click:Fire();x.reply(2,200,valid);assert(x.diagnostics().launchingUniversal)
 x.advance(20);assert(not x.diagnostics().launchingUniversal);x.named('InfiniteYieldExecute').MouseButton1Click:Fire();x.reply(3,200,valid);assert(x.diagnostics().launchingUniversal);x.resumeModule(1);assert(x.moduleCount()==0 and x.diagnostics().launchingUniversal);x.stop()
end)
test('Switch Key cancels pending universal fetch without executing it after a new login',function()
 local x=setup(SOURCE,{moduleHang=true});unlock(x);x.named('Sidebar_universal').MouseButton1Click:Fire();x.named('InfiniteYieldExecute').MouseButton1Click:Fire();x.reply(2,200,valid)
 x.named('SidebarSwitchKey').MouseButton1Click:Fire();assert(x.diagnostics().phase=='AUTH'and not x.diagnostics().launchingUniversal);x.activate();x.reply(3,200,valid);x.advance(.5);x.resumeModule(1);assert(x.moduleCount()==0 and x.diagnostics().phase=='MAIN');x.stop()
end)
print('PASS '..count..' full-launcher checks')

test('server catalog merges with legacy game and adds a managed game without launcher edits',function()
 local x=setup(SOURCE);unlock(x);x.setManaged({{id='game_222',moduleId='game_222',title='Voxel managed',description='Managed features',version='1.0.3',placeIds={123},universeId=222}});x.advance(30);local found=false;for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='Voxel managed'then found=true end end;assert(found and x.diagnostics().module_catalog=='ready');x.stop()
end)
test('managed game code uses authenticated POST and correct module/place identifiers',function()
 local x=setup(SOURCE,{legacyOtherPlace=true});unlock(x);x.setManaged({{id='game_222',title='Voxel managed',description='Managed features',version='1.0.3',placeIds={123},universeId=222}});x.advance(30);local launch
 for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='▶  LAUNCH'then launch=o end end
 assert(launch);launch.MouseButton1Click:Fire();x.reply(2,200,valid);assert(#x.fetches==1 and x.fetches[1].Body.module_id=='game_222'and x.fetches[1].Body.place_id==123 and x.fetches[1].Body.key=='test-key');assert(x.moduleCount()==1);x.stop()
end)
test('denied module response never executes code',function()
 local x=setup(SOURCE,{moduleDenied=true,legacyOtherPlace=true});unlock(x);x.setManaged({{id='game_222',title='Voxel managed',description='Managed',version='1',placeIds={123},universeId=222}});x.advance(30);local launch;for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='▶  LAUNCH'then launch=o end end;launch.MouseButton1Click:Fire();x.reply(2,200,valid);assert(x.moduleCount()==0);x.stop()
end)
test('managed catalog removal updates open library while legacy game stays',function()
 local x=setup(SOURCE);unlock(x);x.setManaged({{id='game_222',title='Managed temporary card',description='Managed',version='1',placeIds={123},universeId=222}});x.advance(30);x.setManaged({});x.advance(30);for _,o in ipairs(x.objects)do assert(o.Destroyed or o.Text~='Managed temporary card')end;x.stop()
end)
test('closing access gate cleans up launcher and catalog callbacks',function()local x=setup(SOURCE);x.named('CloseGate').MouseButton1Click:Fire();assert(not x.env.__PaporotnicLauncherStop and not x.env.__PaporotnicLauncherDiagnostics);x.advance(40)end)
test('timed-out managed fetch cannot execute after it returns late',function()
 local x=setup(SOURCE,{legacyOtherPlace=true,managedHang=true});unlock(x);x.setManaged({{id='game_222',title='Managed timeout',description='Test',version='1',placeIds={123},universeId=222}});x.advance(30);local launch;for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='▶  LAUNCH'then launch=o end end;launch.MouseButton1Click:Fire();x.reply(2,200,valid);x.advance(20);x.resumeManaged(1);assert(x.moduleCount()==0);x.stop()
end)
print('PASS '..count..' launcher checks')

test('original embedded logo registers without any logo network fetch or invented overlay',function()
 local x=setup(SOURCE,{files=true,logoAPI=true});assert(x.named('RealFernLogo').Image=='local:PaporotnicHub/art_v033_fern-logo.png');assert(#x.files['PaporotnicHub/art_v033_fern-logo.png']==55934)
 for _,o in ipairs(x.objects)do assert(o.Name~='FernFallback')end;x.stop()
end)
print('PASS '..count..' launcher checks')

local function carVisible(x)
 for _,o in ipairs(x.objects)do if not o.Destroyed and type(o.Text)=='string'and o.Text:find('Disassemble Car Tycoon',1,true)then return true end end
 return false
end
local CAR={id='game_10537055421',title='Disassemble Car Tycoon',description='Containers ESP, TP, Movement, Auction, Configs',version='9.0',placeIds={89472775643845},universeId=10537055421}
test('Car Tycoon absent before server publication',function()local x=setup(SOURCE,{emptyCatalog=true});unlock(x);assert(not carVisible(x));x.named('Sidebar_games').MouseButton1Click:Fire();assert(not carVisible(x));x.stop()end)
test('Car Tycoon absent with failed static and managed catalogs',function()local x=setup(SOURCE,{catalogUnavailable=true,managedUnavailable=true});assert(not carVisible(x));assert(not SOURCE:find('disassemble_car_tycoon',1,true));x.stop()end)
test('server publication restores Car Tycoon and authenticated delivery',function()
 local x=setup(SOURCE,{emptyCatalog=true,placeId=89472775643845});unlock(x);x.setManaged({CAR});x.advance(30);assert(carVisible(x));local launch
 for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='▶  LAUNCH'then launch=o end end
 assert(launch);launch.MouseButton1Click:Fire();x.reply(2,200,valid);assert(#x.fetches==1 and x.fetches[1].Body.module_id==CAR.id and x.fetches[1].Body.place_id==89472775643845);assert(x.moduleCount()==1);x.stop()
end)
test('server removal cannot resurrect legacy Car Tycoon',function()local x=setup(SOURCE,{emptyCatalog=true});unlock(x);x.setManaged({CAR});x.advance(30);assert(carVisible(x));x.setManaged({});x.advance(30);assert(not carVisible(x));x.stop()end)
print('PASS '..count..' launcher checks')
