-- Private, manually entered data. Never send these fields or write guild notes.
local M,A=GuildPanelModel,GuildPanelClient
local P={}
GuildPanelMembers=P
P.jobs={
 {'alchemy','Алхимия','Алхимия'},
 {'mining','Горное дело','Горняк'},
 {'engineering','Инженерное дело','Инженер'},
 {'leather','Кожевничество','Кожа'},
 {'smith','Кузнечное дело','Кузнец'},
 {'cooking','Кулинария','Повар'},
 {'enchant','Наложение чар','Чары'},
 {'aid','Первая помощь','Помощь'},
 {'tailoring','Портняжное дело','Портной'},
 {'fishing','Рыбная ловля','Рыбалка'},
 {'skinning','Снятие шкур','Шкуры'},
 {'herbs','Травничество','Травы'},
}
P.options={{key='all',label='Все профессии'},{key='none',label='Без отметок'}}
for _,job in ipairs(P.jobs) do P.options[#P.options+1]={key=job[1],label=job[2]} end

-- Key by exact public name (including any realm suffix), never by row or short name.
local function supported(guild)
 local db=GuildPanelMemberCards
 return db==nil or (type(db)=='table' and db.version==1 and type(db.guilds)=='table'
  and (db.guilds[guild]==nil or type(db.guilds[guild])=='table'))
end
local function bucket(guild,create)
 if type(guild)~='string' or guild=='' then return end
 if GuildPanelMemberCards==nil and create then GuildPanelMemberCards={version=1,guilds={}} end
 local db=GuildPanelMemberCards
 if not db or not supported(guild) then return end
 if db.guilds[guild]==nil and create then db.guilds[guild]={} end
 if type(db.guilds[guild])=='table' then return db.guilds[guild] end
end
local function valid(record)
 return type(record)=='table' and type(record.jobs)=='table'
  and type(record.description)=='string' and #record.description<=1600
end
local function unique(guild,name)
 if not guild or guild=='' or guild~=A.guild or not name or name=='' then return end
 local found
 for _,r in ipairs(A.rows) do
  if r.name==name then
   if found then return end
   found=r
  end
 end
 return found
end
function P.Save(guild,name,jobs,description)
 if not unique(guild,name) or type(jobs)~='table' or type(description)~='string'
    or #description>1600 or #(description:gsub('[\128-\191]',''))>400 then return false end
 local rows=bucket(guild,true)
 if not rows or (rows[name]~=nil and not valid(rows[name])) then return false end
 local chosen={}
 for _,job in ipairs(P.jobs) do if jobs[job[1]]==true then chosen[job[1]]=true end end
 description=description:match('^%s*(.-)%s*$')
 if next(chosen) or description~='' then
  rows[name]={jobs=chosen,description=description}
 else
  rows[name]=nil
 end
 return true
end

-- Keep private fields out of A.rows, which is also used for chat and mentions.
function P.Index(guild,roster)
 local rows=bucket(guild)
 local byRow={}
 if not rows then return byRow end
 local names={}
 for _,r in ipairs(roster) do names[r.name]=(names[r.name] or 0)+1 end
 for _,r in ipairs(roster) do
  local data=rows[r.name]
  if names[r.name]==1 and valid(data) then
   local full,short={},{}
   for _,job in ipairs(P.jobs) do
    if data.jobs[job[1]]==true then
     full[#full+1]=job[2];short[#short+1]=job[3]
    end
   end
   local summary=table.concat(short,' / ',1,math.min(2,#short))
   if #short>2 then summary=summary..' +'..(#short-2) end
   byRow[r]={jobs=data.jobs,description=data.description,full=table.concat(full,', '),summary=summary}
  end
 end
 return byRow
end

function P.Editor(U,page,text,button,surface)
 local f=CreateFrame('Frame',nil,page)
 U.memberCard=f
 f:SetAllPoints();f:SetFrameStrata('FULLSCREEN_DIALOG');f:SetFrameLevel(350)
 f:EnableMouse(true);f:Hide()
 local cover=f:CreateTexture(nil,'BACKGROUND')
 cover:SetAllPoints();cover:SetColorTexture(0.02,0.02,0.03,0.94)
 local card=CreateFrame('Frame',nil,f)
 card:SetSize(740,520);card:SetPoint('TOPLEFT',5,-4);surface(card)
 local band=card:CreateTexture(nil,'BORDER')
 band:SetPoint('TOPLEFT');band:SetPoint('TOPRIGHT');band:SetHeight(3)
 f.band=band
 local name=text(card,'',20,-14,19,690)
 name:SetWordWrap(false)
 local official=text(card,'',20,-49,13,697)
 official:SetHeight(48)
 local heading=text(card,'Профессии',20,-103,15,680)
 f.checks={}
 for i,job in ipairs(P.jobs) do
  local key=job[1]
  local x=18+math.floor((i-1)/6)*354
  local y=-132-((i-1)%6)*30
  local check=CreateFrame('CheckButton',nil,card,'UICheckButtonTemplate')
  check:SetSize(28,28);check:SetPoint('TOPLEFT',x,y)
  local stripe=card:CreateTexture(nil,'BORDER')
  stripe:SetPoint('TOPLEFT',x,y);stripe:SetSize(334,28)
  check.stripe=stripe
  local caption=CreateFrame('Button',nil,card)
  caption:SetPoint('TOPLEFT',x+28,y);caption:SetSize(306,28)
  check.caption=caption
  local label=text(caption,job[2],6,-5,13,298)
  label:SetWordWrap(false)
  f.checks[key]=check
 end
 local title=text(card,'Моё описание',20,-322,15,685)
 local scroll=CreateFrame('ScrollFrame',nil,card)
 scroll:SetPoint('TOPLEFT',20,-352);scroll:SetSize(700,78);scroll:EnableMouseWheel(true)
 local fill=scroll:CreateTexture(nil,'BACKGROUND');fill:SetAllPoints();fill:SetColorTexture(0.025,0.025,0.035,1)
 local box=CreateFrame('EditBox',nil,scroll);f.input=box
 box:SetSize(700,78);box:SetMultiLine(true);box:SetAutoFocus(false)
 box:SetFontObject(GameFontHighlight);box:SetTextInsets(10,10,7,7);box:SetMaxLetters(400)
 scroll:SetScrollChild(box)
 local measure=card:CreateFontString(nil,'ARTWORK','GameFontHighlight')
 measure:SetWidth(680);measure:SetWordWrap(true);measure:Hide()
 local function move(offset)
  scroll:SetVerticalScroll(math.max(0,math.min(scroll:GetVerticalScrollRange(),offset)))
 end
 box:SetScript('OnTextChanged',function(self)
  measure:SetText(M.Plain(self:GetText())..'\n ')
  self:SetHeight(math.max(78,measure:GetStringHeight()+16))
  title:SetText('Моё описание  •  '..self:GetNumLetters()..' / 400')
 end)
 scroll:SetScript('OnMouseWheel',function(_,delta) move(scroll:GetVerticalScroll()-delta*34) end)
 box:SetScript('OnCursorChanged',function(_,_,y,_,height)
  local top=math.abs(y);local pos=scroll:GetVerticalScroll()
  if top<pos then move(top) elseif top+height>pos+78 then move(top+height-78) end
 end)
 local hint=text(card,'',20,-439,12,698)
 f.hint=hint;hint.maxSize=15
 local privacy='Видно только вам на этом персонаже. Гильдейская заметка не изменится.'
 local function counts()
  local n=0
  for _,c in pairs(f.checks) do
   if c:GetChecked() then
    n=n+1;c.stripe:SetColorTexture(0.22,0.76,0.59,0.18)
   else c.stripe:SetColorTexture(1,1,1,0.035) end
  end
  heading:SetText('Профессии  •  отмечено '..n)
 end
 for _,c in pairs(f.checks) do
  c:SetScript('OnClick',counts)
  c.caption:SetScript('OnClick',function()
   c:SetChecked(not c:GetChecked());counts()
  end)
 end
 local function close()
  f:Hide();box:ClearFocus();box:SetText('');f.guild=nil;f.member=nil
 end
 f.close=close
 page:HookScript('OnHide',close)
 box:SetScript('OnEscapePressed',function(self) self:ClearFocus() end)
 f.clear=button(card,'Очистить поля',20,-472,198,function()
  for _,c in pairs(f.checks) do c:SetChecked(false) end
  box:SetText('');counts()
 end)
 f.cancel=button(card,'Отмена',390,-472,140,close)
 f.save=button(card,'Сохранить',540,-472,180,function()
  local jobs={}
  for key,c in pairs(f.checks) do jobs[key]=c:GetChecked() end
  if not U.writable or not P.Save(f.guild,f.member,jobs,box:GetText()) then
   hint:SetText('Не удалось сохранить. Проверьте состав и версию данных.');return
  end
  close();U.RefreshRoster();U.Paint();U.Status('Карточка сохранена только у вас.')
 end)
 f.save.selected=true
 function f.open(row)
  if not U.writable or not unique(A.guild,row.name) then
   U.Status('Карточка недоступна. Проверьте состав и версию настроек.');return
  end
  local rows=bucket(A.guild)
  local data=rows and rows[row.name]
  if not supported(A.guild) or (data~=nil and not valid(data)) then
   U.Status('Формат карточки не поддерживается. Данные сохранены без изменений.');return
  end
  if U.openPicker then U.openPicker:Hide() end
  U.search:ClearFocus();GameTooltip:Hide()
  f.guild=A.guild;f.member=row.name;f.save:SetEnabled(true)
  name:SetText(M.Plain(row.name..'   /   '..row.className..'   /   '..row.rank))
  official:SetText('Заметка гильдии: '..M.Plain(row.note~='' and row.note or 'не задана'))
  for key,c in pairs(f.checks) do c:SetChecked(data and data.jobs[key]==true or false) end
  counts();box:SetText(data and data.description or '');box:SetCursorPosition(0);move(0)
  hint:SetText(privacy)
  f:Show();U.Paint()
 end
 function f.validate()
  if not f.member then return end
  if f.guild~=A.guild then close();return end
  local row=unique(f.guild,f.member)
  f.save:SetEnabled(row~=nil and U.writable)
  if row then
   official:SetText('Заметка гильдии: '..M.Plain(row.note~='' and row.note or 'не задана'))
   hint:SetText(privacy)
  else hint:SetText('Участника нет в составе. Сохранение приостановлено.') end
 end
end
return P
