local M = {}
M.NoteLimit=30
M.Tabs={{'overview','Обзор'},{'roster','Участники'},{'chat','Чат гильдии'},{'news','Новости'},
 {'info','Информация'},{'manage','Управление'},{'notes','Заметки'},{'settings','Настройки'},{'about','Об аддоне'}}
local defaults = {version=1,theme='headhunter',scale=1,opacity=0.96,font=14,density='comfortable',decor=true,logo='headhunter',displayName=''}
M.Logos={
 {'shield','Щит','Interface\\Icons\\INV_Shield_04'},
 {'headhunter','Head Hunters','Interface\\AddOns\\GuildPanel\\HeadHunters.tga'},
 {'diamond','Алмаз','Interface\\Icons\\INV_Misc_Gem_Diamond_01'},
 {'book','Книга','Interface\\Icons\\INV_Misc_Book_09'},
}
function M.LogoIndex(key)
 for i,logo in ipairs(M.Logos) do if logo[1]==key then return i end end
 return 1
end
function M.DisplayName(value)
 if type(value)~='string' or #value>400 then return '' end
 return value:gsub('[%z\1-\31\127]',' '):match('^%s*(.-)%s*$')
end
local themes = {headhunter=true,dark=true,azeroth=true,forever=true}
local function clamp(value, fallback, low, high)
 if type(value)~='number' or value~=value then return fallback end
 return math.max(low,math.min(high,value))
end
function M.Settings(saved)
 local result={}
 for k,v in pairs(defaults) do result[k]=v end
 if saved~=nil and (type(saved)~='table' or (saved.version~=nil and saved.version~=1)) then
  result.notes={};result.hiddenTabs={}
  return result,false
 end
 if type(saved)=='table' then
  for k,v in pairs(saved) do result[k]=v end
  result.version=1
  result.theme=themes[saved.theme] and saved.theme or 'headhunter'
  result.scale=clamp(saved.scale,1,0.75,1.25)
  result.opacity=clamp(saved.opacity,0.96,0.65,1)
  result.font=clamp(saved.font,14,12,20)
  result.density=saved.density=='compact' and 'compact' or 'comfortable'
  result.decor=saved.decor~=false
  result.logo=saved.logo=='fairy' and 'headhunter' or M.Logos[M.LogoIndex(saved.logo)][1]
  result.displayName=M.DisplayName(saved.displayName)
  result.x=clamp(saved.x,0,-10000,10000)
  result.y=clamp(saved.y,0,-10000,10000)
  result.width=clamp(saved.width,1060,1020,1500)
  result.height=clamp(saved.height,700,700,1000)
  if saved.launcherX~=nil and saved.launcherY~=nil then
   result.launcherX=clamp(saved.launcherX,0,-10000,10000)
   result.launcherY=clamp(saved.launcherY,0,-10000,10000)
  end
 end
 result.hiddenTabs={}
 if type(saved)=='table' and type(saved.hiddenTabs)=='table' then
  for _,item in ipairs(M.Tabs) do
   local key=item[1]
   if key~='settings' and saved.hiddenTabs[key]==true then result.hiddenTabs[key]=true end
  end
 end
 result.notes={}
 if type(saved)=='table' and type(saved.notes)=='table' then
  for i=1,M.NoteLimit do
   local note=saved.notes[i]
   if type(note)=='table' and type(note.title)=='string' and #note.title<=240
    and type(note.body)=='string' and #note.body<=16000 then
    result.notes[#result.notes+1]={title=note.title,body=note.body}
   end
  end
 end
 return result,true
end
-- Lua's locale-aware lower() can corrupt individual bytes of UTF-8.
-- Match ASCII capitals and the two-byte Russian capitals in two passes.
local lowercase={}
for code=65,90 do lowercase[string.char(code)]=string.char(code+32) end
for code=144,175 do
 local second=code+32
 lowercase[string.char(208,code)]=second<192 and string.char(208,second) or string.char(209,second-64)
end
lowercase['Ё']='ё'
function M.Fold(s)
 return (tostring(s or ''):gsub('[A-Z]',lowercase):gsub('\208[\129\144-\175]',lowercase))
end
-- Parentheses discard gsub's replacement count before native widget calls.
function M.Plain(s) return (tostring(s or ''):gsub('|','||')) end
function M.OnlineSummary(rows, playerZone, playerName, playerRealm, instances)
 local summary={all={},nearby={},dungeon={},raid={}}
 for _,member in ipairs(M.Filter(rows,'',true,'name',false)) do
  local kind=instances[member.zone]
  local isSelf=playerName and (member.name==playerName or
   (playerRealm and member.name==playerName..'-'..playerRealm))
  local nearby=playerZone and playerZone~='' and member.zone==playerZone and not isSelf
  local entry={member=member,kind=kind,nearby=nearby}
  summary.all[#summary.all+1]=entry
  if nearby then summary.nearby[#summary.nearby+1]=entry end
  if kind=='dungeon' or kind=='raid' then summary[kind][#summary[kind]+1]=entry end
 end
 return summary
end
local function mentionStart(value,cursor)
 local left=value:sub(1,cursor)
 local start=left:match('()@[^@]*$')
 if start and (start==1 or left:sub(start-1,start-1):match('%s')) then return start,left:sub(start+1) end
end
function M.Mentions(rows,value,cursor)
 local start,query=mentionStart(value,cursor or #value)
 if not start then return {} end
 local folded=M.Fold(query);local out={}
 for _,r in ipairs(rows) do
  if r.online and type(r.name)=='string' then
   if folded==M.Fold(r.name)..' ' then return {} end
   if M.Fold(r.name):find(folded,1,true)==1 then out[#out+1]=r end
  end
 end
 table.sort(out,function(a,b) return M.Fold(a.name)<M.Fold(b.name) end)
 return out
end
function M.InsertMention(value,cursor,name,replaceActive,rows)
 if type(value)~='string' or type(name)~='string' or name=='' then return nil,'Имя недоступно' end
 cursor=math.max(0,math.min(#value,cursor or #value))
 local start,query=mentionStart(value,cursor)
 if replaceActive==false or (start and M.Fold(name):find(M.Fold(query),1,true)~=1) then start=nil end
 local finish=cursor
 if start then
  -- Forever names can contain spaces. Prefer the full known roster name at
  -- this @ span; do not confuse its suffix with the message after the name.
  local tail=value:sub(start+1)
  for _,r in ipairs(rows or {}) do
   local n=r.name
   if type(n)=='string' and M.Fold(tail:sub(1,#n))==M.Fold(n) then
    local boundary=tail:sub(#n+1,#n+1)
    if boundary=='' or boundary:match('[%s,%p]') then
     local ending=start+#n
     if cursor<=ending then finish=math.max(finish,ending) end
    end
   end
  end
  if finish==cursor then
   local word=value:sub(cursor+1):match('^[^%s%p]+')
   if word then finish=cursor+#word end
  end
 end
 local prefix=value:sub(1,start and start-1 or cursor)
 local suffix=value:sub(finish+1)
 local gap=not start and #prefix>0 and not prefix:sub(-1):match('%s') and ' ' or ''
 local trailing=suffix~='' and suffix:sub(1,1):match('[%s%p]') and '' or ' '
 local insert=gap..'@'..name..trailing
 local result=prefix..insert..suffix
 if #result>255 then return nil,'Для упоминания не хватает места: максимум 255 байт' end
 return result,#prefix+#insert
end
function M.ClassOptions(rows)
 local found,out={},{ {key='all',label='Все классы'} }
 for _,row in ipairs(rows) do
  if type(row.class)=='string' and row.class~='' and not found[row.class] then
   found[row.class]=true
   out[#out+1]={key=row.class,label=(row.className and row.className~='' and row.className) or row.class}
  end
 end
 table.sort(out,function(a,b)
  if a.key=='all' then return b.key~='all' end
  if b.key=='all' then return false end
  return M.Fold(a.label)<M.Fold(b.label)
 end)
 return out
end
function M.Filter(rows, query, online, key, descending, class, cards, profession)
 local out,values={},{}
 query=M.Fold(query);key=key or 'name'
 for _,r in ipairs(rows) do
  local card=cards and cards[r]
  local jobs=card and card.full or ''
  local guess=card and card.guess
  local inferred=guess and guess.full or ''
  local matches=not profession or profession=='all' or (profession=='none' and jobs=='' and inferred=='')
   or (card and card.jobs[profession]==true) or (guess and guess.jobs[profession]==true)
  if matches and (not class or class=='all' or r.class==class) and (not online or r.online) then
   local present=query=='' or M.Fold(table.concat({r.name or '',r.className or r.class or '',
    r.rank or '',r.zone or '',r.note or '',jobs,inferred,card and card.description or ''},' ')):find(query,1,true)
   if present then
    local value=key=='profession' and jobs or key=='inferred' and inferred or r[key]
    values[r]=key=='level' and (tonumber(value) or 0) or M.Fold(value)
    out[#out+1]=r
   end
  end
 end
 table.sort(out,function(a,b)
  local av,bv=values[a],values[b]
  if av==bv then return (a.name or '')<(b.name or '') end
  if (key=='profession' or key=='inferred') and (av=='' or bv=='') then return bv=='' end
  if descending then return av>bv end
  return av<bv
 end)
 return out
end
function M.Page(rows,page,size)
 local total=math.max(1,math.ceil(#rows/size));page=math.max(1,math.min(total,page or 1))
 local out={};for i=(page-1)*size+1,math.min(page*size,#rows) do out[#out+1]=rows[i] end
 return out,total,page
end
function M.Message(chat,author,text,time,stamp)
 if type(author)~='string' or type(text)~='string' or #text>4096 then return end
 chat[#chat+1]={author=author,text=text,time=time or '',stamp=stamp}
 if #chat>200 then table.remove(chat,1) end
 return chat[#chat]
end
function M.Chat(chat,query)
 query=M.Fold(query):match('^%s*(.-)%s*$')
 if query=='' then return chat,0 end
 local out,limited={},0
 local function matches(value) return M.Fold(value):find(query,1,true) end
 for _,r in ipairs(chat) do
  if r.temporary then limited=limited+1 end
  if ((not r.temporary or r.searchAuthor) and matches(r.author))
   or ((not r.temporary or r.searchText) and matches(r.text)) then
   out[#out+1]=r
  end
 end
 return out,limited
end
local chatLinkTypes={item=true,spell=true,enchant=true,quest=true,achievement=true,trade=true}
function M.IsChatLink(link)
 if type(link)~='string' then return false end
 local kind=link:match('^(%a+):%d[^|%c]*$')
 return chatLinkTypes[kind]==true
end
local function renderChatText(value)
 local output,position={},1
 while true do
  local start=value:find('|',position,true)
  if not start then
   output[#output+1]=value:sub(position)
   return table.concat(output)
  end
  output[#output+1]=value:sub(position,start-1)
  local tail=value:sub(start)
  local color=tail:match('^|c%x%x%x%x%x%x%x%x') or tail:match('^|cn[%w_]+:')
  local body=color and tail:sub(#color+1) or tail
  local link,finish=body:match('^|H([^|]+)|h[^|]*|h()')
  if M.IsChatLink(link) and (not color or body:sub(finish,finish+1)=='|r') then
   position=start+finish-1+(color and #color+2 or 0)
   output[#output+1]=value:sub(start,position-1)
  else
   output[#output+1]='||'
   position=start+1
   if tail:sub(1,2)=='||' then position=position+1 end
  end
 end
end
function M.RenderMessage(message,replyIndex,showTime)
 local prefix=showTime~=false and message.time~='' and message.time..'  ' or ''
 if message.historical then
  -- Same rendering boundary used by Blizzard's CommunitiesChatMixin:
  -- content and display name pass unchanged to the client message widget.
  return M.Plain(prefix)..message.author..': '..message.text
 end
 if type(replyIndex)=='number' then
  return M.Plain(prefix)..'|Hguildpanelreply:'..replyIndex..'|h'..M.Plain(message.author)..'|h: '..renderChatText(message.text)
 end
 return M.Plain(prefix..message.author..': ')..renderChatText(message.text)
end
GuildPanelModel=M
return M
