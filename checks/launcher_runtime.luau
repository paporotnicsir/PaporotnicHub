local Runtime={}
function Runtime.scope()
 local scope={items={}}
 function scope:add(c)table.insert(self.items,c);return c end
 function scope:clear()for _,c in ipairs(self.items)do pcall(function()c:Disconnect()end)end;table.clear(self.items)end
 return scope
end
function Runtime.window(x,y,vx,vy,scale)
 local w,h=1332*scale,754*scale
 return w+16>vx and vx/2 or math.clamp(x,w/2+8,vx-w/2-8),h+16>vy and vy/2 or math.clamp(y,h/2+8,vy-h/2-8)
end
function Runtime.png(body,spec)
 if type(body)~='string'or #body~=spec.bytes or body:sub(1,8)~='\137PNG\r\n\26\n' then return false end
 local function u32(at)local a,b,c,d=body:byte(at,at+3);if not d then return nil end;return ((a*256+b)*256+c)*256+d end
 if u32(9)~=13 or body:sub(13,16)~='IHDR'or u32(17)~=spec.w or u32(21)~=spec.h then return false end
 local at=9;local chunks=0;local idat=false
 while at<=#body-11 do
  chunks+=1;if chunks>10000 then return false end
  local size=u32(at);if not size or size>#body-at-11 then return false end
  local kind=body:sub(at+4,at+7)
  if kind=='IDAT'then idat=true end
  if kind=='IEND'then return idat and size==0 and at+11==#body end
  at+=size+12
 end
 return false
end
return Runtime
