-- Uso: texlua probe.lua fuente.ttf|otf [glifo]
kpse.set_program_name("luatex")
local font, ch = arg[1], arg[2] or "g"
assert(font, "uso: texlua probe.lua fuente.ttf|otf [glifo]")
local mp = mplib.new{
  ini_version = true,
  find_file = function(name, mode, ft)
    if mode == "w" then return name end
    local kind = ({ tfm = "tfm", map = "map", pfb = "type1 fonts", enc = "enc files" })[ft]
    local r = (kind and kpse.find_file(name, kind)) or kpse.find_file(name) or name
    io.stderr:write("find ", tostring(name), " [", tostring(ft), "] -> ", tostring(r), "\n")
    return r
  end,
}
local r = mp:execute(string.format([[
picture p; p := nullpicture;
path q;
q := glyph "%s" of "%s";
addto p contour q;
shipout p;
end
]], ch, font))
print("estado", r.status, "(0 = bien)")
if r.log and #r.log > 0 then print(r.log) end
local fig = r.fig and r.fig[1]
if not fig then print("sin figura"); os.exit(1) end
local o = fig:objects()[1]
print("objetos:", #fig:objects(), "tipo:", o and o.type)
if o and o.path then
  print("puntos de la trayectoria:", #o.path)
  local p = o.path[1]
  print("primer punto:", p.x_coord, p.y_coord, "control:", p.right_x, p.right_y)
end
