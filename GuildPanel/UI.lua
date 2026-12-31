local M,A,P=GuildPanelModel,GuildPanelClient,GuildPanelMembers
local U={tab='overview',query='',online=false,sort='name',descending=false,page=1,fonts={},surfaces={},buttons={}}
GuildPanelUI=U
local stockLauncherIcon=M.Logos[1][3]
local palettes={
 headhunter={bg={0.035,0.031,0.034},panel={0.088,0.075,0.079},accent={0.98,0.76,0.45},muted={0.78,0.70,0.63}},
 dark={bg={0.035,0.045,0.065},panel={0.065,0.08,0.11},accent={0.32,0.77,0.87},muted={0.60,0.67,0.74}},
 azeroth={bg={0.075,0.06,0.04},panel={0.13,0.105,0.065},accent={0.91,0.72,0.34},muted={0.72,0.67,0.56}},
 forever={bg={0.045,0.04,0.035},panel={0.055,0.075,0.10},accent={1,0.82,0.23},muted={0.73,0.69,0.54}},
}
local function text(parent,value,x,y,size,width)
 local f=parent:CreateFontString(nil,'OVERLAY','GameFontHighlight')
 f:SetPoint('TOPLEFT',x,y);f:SetJustifyH('LEFT');f:SetJustifyV('TOP')
 if width then f:SetWidth(width) end
 f:SetText(value or '');f.baseSize=size or 14
 U.fonts[#U.fonts+1]=f
 return f
end
local function surface(parent,framed)
 local t=parent:CreateTexture(nil,'BACKGROUND');t:SetAllPoints();U.surfaces[#U.surfaces+1]=t
 if framed then
  local iron=parent:CreateTexture(nil,'BACKGROUND',nil,1);iron:SetAllPoints()
  iron:SetTexture('Interface\\AddOns\\GuildPanel\\BloodIron.tga');iron:SetAlpha(0.43)
  U.innerFrames[#U.innerFrames+1]=iron
 end
 return t
end
local function button(parent,label,x,y,w,callback)
 local b=CreateFrame('Button',nil,parent);b:SetSize(w,32);b:SetPoint('TOPLEFT',x,y)
 b.bg=b:CreateTexture(nil,'BACKGROUND');b.bg:SetAllPoints()
 b.label=text(b,label,12,-8,13,w-24)
 b:SetScript('OnClick',callback)
 b:SetScript('OnEnter',function(self)
  if U.settings.theme=='headhunter' then self.bg:SetColorTexture(0.46,0.092,0.083,0.84)
  elseif U.settings.theme=='forever' then self.bg:SetAlpha(0.8)
  else self.bg:SetColorTexture(0.4,0.3,0.6,0.65) end
 end)
 b:SetScript('OnLeave',function() U.Paint() end)
 U.buttons[#U.buttons+1]=b
 return b
end
local function picker(parent,label,x,y,width,options,choose)
 local control,menu
 local page=1
 local entries={}
 local function populate()
  entries=options()
  local pages=math.max(1,math.ceil(#entries/8))
  page=math.max(1,math.min(page,pages))
  for i,row in ipairs(control.menuRows) do
   local option=entries[(page-1)*8+i];row.option=option
   if option then row.label:SetText(M.Plain(option.label));row:Show() else row:Hide() end
  end
  control.menuPage.label:SetText(page..' / '..pages)
 end
 control=button(parent,label,x,y,width,function()
  if menu:IsShown() then menu:Hide();return end
  if U.openPicker then U.openPicker:Hide() end
  page=1;populate();U.Paint();menu:Show();U.openPicker=menu
 end)
 control.label:SetWordWrap(false)
 menu=CreateFrame('Frame',nil,control)
 menu:SetPoint('TOPLEFT',control,'BOTTOMLEFT',0,-3);menu:SetSize(math.max(260,width),310)
 menu:SetFrameStrata('DIALOG');menu:SetFrameLevel(300);menu:EnableMouse(true)
 local bg=menu:CreateTexture(nil,'BACKGROUND');bg:SetAllPoints();bg:SetColorTexture(0.04,0.035,0.06,1)
 control.menuRows={}
 for i=1,8 do
  local row=button(menu,'',5,-5-(i-1)*32,math.max(260,width)-10,function(self)
   if not self.option then return end
   menu:Hide();choose(self.option.key)
  end)
  row.label:SetWordWrap(false);control.menuRows[i]=row
 end
 button(menu,'<',5,-269,55,function() page=page-1;populate() end)
 control.menuPage=button(menu,'',65,-269,125,function() menu:Hide() end)
 button(menu,'>',195,-269,55,function() page=page+1;populate() end)
 control:SetScript('OnHide',function() menu:Hide() end)
 menu:Hide()
 return control
end
local function hunterFrame(f)
 -- Slice the metal rim separately so the blood ends above the page at any size.
 local function slice(top,bottom,y,h)
  local t=f:CreateTexture(nil,'BACKGROUND',nil,1)
  t:SetTexture('Interface\\AddOns\\GuildPanel\\BloodIron.tga')
  t:SetTexCoord(0,1,top/1024,bottom/1024)
  if y then
   t:SetPoint('TOPLEFT',0,-y);t:SetPoint('TOPRIGHT',0,-y);t:SetHeight(h)
  elseif h then
   t:SetPoint('BOTTOMLEFT');t:SetPoint('BOTTOMRIGHT');t:SetHeight(h)
  else
   t:SetPoint('TOPLEFT',0,-108);t:SetPoint('BOTTOMRIGHT',0,132)
  end
  return t
 end
 U.iron={slice(0,75,0,50),slice(75,260,50,58),slice(260,822),slice(822,1024,nil,132)}
 U.trim={}
 local function rule(x,y,w,h,r,g,b,a)
  local t=f:CreateTexture(nil,'BORDER');t:SetColorTexture(r,g,b,a)
  t:SetPoint('TOPLEFT',x,-y)
  if w then t:SetWidth(w) else t:SetPoint('TOPRIGHT',-26,-y) end
  if h then t:SetHeight(h) else t:SetPoint('BOTTOMLEFT',x,44) end
  U.trim[#U.trim+1]=t
 end
 rule(204,64,1,nil,0.65,0.44,0.28,0.55)
 rule(205,64,1,nil,0,0,0,0.8)
 rule(222,92,nil,1,0.62,0.41,0.26,0.53)
 rule(222,91,102,2,0.78,0.13,0.12,1)
end
local function paintHunterButton(b,active)
 if b==U.launcher then return end
 if b.listRow then
  if b.rowIndex then
   if b.member and b.member.name==U.selected then b.bg:SetColorTexture(0.34,0.09,0.085,0.85)
   else b.bg:SetColorTexture(0.22,0.205,0.20,b.rowIndex%2==1 and 0.36 or 0.15) end
  end
  return
 end
 if not b.metal then
  local lip=b:CreateTexture(nil,'BORDER')
  lip:SetPoint('TOPLEFT');lip:SetPoint('TOPRIGHT');lip:SetHeight(1)
  local foot=b:CreateTexture(nil,'BORDER')
  foot:SetPoint('BOTTOMLEFT');foot:SetPoint('BOTTOMRIGHT');foot:SetHeight(1)
  foot:SetColorTexture(0,0,0,0.92)
  b.metal={lip,foot}
  if b.tab then
   local line=b:CreateTexture(nil,'BORDER')
   line:SetPoint('TOPLEFT');line:SetPoint('BOTTOMLEFT');line:SetWidth(3)
   local diamond=b:CreateTexture(nil,'ARTWORK')
   diamond:SetSize(6,6);diamond:SetPoint('LEFT',14,0);diamond:SetRotation(math.pi/4)
   b.metal[3]=line;b.metal[4]=diamond
  end
 end
 for _,t in ipairs(b.metal) do t:Show() end
 b.metal[1]:SetColorTexture(0.86,0.63,0.40,active and 0.9 or 0.31)
 if b.tab then
  b.label:ClearAllPoints();b.label:SetPoint('LEFT',29,0);b.label:SetWidth(132)
  b.label:SetJustifyH('LEFT');b.label:SetJustifyV('MIDDLE')
  b.metal[3]:SetColorTexture(0.90,0.115,0.10,active and 1 or 0.14)
  b.metal[4]:SetColorTexture(1,0.73,0.39,active and 1 or 0.55)
 elseif not b.compactHeader then
  b.label:ClearAllPoints();b.label:SetPoint('CENTER')
  b.label:SetWidth(b:GetWidth()-10);b.label:SetJustifyH('CENTER');b.label:SetJustifyV('MIDDLE')
 end
 if active then b.bg:SetColorTexture(0.40,0.064,0.064,0.96)
 elseif b.tab then b.bg:SetColorTexture(0.15,0.111,0.108,0.7)
 elseif b.compactHeader then b.bg:SetColorTexture(0.20,0.125,0.11,0.97)
 else b.bg:SetColorTexture(0.18,0.143,0.138,0.94) end
end
-- A selected header reserves the right edge for the arrow in every theme.
local function headerWidth(b)
 return b:GetWidth()-(b.selected and 22 or 10)
end
local function paintForeverButton(b,active)
 if not b.foreverBorder then
  b.foreverBorder=b:CreateTexture(nil,'BACKGROUND',nil,-1)
  b.foreverBorder:SetAllPoints()
  b.foreverBorder:Hide()
 end
 if not b.foreverBorder:IsShown() then
  b.bg:ClearAllPoints()
  b.bg:SetPoint('TOPLEFT',1,-1);b.bg:SetPoint('BOTTOMRIGHT',-1,1)
  b.label:ClearAllPoints()
  b.label:SetPoint('CENTER',b,'CENTER')
  b.label:SetWidth(b.compactHeader and headerWidth(b) or b:GetWidth()-12)
  b.label:SetJustifyH('CENTER');b.label:SetJustifyV('MIDDLE')
  b.foreverBorder:Show()
 end
 if b.compactHeader then b.label:SetPoint('CENTER',b,'CENTER',b.selected and -6 or 0,0) end
 if active then
  b.foreverBorder:SetColorTexture(0.82,0.58,0.28,1)
  b.bg:SetColorTexture(0.40,0.095,0.065,1)
 else
  b.foreverBorder:SetColorTexture(0.47,0.32,0.20,1)
  b.bg:SetColorTexture(0.25,0.052,0.038,1)
 end
end
local function playAnnouncement()
 if U.settings.muteAnnouncements then return false end
 local play=C_Sound and C_Sound.PlaySound or PlaySound
 local sound=SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959
 if play then return play(sound) end
end
function U.ShowAnnouncement(message,sender)
 if U.settings.hideAnnouncements then return playAnnouncement() end
 if not U.announcement then
  local popup=CreateFrame('Frame',nil,UIParent,'BackdropTemplate')
  popup:SetSize(420,170)
  popup:SetPoint('TOP',UIParent,'TOP',0,-100)
  popup:SetClampedToScreen(true)
  popup:SetFrameStrata('FULLSCREEN_DIALOG')
  popup:SetBackdrop({edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=15})
  local bg=popup:CreateTexture(nil,'BACKGROUND')
  bg:SetPoint('TOPLEFT',4,-4);bg:SetPoint('BOTTOMRIGHT',-4,4)
  bg:SetColorTexture(0.07,0.045,0.12,1)
  U.announcementTitle=text(popup,'',16,-15,16,346)
  U.announcementTitle:SetTextColor(1,0.82,0.32)
  U.announcementSender=text(popup,'',16,-41,12,385)
  U.announcementText=text(popup,'',16,-64,14,388)
  U.announcementText:SetWordWrap(true)
  local close=button(popup,'X',0,0,32,function() popup:Hide() end)
  close:ClearAllPoints();close:SetPoint('TOPRIGHT',-7,-7)
  U.announcement=popup
  U.Paint()
 end
 U.announcementTitle:SetText(sender and 'Важное сообщение гильдии' or 'Тест оповещения')
 U.announcementSender:SetText(M.Plain(sender or 'Guild Panel'))
 U.announcementText:SetText(M.Plain(message))
 U.announcement:Show()
 return playAnnouncement()
end
local function publicNumber(v)
 if (not issecretvalue or not issecretvalue(v)) and type(v)=='number' then return v end
end
local function samePoint(down)
 local mx,my=GetCursorPosition()
 return publicNumber(mx) and publicNumber(my) and math.abs(mx-down.x)<=2 and math.abs(my-down.y)<=2
end
-- If a click only focused the box, find the nearest insertion boundary on
-- a plain line. Leave markup, soft wraps and horizontal panning to WoW.
local function clickOffset(box,scroll,mx,my)
 local value=box:GetText()
 if (issecretvalue and issecretvalue(value)) or not value or value=='' or value:find('[|\r\t]') then return end
 local view=scroll or box
 local left,top=publicNumber(view:GetLeft()),publicNumber(view:GetTop())
 local scale=publicNumber(box:GetEffectiveScale())
 if not left or not top or not scale or scale<=0 then return end
 local l,r,t=box:GetTextInsets()
 local px=mx/scale-left-l
 local measure=box.clickMeasure
 if not measure then
  measure=box:CreateFontString(nil,'BACKGROUND')
  measure:Hide();box.clickMeasure=measure
 end
 measure:SetFontObject(box:GetFontObject())
 local start=1
 if scroll then
  local lines=publicNumber(box:GetNumLines())
  measure:SetText('Mg')
  local pitch=measure:GetLineHeight()+box:GetSpacing()
  if pitch<=0 or lines~=1+select(2,value:gsub('\n','')) then return end
  local py=top-my/scale-t+scroll:GetVerticalScroll()
  for i=1,math.max(0,math.floor(py/pitch)) do
   local newline=value:find('\n',start,true)
   if not newline then return #value end
   start=newline+1
  end
 end
 local line=value:sub(start,(value:find('\n',start,true) or #value+1)-1)
 local width=publicNumber(measure:GetUnboundedStringWidthForText(line))
 if not width or (width<=0 and line~='') or width>box:GetWidth()-l-r then return end
 if px<=0 then return start-1 end
 if px>=width then return start-1+#line end
 -- SetCursorPosition uses byte offsets. Never split a Cyrillic letter.
 local boundaries={0}
 for last in line:gmatch('[^\128-\191][\128-\191]*()') do
  boundaries[#boundaries+1]=last-1
 end
 local lo,hi,a,b=1,#boundaries,0,width
 while hi-lo>1 do
  local mid=math.floor((lo+hi)/2)
  local x=publicNumber(measure:GetUnboundedStringWidthForText(line:sub(1,boundaries[mid])))
  if not x then return end
  if x<px then lo,a=mid,x else hi,b=mid,x end
 end
 return start-1+boundaries[px-a<b-px and lo or hi]
end
-- Use the client's insertion rectangle. A child of the editor follows
-- scrolling and clipping without intercepting mouse clicks.
function U.AttachCaret(box,scroll)
 local interval=0.5
 box:EnableMouse(true)
 if box.SetAltArrowKeyMode then box:SetAltArrowKeyMode(false) end
 box:SetBlinkSpeed(interval)
 local caret=CreateFrame('Frame',nil,box)
 box.caret=caret
 caret:EnableMouse(false);caret:Hide()
 local bar=caret:CreateTexture(nil,'OVERLAY')
 caret.bar=bar
 bar:SetAllPoints(caret);bar:SetColorTexture(1,0.82,0.30,1)
 local elapsed=0
 caret:SetScript('OnUpdate',function(_,dt)
  elapsed=(elapsed+dt)%(2*interval)
  local lit=elapsed<interval
  if bar:IsShown()~=lit then bar:SetShown(lit) end
 end)
 local x,y,height=0,0,14
 local press
 local function place(follow)
  -- OnCursorChanged is relative to the text. A click into an existing
  -- note may start on any line, without an initial event at (0, 0).
  local left,right,top,bottom=box:GetTextInsets()
  local px=math.max(left,math.min(left+x,box:GetWidth()-math.max(2,right)))
  local py=top+(scroll and y or math.max(0,(box:GetHeight()-top-bottom-height)/2))
  caret:ClearAllPoints();caret:SetPoint('TOPLEFT',box,'TOPLEFT',px,-py)
  caret:SetSize(2,height)
  if not caret:IsShown() then caret:Show() end
  if scroll and follow then
   local offset,view=scroll:GetVerticalScroll(),scroll:GetHeight()
   if py<offset then scroll:SetVerticalScroll(math.max(0,py-2))
   elseif py+height>offset+view then
    scroll:SetVerticalScroll(math.min(scroll:GetVerticalScrollRange(),py+height-view+2))
   end
  end
 end
 box:HookScript('OnCursorChanged',function(self,cx,cy,_,h)
  if issecretvalue and (issecretvalue(cx) or issecretvalue(cy) or issecretvalue(h)) then
   press=nil;caret:Hide();return
  end
  if not cx or not cy or not h or h<=0 then return end
  local nextY=math.max(0,-cy)
  local moved=x~=cx or y~=nextY
  x,y,height=cx,nextY,h
  if press and moved and not samePoint(press) then press=nil end
  if self:HasFocus() then place(moved and not press) end
 end)
 box:HookScript('OnEditFocusGained',function(self)
  local pos=self:GetCursorPosition()
  if issecretvalue and issecretvalue(pos) then return end
  if pos==0 then x,y=0,0 end
  -- Typing and cursor notifications must not restart the blink timer.
  elapsed=0;bar:Show()
  -- Focus can precede the native click. The old line may now be offscreen.
  place(false)
 end)
 box:HookScript('OnMouseDown',function(self,button)
  press=nil
  if button~='LeftButton' then return end
  if not IsModifierKeyDown() then
   local mx,my=GetCursorPosition()
   if publicNumber(mx) and publicNumber(my) then press={x=mx,y=my} end
  end
  if not self:HasFocus() then self:SetFocus() end
  if press then press.pos=publicNumber(self:GetCursorPosition()) end
  elapsed=0;bar:Show()
 end)
 box:HookScript('OnMouseUp',function(self,button)
  local down=press;press=nil
  if not down or button~='LeftButton' or not self:HasFocus() or IsModifierKeyDown() then return end
  if not down.pos or publicNumber(self:GetCursorPosition())~=down.pos or not samePoint(down) then return end
  local pos=clickOffset(self,scroll,down.x,down.y)
  if pos and pos~=down.pos then
   self:ClearHighlightText()
   self:SetCursorPosition(pos)
  end
 end)
 local function hide() press=nil;caret:Hide() end
 box:HookScript('OnEditFocusLost',hide)
 box:HookScript('OnHide',hide)
end
local function edit(parent,x,y,width,placeholder,onChange)
 local e=CreateFrame('EditBox',nil,parent,'InputBoxTemplate');e:SetSize(width,30);e:SetPoint('TOPLEFT',x,y)
 e:SetAutoFocus(false);e:SetMaxLetters(100);e:SetText('')
 -- The stock template selects everything on focus. Keep explicit Select All
 -- actions (rename, copy and export) independent of ordinary mouse clicks.
 e:SetScript('OnEditFocusGained',nil)
 U.AttachCaret(e)
 e:SetScript('OnEscapePressed',function(self) self:ClearFocus() end)
 e:SetScript('OnTextChanged',function(self,user) if user and onChange then onChange(self:GetText()) end end)
 e:SetScript('OnEnter',function() GameTooltip:SetOwner(e,'ANCHOR_TOP');GameTooltip:SetText(placeholder);GameTooltip:Show() end)
 e:SetScript('OnLeave',function() GameTooltip:Hide() end)
 return e
end
local function scrollInput(parent,x,y,width,height,limit)
 local scroll=CreateFrame('ScrollFrame',nil,parent)
 scroll:SetSize(width,height);scroll:SetPoint('TOPLEFT',x,y);scroll:EnableMouseWheel(true)
 local panel=scroll:CreateTexture(nil,'BACKGROUND');panel:SetAllPoints();panel:SetColorTexture(0.08,0.06,0.065,1)
 local box=CreateFrame('EditBox',nil,scroll)
 box:SetSize(width,height);box:SetMultiLine(true);box:SetAutoFocus(false)
 box:SetFontObject(GameFontHighlight);box:SetTextInsets(10,10,8,8);box:SetMaxLetters(limit)
 scroll:SetScrollChild(box)
 local measure=parent:CreateFontString(nil,'ARTWORK','GameFontHighlight')
 measure:SetWidth(width-20);measure:SetWordWrap(true);measure:SetNonSpaceWrap(true);measure:Hide()
 local function move(value)
  scroll:SetVerticalScroll(math.max(0,math.min(scroll:GetVerticalScrollRange(),value)))
 end
 box:SetScript('OnTextChanged',function(self)
  local value=self:GetText()
  if issecretvalue and issecretvalue(value) then return end
  measure:SetText(M.Plain(value)..'\n ')
  self:SetHeight(math.max(height,measure:GetStringHeight()+16))
 end)
 scroll:SetScript('OnMouseWheel',function(_,delta) move(scroll:GetVerticalScroll()-delta*36) end)
 U.AttachCaret(box,scroll)
 return box,scroll
end
function U.CopyText(value,caption)
 if (issecretvalue and issecretvalue(value)) or type(value)~='string' or value=='' then return false end
 if not U.copyWindow then
  local f=CreateFrame('Frame',nil,U.window,'BackdropTemplate');U.copyWindow=f
  f:SetSize(660,330);f:SetPoint('CENTER');f:SetFrameStrata('TOOLTIP');f:EnableMouse(true)
  local bg=f:CreateTexture(nil,'BACKGROUND');bg:SetAllPoints();bg:SetColorTexture(0.035,0.025,0.03,1)
  U.copyTitle=text(f,'',18,-16,18,620);U.copyTitle.maxSize=18
  text(f,'Выделите нужную ссылку или весь текст и нажмите Ctrl+C.',18,-46,13,620)
  local box,scroll=scrollInput(f,18,-78,624,190,16000)
  U.copyInput=box;U.copyScroll=scroll
  box:SetScript('OnEscapePressed',function() f:Hide() end)
  button(f,'Выделить всё',18,-285,190,function() box:SetFocus();box:HighlightText() end)
  button(f,'Закрыть',452,-285,190,function() f:Hide() end)
  f:SetScript('OnHide',function() box:ClearFocus();box:SetText('') end)
 end
 U.copyTitle:SetText(type(caption)=='string' and caption or 'Скопировать ссылки / текст')
 U.copyWindow:Show();U.copyInput:SetText(value);U.copyInput:SetFocus();U.copyInput:HighlightText()
 U.copyScroll:SetVerticalScroll(0)
 U.Paint()
 return true
end
local function paintStepButton(b,enabled,accent)
 b:SetEnabled(enabled)
 local alpha=enabled and 1 or 0.4
 b.horizontal:SetColorTexture(accent[1],accent[2],accent[3],alpha)
 if b.vertical then b.vertical:SetColorTexture(accent[1],accent[2],accent[3],alpha) end
end
local function syncAdjustments()
 local s=U.settings
 local palette=palettes[s.theme]
 local accent=palette.accent
 for key,row in pairs(U.settingsLabels) do
  local v=row.pending or math.floor(s[key]*row.factor+0.5)
  row.value:SetText(v..(row.factor==100 and '%' or ''))
  row.value:SetTextColor(unpack(accent))
  paintStepButton(row.minus,v>row.low,accent)
  paintStepButton(row.plus,v<row.high,accent)
  row.fill:SetColorTexture(accent[1]*0.85,accent[2]*0.71,accent[3]*0.62,1)
  row.thumb:SetColorTexture(accent[1],accent[2],accent[3],1)
  if s.theme=='headhunter' then row.inset:SetColorTexture(0.29,0.055,0.05,1)
  else row.inset:SetColorTexture(palette.panel[1],palette.panel[2],palette.panel[3],1) end
  row.grip:SetColorTexture(accent[1],accent[2],accent[3],1)
  row.fill:SetShown(v>row.low)
  row.fill:SetWidth(math.max(1,(row.slider:GetWidth()-16)*(v-row.low)/(row.high-row.low)))
  if row.current~=v then
   row.current=v
   row.syncing=true;row.slider:SetValue(v);row.syncing=false
  end
 end
end
function U.Paint()
 if not U.window then return end
 local s=U.settings;local p=palettes[s.theme]
 local stockTheme=s.theme=='forever'
 local hunter=s.theme=='headhunter'
 for _,t in ipairs(U.iron) do t:SetShown(hunter);t:SetAlpha(s.opacity) end
 for _,t in ipairs(U.innerFrames) do t:SetShown(hunter) end
 for _,t in ipairs(U.trim) do t:SetShown(hunter) end
 U.background:SetColorTexture(p.bg[1],p.bg[2],p.bg[3],hunter and 0 or s.opacity)
 U.background:SetAlpha(1)
 if stockTheme then
  U.stockChrome:Show()
  U.stockTexture:SetAlpha(0.4*s.opacity)
  if U.window.SetBackdrop then
   U.window:SetBackdrop({edgeFile='Interface\\DialogFrame\\UI-DialogBox-Border',edgeSize=24,insets={left=6,right=6,top=6,bottom=6}})
   U.window:SetBackdropBorderColor(0.85,0.67,0.31,1)
  end
 else
  U.stockChrome:Hide()
  if U.window.SetBackdrop then U.window:SetBackdrop(nil) end
 end
 for _,t in ipairs(U.surfaces) do t:SetColorTexture(p.panel[1],p.panel[2],p.panel[3],0.98) end
 if hunter then U.sideSurface:SetColorTexture(0.052,0.034,0.036,0.35) end
 for _,b in ipairs(U.buttons) do
  local active=b.tab==U.tab or b.theme==s.theme or b.selected
  if not hunter and b.metal and b.metal[1]:IsShown() then
   for _,t in ipairs(b.metal) do t:Hide() end
   if not b.compactHeader then
    b.label:ClearAllPoints();b.label:SetPoint('TOPLEFT',12,-8);b.label:SetWidth(b:GetWidth()-24)
    b.label:SetJustifyH('LEFT');b.label:SetJustifyV('TOP')
   end
  end
  b.bg:SetAlpha(1)
  b.bg:SetTexCoord(0,1,0,1)
  if stockTheme and b.tab then
   if active then b.bg:SetColorTexture(0.09,0.32,0.08,1)
   else b.bg:SetColorTexture(0.10,0.13,0.17,1) end
  elseif stockTheme and not b.listRow and b~=U.launcher then
   paintForeverButton(b,active)
  else
   if b.foreverBorder and b.foreverBorder:IsShown() then
    b.foreverBorder:Hide()
    b.bg:ClearAllPoints();b.bg:SetAllPoints()
    b.label:ClearAllPoints();b.label:SetPoint('TOPLEFT',12,-8)
    b.label:SetWidth(b:GetWidth()-24)
    b.label:SetJustifyH('LEFT');b.label:SetJustifyV('TOP')
   end
   if b.compactHeader then
    b.label:ClearAllPoints();b.label:SetPoint('TOPLEFT',5,-8);b.label:SetWidth(headerWidth(b))
   end
   b.bg:SetColorTexture(p.accent[1],p.accent[2],p.accent[3],active and 0.27 or 0.09)
   if hunter then paintHunterButton(b,active) end
  end
  if b.settingsControl then
   b.label:ClearAllPoints()
   if stockTheme or hunter then b.label:SetPoint('CENTER',b,'CENTER')
   else b.label:SetPoint('TOPLEFT',5,0) end
   b.label:SetSize(b:GetWidth()-10,b:GetHeight())
   b.label:SetJustifyH('CENTER');b.label:SetJustifyV('MIDDLE')
  end
 end
 local font=STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF'
 for _,f in ipairs(U.fonts) do
  local size=f.baseSize+s.font-14
  f:SetFont(font,math.min(size,f.maxSize or size),'');f:SetTextColor(A.Color(f.classToken))
  if hunter and f.baseSize>=18 then f:SetTextColor(0.99,0.87,0.67) end
 end
 if hunter then
  for _,b in ipairs(U.buttons) do
   if b.metal then
    if b.compactHeader or b.tab==U.tab or b.selected or b.theme==s.theme then b.label:SetTextColor(1,0.82,0.56)
    else b.label:SetTextColor(0.94,0.86,0.75) end
   end
  end
  U.brand:SetTextColor(0.98,0.76,0.45)
  U.tagline:SetTextColor(unpack(p.muted))
  U.rosterHint:SetTextColor(unpack(p.muted))
  U.footer:SetTextColor(unpack(p.muted))
 elseif stockTheme then
  for _,b in ipairs(U.buttons) do
   if not b.listRow and b~=U.launcher then b.label:SetTextColor(unpack(p.accent)) end
  end
 end
 if U.memberCard then U.memberCard.band:SetColorTexture(p.accent[1],p.accent[2],p.accent[3],1) end
 U.guildName:SetTextColor(unpack(p.accent));U.section:SetTextColor(unpack(p.accent))
 U.motdTitle:SetTextColor(unpack(p.accent))
 U.motdAccent:SetColorTexture(p.accent[1],p.accent[2],p.accent[3],0.9)
 local crest=M.Logos[M.LogoIndex(s.logo)]
 local wings=crest[1]=='headhunter'
 U.guildCrest:SetTexture(crest[3])
 local crestSize=wings and (hunter and 100 or 92) or 56
 U.guildCrest:SetSize(crestSize,crestSize)
 U.guildCrest:ClearAllPoints()
 U.guildCrest:SetPoint('TOP',0,wings and 0 or -16)
 if s.decor then U.guildCrest:Show() else U.guildCrest:Hide() end
 U.window:SetScale(s.scale)
 syncAdjustments()
 U.chatFrame:SetFont(font,s.font,'')
 if U.launcher then
  U.launcher.icon:SetTexture(s.decor and crest[3] or stockLauncherIcon)
  local size=s.decor and wings and 42 or 34
  U.launcher.icon:SetSize(size,size)
  U.launcher.bg:SetColorTexture(0,0,0,0)
 end
 U.windowClose.label:SetTextColor(unpack(p.accent))
 for _,line in ipairs(U.closeLines) do line:SetColorTexture(p.accent[1],p.accent[2],p.accent[3],0.75) end
 for _,line in ipairs(U.resizeLines) do line:SetColorTexture(p.accent[1],p.accent[2],p.accent[3],0.95) end
end
function U.Status(message) if U.footer then U.footer:SetText(M.Plain(message or A.status)) end end
local function handoff()
 local ok,msg=A.Stock()
 if ok then U.window:Hide() else U.Status(msg) end
end
local function layoutTabs()
 local hidden=U.settings.hiddenTabs
 local index=0
 for _,item in ipairs(M.Tabs) do
  local key=item[1]
  local b=U.tabButtons[key]
  local visible=not hidden[key]
  b:SetShown(visible)
  if visible and key~='about' then
   b:ClearAllPoints();b:SetPoint('TOPLEFT',10,-158-index*48)
   index=index+1
  end
  if U.tabOptions[key] then U.tabOptions[key]:SetChecked(visible) end
 end
 local x=0
 for _,key in ipairs({'info','roster','chat'}) do
  local b=U.overviewLinks[key]
  b:SetShown(not hidden[key])
  if not hidden[key] then
   b:ClearAllPoints();b:SetPoint('BOTTOMLEFT',x,34)
   x=x+b:GetWidth()+15
  end
 end
 U.UpdateUnread()
end
function U.ShowTab(key)
 if U.settings.hiddenTabs[key] then
  for _,item in ipairs(M.Tabs) do
   if not U.settings.hiddenTabs[item[1]] then key=item[1];break end
  end
 end
 U.tab=key
 for name,p in pairs(U.pages) do if name==key then p:Show() else p:Hide() end end
 local titles={overview='Дом гильдии',roster='Участники',chat='Гильдейский чат',news='Новости гильдии',info='Информация о гильдии',manage='Управление',notes='Заметки',settings='Настройки',about='Об аддоне'}
 U.section:SetText(titles[key]);U.Refresh();U.Paint()
 if key=='chat' then U.LoadHistory() end
 if key=='news' then A.RequestNews() end
end
function U.LoadHistory()
 U.followChat=true
 U.historyPreview=true
 local _,msg=A.History(true,true)
 U.Refresh();U.Status(msg)
end
local function heading(page,label,subtitle)
 text(page,label,0,0,22,700)
 return text(page,subtitle,0,-38,13,700)
end
local overviewRowTop,overviewRowStep,overviewFooterHeight=146,33,116
local maxOverviewRows=17
local function overviewPageSize(height)
 return math.max(1,math.min(maxOverviewRows,1+math.floor((height-overviewFooterHeight-overviewRowTop-24)/overviewRowStep)))
end
local function overview(page)
 heading(page,'Сводка по онлайну','Зоны игроков по списку гильдии')
 U.stats=text(page,'',0,-65,14,740)
 U.overviewFilters={}
 for index,filter in ipairs({{'all','Все онлайн'},{'nearby','В моей зоне'},{'dungeon','Подземелья'},{'raid','Рейды'}}) do
  local key=filter[1]
  local control=button(page,filter[2],(index-1)*187,-93,180,function()
   U.overviewFilter=key;U.overviewPage=1;U.Refresh()
  end)
  U.overviewFilters[key]={control=control,title=filter[2]}
 end
 U.overviewRows={}
 for index=1,maxOverviewRows do
  local y=-overviewRowTop-(index-1)*overviewRowStep
  local name=text(page,'',0,y,14,230)
  local location=text(page,'',248,y,13,490)
  name:SetWordWrap(false);location:SetWordWrap(false)
  U.overviewRows[index]={name=name,location=location}
 end
 local function footerButton(label,x,y,width,action)
  local b=button(page,label,0,0,width,action)
  b:ClearAllPoints();b:SetPoint('BOTTOMLEFT',x,y)
  return b
 end
 footerButton('Назад',0,84,95,function() U.overviewPage=U.overviewPage-1;U.Refresh() end)
 U.overviewPageLabel=text(page,'',0,0,13,280)
 U.overviewPageLabel:ClearAllPoints();U.overviewPageLabel:SetPoint('BOTTOMLEFT',110,92)
 footerButton('Далее',395,84,95,function() U.overviewPage=U.overviewPage+1;U.Refresh() end)
 U.overviewLinks={
  info=footerButton('Информация гильдии',0,34,225,function() U.ShowTab('info') end),
  roster=footerButton('Полный состав',240,34,180,function() U.ShowTab('roster') end),
  chat=footerButton('Чат',435,34,100,function() U.ShowTab('chat') end)}
 page:SetScript('OnSizeChanged',function(_,_,height)
  if page:IsVisible() and overviewPageSize(height)~=U.overviewPageSize then U.RefreshOverview() end
 end)
end
function U.RefreshOverview()
 local summary,zone=A.OnlineSummary()
 U.stats:SetText(#summary.all..' в сети / '..#A.rows..' участников - '..M.Plain(zone and zone~='' and zone or 'Текущая зона неизвестна'))
 local key=U.overviewFilter or 'all'
 for filter,entry in pairs(U.overviewFilters) do
  entry.control.label:SetText((filter==key and '> ' or '')..entry.title..' ('..#summary[filter]..')')
 end
 local size=overviewPageSize(U.pages.overview:GetHeight())
 local page=U.overviewPage or 1
 if U.overviewPageSize and U.overviewPageSize~=size then
  page=math.floor((page-1)*U.overviewPageSize/size)+1
 end
 U.overviewPageSize=size
 local rows,total,index=M.Page(summary[key],page,size)
 U.overviewPage=index
 U.overviewPageLabel:SetText(#summary[key]>0 and ('Страница '..index..' / '..total) or 'Нет совпадений')
 for position,widgets in ipairs(U.overviewRows) do
  local entry=rows[position]
  local member=entry and entry.member
  widgets.name:SetText(member and M.Plain(member.name) or '')
  widgets.name.classToken=member and member.class
  widgets.name:SetTextColor(A.Color(widgets.name.classToken))
  local activity=entry and (entry.kind=='raid' and 'Рейд' or entry.kind=='dungeon' and 'Подземелье' or nil)
  local location=member and (member.zone~='' and member.zone or 'Зона неизвестна') or ''
  if activity then location=activity..' - '..location end
  if entry and entry.nearby then location='В моей зоне - '..location end
  widgets.location:SetText(M.Plain(location))
 end
end
local rosterRowTop,rosterRowHeight,rosterFooterHeight=160,30,74
local maxRosterRows=19
local function rosterPageSize(height)
 local gap=U.settings.density=='compact' and 31 or 34
 local size=1+math.floor((height-rosterFooterHeight-rosterRowTop-rosterRowHeight)/gap)
 return math.max(1,math.min(maxRosterRows,size)),gap
end
local function exchangeWindow(page)
 local f=CreateFrame('Frame',nil,page)
 U.exchange=f
 f:SetAllPoints();f:SetFrameStrata('FULLSCREEN_DIALOG');f:SetFrameLevel(350)
 f:EnableMouse(true);f:Hide()
 local cover=f:CreateTexture(nil,'BACKGROUND')
 cover:SetAllPoints();cover:SetColorTexture(0.02,0.02,0.03,0.94)
 local card=CreateFrame('Frame',nil,f)
 card:SetSize(740,520);card:SetPoint('CENTER');surface(card,true)
 local function label(value,x,y,size,width)
  local line=text(card,value,x,y,size,width);line.maxSize=size
  return line
 end
 local function action(title,x,y,width,callback)
  local b=button(card,title,x,y,width,callback);b.label.maxSize=15
  return b
 end
 label('Обмен профессиями',20,-19,19,360)
 local prompt=label('',20,-60,14,700)
 local hint=label('',20,-84,13,700)
 local box,scroll=scrollInput(card,20,-113,700,157,P.codeLimit+257)
 f.input=box
 local status=label('',20,-284,14,700);f.status=status
 local preview=label('',20,-315,13,700);f.preview=preview
 preview:SetHeight(98);preview:SetWordWrap(true)
 local position=label('',153,-429,13,90)
 local function reset()
  f.plan=nil;f.confirm:SetEnabled(false);f.confirm:Hide()
  preview:SetText('');status:SetText('');position:SetText('')
  f.back:Hide();f.next:Hide()
 end
 local function selectCode()
  box:SetFocus();box:HighlightText();scroll:SetVerticalScroll(0)
 end
 local function showPage(i)
  local total
  if f.importing then
   if not f.plan then return end
   total=math.ceil(#f.plan.lines/2)
   if i<1 or i>total then return end
   preview:SetText(M.Plain(table.concat(f.plan.lines,'\n',(i-1)*2+1,math.min(2*i,#f.plan.lines))))
  else
   if not f.codes or not f.codes[i] then return end
   total=#f.codes
   local part=f.codes[i]
   box:SetText(part.code);selectCode()
   status:SetText('Участников в этом коде: '..part.count..'     •     Код '..i..' из '..total)
   preview:SetText('В код входят название гильдии, полные имена и ваши отметки профессий. Описания, гильдейские заметки и полученные от других игроков отметки остаются у вас.\n\n'..
    (total>1 and 'Скопируйте и импортируйте каждый код отдельно.' or 'Для одного игрока откройте его карточку и нажмите «Код игрока».'))
  end
  f.index=i
  f.back:SetShown(total>1);f.next:SetShown(total>1)
  f.back:SetEnabled(i>1);f.next:SetEnabled(i<total)
  position:SetText(total>1 and (i..' / '..total) or '')
 end
 local function mode(importing)
  reset()
  f.importing=importing;f.codes=nil
  f.importTab.selected=importing;f.exportTab.selected=not importing
  f.check:SetShown(importing);f.select:SetShown(not importing)
  box:SetText('');scroll:SetVerticalScroll(0)
  if importing then
   prompt:SetText('Вставьте один код GP1 через Ctrl+V и нажмите «Проверить».')
   hint:SetText('Обновятся только полученные профессии у совпавших игроков. Ваши записи сохранятся.')
   box:SetFocus()
  else
   prompt:SetText('Скопируйте выделенный код через Ctrl+C и передайте его другому игроку.')
   hint:SetText('На другом клиенте в разделе «Участники» откройте «Обмен профессиями» и нажмите «Импорт».')
   local pages,err=P.Export(f.guild)
   f.codes=pages;f.select:SetEnabled(pages~=nil)
   if pages then showPage(1) else status:SetText(err);box:ClearFocus() end
  end
  U.Paint()
 end
 f.exportTab=action('Экспорт',402,-12,150,function() mode(false) end)
 f.importTab=action('Импорт',562,-12,158,function() mode(true) end)
 f.back=action('Назад',20,-420,120,function() showPage(f.index-1) end)
 f.next=action('Далее',245,-420,120,function() showPage(f.index+1) end)
 f.select=action('Выделить код',20,-471,196,selectCode)
 f.check=action('Проверить',20,-471,168,function()
  reset()
  if not U.writable or U.settings.hideMemberCards then return end
  local plan,err=P.Preview(f.guild,box:GetText())
  if not plan then status:SetText(err);return end
  f.plan=plan
  status:SetText('К обновлению: '..plan.changed..'     •     Без изменений: '..plan.same..'     •     Пропущено: '..plan.skipped)
  if plan.changed>0 then showPage(1);f.confirm:SetEnabled(true);f.confirm:Show()
  else preview:SetText('Изменений нет. Игроки без точного совпадения полного имени пропускаются.') end
 end)
 f.confirm=action('Применить',201,-471,184,function()
  if not f.plan or not U.writable or U.settings.hideMemberCards then return end
  local ok,msg=P.Apply(f.guild,box:GetText(),f.plan)
  reset()
  if ok then box:SetText('');U.RefreshRoster();U.Paint() end
  status:SetText(msg)
 end)
 f.confirm.selected=true
 f.close=action('Закрыть',555,-471,165,function() f:Hide() end)
 box:HookScript('OnTextChanged',function(_,user)
  if f.importing then reset()
  elseif user and f.codes then box:SetText(f.codes[f.index].code);selectCode() end
 end)
 box:SetScript('OnEscapePressed',function() f:Hide() end)
 f:SetScript('OnHide',function()
  f.guild=nil;f.codes=nil;f.importing=nil
  box:ClearFocus();box:SetText('');reset()
 end)
 page:HookScript('OnHide',function() f:Hide() end)
 U.exchangeButton=button(page,'Обмен профессиями',0,0,240,function()
  if U.settings.hideMemberCards or not U.writable or not A.guild or #A.rows==0 then
   U.Status('Для обмена откройте доступный состав гильдии.');return
  end
  if U.openPicker then U.openPicker:Hide() end
  U.search:ClearFocus();GameTooltip:Hide()
  f.guild=A.guild;f:Show();mode(false)
 end)
 U.exchangeButton.label.maxSize=15
 U.exchangeButton:ClearAllPoints();U.exchangeButton:SetPoint('BOTTOMRIGHT',0,42)
end
-- Widths are based on the smallest supported window. Extra space goes to
-- names, the two profession columns and the original note before short fields.
local rosterCols={
 {'Имя','name','label',116,21},{'Класс','className','classLabel',75,7},
 {'Ур.','level','level',49,0},{'Звание','rank','rank',73,6},{'Зона','zone','zone',75,9},
 {'Профессии','profession','jobs',117,16},{'Из заметок','inferred','inferred',115,16},
 {'Заметка','note','note',102,25}}
local function layoutRoster(width,enabled)
 width=math.max(750,math.floor(width))
 if width==U.rosterWidth and enabled==U.rosterCards then return end
 U.rosterWidth=width;U.rosterCards=enabled
 local extra=width-750
 local searchWidth=181+math.floor(extra*0.45)
 local classWidth=156+math.floor(extra*0.22)
 local jobWidth=width-searchWidth-classWidth-198
 U.search:SetWidth(searchWidth)
 local function position(control,x,w)
  control:ClearAllPoints();control:SetPoint('TOPLEFT',x,-78);control:SetWidth(w)
  control.label:SetWidth(w-24)
 end
 position(U.classPicker,searchWidth+24,enabled and classWidth or classWidth+jobWidth+9)
 position(U.professionPicker,searchWidth+classWidth+33,jobWidth)
 position(U.onlineButton,width-156,156)
 local x=0
 for i,c in ipairs(rosterCols) do
  local b=U.columns[i]
  local visible=enabled or (i~=6 and i~=7)
  b:SetShown(visible)
  local w=i==#rosterCols and width-x or c[4]+math.floor((width-750)*c[5]/100)
  b:ClearAllPoints();b:SetPoint('TOPLEFT',x,-126);b:SetWidth(w);b.label:SetWidth(headerWidth(b))
  for _,row in ipairs(U.rowButtons) do
   local cell=row[c[3]]
   cell:SetShown(visible)
   local dx=i==1 and 12 or 5
   cell:ClearAllPoints();cell:SetPoint('TOPLEFT',x+dx,-8);cell:SetWidth(w-dx-2)
   if i==1 then row:SetWidth(width) end
  end
  if visible then x=x+w+4 end
 end
end
-- Draw the shaft and both sides of the tip with WoW lines. All endpoints
-- follow the button itself when a column changes width.
local function showSortDirection(b)
 local selected=b.key==U.sort
 b.selected=selected
 b.marker:SetShown(selected)
 b.label:SetWidth(headerWidth(b))
 for _,line in ipairs(b.arrow) do line:SetShown(selected) end
 if not selected then return end
 local tip=U.descending and -6 or 6
 b.arrow[1]:SetStartPoint('RIGHT',b,-9,-tip)
 b.arrow[2]:SetStartPoint('RIGHT',b,-14,0)
 b.arrow[3]:SetStartPoint('RIGHT',b,-4,0)
 for _,line in ipairs(b.arrow) do line:SetEndPoint('RIGHT',b,-9,tip) end
end
local function roster(page)
 U.rosterHint=heading(page,'Участники гильдии','')
 U.rosterHint.maxSize=16
 U.cardsToggle=button(page,'',526,0,224,function()
  U.settings.hideMemberCards=not U.settings.hideMemberCards
  U.professionFilter=nil;U.page=1;U.selected=nil
  if U.sort=='profession' or U.sort=='inferred' then U.sort='name';U.descending=false end
  U.memberCard.close();U.exchange:Hide();GameTooltip:Hide()
  if U.openPicker then U.openPicker:Hide() end
  U.search:SetText('');U.query='';U.RefreshRoster();U.Paint()
 end)
 U.cardsToggle:ClearAllPoints();U.cardsToggle:SetPoint('TOPRIGHT',0,0)
 U.search=edit(page,6,-78,181,'Поиск по списку участников',function(q)
  U.query=q;U.page=1;U.RefreshRoster()
 end)
 U.searchHint=text(U.search,'Поиск...',6,-7,13,156)
 U.searchHint:SetWordWrap(false);U.searchHint.maxSize=15
 U.professionFilter=nil
 U.classPicker=picker(page,'Все классы',205,-78,156,function() return M.ClassOptions(A.rows) end,function(key)
  U.classFilter=key~='all' and key or nil;U.page=1;U.selected=nil;U.RefreshRoster()
 end)
 U.professionPicker=picker(page,'Все профессии',370,-78,215,function() return P.options end,function(key)
  U.professionFilter=key~='all' and key or nil;U.page=1;U.selected=nil;U.RefreshRoster()
 end)
 U.onlineButton=button(page,'',594,-78,156,function() U.online=not U.online;U.page=1;U.RefreshRoster() end)
 U.cardsToggle.label.maxSize=16
 U.classPicker.label.maxSize=15;U.professionPicker.label.maxSize=15;U.onlineButton.label.maxSize=15
 U.columns={}
 for _,c in ipairs(rosterCols) do
  local key=c[2]
  local b=button(page,c[1],0,-126,c[4],function()
   if U.sort==key then U.descending=not U.descending else U.sort=key;U.descending=false end
   U.page=1;U.RefreshRoster();U.Paint()
  end)
  b.key=key;b.caption=c[1];b.label:SetWordWrap(false)
  b.label:ClearAllPoints();b.label:SetPoint('TOPLEFT',5,-8);b.label:SetWidth(headerWidth(b))
  b.compactHeader=true;b.label.maxSize=13
  b.marker=b:CreateTexture(nil,'OVERLAY')
  b.marker:SetHeight(2);b.marker:SetPoint('BOTTOMLEFT');b.marker:SetPoint('BOTTOMRIGHT')
  b.marker:SetColorTexture(1,0.67,0.31,1)
  b.arrow={}
  for i=1,3 do
   local line=b:CreateLine(nil,'OVERLAY')
   line:SetThickness(2);line:SetColorTexture(1,0.82,0.48,1)
   line:Hide();b.arrow[i]=line
  end
  U.columns[#U.columns+1]=b
 end
 U.rowButtons={}
 for i=1,maxRosterRows do
  local b=button(page,'',0,-rosterRowTop-(i-1)*34,750,function(self)
   if not self.member then return end
   local member=self.member
   U.selected=member.name;U.RefreshRoster()
   if not U.settings.hideMemberCards then U.memberCard.open(member) end
  end)
  b.listRow=true;b:SetHeight(rosterRowHeight)
  b.rowIndex=i
  for _,c in ipairs(rosterCols) do
   local field=c[3];local profession=field=='jobs' or field=='inferred'
   local cell=field=='label' and b.label or text(b,'',0,-8,profession and 12 or 13,c[4]-7)
   cell:SetWordWrap(false);cell.maxSize=profession and 13 or 15
   b[field]=cell
  end
  b:SetScript('OnEnter',function(self)
   if not self.member then return end
   GameTooltip:SetOwner(self,'ANCHOR_RIGHT');GameTooltip:SetText(M.Plain(self.member.name))
   GameTooltip:AddLine(M.Plain(self.member.className..' / '..self.member.rank),0.8,0.75,0.9,true)
   if self.member.online and self.member.zone and self.member.zone~='' then
    GameTooltip:AddLine(M.Plain(self.member.zone),0.8,0.75,0.68,true)
   end
   if self.member.note and self.member.note~='' then GameTooltip:AddLine('Гильдия: '..M.Plain(self.member.note),0.9,0.9,0.9,true) end
   if self.card then
    if self.card.full~='' then GameTooltip:AddLine('Профессии: '..M.Plain(self.card.full),1,0.76,0.37,true) end
    if self.card.guess then GameTooltip:AddLine('Из заметки: '..self.card.guess.full,0.68,0.84,1,true) end
    if self.card.imported~='' then GameTooltip:AddLine('Из кода: '..M.Plain(self.card.imported),0.65,0.86,0.86,true) end
    if self.card.description~='' then GameTooltip:AddLine('Личное: '..M.Plain(self.card.description),0.54,0.87,0.92,true) end
   end
   if not U.settings.hideMemberCards then GameTooltip:AddLine('ЛКМ — открыть карточку',0.7,0.7,0.7) end
   GameTooltip:Show()
  end)
  b:SetScript('OnLeave',function() GameTooltip:Hide() end)
  U.rowButtons[i]=b
 end
 P.Editor(U,page,text,button,surface)
 exchangeWindow(page)
 local prev=button(page,'Назад',0,0,100,function() U.page=U.page-1;U.Refresh() end)
 prev.label.maxSize=15
 prev:ClearAllPoints();prev:SetPoint('BOTTOMLEFT',0,42)
 U.pageLabel=text(page,'',0,0,13,270)
 U.pageLabel.maxSize=15;U.pageLabel:ClearAllPoints();U.pageLabel:SetPoint('BOTTOMLEFT',115,50)
 local next=button(page,'Далее',0,0,100,function() U.page=U.page+1;U.Refresh() end)
 next.label.maxSize=15
 next:ClearAllPoints();next:SetPoint('BOTTOMLEFT',390,42)
 U.detail=text(page,'Выберите участника — полное имя появится здесь.',0,0,13,740)
 U.detail.maxSize=14;U.detail:ClearAllPoints();U.detail:SetPoint('BOTTOMLEFT',0,0);U.detail:SetHeight(40)
 page:SetScript('OnSizeChanged',function(_,width,height)
  layoutRoster(width,not U.settings.hideMemberCards)
  if page:IsVisible() and rosterPageSize(height)~=U.rosterPageSize then U.RefreshRoster() end
 end)
end
local function chat(page)
 U.BuildChat(page,{text=text,button=button,edit=edit,picker=picker,surface=surface,heading=heading,handoff=handoff})
end
local function guildNews(page)
 heading(page,'Сводка гильдии','Сообщение дня, игровые новости и оповещения администрации')
 local function feed(x,y,width,height)
  local f=CreateFrame('ScrollingMessageFrame',nil,page)
  f:SetPoint('TOPLEFT',x,y);f:SetSize(width,height)
  f:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF',14,'')
  f:SetJustifyH('LEFT');f:SetFading(false);f:SetMaxLines(64);f:SetSpacing(8)
  if f.SetJustifyV then f:SetJustifyV('TOP') end
  f:EnableMouseWheel(true)
  f:SetScript('OnMouseWheel',function(self,delta) if delta>0 then self:ScrollUp() else self:ScrollDown() end end)
  return f
 end
 local motdPanel=CreateFrame('Frame',nil,page)
 motdPanel:SetPoint('TOPLEFT',0,-70);motdPanel:SetPoint('TOPRIGHT',0,-70);motdPanel:SetHeight(128)
 surface(motdPanel)
 U.motdAccent=motdPanel:CreateTexture(nil,'ARTWORK')
 U.motdAccent:SetPoint('TOPLEFT');U.motdAccent:SetPoint('BOTTOMLEFT');U.motdAccent:SetWidth(3)
 U.motdTitle=text(motdPanel,'Сообщение дня',16,-10,16,700)
 U.motdText=text(motdPanel,'',16,-37,14)
 U.motdText:SetPoint('BOTTOMRIGHT',-16,10)
 U.motdText:SetWordWrap(true)
 button(motdPanel,'Копировать',540,-4,180,function() U.CopyText(A.MessageOfTheDay()) end)
 text(page,'Новости гильдии',0,-213,16,355)
 button(page,'Открыть новости в WoW',0,-239,290,handoff)
 local news=CreateFrame('ScrollFrame',nil,page)
 news:SetPoint('TOPLEFT',0,-279);news:SetPoint('BOTTOMLEFT',0,8);news:SetWidth(355)
 local content=CreateFrame('Frame',nil,news);content:SetSize(355,1);content:SetPoint('TOPLEFT')
 news:SetScrollChild(content)
 news:EnableMouseWheel(true)
 news:SetScript('OnMouseWheel',function(self,delta)
  self:SetVerticalScroll(math.max(0,math.min(self:GetVerticalScrollRange(),self:GetVerticalScroll()-delta*42)))
 end)
 U.newsFeed=news;U.newsContent=content;U.newsRows={}
 for i=1,37 do
  local row=CreateFrame('Button',nil,content)
  row:SetWidth(355);row:EnableMouse(true)
  row.label=text(row,'',8,-6,14,339);row.label:SetWordWrap(true)
  local highlight=row:CreateTexture(nil,'BACKGROUND')
  highlight:SetAllPoints();highlight:Hide()
  row:SetScript('OnEnter',function()
   local accent=palettes[U.settings.theme].accent
   highlight:SetColorTexture(accent[1],accent[2],accent[3],0.20);highlight:Show()
   GameTooltip:SetOwner(row,'ANCHOR_TOP');GameTooltip:SetText('Нажмите, чтобы скопировать текст или ссылку');GameTooltip:Show()
  end)
  row:SetScript('OnLeave',function() highlight:Hide();GameTooltip:Hide() end)
  row:SetScript('OnClick',function(self) U.CopyText(self.copyText) end)
  U.newsRows[i]=row
 end
 text(page,'История оповещений',380,-213,16,350)
 text(page,'Здесь только оповещения, полученные, пока этот персонаж был онлайн.',380,-240,12,350)
 U.alertFeed=feed(380,-285,350,225)
 button(page,'Скопировать объявления',380,-518,350,function() U.CopyText(U.alertCopyText) end)
end
function U.RefreshNews()
 local function fill(frame,rows,empty)
  frame:Clear()
  for i=#rows,1,-1 do frame:AddMessage(M.Plain(rows[i]),0.91,0.89,0.96) end
  if #rows==0 then frame:AddMessage(empty,0.72,0.68,0.78) end
  frame:ScrollToBottom()
 end
 local motd,cached=A.MessageOfTheDay()
 local news=A.News()
 local events=A.GuildEvents()
 for i=#events,1,-1 do news[#news+1]=events[i] end
 if motd=='' then motd='Сообщение дня не задано.' end
 if cached then motd='Последнее полученное:\n'..motd end
 U.motdText:SetText(M.Plain(motd or 'Ждём сообщение дня от WoW. После /reload может понадобиться повторный вход персонажем.'))
 local y=0
 for i,row in ipairs(U.newsRows) do
  if news[i] then
   row.copyText=news[i]
   row.label:SetText(M.Plain(news[i]))
   row:ClearAllPoints();row:SetPoint('TOPLEFT',0,-y)
   local height=math.max(30,row.label:GetStringHeight()+12)
   row:SetHeight(height);row:Show()
   y=y+height
  else row.copyText=nil;row:Hide() end
 end
 U.newsContent:SetHeight(math.max(1,y))
 U.newsFeed:SetVerticalScroll(math.min(U.newsFeed:GetVerticalScroll(),math.max(0,y-U.newsFeed:GetHeight())))
 local alerts={}
 for _,row in ipairs(A.AnnouncementHistory()) do
  if type(row)=='table' and type(row.message)=='string' and type(row.sender)=='string' and type(row.time)=='string' then
   alerts[#alerts+1]=row.time..'  '..row.sender..'\n'..row.message
  end
 end
 fill(U.alertFeed,alerts,'Полученных оповещений пока нет.')
 U.alertCopyText=table.concat(alerts,'\n\n')
end
local function guildInfo(page)
 heading(page,'Информация о гильдии','Связь, офицеры и памятка для участников')
 text(page,'Описание гильдии',0,-78,18,720)
 U.guildDescription=text(page,'',0,-107,14,720)
 U.guildDescription:SetHeight(66)
 button(page,'Скопировать описание / ссылки',410,-72,310,function() U.CopyText(A.GuildDescription()) end)
 local sections={
  {'Discord','Здесь будет ссылка на сервер гильдии.'},
  {'Офицеры','Здесь появятся имена офицеров и их обязанности.'},
  {'Памятка','Место для правил, расписания сборов и полезных ссылок.'},
 }
 for i,section in ipairs(sections) do
  local y=-180-(i-1)*72
  text(page,section[1],0,y,18,720)
  text(page,section[2],0,y-30,14,720)
 end
 button(page,'Сведения в окне Blizzard',0,-402,300,handoff)
end
local function about(page)
 local version=C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata('GuildPanel','Version')
 heading(page,'Guild Panel','Окно гильдии для WoW Forever'..(version and '  /  '..version or ''))
 text(page,'Краткая инструкция',0,-82,18,720)
 local tips={
  '/guildpanel или щелчок по эмблеме у миникарты открывает окно.',
  'В «Обзоре» и «Участниках» можно найти согильдийцев и посмотреть, кто онлайн.',
  'В чате Enter отправляет сообщение, @ помогает выбрать имя, Shift-клик вставляет предмет.',
  'В «Новостях» есть сообщение дня и переход в штатное окно WoW.',
  'В «Настройках» можно выбрать тему, размер текста и прозрачность.',
 }
 for i,tip in ipairs(tips) do text(page,tip,0,-117-(i-1)*32,14,730) end
 text(page,'Head Hunters',0,-315,22,720)
 text(page,'Создатель в игре: Трупак Недобитый',0,-352,16,720)
 button(page,'Скопировать ссылки гильдии',0,-397,350,function() U.CopyText(A.GuildDescription()) end)
end
local function manage(page)
 heading(page,'Инструменты гильдии','Для главы и офицеров • действуют настоящие права вашего ранга')
 local entries={
  {'Приглашения и состав','Приглашение, повышение, понижение и исключение участников.'},
  {'Звания и разрешения','Настройка рангов, офицерские и публичные заметки.'},
  {'Объявления и информация','Сообщение дня, описание гильдии и доступный журнал.'},
 }
 for i,v in ipairs(entries) do
  local y=-95-(i-1)*127
  text(page,v[1],0,y,18,700);text(page,v[2],0,y-31,13,700)
  button(page,'Продолжить в окне Blizzard',0,y-62,320,handoff)
 end
 U.announceLabel=text(page,'Важное сообщение',0,-461,13,155)
 U.announceDraft=edit(page,163,-453,410,'Оповещение гильдии, до 220 байт')
 U.announceDraft:SetMaxLetters(220)
 text(page,'Офицер / глава: напишите в чат /g ВАЖНО - текст. Участникам нужен Guild Panel 0.3.40+.',0,-530,13,730)
 local function send()
  local ok,msg=A.SendAnnouncement(U.announceDraft:GetText())
  if ok then U.announceDraft:SetText('');U.announceDraft:ClearFocus() end
  U.Status(msg)
 end
 U.announceSend=button(page,'Отправить',588,-453,145,send)
 U.announceDraft:SetScript('OnEnterPressed',send)
 text(page,'Приглашения, звания и настройки гильдии открываются в окне Blizzard.',0,-503,13,730)
end
local function notes(page)
 heading(page,'Личные заметки','Записи хранятся у вас и сохраняются при выходе из игры или /reload.')
 local records=U.settings.notes
 local selected=#records>0 and 1 or 0
 local bookmarkPage,pageSize=1,8
 local confirming=false
 local counter=text(page,'',220,-115,13,530)
 local titleLabel=text(page,'',220,-85,17,325);titleLabel:SetWordWrap(false)
 U.noteTitle=edit(page,226,-78,320,'Заголовок заметки')
 U.noteTitle:SetMaxLetters(60)
 local scroll=CreateFrame('ScrollFrame',nil,page)
 scroll:SetPoint('TOPLEFT',220,-138);scroll:SetPoint('BOTTOMRIGHT',-12,24)
 scroll:EnableMouseWheel(true);surface(scroll)
 local body=CreateFrame('EditBox',nil,scroll);U.noteBody=body
 body:SetSize(690,200);body:SetMultiLine(true);body:SetAutoFocus(false)
 body:SetFontObject(GameFontHighlight);body:SetTextInsets(8,8,8,8);body:SetMaxLetters(4000)
 scroll:SetScrollChild(body)
 local measure=page:CreateFontString(nil,'ARTWORK','GameFontHighlight')
 measure:SetWordWrap(true);measure:Hide()
 local function fit()
  local width=math.max(20,scroll:GetWidth())
  measure:SetWidth(width-16);measure:SetText(M.Plain(body:GetText())..'\n ')
  body:SetWidth(width);body:SetHeight(math.max(scroll:GetHeight(),measure:GetStringHeight()+16))
 end
 local function move(offset)
  scroll:SetVerticalScroll(math.max(0,math.min(scroll:GetVerticalScrollRange(),offset)))
 end
 scroll:SetScript('OnSizeChanged',fit)
 scroll:SetScript('OnMouseWheel',function(_,delta) move(scroll:GetVerticalScroll()-delta*36) end)
 U.AttachCaret(body,scroll)
 local function cancelDelete()
  confirming=false;U.deleteNote.label:SetText('Удалить')
 end
 local function noteName(index)
  local title=records[index].title
  return M.Plain(title:find('%S') and title or ('Заметка '..index))
 end
 local pageLabel=text(page,'',67,-439,12,75)
 local function updateBookmarks()
  local pages=math.max(1,math.ceil(#records/pageSize))
  bookmarkPage=math.min(bookmarkPage,pages)
  for i,b in ipairs(U.noteBookmarks) do
   local index=(bookmarkPage-1)*pageSize+i
   b.noteIndex=index;b.selected=index==selected
   b:SetShown(records[index]~=nil)
   if records[index] then b.label:SetText(noteName(index)) end
  end
  pageLabel:SetText(bookmarkPage..' / '..pages)
  U.previousNote:SetEnabled(bookmarkPage>1);U.nextNote:SetEnabled(bookmarkPage<pages)
  titleLabel:SetText(records[selected] and noteName(selected) or '')
 end
 local function endRename()
  U.noteTitle:Hide();titleLabel:Show()
 end
 local function show()
  cancelDelete()
  local record=records[selected]
  U.noteTitle:ClearFocus();body:ClearFocus()
  U.noteTitle:SetText(record and record.title or '')
  body:SetText(record and record.body or '')
  endRename();scroll:SetShown(record~=nil);U.renameNote:SetShown(record~=nil)
  U.addNote:SetEnabled(U.writable and #records<M.NoteLimit)
  U.deleteNote:SetEnabled(U.writable and record~=nil)
  updateBookmarks()
  counter:SetText(not U.writable and 'Заметки недоступны: настройки сохранены более новой версией.'
   or (record and ('Заметка '..selected..' из '..#records..' • автосохранение') or 'Нажмите «Новая заметка», чтобы начать.'))
  fit();move(0)
 end
 U.addNote=button(page,'Новая заметка',0,-78,170,function()
  if not U.writable or #records>=M.NoteLimit then return end
  records[#records+1]={title='',body=''}
  selected=#records;bookmarkPage=math.ceil(selected/pageSize);show();U.Paint()
 end)
 U.noteBookmarks={}
 for i=1,pageSize do
  local b=button(page,'',0,-122-(i-1)*38,196,function(self)
   selected=self.noteIndex;show();U.Paint()
  end)
  b.listRow=true;b.label:SetWordWrap(false)
  U.noteBookmarks[i]=b
 end
 U.previousNote=button(page,'<',0,-430,54,function()
  bookmarkPage=math.max(1,bookmarkPage-1);updateBookmarks();U.Paint()
 end)
 U.nextNote=button(page,'>',142,-430,54,function()
  bookmarkPage=bookmarkPage+1;updateBookmarks();U.Paint()
 end)
 U.renameNote=button(page,'',552,-78,32,function()
  if not U.writable or not records[selected] then return end
  titleLabel:Hide();U.noteTitle:Show();U.noteTitle:SetFocus();U.noteTitle:HighlightText()
 end)
 local pencil=U.renameNote:CreateTexture(nil,'ARTWORK')
 pencil:SetSize(15,5);pencil:SetPoint('CENTER',0,0)
 pencil:SetColorTexture(0.98,0.77,0.38,1);pencil:SetRotation(math.pi/4)
 local tip=U.renameNote:CreateTexture(nil,'ARTWORK')
 tip:SetSize(4,4);tip:SetPoint('CENTER',-6,-6)
 tip:SetColorTexture(0.92,0.9,0.85,1);tip:SetRotation(math.pi/4)
 U.renameNote:HookScript('OnEnter',function(self)
  GameTooltip:SetOwner(self,'ANCHOR_TOP');GameTooltip:SetText('Переименовать заметку');GameTooltip:Show()
 end)
 U.renameNote:HookScript('OnLeave',function() GameTooltip:Hide() end)
 U.deleteNote=button(page,'Удалить',590,-78,168,function()
  if not U.writable or not records[selected] then return end
  if not confirming then
   confirming=true;U.deleteNote.label:SetText('Подтвердить удаление')
   return
  end
  table.remove(records,selected);selected=math.min(selected,#records);show();U.Paint()
 end)
 U.noteTitle:SetScript('OnTextChanged',function(self,user)
  if user and U.writable and records[selected] then
   records[selected].title=self:GetText();cancelDelete();updateBookmarks()
  end
 end)
 U.noteTitle:HookScript('OnEditFocusLost',endRename)
 U.noteTitle:SetScript('OnEnterPressed',function(self) self:ClearFocus() end)
 body:SetScript('OnTextChanged',function(self,user)
  if user and U.writable and records[selected] then
   records[selected].body=self:GetText();cancelDelete()
  end
  fit()
 end)
 body:SetScript('OnEscapePressed',function(self) self:ClearFocus() end)
 page:SetScript('OnHide',function()
  cancelDelete();U.noteTitle:ClearFocus();body:ClearFocus()
 end)
 show()
end
local function tabOptions(page)
 local f=CreateFrame('Frame',nil,page)
 U.tabsDialog=f;U.tabOptions={}
 f:SetAllPoints();f:SetFrameStrata('FULLSCREEN_DIALOG');f:SetFrameLevel(350)
 f:EnableMouse(true);f:Hide()
 local cover=f:CreateTexture(nil,'BACKGROUND');cover:SetAllPoints();cover:SetColorTexture(0.02,0.015,0.02,0.95)
 local card=CreateFrame('Frame',nil,f);card:SetSize(708,402);card:SetPoint('CENTER');surface(card,true)
 text(card,'Видимые вкладки',24,-22,20,655)
 local hint=text(card,'Снимите галочку, чтобы скрыть вкладку. Данные останутся на месте.',24,-61,14,660)
 hint.maxSize=16
 local n=0
 for _,item in ipairs(M.Tabs) do
  local key,label=item[1],item[2]
  if key~='settings' then
   local x,y=24+(n%2)*340,-107-math.floor(n/2)*50
   local check=CreateFrame('CheckButton',nil,card,'UICheckButtonTemplate')
   check:SetSize(32,32);check:SetPoint('TOPLEFT',x,y)
   local function toggle()
    U.settings.hiddenTabs[key]=not check:GetChecked() or nil
    layoutTabs();U.Paint()
   end
   check:SetScript('OnClick',toggle)
   check.caption=button(card,label,x+36,y,282,function() check:SetChecked(not check:GetChecked());toggle() end)
   check.caption.label.maxSize=16
   U.tabOptions[key]=check;n=n+1
  end
 end
 text(card,'«Настройки» всегда доступны.',24,-310,13,655)
 U.restoreTabs=button(card,'Показать все',24,-348,220,function()
  U.settings.hiddenTabs={};layoutTabs();U.Paint()
 end)
 U.tabsDone=button(card,'Готово',492,-348,190,function() f:Hide() end)
 U.tabsDone.selected=true
 U.tabsButton=button(page,'Вкладки',0,0,185,function()
  U.displayNameInput:ClearFocus();layoutTabs();f:Show();U.Paint()
 end)
 U.tabsButton.label.maxSize=16
 page:HookScript('OnHide',function() f:Hide() end)
end
local function adjustment(page,label,key,low,high,step,preset)
 local row={low=low,high=high,factor=key=='font' and 1 or 100}
 U.settingsLabels[key]=row
 row.caption=text(page,label,0,0,14,200)
 row.value=text(page,'',0,0,15,64)
 for _,f in ipairs({row.caption,row.value}) do
  f.maxSize=16;f:SetJustifyV('MIDDLE');f:SetWordWrap(false)
 end
 row.value:SetJustifyH('RIGHT')
 local slider=CreateFrame('Slider',nil,page)
 row.slider=slider
 slider:SetOrientation('HORIZONTAL');slider:EnableMouse(true)
 slider:SetMinMaxValues(low,high);slider:SetValueStep(1);slider:SetObeyStepOnDrag(true)
 local rail=slider:CreateTexture(nil,'BACKGROUND')
 rail:SetPoint('LEFT',8,0);rail:SetPoint('RIGHT',-8,0);rail:SetHeight(6)
 rail:SetColorTexture(0.30,0.25,0.23,1)
 local track=slider:CreateTexture(nil,'BORDER')
 track:SetPoint('LEFT',8,0);track:SetPoint('RIGHT',-8,0);track:SetHeight(4)
 track:SetColorTexture(0.11,0.09,0.09,1)
 row.fill=slider:CreateTexture(nil,'ARTWORK')
 row.fill:SetPoint('LEFT',8,0);row.fill:SetHeight(4)
 row.thumb=slider:CreateTexture(nil,'OVERLAY')
 row.thumb:SetSize(16,22);slider:SetThumbTexture(row.thumb)
 local inset=slider:CreateTexture(nil,'OVERLAY',nil,2)
 inset:SetSize(12,18);inset:SetPoint('CENTER',row.thumb,'CENTER')
 local grip=slider:CreateTexture(nil,'OVERLAY',nil,3)
 grip:SetSize(2,10);grip:SetPoint('CENTER',row.thumb,'CENTER')
 row.inset,row.grip=inset,grip
 local function apply(value)
  row.pending=nil
  local nextValue=math.max(low,math.min(high,value))/row.factor
  if U.settings[key]==nextValue then syncAdjustments();return end
  U.settings[key]=nextValue
  U.Paint()
 end
 local function stepButton(sign,delta)
  local b=button(page,sign,0,0,40,function() apply(math.floor(U.settings[key]*row.factor+0.5)+delta) end)
  b.label:Hide()
  b.horizontal=b:CreateTexture(nil,'OVERLAY')
  b.horizontal:SetSize(12,2);b.horizontal:SetPoint('CENTER')
  if delta>0 then
   b.vertical=b:CreateTexture(nil,'OVERLAY')
   b.vertical:SetSize(2,12);b.vertical:SetPoint('CENTER')
  end
  return b
 end
 row.minus=stepButton('-',-step)
 row.plus=stepButton('+',step)
 row.preset=button(page,preset..(key=='font' and ' пт' or '%'),0,0,84,function() apply(preset) end)
 -- Keep the slider under the pointer until the scale drag is over.
 slider:SetScript('OnMouseDown',function(_,mouse) if mouse=='LeftButton' then row.dragging=true end end)
 slider:SetScript('OnValueChanged',function(_,value)
  if row.syncing then return end
  local v=math.max(low,math.min(high,math.floor(value+0.5)))
  row.current=v
  if key=='scale' and (row.dragging or (slider.IsDraggingThumb and slider:IsDraggingThumb())) then
   row.pending=v;syncAdjustments()
  else apply(v) end
 end)
 local function finish()
  row.dragging=nil
  if row.pending then apply(row.pending) end
 end
 slider:SetScript('OnMouseUp',finish)
 slider:SetScript('OnHide',finish)
 return row
end
local function settings(page)
 local subtitle=heading(page,'Оформление и оповещения',U.writable and 'Эти настройки видны только вам.' or '')
 subtitle.maxSize=15
 tabOptions(page)
 local names={{'headhunter','Head Hunters'},{'dark','Тёмная'},{'azeroth','Азерот'},{'forever','Forever / стандартная'}}
 local themes={}
 for i,v in ipairs(names) do
  local key=v[1]
  local b=button(page,v[2],0,0,350,function() U.settings.theme=key;U.Paint() end)
  b.theme=key;themes[i]=b
 end
 U.settingsLabels={}
 local rows={
  adjustment(page,'Размер текста','font',12,20,1,14),
  adjustment(page,'Масштаб окна','scale',75,125,5,100),
  adjustment(page,'Непрозрачность фона','opacity',65,100,5,100),
 }
 U.densityButton=button(page,'',0,0,350,function() U.settings.density=U.settings.density=='compact' and 'comfortable' or 'compact';U.Refresh() end)
 U.decorButton=button(page,'',0,0,350,function() U.settings.decor=not U.settings.decor;U.Refresh();U.Paint() end)
 U.resetAppearance=button(page,'Сбросить оформление',0,0,350,function()
  local fresh=M.Settings(nil)
  for k,v in pairs(fresh) do if k~='notes' and k~='hiddenTabs' then U.settings[k]=v end end
  U.displayNameInput:SetText('')
  U.Refresh();U.Paint()
 end)
 U.restoreLauncher=button(page,'Вернуть значок аддона',0,0,350,function() U.ResetLauncher() end)
 local function toggleOption(key,label)
  local control=button(page,'',0,0,234,function()
   U.settings[key]=not U.settings[key]
   if U.settings.hideAnnouncements and U.announcement then U.announcement:Hide() end
   if key=='hideLauncher' and U.launcher then U.launcher:SetShown(not U.settings.hideLauncher) end
   U.Refresh()
  end)
  control.option=key;control.caption=label;control.label:SetWordWrap(false);control.label.maxSize=15
  return control
 end
 U.soundToggle=toggleOption('muteAnnouncements','Звук')
 U.popupToggle=toggleOption('hideAnnouncements','Окно оповещения')
 U.launchToggle=toggleOption('hideLauncher','Кнопка аддона')
 U.announcementTest=button(page,'Тест оповещения',0,0,350,function()
  if U.settings.muteAnnouncements and U.settings.hideAnnouncements then
   U.Status('Окно и звук оповещений выключены.');return
  end
  local played=U.ShowAnnouncement('Так выглядит важное сообщение от администрации гильдии.')
  U.Status(U.settings.muteAnnouncements and 'Звук выключен в настройках.' or played and 'Тест оповещения' or 'Звук не запустился. Проверьте настройки звука WoW.')
 end)
 U.logoButton=button(page,'',0,0,350,function()
  local index=M.LogoIndex(U.settings.logo)
  U.settings.logo=M.Logos[index%#M.Logos+1][1]
  U.Refresh();U.Paint()
 end)
 local nameLabel=text(page,'Название окна (пустое поле — имя из WoW)',0,0,13,710)
 nameLabel.maxSize=15
 U.displayNameInput=edit(page,6,0,300,'Название видно только в вашем окне')
 U.displayNameInput:SetText(U.settings.displayName)
 local function saveName()
  U.settings.displayName=M.DisplayName(U.displayNameInput:GetText())
  U.displayNameInput:SetText(U.settings.displayName)
  U.displayNameInput:ClearFocus()
  U.Refresh()
 end
 U.displayNameInput:SetScript('OnEnterPressed',saveName)
 U.saveName=button(page,'Сохранить название',0,0,350,saveName)
 U.saveNotice=text(page,'',0,-39,12,730)
 local panel=page:CreateTexture(nil,'BACKGROUND')
 panel:SetColorTexture(0.045,0.035,0.032,0.72)
 for _,edge in ipairs({'TOP','BOTTOM'}) do
  local rule=page:CreateTexture(nil,'BORDER')
  rule:SetPoint(edge..'LEFT',panel,edge..'LEFT')
  rule:SetPoint(edge..'RIGHT',panel,edge..'RIGHT')
  rule:SetHeight(1);rule:SetColorTexture(0.69,0.45,0.25,0.55)
 end
 local function place(widget,x,y,w,h)
  widget:ClearAllPoints();widget:SetPoint('TOPLEFT',x,-y);widget:SetSize(w,h)
  if widget.label then
   widget.settingsControl=true
   widget.label:SetSize(w-10,h);widget.label:SetWordWrap(false)
   widget.label.maxSize=widget.label.maxSize or 15
  end
 end
 local function layout(_,width,height)
  local w=math.max(710,math.floor(width))
  local extra=math.max(0,height-536)
  local gap=8+math.min(12,math.floor(extra/24))
  local h=32+math.min(12,math.floor(extra/24))
  local pitch=h+gap
  local half=math.floor((w-10)/2)
  local y=68
  local function group(...)
   local count=select('#',...)
   for i=1,count do
    local left=math.floor((i-1)*(w+10)/count)
    local right=math.floor(i*(w+10)/count)-10
    place(select(i,...),left,y,right-left,h)
   end
   y=y+pitch
  end
  place(U.tabsButton,w-185,0,185,h)
  group(themes[1],themes[2])
  group(themes[3],themes[4])
  y=y+gap
  local start=math.max(272,math.floor(w*0.31))
  place(panel,0,y-gap,w,3*pitch+gap)
  for _,row in ipairs(rows) do
   place(row.caption,12,y,start-82,h)
   place(row.value,start-68,y,56,h)
   place(row.minus,start,y,40,h)
   place(row.slider,start+52,y,w-start-210,h)
   place(row.plus,w-146,y,40,h)
   place(row.preset,w-96,y,96,h)
   y=y+pitch
  end
  y=y+gap
  group(U.soundToggle,U.popupToggle,U.launchToggle)
  group(U.densityButton,U.decorButton)
  group(U.announcementTest,U.logoButton)
  group(U.resetAppearance,U.restoreLauncher)
  y=y+gap
  place(nameLabel,0,y,w,22)
  place(U.displayNameInput,6,y+22+(h-30)/2,half-12,30)
  place(U.saveName,half+10,y+22,w-half-10,h)
  syncAdjustments()
 end
 page:SetScript('OnSizeChanged',layout)
 layout(page,page:GetWidth(),page:GetHeight())
end
function U.Refresh()
 if not U.window then return end
 local name=U.settings.displayName~='' and U.settings.displayName or A.guild or 'Гильдейский дом'
 if U.lastGuild~=A.guild then
  U.classFilter=nil;U.professionFilter=nil;U.chatDrafts={}
  if U.openPicker then U.openPicker:Hide() end
  U.query='';U.search:SetText('');U.memberCard.close();U.exchange:Hide()
  if U.copyWindow then U.copyWindow:Hide() end
  U.selected=nil;U.lastGuild=A.guild;U.page=1;U.overviewPage=1;U.overviewFilter='all'
  U.chatQuery='';U.chatSearch:SetText('')
  if U.composer then U.composer:SetText('') end
  U.announceDraft:SetText('')
  if U.mentionPopup then U.mentionPopup:Hide() end
  U.sentHistory={};U.sentPosition=nil;U.replyTargets={};U.unread=0;U.followChat=true
 end
 U.guildName:SetText(M.Plain(name));U.Status()
 if A.CanAnnounce() then
  U.announceLabel:Show();U.announceDraft:Show();U.announceSend:Show()
 else
  U.announceLabel:Hide();U.announceDraft:Hide();U.announceSend:Hide()
 end
 if U.tab=='overview' then U.RefreshOverview() end
 if U.tab=='news' then U.RefreshNews() end
 if U.tab=='info' then
  local description=A.GuildDescription()
  U.guildDescription:SetText(M.Plain(description=='' and 'Описание не задано.' or description or 'WoW пока не передал описание гильдии.'))
 end
 U.RefreshRoster()
 U.RefreshChat()
 syncAdjustments()
 for _,control in ipairs({U.soundToggle,U.popupToggle,U.launchToggle}) do
  control.label:SetText(control.caption..(U.settings[control.option] and ': выкл.' or ': вкл.'))
 end
 U.densityButton.label:SetText('Строки: '..(U.settings.density=='compact' and 'компактные' or 'свободные'))
 U.decorButton.label:SetText('Эмблема гильдии: '..(U.settings.decor and 'вкл.' or 'выкл.'))
 U.logoButton.label:SetText('Логотип: '..M.Logos[M.LogoIndex(U.settings.logo)][2]..'  >')
 U.saveNotice:SetText(U.writable and '' or 'Настройки более новой версии сохранены без изменений. Этот сеанс не сохраняется.')
end
function U.RefreshRoster()
 local enabled=not U.settings.hideMemberCards
 U.memberCard.validate()
 U.exchangeButton:SetShown(enabled and U.writable)
 U.searchHint:SetShown(U.query=='')
 U.cardsToggle.label.maxSize=16
 U.cardsToggle.label:SetText(enabled and 'Карточки: вкл.' or 'Карточки: выкл.')
 U.rosterHint:SetText(enabled and 'Голубым отмечены профессии из заметки гильдии. Нажмите на игрока для проверки.'
  or 'Карточки скрыты. Поиск по имени, классу, званию, зоне и заметке гильдии.')
 U.professionPicker:SetShown(enabled)
 U.onlineButton.label:SetText(U.online and 'Только в сети' or 'Все игроки')
 local profession='Все профессии'
 for _,v in ipairs(P.options) do if v.key==U.professionFilter then profession=v.label end end
 U.professionPicker.label:SetText(profession)
 for _,c in ipairs(U.columns) do showSortDirection(c) end
 layoutRoster(U.pages.roster:GetWidth(),enabled)
 local classLabel=U.classFilter or 'Все классы'
 for _,option in ipairs(M.ClassOptions(A.rows)) do if option.key==U.classFilter then classLabel=option.label end end
 U.classPicker.label:SetText(M.Plain(classLabel))
 local cards=enabled and P.Index(A.guild,A.rows) or {}
 local filtered=M.Filter(A.rows,U.query,U.online,U.sort,U.descending,U.classFilter,cards,U.professionFilter)
 local size,gap=rosterPageSize(U.pages.roster:GetHeight())
 if U.rosterPageSize and U.rosterPageSize~=size then
  U.page=math.floor((U.page-1)*U.rosterPageSize/size)+1
 end
 U.rosterPageSize=size
 local rows,total,index=M.Page(filtered,U.page,size);U.page=index
 U.pageLabel:SetText(index..' / '..total..'   •   найдено: '..#filtered)
 local selected
 for _,r in ipairs(rows) do if r.name==U.selected then selected=r end end
 if selected then
  U.detail:SetText(M.Plain(selected.name..' / '..selected.className..' / '..selected.rank)..'\n'..M.Plain(selected.note or ''))
 else U.selected=nil end
 for i,b in ipairs(U.rowButtons) do
  local r=rows[i];b.member=r;b.card=cards[r];b:ClearAllPoints();b:SetPoint('TOPLEFT',0,-rosterRowTop-(i-1)*gap)
  if r then
   b:Show();b.label:SetText((r.online and '|cff74d6a5•|r ' or '|cff888888•|r ')..M.Plain(r.name))
   b.level:SetText(r.level);b.rank:SetText(M.Plain(r.rank));b.zone:SetText(r.online and M.Plain(r.zone) or 'Не в сети')
   b.jobs:SetText(b.card and b.card.summary~='' and b.card.summary or '—')
   local guess=b.card and b.card.guess
   b.inferred:SetText(guess and '|cff9ecce5'..guess.summary..'|r' or '—')
   local mark=b.card and b.card.description~='' and '|cff86dfed+ |r' or ''
   b.note:SetText(mark..M.Plain(r.note or ''))
   b.classLabel:SetText(M.Plain(r.className or ''))
   b.label.classToken=r.class;b.classLabel.classToken=r.class
   b.label:SetTextColor(A.Color(r.class));b.classLabel:SetTextColor(A.Color(r.class))
  else b:Hide() end
 end
 if not U.selected then U.detail:SetText('Выберите участника — полное имя появится здесь.') end
end
local function windowControls(f)
 -- Both the visible face and the X belong to the clickable frame. Keep the
 -- drag handle clear of the entire button, including after a corner resize.
 local inset,size,gap=62,36,8
 local drag=CreateFrame('Frame',nil,f);U.titleDrag=drag
 drag:SetPoint('TOPLEFT',f,'TOPLEFT',210,-6)
 drag:SetPoint('TOPRIGHT',f,'TOPRIGHT',-(inset+size+gap),-6)
 drag:SetHeight(80);drag:EnableMouse(true);drag:RegisterForDrag('LeftButton')
 local close=CreateFrame('Button',nil,f);U.windowClose=close
 close:SetSize(size,size);close:SetPoint('TOPRIGHT',f,'TOPRIGHT',-inset,-22)
 close:SetFrameLevel(drag:GetFrameLevel()+2)
 close:EnableMouse(true);close:SetHitRectInsets(0,0,0,0);close:RegisterForClicks('LeftButtonUp')
 close.face=close:CreateTexture(nil,'BACKGROUND');close.face:SetAllPoints(close)
 close.face:SetColorTexture(0.12,0.065,0.065,0.97)
 close.bg=close:CreateTexture(nil,'BORDER');close.bg:SetAllPoints(close)
 close.bg:SetColorTexture(0.61,0.08,0.07,0.9);close.bg:Hide()
 close.label=close:CreateFontString(nil,'OVERLAY','GameFontNormalLarge')
 close.label:SetAllPoints(close);close.label:SetJustifyH('CENTER');close.label:SetJustifyV('MIDDLE')
 close.label:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF',18,'OUTLINE');close.label:SetText('X')
 U.closeLines={}
 for i,edge in ipairs({'TOP','BOTTOM'}) do
  local line=close:CreateTexture(nil,'ARTWORK')
  line:SetPoint(edge,close,edge,0,0);line:SetSize(size,1);U.closeLines[i]=line
 end
 close:SetScript('OnEnter',function() close.bg:Show() end)
 close:SetScript('OnLeave',function() close.bg:Hide() end)
 close:SetScript('OnClick',function() f:Hide() end)

 local resize=CreateFrame('Button',nil,f);U.resizeHandle=resize
 resize:SetSize(24,24);resize:SetPoint('BOTTOMRIGHT',f,'BOTTOMRIGHT',-1,1);resize:EnableMouse(true)
 U.resizeLines={}
 for i=1,3 do
  local line=resize:CreateTexture(nil,'OVERLAY');line:SetSize(4+i*4,2)
  line:SetPoint('CENTER',resize,'BOTTOMRIGHT',-5-i*3,5+i*3)
  line:SetRotation(math.pi/4);U.resizeLines[i]=line
 end
 local interaction
 local function finish()
  if not interaction then return end
  local sizing=interaction=='resize'
  interaction=nil
  f:StopMovingOrSizing()
  if sizing then U.settings.width=f:GetWidth();U.settings.height=f:GetHeight() end
  local x,y=f:GetCenter();local px,py=UIParent:GetCenter()
  if x and y and px and py then
   U.settings.x=x-px/U.settings.scale;U.settings.y=y-py/U.settings.scale
  end
 end
 drag:SetScript('OnDragStart',function()
  if not interaction then interaction='move';f:StartMoving() end
 end)
 drag:SetScript('OnDragStop',finish)
 resize:SetScript('OnMouseDown',function(_,mouse)
  if mouse=='LeftButton' and not interaction then interaction='resize';f:StartSizing('BOTTOMRIGHT') end
 end)
 resize:SetScript('OnMouseUp',function(_,mouse) if mouse=='LeftButton' then finish() end end)
 f:HookScript('OnHide',function() close.bg:Hide();finish() end)
end
function U.Create(settingsValue,writable)
 U.settings=settingsValue;U.writable=writable;U.innerFrames={}
 local f=CreateFrame('Frame','GuildPanelWindow',UIParent,'BackdropTemplate');U.window=f
 f:SetSize(settingsValue.width or 1060,settingsValue.height or 700)
 f:SetPoint('CENTER',UIParent,'CENTER',settingsValue.x or 0,settingsValue.y or 0)
 f:SetClampedToScreen(true);f:SetMovable(true);f:SetResizable(true)
 if f.SetResizeBounds then f:SetResizeBounds(1020,700,1500,1000) end
 f:EnableMouse(true);f:SetFrameStrata('DIALOG')
 U.background=f:CreateTexture(nil,'BACKGROUND');U.background:SetAllPoints()
 hunterFrame(f)
 local chrome=CreateFrame('Frame',nil,f,'BackdropTemplate')
 chrome:SetAllPoints();chrome:SetFrameLevel(f:GetFrameLevel())
 U.stockChrome=chrome
 local texture=chrome:CreateTexture(nil,'BACKGROUND',nil,1)
 texture:SetPoint('TOPLEFT',8,-8);texture:SetPoint('BOTTOMRIGHT',-8,8)
 texture:SetTexture('Interface\\DialogFrame\\UI-DialogBox-Background')
 U.stockTexture=texture
 local header=chrome:CreateTexture(nil,'BORDER')
 header:SetPoint('TOPLEFT',200,-12);header:SetPoint('BOTTOMRIGHT',f,'TOPRIGHT',-12,-51)
 header:SetColorTexture(0.19,0.105,0.045,0.98)
 local rule=chrome:CreateTexture(nil,'ARTWORK')
 rule:SetPoint('TOPLEFT',header,'BOTTOMLEFT');rule:SetPoint('TOPRIGHT',header,'BOTTOMRIGHT')
 rule:SetHeight(2);rule:SetColorTexture(0.58,0.40,0.17,1)
 local inset=CreateFrame('Frame',nil,chrome,'BackdropTemplate')
 inset:SetPoint('TOPLEFT',208,-91);inset:SetPoint('BOTTOMRIGHT',-12,50)
 if inset.SetBackdrop then
  inset:SetBackdrop({edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=13})
  inset:SetBackdropBorderColor(0.45,0.39,0.30,1)
 end
 chrome:Hide()
 local side=CreateFrame('Frame',nil,f);side:SetPoint('TOPLEFT',12,-12);side:SetPoint('BOTTOMLEFT',12,12);side:SetWidth(184)
 U.sideSurface=surface(side)
 U.guildCrest=side:CreateTexture(nil,'ARTWORK')
 U.brand=text(side,'HEAD HUNTERS',6,-98,15,172);U.brand:SetJustifyH('CENTER');U.brand.maxSize=15;U.brand:SetWordWrap(false)
 U.tagline=text(side,'Ваш гильдейский дом',12,-122,11,160);U.tagline:SetJustifyH('CENTER');U.tagline.maxSize=12
 local tabs=M.Tabs
 U.tabButtons={}
 for i,v in ipairs(tabs) do
  local key=v[1]
  local b=button(side,v[2],10,-158-(i-1)*48,164,function() U.ShowTab(key) end)
  b.tab=key;U.tabButtons[key]=b;b.label.maxSize=15;b.label:SetWordWrap(false)
  if key=='about' then b:ClearAllPoints();b:SetPoint('BOTTOMLEFT',10,42) end
 end
 local sideNote=text(side,'0.7.6   /   FOREVER',0,0,11,160);sideNote.maxSize=12;sideNote:SetJustifyH('CENTER')
 sideNote:ClearAllPoints();sideNote:SetPoint('BOTTOMLEFT',12,86)
 windowControls(f)
 U.guildName=text(f,'Гильдейский дом',222,-22,23,650);U.guildName:SetWordWrap(false)
 U.section=text(f,'Дом гильдии',223,-59,13,600);U.section.maxSize=16
 U.pages={}
 for _,v in ipairs(tabs) do
  local p=CreateFrame('Frame',nil,f);p:SetPoint('TOPLEFT',222,-112);p:SetPoint('BOTTOMRIGHT',-20,52);U.pages[v[1]]=p
 end
 overview(U.pages.overview);roster(U.pages.roster);settings(U.pages.settings);chat(U.pages.chat)
 guildNews(U.pages.news);guildInfo(U.pages.info);manage(U.pages.manage);notes(U.pages.notes);about(U.pages.about)
 U.footer=text(f,'',224,-658,11,590)
 U.footer:ClearAllPoints();U.footer:SetPoint('BOTTOMLEFT',224,26);U.footer.maxSize=13;U.footer:SetWordWrap(false);U.footer:SetWidth(460)
 local refresh=button(f,'Обновить',0,0,120,function()
  A.Refresh()
  if U.tab=='chat' then U.LoadHistory() else U.Refresh() end
  if U.tab=='news' then A.RequestNews() end
 end)
 refresh:ClearAllPoints();refresh:SetPoint('BOTTOMRIGHT',-198,19);refresh.label.maxSize=15
 local stock=button(f,'Blizzard',0,0,120,handoff)
 stock:ClearAllPoints();stock:SetPoint('BOTTOMRIGHT',-68,19);stock.label.maxSize=15
 if UISpecialFrames then table.insert(UISpecialFrames,'GuildPanelWindow') end
 local launcher=button(UIParent,'',0,0,44,function(_,mouse)
  if mouse=='RightButton' then
   A.Refresh();f:Show();U.ShowTab('settings')
  else U.Toggle() end
 end)
 U.launcher=launcher;launcher:SetShown(not settingsValue.hideLauncher);launcher:SetHeight(44);launcher:ClearAllPoints()
 launcher:SetFrameStrata('HIGH');launcher:SetFrameLevel(100);launcher:SetMovable(true);launcher:SetClampedToScreen(true)
 launcher.icon=launcher:CreateTexture(nil,'ARTWORK');launcher.icon:SetPoint('CENTER')
 U.unreadBadge=CreateFrame('Frame',nil,launcher)
 U.unreadBadge:SetSize(24,16);U.unreadBadge:SetPoint('TOPRIGHT',0,0)
 local badgeBg=U.unreadBadge:CreateTexture(nil,'BACKGROUND')
 badgeBg:SetAllPoints();badgeBg:SetColorTexture(0.61,0.13,0.24,1)
 U.unreadBadgeText=U.unreadBadge:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
 U.unreadBadgeText:SetPoint('CENTER')
 U.unreadBadge:Hide()
 launcher:RegisterForClicks('LeftButtonUp','RightButtonUp');launcher:RegisterForDrag('LeftButton')
 if settingsValue.launcherX and settingsValue.launcherY then
  launcher:SetPoint('CENTER',UIParent,'CENTER',settingsValue.launcherX,settingsValue.launcherY)
 elseif Minimap then launcher:SetPoint('TOPRIGHT',Minimap,'TOPLEFT',-8,0)
 else launcher:SetPoint('TOPRIGHT',UIParent,'TOPRIGHT',-28,-210) end
 launcher:SetScript('OnDragStart',function(self) self:StartMoving() end)
 launcher:SetScript('OnDragStop',function(self)
  self:StopMovingOrSizing();local x,y=self:GetCenter();local px,py=UIParent:GetCenter()
  U.settings.launcherX=x-px;U.settings.launcherY=y-py
 end)
 launcher:SetScript('OnEnter',function(self)
  GameTooltip:SetOwner(self,'ANCHOR_LEFT');GameTooltip:SetText('Guild Panel')
  GameTooltip:AddLine('ЛКМ — открыть / закрыть\nПКМ — настройки\nПеретащите кнопку в удобное место',0.85,0.75,0.95,true);GameTooltip:Show()
 end)
 launcher:SetScript('OnLeave',function() GameTooltip:Hide();U.Paint() end)
 layoutTabs();U.ShowTab('overview');f:Hide()
end
function U.ResetLauncher()
 U.settings.launcherX=nil;U.settings.launcherY=nil;U.settings.hideLauncher=false
 U.launcher:ClearAllPoints();U.launcher:SetPoint('TOPRIGHT',UIParent,'TOPRIGHT',-240,-170)
 U.launcher:Show();U.launchToggle.label:SetText("Кнопка аддона: вкл.");U.Paint()
end
function U.Toggle()
 if not U.window then return end
 if U.window:IsShown() then U.window:Hide();return end
 A.Refresh();U.window:Show()
 if U.tab=='chat' then U.LoadHistory() else U.Refresh() end
 if U.tab=='news' then A.RequestNews() end
end
