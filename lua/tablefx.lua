-- Tablas nativas de TeX: medir columnas y pintar cada fragmento de página.
-- Las celdas, enlaces y ActualText siguen siendo los nodos originales.
local M={}
local H,V,G,K,R=node.id("hlist"),node.id("vlist"),node.id("glue"),node.id("kern"),node.id("rule")
local table_attr=luatexbase.attributes.MDTableId
local row_attr=luatexbase.attributes.MDTableRow
local function bp(x) return string.format("%.4f",x/65781.76) end
local function dim(s) return tex.sp(s) end
local sizing
function M.start(n,available,pad,min_fraction,max_fraction,min_column)
  assert(min_fraction>0 and max_fraction<=1 and min_fraction<=max_fraction,"Fracciones de ancho de tabla inválidas")
  sizing={n=n,available=available,pad=pad,min_fraction=min_fraction,max_fraction=max_fraction,min_column=min_column,widths={}}
end
function M.measure(i,w)
  sizing.widths[i]=math.max(sizing.widths[i] or 0,w+2*sizing.pad)
end
function M.widths()
  local s=sizing
  local lo,hi=math.floor(s.available*s.min_fraction),math.floor(s.available*s.max_fraction)
  local base=math.min(s.min_column,math.floor(hi/s.n))
  assert(base>2*s.pad,"Tabla demasiado estrecha para el número de columnas")
  local sum,minimum,floor_sum=0,{},0
  for i=1,s.n do
    s.widths[i]=math.max(base,s.widths[i] or 0)
    -- Mantener íntegros los importes y encabezados breves; ceder antes
    -- el espacio de las columnas de texto largo.
    minimum[i]=math.max(base,math.min(s.widths[i],dim("70pt")))
    sum=sum+s.widths[i]; floor_sum=floor_sum+minimum[i]
  end
  if floor_sum>hi then
    for i=1,s.n do
      minimum[i]=base+math.floor((minimum[i]-base)*(hi-s.n*base)/(floor_sum-s.n*base))
    end
    floor_sum=0; for _,m in ipairs(minimum) do floor_sum=floor_sum+m end
  end
  local target=math.min(hi,math.max(lo,sum))
  local used=0
  for i=1,s.n do
    local w
    if i==s.n then w=target-used
    elseif target<sum then
      w=minimum[i]+math.floor((s.widths[i]-minimum[i])*(target-floor_sum)/(sum-floor_sum))
    else w=math.floor(s.widths[i]*target/sum) end
    used=used+w
    tex.sprint("\\expandafter\\def\\csname MDTableWidth"..i.."\\endcsname{"..(w-2*s.pad).."sp}")
  end
  texio.write_nl("log",string.format("MD-TABLE: %.2f / %.2f pt",target/65536,s.available/65536))
end
local settings={}
local function color(v,stroke)
  if not v or v=="none" or v=="transparent" then return nil end
  local a={}; for x in v:gmatch("%S+") do a[#a+1]=assert(tonumber(x),"Color de tabla inválido") end
  assert(#a==1 or #a==3,"Color de tabla: gris o r g b")
  for _,x in ipairs(a) do assert(x>=0 and x<=1,"Color fuera de 0–1") end
  if not stroke and ((#a==1 and a[1]==1) or (#a==3 and a[1]==1 and a[2]==1 and a[3]==1)) then return nil end
  return table.concat(a," ")..(#a==1 and (stroke and " G" or " g") or (stroke and " RG" or " rg"))
end
function M.configure(s)
  settings={radius=dim(s.radius),border_width=dim(s.border_width),rule_width=dim(s.rule_width),
    border=color(s.border,true),rule=color(s.rule,true),
    header=color(s.header,false),odd=color(s.odd,false),even=color(s.even,false)}
end
local function rounded(x,y,w,h,r)
  r=math.max(0,math.min(r,w/2,h/2)); local k=r*.5522847498307936
  local function p(a,b) return bp(x+a).." "..bp(y+b) end
  if r==0 then return p(0,0).." "..bp(w).." "..bp(h).." re" end
  return table.concat({p(r,0).." m",p(w-r,0).." l",p(w-r+k,0).." "..p(w,r-k).." "..p(w,r).." c",
    p(w,h-r).." l",p(w,h-r+k).." "..p(w-r+k,h).." "..p(w-r,h).." c",
    p(r,h).." l",p(r-k,h).." "..p(0,h-r+k).." "..p(0,h-r).." c",
    p(0,r).." l",p(0,r-k).." "..p(r-k,0).." "..p(r,0).." c h"}," ")
end
local function literal(data)
  local n=node.new("whatsit","pdf_literal"); n.mode=0; n.data=data; return n
end
local function marker(head)
  for n in node.traverse(head) do
    local id=node.has_attribute(n,row_attr)
    if id and id>=0 then return id end
    if (n.id==H or n.id==V) and n.list then
      id=marker(n.list); if id then return id end
    end
  end
end
local function offset(box,n)
  return node.dimensions(box.glue_set,box.glue_sign,box.glue_order,box.list,n)
end
local function glue(box,g)
  local w=g.width
  if box.glue_sign==1 and box.glue_order==g.stretch_order then w=w+box.glue_set*g.stretch
  elseif box.glue_sign==2 and box.glue_order==g.shrink_order then w=w-box.glue_set*g.shrink end
  return w
end
-- Coordenadas de página, con y creciente hacia abajo. En longtable la
-- fila tiene el ancho de la caja; el tabskip elástico centra las celdas.
local function collect(b,x,baseline,groups,relevant)
  if not b.list or not relevant[node.direct.todirect(b)] then return end
  if b.id==H then
    local id=node.has_attribute(b,table_attr)
    if b.subtype==4 and id and id>0 then
      local mark=marker(b.list)
      local first,last
      for n in node.traverse(b.list) do
        if n.id==H and n.subtype==5 then first=first or n; last=n end
      end
      if mark and first and last then
        local left=x+offset(b,first)
        local right=x+offset(b,last)+last.width
        local rows=groups[id] or {}; groups[id]=rows
        rows[#rows+1]={box=b,mark=mark,left=left,right=right,
          x=x,base=baseline,top=baseline-b.height,bottom=baseline+b.depth}
        return
      end
    end
    for n in node.traverse(b.list) do
      if (n.id==H or n.id==V) and relevant[node.direct.todirect(n)] then collect(n,x+offset(b,n),baseline+n.shift,groups,relevant) end
    end
  else
    local y=baseline-b.height
    for n in node.traverse(b.list) do
      if n.id==H or n.id==V then
        if relevant[node.direct.todirect(n)] then collect(n,x+n.shift,y+n.height,groups,relevant) end
        y=y+n.height+n.depth
      elseif n.id==G then y=y+glue(b,n)
      elseif n.id==K then y=y+n.kern
      elseif n.id==R then y=y+n.height+n.depth end
    end
  end
end
local function paint(rows)
  table.sort(rows,function(a,b) return a.top<b.top end)
  local left,right=rows[1].left,rows[1].right
  local top,bottom=rows[1].top,rows[#rows].bottom
  for _,r in ipairs(rows) do left=math.min(left,r.left); right=math.max(right,r.right) end
  local w,h=right-left,bottom-top
  local s=settings
  for i,r in ipairs(rows) do
    local x=left-r.x
    local path=rounded(x,r.base-bottom,w,h,s.radius)
    local fill
    if r.mark==0 then fill=s.header
    elseif r.mark%2==1 then fill=s.odd else fill=s.even end
    local ops={}
    if fill then
      ops[#ops+1]="q "..path.." W n "..fill.." "..bp(x).." "..bp(r.base-r.bottom).." "..bp(w).." "..bp(r.bottom-r.top).." re f Q"
    end
    if i==#rows then
      -- El trazo va después de todos los rellenos y bajo el último texto.
      if s.border and s.border_width>0 then
        ops[#ops+1]="q "..s.border.." "..bp(s.border_width).." w "..path.." S Q"
      end
      if s.rule and s.rule_width>0 then
        for j,a in ipairs(rows) do
          if a.mark==0 and rows[j+1] and rows[j+1].mark~=0 then
            local y=bp(r.base-a.bottom)
            ops[#ops+1]="q "..s.rule.." "..bp(s.rule_width).." w "..bp(x).." "..y.." m "..bp(x+w).." "..y.." l S Q"
          end
        end
      end
    end
    if #ops>0 then r.box.list=node.insert_before(r.box.list,r.box.list,literal(table.concat(ops,"\n"))) end
  end
end
function M.shipout(head)
  if not sizing then return head end
  -- Evitar medir cajas de texto, códigos y otras estructuras ajenas a las
  -- tablas. Solo las ramas con una fila marcada requieren coordenadas.
  local groups,relevant={},{}
  local function contains(n)
    local yes=n.id==H and n.subtype==4 and (node.has_attribute(n,table_attr) or 0)>0
    if n.list then for c in node.traverse(n.list) do
      if (c.id==H or c.id==V) and contains(c) then yes=true end
    end end
    relevant[node.direct.todirect(n)]=yes
    return yes
  end
  for n in node.traverse(head) do
    if (n.id==H or n.id==V) and contains(n) then collect(n,0,n.height,groups,relevant) end
  end
  for _,rows in pairs(groups) do paint(rows) end
  return head
end
luatexbase.add_to_callback("pre_shipout_filter",M.shipout,"md_table_paint")
return M
