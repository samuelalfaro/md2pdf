-- Laboratorio autónomo de tablas editoriales. LuaTeX, texto TrueType nativo,
-- geometría PDF; no Pandoc, no datos externos, no cambios al pipeline.
local T = {}
local ttf = dofile("../../lua/ttfglyph.lua")
local sp = function(pt) return math.floor(pt*65536 + .5) end
local bp = function(n) return string.format("%.4f", n/65781.76) end
local fontdir = os.getenv("MD_TABLE_FONT_DIR") or os.getenv("MD_USER_FONTS_PATH")
  or ((os.getenv("XDG_DATA_HOME") or os.getenv("HOME").."/.local/share").."/md2pdf/fonts")
local files = {
  head="AbyssinicaSIL-Regular.ttf",
  regular="FiraSans-Book.ttf", bold="FiraSans-Medium.ttf",
  italic="FiraSans-BookItalic.ttf", bolditalic="FiraSans-SemiBoldItalic.ttf",
  emoji="OpenMoji-black-glyf.ttf", fallback="UnifontExMono.ttf",
}
local face, defined, needed = {}, {}, {}
for role, name in pairs(files) do
  local path = fontdir.."/"..name
  face[role] = { path=path, ttf=ttf.open(path), name=name:gsub("%.ttf$","") }
end
local function run(text, style) return {text=text, style=style} end
local function runs(cell)
  if type(cell)=="string" then return {run(cell,"regular")} end
  if cell.text then return {cell} end
  return cell
end
local defaults = {
  min_fraction=.48, max_fraction=.94, min_column=35,
  padding_x=8, padding_y=4.5, line_height=12.8,
  body_size=9.5, header_size=10.5, radius=4,
  border_width=.45, border_color=.27, separator_width=.35, separator_color=.27,
  header_fill=false, odd_fill=false, even_fill=.965,
  text_color=0, header_color=0,
}
local function config(overrides)
  local s = {}; for k,v in pairs(defaults) do s[k]=v end
  for k,v in pairs(overrides or {}) do s[k]=v end
  return s
end

-- Las cuatro variantes del cuerpo usan exactamente los archivos de v5.
-- Igual que H1 y cuerpo: las cadenas tienen orden distinto según su rol.
local function chain(role, style)
  style=style or "regular"
  assert(files[style], "Variante desconocida: "..style)
  if role=="head" then return {"head",style,"emoji","fallback"} end
  return {style,"head","emoji","fallback"}
end
local function utf16(cp)
  if cp<0x10000 then return string.format("%04X",cp) end
  cp=cp-0x10000
  return string.format("%04X%04X",0xD800+(cp>>10),0xDC00+(cp&1023))
end
local function remember(cell)
  for _,r in ipairs(runs(cell)) do
    for _,cp in utf8.codes(r.text) do
      if cp~=10 then needed[cp]=true end
    end
  end
end
local function native_font(role, size)
  local key=role..":"..size
  if defined[key] then return defined[key] end
  local f=face[role]; local chars={}
  local scale=size/f.ttf.units
  for cp in pairs(needed) do
    local gid=f.ttf:gid(cp)
    if gid~=0 then
      local ymax,ymin=0,0
      for _,contour in ipairs(f.ttf:contours(gid)) do
        for _,p in ipairs(contour) do
          ymax=math.max(ymax,p.y); ymin=math.min(ymin,p.y)
        end
      end
      chars[cp]={index=gid,width=math.floor(f.ttf:advance(gid)*scale+.5),
        height=math.ceil(ymax*scale),depth=math.ceil(-ymin*scale),tounicode=utf16(cp)}
    end
  end
  local space=chars[32] and chars[32].width or math.floor(size/4)
  local id=font.define({
    name=f.name, fullname=f.name, fontname=f.name, psname=f.name,
    filename=f.path, type="real", format="truetype", embedding="subset",
    encodingbytes=2, tounicode=1, size=size, designsize=size,
    characters=chars, units_per_em=f.ttf.units,
    parameters={slant=0,space=space,space_stretch=0,space_shrink=0,
      x_height=math.floor(size*.5),quad=size,extra_space=0}
  })
  defined[key]={id=id,chars=chars}
  return defined[key]
end
local function tokens(cell, role, size)
  local out={}
  for _,r in ipairs(runs(cell)) do
    local order=chain(role,r.style)
    for _,cp in utf8.codes(r.text) do
      if cp==10 then out[#out+1]={cp=10,w=0}
      else
        local chosen
        for _,name in ipairs(order) do
          local f=native_font(name,size)
          local ch=f.chars[cp]
          if ch then chosen={cp=cp,font=f.id,w=ch.width,h=ch.height,d=ch.depth,face=name}; break end
        end
        assert(chosen,string.format("Sin glifo U+%04X en la cascada",cp))
        out[#out+1]=chosen
      end
    end
  end
  return out
end
local function natural(ts)
  local w,maxw=0,0
  for _,t in ipairs(ts) do
    if t.cp==10 then maxw=math.max(w,maxw); w=0 else w=w+t.w end
  end
  return math.max(w,maxw)
end
-- Espaciado de palabra natural, cortes preferentes en espacios.
-- Si no cabe una sola palabra, se parte por caracteres (sin reducir la fuente).
local function wrap(ts, limit)
  local result,line,width={}, {},0
  local function flush()
    while #line>0 and line[#line].cp==32 do width=width-line[#line].w; line[#line]=nil end
    result[#result+1]={tokens=line,w=width}
    line={}; width=0
  end
  local i=1
  while i<=#ts do
    local t=ts[i]
    if t.cp==10 then flush(); i=i+1
    elseif t.cp==32 then
      if #line>0 then line[#line+1]=t; width=width+t.w end
      i=i+1
    else
      local j,w=i,0
      while j<=#ts and ts[j].cp~=32 and ts[j].cp~=10 do w=w+ts[j].w; j=j+1 end
      if #line>0 and width+w>limit then flush() end
      while i<j do
        local c=ts[i]
        assert(c.w<=limit,"Una celda es más estrecha que un glifo")
        if #line>0 and width+c.w>limit then flush() end
        line[#line+1]=c; width=width+c.w; i=i+1
      end
    end
  end
  flush()
  return result
end
local function longest_word(ts)
  local w,maxw=0,0
  for _,t in ipairs(ts) do
    if t.cp==32 or t.cp==10 then maxw=math.max(w,maxw); w=0
    else w=w+t.w end
  end
  return math.max(w,maxw)
end
local function column_widths(natural_width, minimum, available, s)
  local n=#natural_width
  local mincol=sp(s.min_column)
  local maxw=math.floor(available*s.max_fraction)
  assert(n*mincol<=maxw,"No caben todas las columnas")
  local sum,floor_sum=0,0
  for i=1,n do
    natural_width[i]=math.max(mincol,natural_width[i]); sum=sum+natural_width[i]
    minimum[i]=math.max(mincol,minimum[i]); floor_sum=floor_sum+minimum[i]
  end
  -- Normalmente se preservan las palabras completas, en especial las
  -- etiquetas cortas y los importes. Solo si no caben se cede ese mínimo.
  if floor_sum>maxw then
    for i=1,n do
      minimum[i]=mincol+math.floor((minimum[i]-mincol)*(maxw-n*mincol)/(floor_sum-n*mincol))
    end
    floor_sum=0; for _,m in ipairs(minimum) do floor_sum=floor_sum+m end
  end
  local target=math.min(maxw,math.max(sum,math.floor(available*s.min_fraction)))
  local widths,used={},0
  for i=1,n do
    local w
    if i==n then w=target-used
    elseif target<sum then
      w=minimum[i]+math.floor((natural_width[i]-minimum[i])*(target-floor_sum)/(sum-floor_sum))
    else w=math.floor(natural_width[i]*target/sum) end
    widths[i]=w; used=used+w
  end
  return widths,target
end
local function color(c, stroke)
  if type(c)=="number" then
    assert(c>=0 and c<=1)
    return tostring(c)..(stroke and " G" or " g")
  end
  assert(type(c)=="table" and #c==3,"Color: gris 0–1 o {r,g,b}")
  for _,x in ipairs(c) do assert(x>=0 and x<=1) end
  return table.concat(c," ")..(stroke and " RG" or " rg")
end
local function white(c)
  return not c or c==1 or (type(c)=="table" and c[1]==1 and c[2]==1 and c[3]==1)
end
local function rounded(w,h,r)
  r=math.max(0,math.min(r,w/2,h/2))
  local k=r*.5522847498307936
  local function xy(x,y) return bp(x).." "..bp(y) end
  if r==0 then return "0 0 "..xy(w,h).." re" end
  return table.concat({
    xy(r,0).." m", xy(w-r,0).." l", xy(w-r+k,0).." "..xy(w,r-k).." "..xy(w,r).." c",
    xy(w,h-r).." l", xy(w,h-r+k).." "..xy(w-r+k,h).." "..xy(w-r,h).." c",
    xy(r,h).." l", xy(r-k,h).." "..xy(0,h-r+k).." "..xy(0,h-r).." c",
    xy(0,r).." l", xy(0,r-k).." "..xy(r-k,0).." "..xy(r,0).." c h"
  }," ")
end
local function literal(data)
  local n=node.new("whatsit","pdf_literal")
  n.mode=0; n.data=data; return n
end
local function kern(k) local n=node.new("kern"); n.kern=k; return n end
local function glyphline(line)
  local head,tail
  for _,t in ipairs(line.tokens) do
    local g=node.new("glyph"); g.font=t.font; g.char=t.cp
    if tail then tail.next=g; g.prev=tail else head=g end
    tail=g
  end
  local b=node.new("hlist"); b.dir="TLT"; b.list=head; b.width=line.w
  return b
end
local function layout(spec, available)
  local s=config(spec.style)
  local n=#spec.columns
  local rows,widths,minimum={},{},{}
  for i=1,n do widths[i]=0; minimum[i]=0 end
  for j,row in ipairs(spec.rows) do
    assert(#row==n,"Número de celdas distinto del de columnas")
    local cells={}
    for i,cell in ipairs(row) do
      local ts=tokens(cell,j==1 and "head" or "body",sp(j==1 and s.header_size or s.body_size))
      cells[i]=ts
      widths[i]=math.max(widths[i],natural(ts)+2*sp(s.padding_x))
      minimum[i]=math.max(minimum[i],longest_word(ts)+2*sp(s.padding_x))
    end
    rows[j]={cells=cells}
  end
  local w; widths,w=column_widths(widths,minimum,available,s)
  local total=0
  local step=sp(s.line_height)
  for _,row in ipairs(rows) do
    local count,asc,desc=1,0,0
    for i,ts in ipairs(row.cells) do
      row.cells[i]=wrap(ts,widths[i]-2*sp(s.padding_x))
      count=math.max(count,#row.cells[i])
      for _,t in ipairs(ts) do asc=math.max(asc,t.h or 0); desc=math.max(desc,t.d or 0) end
    end
    row.step=math.max(step,asc+desc+sp(1))
    row.asc=asc
    row.h=count*row.step+2*sp(s.padding_y)
    row.top=total; total=total+row.h
  end
  return {style=s,rows=rows,widths=widths,w=w,h=total}
end
function T.box(spec,available)
  local l=layout(spec,available)
  local s,w,h=l.style,l.w,l.h
  local path=rounded(w,h,sp(s.radius))
  local head,tail
  local function add(n)
    if tail then tail.next=n; n.prev=tail else head=n end
    tail=n
  end
  -- Toda banda se recorta con el contorno común. Blanco = no pintar.
  local paint={"q",path.." W n"}
  for j,row in ipairs(l.rows) do
    local c
    if j==1 then c=s.header_fill
    elseif (j-1)%2==1 then c=s.odd_fill
    else c=s.even_fill end
    if not white(c) then
      paint[#paint+1]=color(c,false).." 0 "..bp(h-row.top-row.h).." "..bp(w).." "..bp(row.h).." re f"
    end
  end
  paint[#paint+1]="Q"
  add(literal(table.concat(paint,"\n")))
  for j,row in ipairs(l.rows) do
    add(literal("q "..color(j==1 and s.header_color or s.text_color,false)))
    local x=0
    for i,lines in ipairs(row.cells) do
      for k,line in ipairs(lines) do
        local pos=x+sp(s.padding_x)
        local align=spec.columns[i]
        if align=="r" then pos=x+l.widths[i]-sp(s.padding_x)-line.w
        elseif align=="c" then pos=x+math.floor((l.widths[i]-line.w)/2) end
        local baseline=h-row.top-sp(s.padding_y)-row.asc-(k-1)*row.step
        add(kern(pos))
        local b=glyphline(line); b.shift=-baseline; add(b)
        add(kern(-pos-line.w))
      end
      x=x+l.widths[i]
    end
    add(literal("Q"))
  end
  -- Solo un filete bajo la cabecera y un contorno; ninguna otra cuadrícula.
  local strokes={"q"}
  if s.border_width>0 then
    strokes[#strokes+1]=color(s.border_color,true).." "..bp(sp(s.border_width)).." w "..path.." S"
  end
  if s.separator_width>0 then
    local y=h-l.rows[1].h
    strokes[#strokes+1]=color(s.separator_color,true).." "..bp(sp(s.separator_width)).." w 0 "..bp(y).." m "..bp(w).." "..bp(y).." l S"
  end
  strokes[#strokes+1]="Q"
  add(literal(table.concat(strokes,"\n")))
  local box=node.new("hlist"); box.dir="TLT"; box.list=head; box.width=w; box.height=h; box.depth=0
  texio.write_nl("term and log",string.format("TABLA %s: %.2f x %.2f pt, %d filas",spec.name,w/65536,h/65536,#l.rows))
  return box,l
end

-- Muestras locales, sin entrada ni Markdown.
local examples={
  {name="Inventario",columns={"l","r","l"},rows={
    {"Material","Cantidad","Estado"},
    {"Papel verjurado","250","Disponible"},
    {"Tinta negra","4","Reservada"},
    {"Tipos de plomo","36","En uso"},
    {"Cuaderno","12","Disponible"},
  }},
  {name="Libro de entradas",columns={"l","l","r","r","r"},rows={
    {"Fecha","Concepto","Uds.","Importe","Saldo"},
    {"03.12.1940","Papel para formularios","20","12,50","112,50"},
    {"06.12.1940","Ajuste de tipos y composición","1","8,75","121,25"},
    {"10.12.1940","Tinta, rodillos y útiles","4","6,20","127,45"},
    {"15.12.1940","Tirada de talonarios numerados","50","34,00","161,45"},
    {"18.12.1940","Encuadernación de libros de cuentas","3","18,25","179,70"},
    {"20.12.1940","Cartulina para cubiertas","12","4,80","184,50"},
    {"22.12.1940","Corte y guillotina","1","5,25","189,75"},
    {"24.12.1940","Numeradores de recambio","2","3,30","193,05"},
    {"28.12.1940","Preparación del siguiente volumen","1","9,50","202,55"},
    {"31.12.1940",run("TOTAL","bold"),"",{text="102,55",style="bold"},{text="202,55",style="bold"}},
  }},
  {name="Sin relleno",columns={"l","r"},style={odd_fill=1,even_fill={1,1,1}},rows={
    {"Concepto","Total"},{"Papel","12,50"},{"Tinta","6,20"},{"Composición","8,75"},
  }},
  {name="Cebra invertida",columns={"l","r"},style={odd_fill=.94,even_fill=false},rows={
    {"Concepto","Total"},{"Papel","12,50"},{"Tinta","6,20"},{"Composición","8,75"},
  }},
  {name="Cobertura y ajuste",columns={"l","l","r"},style={max_fraction=.88},rows={
    {"Muestra","Descripción","Valor"},
    {"አቢሲኒካ","El cuerpo acude a Abyssinica SIL cuando Fira no cubre los caracteres etiópicos.","12,50"},
    {"漢字","Caracteres CJK de UnifontEx, conservando el ancho de columna y la fuente de texto.","8,75"},
    {"🛠",{run("OpenMoji","bold"),run(" Black como glifo tipográfico de respaldo; "),run("cursiva","italic"),run(" y "),run("negrita cursiva","bolditalic")},"6,20"},
  }},
}
local labels={
  {text="Cuaderno de imprenta",role="head",size=23},
  {text="LABORATORIO MD2PDF · TABLAS EDITORIALES",size=9,style="bold"},
  {text="01  Inventario",role="head",size=15},
  {text="Una tabla breve gana aire sin ocupar por fuerza toda la caja.",size=10},
  {text="02  Libro de entradas",role="head",size=15},
  {text="Ancho natural, importes alineados y un único filete bajo la cabecera.",size=10},
  {text="03  Blanco y cebra",role="head",size=23},
  {text="Blanco sin relleno. La alternancia puede empezar en cualquiera de las filas.",size=10},
  {text="Sin pintura de fondo",role="head",size=13},
  {text="Cebra invertida · gris 0,94",role="head",size=13},
  {text="04  Ajuste y cascada tipográfica",role="head",size=15},
  {text="Si una tabla crece, se ajustan las columnas y se envuelve el texto.",size=10},
  {text="Abyssinica SIL / Fira Sans / OpenMoji Black / UnifontEx",size=9},
}
for _,s in ipairs(examples) do for _,row in ipairs(s.rows) do for _,c in ipairs(row) do remember(c) end end end
for _,l in ipairs(labels) do remember(l) end
needed[32]=true
function T.write(i)
  local b=T.box(examples[i],tex.hsize)
  node.write(b)
end
function T.label(i)
  local l=labels[i]
  local ts=tokens(l,l.role or "body",sp(l.size))
  local b=glyphline({tokens=ts,w=natural(ts)})
  for _,t in ipairs(ts) do b.height=math.max(b.height,t.h); b.depth=math.max(b.depth,t.d) end
  node.write(b)
end
return T
