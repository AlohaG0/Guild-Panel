-- Local cards. Only the user-selected profession marks can be copied as GP1.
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
-- GP1 bits have fixed meanings even if the display order of P.jobs changes.
local bits={alchemy=1,mining=2,engineering=4,leather=8,smith=16,cooking=32,
 enchant=64,aid=128,tailoring=256,fishing=512,skinning=1024,herbs=2048}
local function mask(jobs)
 local value=0
 for key,bit in pairs(bits) do if jobs[key]==true then value=value+bit end end
 return value
end
local function marked(value,key) return math.floor(value/bits[key])%2==1 end
local function validMask(n) return type(n)=='number' and n>0 and n<4096 and n%1==0 end
local function imports(guild)
 if not supported(guild) then return end
 local all=GuildPanelMemberCards and GuildPanelMemberCards.imports
 if all==nil then return {} end
 if type(all)=='table' and (all[guild]==nil or type(all[guild])=='table') then return all[guild] or {} end
end
local function combined(jobs,received)
 local selected,full,short,extra={},{},{},{}
 for _,job in ipairs(P.jobs) do
  local key=job[1]
  local imported=marked(received,key)
  if imported then extra[#extra+1]=job[2] end
  if jobs[key]==true or imported then
   selected[key]=true;full[#full+1]=job[2];short[#short+1]=job[3]
  end
 end
 local summary=table.concat(short,' / ',1,math.min(2,#short))
 if #short>2 then summary=summary..' +'..(#short-2) end
 return {jobs=selected,full=table.concat(full,', '),summary=summary,imported=table.concat(extra,', ')}
end
-- Compare whole words and two-word phrases in public guild notes only. Material
-- names and short codes need a list-like context, not arbitrary prose.
local aliases,shortcuts={},{}
local function addWords(index,key,list)
 for word in list:gmatch('[^,]+') do index[word]=key end
end
for _,job in ipairs(P.jobs) do aliases[M.Fold(job[2])]=job[1] end
addWords(aliases,'alchemy','алхимик,алхимичка,алхим,алхимка,зельевар,варю зелья,alchemy,alchemist')
addWords(aliases,'mining','горняк,рудокоп,майнинг,шахтёр,шахтер,копаю руду,mining,miner')
addWords(aliases,'engineering','инженер,инженерия,инженерка,инжа,инжиниринг,engineering,engineer,engi')
addWords(aliases,'leather','кожевник,кожевня,кожевенное дело,кожевка,кожевничка,leatherworking,leatherworker')
addWords(aliases,'smith','кузнец,кузня,кузнечка,кузнечество,ковка,blacksmith,blacksmithing')
addWords(aliases,'cooking','повар,кулинар,готовка,cook,cooking')
addWords(aliases,'enchant','зачарование,зачарователь,зачарка,нал чар,энчант,энчантинг,энчантер,инчант,enchant,enchanting,enchanter')
addWords(aliases,'aid','первая медпомощь,первая помошь,первая пом,first aid,firstaid')
addWords(aliases,'tailoring','портной,портниха,портняга,портняжка,портняжное,портняжничество,шитье,шитьё,шью сумки,tailoring,tailor')
addWords(aliases,'fishing','рыбалка,рыбак,рыболов,рыболовство,fishing')
addWords(aliases,'skinning','снятие шкурок,снимаю шкуры,свежевание,скиннинг,скининг,шкуродёр,шкуродер,шкурник,skinning,skinner')
addWords(aliases,'herbs','травник,травница,травничка,травнич,сбор трав,собираю травы,гербализм,herbalism,herbalist')
addWords(shortcuts,'alchemy','алх,алха,alch')
addWords(shortcuts,'mining','гд,горное,горка,горн,руда,mine')
addWords(shortcuts,'engineering','инж,eng')
addWords(shortcuts,'leather','кожа,кожев,кож,lw')
addWords(shortcuts,'smith','куз,кз,бс,bs')
addWords(shortcuts,'cooking','кулин,кулинарка')
addWords(shortcuts,'enchant','чары,энч,инч,зачар,наложка,ench')
addWords(shortcuts,'aid','пп,бинты,fa')
addWords(shortcuts,'tailoring','портн,портняж,ткань')
addWords(shortcuts,'fishing','рыбка,рыба,fish')
addWords(shortcuts,'skinning','шкуры,шкурки,скин,skin')
addWords(shortcuts,'herbs','трава,травы,трав,травка,герба,herb,herbs')
local ignore,block={},{}
addWords(ignore,true,'и,с,проф,профа,профы,профи,профессии,профессия,мои,я,основа,мейн,альт,твинк,дд,хил,танк,пве,пвп,макс,кач,качаю,скилл,and,profs,prof,professions,max,main,alt')
addWords(block,true,'не,нет,без,был,была,бывший,бросил,убрал,скинул,ищу,ищем,поиск,нужен,нужны,нужна,нужно,надо,кто,куплю,продам,покупаю,продаю,обменяю,возьму,хочу,планирую,планы,ищет,lf,lfm,wtb,wts,need,looking,want,no,not')
local function scanClause(part,found,blocked)
 local words={}
 for token in part:gmatch('[a-z\128-\255]+') do
  if block[token] then return true end
  words[#words+1]=token
 end
 if blocked then return true end
 local i,plain,weak=1,true,{}
 while i<=#words do
  local word=words[i]
  local pair=words[i+1] and aliases[word..' '..words[i+1]]
  local key=pair or aliases[word]
  if key then found[key]=true
  elseif shortcuts[word] then weak[shortcuts[word]]=true
  elseif not ignore[word] then plain=false end
  i=i+(pair and 2 or 1)
 end
 if plain then for key in pairs(weak) do found[key]=true end end
 return false
end
function P.FromNote(note)
 if (issecretvalue and issecretvalue(note)) or type(note)~='string' or note=='' or #note>2048 then return end
 if note:find('|H[^|]+|h') or note:find('|[TAK][^|]+|[tak]') then return end
 local s=M.Fold(note):gsub('|c%x%x%x%x%x%x%x%x',' '):gsub('|r',' ')
 s=s:gsub('г[/%.]д%.?','гд')
 s=s:gsub('https?://%S+',' '):gsub('www%.%S+',' ')
 -- Lua 5.1 character classes are byte-oriented. Keep Cyrillic intact and
 -- treat Unicode bullets, dashes and other scripts as word boundaries.
 s=s:gsub('[\194-\244][\128-\191]*',function(c)
  if c:byte()==208 or c:byte()==209 then return c end
  return ' '
 end)
 local found={}
 for sentence in s:gmatch('[^;.!\n\r]+') do
  if not sentence:find('?',1,true) then
   local blocked=false
   for part in sentence:gmatch('[^,]+') do blocked=scanClause(part,found,blocked) end
  end
 end
 if next(found) then return combined(found,0) end
end
-- Reuse the result while filtering the same roster. Never store guesses on
-- shared chat rows or in SavedVariables. A changed note invalidates its entry.
local noteCache=setmetatable({},{__mode='k'})
local function fromRow(row)
 local note=row.note
 if (issecretvalue and issecretvalue(note)) or type(note)~='string' or note=='' then return end
 local cached=noteCache[row]
 if not cached or cached.note~=note then
  cached={note=note,guess=P.FromNote(note)}
  noteCache[row]=cached
 end
 return cached.guess
end
function P.Save(guild,name,jobs,description,clearImport)
 if not unique(guild,name) or type(jobs)~='table' or type(description)~='string'
    or #description>1600 or #(description:gsub('[\128-\191]',''))>400 then return false end
 local received=imports(guild)
 if clearImport and (not received or not validMask(received[name])) then return false end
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
 if clearImport then received[name]=nil end
 return true
end

-- Keep private fields out of A.rows, which is also used for chat and mentions.
function P.Index(guild,roster)
 local rows=bucket(guild) or {}
 local received=imports(guild) or {}
 local byRow={}
 local names={}
 for _,r in ipairs(roster) do names[r.name]=(names[r.name] or 0)+1 end
 for _,r in ipairs(roster) do
  local data=rows[r.name]
  local value=received[r.name]
  local guess=fromRow(r)
  if names[r.name]==1 and (data==nil or valid(data)) and (data or validMask(value) or guess) then
   local card=combined(data and data.jobs or {},validMask(value) and value or 0)
   card.guess=guess
   card.description=data and data.description or ''
   byRow[r]=card
  end
 end
 return byRow
end

-- Only compare encoded names against the public roster. Never evaluate pasted text
-- or use an untrusted name as a saved key. The checksum detects copy errors only.
local function encode(s)
 return (s:gsub('[%%;=!|%c]',function(c) return string.format('%%%02X',c:byte()) end))
end
local function rosterKeys(guild)
 if type(guild)~='string' or guild=='' or guild~=A.guild or #A.rows==0 or not supported(guild) then return end
 local keys={}
 for _,row in ipairs(A.rows) do
  local key=encode(row.name)
  if keys[key]~=nil then keys[key]=false else keys[key]=row.name end
 end
 return keys
end
local function checksum(s)
 local n=0
 for i=1,#s do n=(n*31+s:byte(i))%1000000007 end
 return string.format('%08x',n)
end
local unavailable='Проверьте гильдию, состав и версию сохранений.'
local invalid='Код повреждён или имеет другой формат. Скопируйте его целиком.'
P.codeLimit=12000
function P.Export(guild,onlyName)
 local keys=rosterKeys(guild)
 if not keys then return nil,unavailable end
 local rows,entries=bucket(guild) or {},{}
 for key,name in pairs(keys) do
  local data=name and rows[name]
  if (not onlyName or onlyName==name) and valid(data) then
   local n=mask(data.jobs)
   if n>0 then entries[#entries+1]=key..'='..string.format('%03x',n)..';' end
  end
 end
 if #entries==0 then return nil,'Нет сохранённых ручных отметок у участников с уникальным именем.' end
 table.sort(entries)
 local header='GP1;'..encode(guild)..';'
 local pages,parts,size={},{header},#header
 local function finish()
  local body=table.concat(parts)
  pages[#pages+1]={code=body..'!'..checksum(body),count=#parts-1}
  parts={header};size=#header
 end
 for _,entry in ipairs(entries) do
  if #header+#entry+9>P.codeLimit then return nil,invalid end
  if size+#entry+9>P.codeLimit then finish() end
  parts[#parts+1]=entry;size=size+#entry
 end
 finish()
 return pages
end
function P.Preview(guild,input)
 if (issecretvalue and issecretvalue(input)) or type(input)~='string' or #input>P.codeLimit+256 then return nil,invalid end
 local first=input:find('%S')
 if not first then return nil,invalid end
 local code=input:sub(first,-input:reverse():find('%S'))
 local body=code:sub(1,-10)
 if #code>P.codeLimit or code:sub(-9)~='!'..checksum(body) or body:sub(-1)~=';' then return nil,invalid end
 local source,entries=body:match('^GP1;([^;]+);(.+)$')
 if not source then return nil,invalid end
 local keys=rosterKeys(guild)
 local received=imports(guild)
 if not keys or not received then return nil,unavailable end
 if source~=encode(guild) then return nil,'Этот код создан для другой гильдии.' end
 local manual=bucket(guild) or {}
 local plan={guild=guild,code=code,changed=0,same=0,skipped=0,updates={},lines={}}
 local seen,count={},0
 for entry in entries:gmatch('([^;]*);') do
  count=count+1
  local key,value=entry:match('^([^=]+)=(%x%x%x)$')
  local n=value and tonumber(value,16)
  if not key or seen[key] or not validMask(n) or count>1000 then return nil,invalid end
  seen[key]=true
  local name=keys[key]
  if not name then plan.skipped=plan.skipped+1
  elseif manual[name]~=nil and not valid(manual[name]) then return nil,unavailable
  elseif received[name]~=nil and not validMask(received[name]) then return nil,unavailable
  elseif received[name]==n then plan.same=plan.same+1
  else
   plan.changed=plan.changed+1
   plan.updates[name]=n
   plan.lines[#plan.lines+1]=name..' — '..combined({},n).full
  end
 end
 if count==0 then return nil,invalid end
 return plan
end
function P.Apply(guild,input,preview)
 -- Reparse and recheck the roster before a single write. A refresh can change
 -- which exact names are unique while the confirmation is on screen.
 local plan,err=P.Preview(guild,input)
 if not plan then return false,err end
 local again='Состав или код изменился. Повторите проверку.'
 if not preview or preview.guild~=guild or preview.code~=plan.code or plan.changed==0
    or preview.changed~=plan.changed or preview.same~=plan.same then return false,again end
 for name,n in pairs(plan.updates) do if preview.updates[name]~=n then return false,again end end
 local updated={}
 for name,n in pairs(imports(guild)) do updated[name]=n end
 for name,n in pairs(plan.updates) do updated[name]=n end
 if not GuildPanelMemberCards then GuildPanelMemberCards={version=1,guilds={}} end
 local db=GuildPanelMemberCards
 db.imports=db.imports or {};db.imports[guild]=updated
 return true,'Обновлено карточек: '..plan.changed..'. Ручные отметки и описания сохранены.'
end

function P.Editor(U,page,text,button,surface)
 local f=CreateFrame('Frame',nil,page)
 U.memberCard=f
 f:SetAllPoints();f:SetFrameStrata('FULLSCREEN_DIALOG');f:SetFrameLevel(350)
 f:EnableMouse(true);f:Hide()
 local cover=f:CreateTexture(nil,'BACKGROUND')
 cover:SetAllPoints();cover:SetColorTexture(0.02,0.02,0.03,0.94)
 local card=CreateFrame('Frame',nil,f)
 card:SetSize(740,520);card:SetPoint('CENTER');surface(card,true)
 local band=card:CreateTexture(nil,'BORDER')
 band:SetPoint('TOPLEFT');band:SetPoint('TOPRIGHT');band:SetHeight(3)
 f.band=band
 local name=text(card,'',20,-14,19,493)
 name:SetWordWrap(false)
 local official=text(card,'',20,-49,13,697)
 official:SetHeight(36);official.maxSize=14
 local heading=text(card,'Профессии',20,-88,15,680)
 heading.maxSize=16
 f.checks={}
 for i,job in ipairs(P.jobs) do
  local key=job[1]
  local x=18+math.floor((i-1)/6)*354
  local y=-107-((i-1)%6)*28
  local check=CreateFrame('CheckButton',nil,card,'UICheckButtonTemplate')
  check:SetSize(28,28);check:SetPoint('TOPLEFT',x,y)
  local stripe=card:CreateTexture(nil,'BORDER')
  stripe:SetPoint('TOPLEFT',x,y);stripe:SetSize(334,28)
  check.stripe=stripe
  local caption=CreateFrame('Button',nil,card)
  caption:SetPoint('TOPLEFT',x+28,y);caption:SetSize(306,28)
  check.caption=caption
  local label=text(caption,job[2],6,-5,13,298)
  label:SetWordWrap(false);label.maxSize=14
  check.title=label;check.job=job[2]
  f.checks[key]=check
 end
 f.auto=text(card,'',20,-275,13,700)
 f.auto.maxSize=14;f.auto:SetHeight(48);f.auto:SetWordWrap(true)
 local title=text(card,'Моё описание',20,-327,15,685)
 title.maxSize=16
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
 local privacy='Галочки — ваши отметки. Код и заметка гильдии не меняют их и ваше описание.'
 local function counts()
  local n,jobs=0,{}
  local received=f.drop and 0 or f.received
  for key,c in pairs(f.checks) do
   local source=marked(received,key) and '  |cff71d8c4•  код|r' or ''
   if f.guess and f.guess.jobs[key] then source=source..'  |cff9ecce5•  из заметки|r' end
   c.title:SetText(c.job..source)
   if c:GetChecked() then
    jobs[key]=true;n=n+1
    if U.settings.theme=='headhunter' then c.stripe:SetColorTexture(0.54,0.08,0.06,0.42)
    else c.stripe:SetColorTexture(0.22,0.76,0.59,0.18) end
   else c.stripe:SetColorTexture(1,1,1,0.035) end
  end
  heading:SetText('Профессии  •  вручную отмечено '..n)
  if f.guess then for key in pairs(f.guess.jobs) do jobs[key]=true end end
  local full=combined(jobs,received).full
  f.auto:SetText('|cffffcc70Автозаметка|r  •  '..(full=='' and 'Профессии пока не указаны' or full))
  f.removeImport:SetShown(f.received>0)
  f.removeImport.label:SetText(f.drop and 'Вернуть импорт' or 'Убрать импорт')
 end
 for _,c in pairs(f.checks) do
  c:SetScript('OnClick',counts)
  c.caption:SetScript('OnClick',function()
   c:SetChecked(not c:GetChecked());counts()
  end)
 end
 local function close()
  if f.member and U.copyWindow then U.copyWindow:Hide() end
  f:Hide();box:ClearFocus();box:SetText('');f.guild=nil;f.member=nil
  f.auto:SetText('');f.received=0;f.drop=false;f.guess=nil
 end
 f.close=close
 page:HookScript('OnHide',close)
 box:SetScript('OnEscapePressed',function(self) self:ClearFocus() end)
 f.export=button(card,'Код игрока',530,-10,190,function()
  local pages=P.Export(f.guild,f.member)
  if not pages then hint:SetText('Сначала сохраните свои отметки профессий.');return end
  U.CopyText(pages[1].code,'Профессии игрока • сохранённые ручные отметки')
 end)
 f.export.label.maxSize=15
 f.clear=button(card,'Очистить поля',20,-472,170,function()
  for _,c in pairs(f.checks) do c:SetChecked(false) end
  box:SetText('');counts()
 end)
 f.removeImport=button(card,'Убрать импорт',201,-472,174,function()
  f.drop=not f.drop;counts()
 end)
 f.clear.label.maxSize=15;f.removeImport.label.maxSize=15
 f.cancel=button(card,'Отмена',390,-472,140,close)
 f.save=button(card,'Сохранить',540,-472,180,function()
  local jobs={}
  for key,c in pairs(f.checks) do jobs[key]=c:GetChecked() end
  if not U.writable or not P.Save(f.guild,f.member,jobs,box:GetText(),f.drop) then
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
  f.guess=fromRow(row)
  local received=(imports(f.guild) or {})[row.name]
  f.received=validMask(received) and received or 0;f.drop=false
  f.export:SetEnabled(data~=nil and mask(data.jobs)>0)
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
   local guess=fromRow(row)
   if guess~=f.guess then f.guess=guess;counts() end
   official:SetText('Заметка гильдии: '..M.Plain(row.note~='' and row.note or 'не задана'))
   hint:SetText(privacy)
  else hint:SetText('Участника нет в составе. Сохранение приостановлено.') end
 end
end
return P
