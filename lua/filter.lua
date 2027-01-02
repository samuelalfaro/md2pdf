  local font_ranges = {
  -- Roles de header v3. Los rangos son aproximaciones lógicas para la cascada;
  -- la cobertura real la decide la fuente en LuaLaTeX/fontspec.
  main = {
    {0x0020,0x007E},
    {0x00A0,0x00AC},
    {0x00AE,0x02B2},
    {0x02B4,0x02B4},
    {0x02B7,0x02BC},
    {0x02BF,0x02C0},
    {0x02C6,0x02C8},
    {0x02CA,0x02CC},
    {0x02CE,0x02D1},
    {0x02D4,0x02D4},
    {0x02D6,0x02DE},
    {0x02E0,0x02E9},
    {0x02EE,0x02EE},
    {0x0300,0x030D},
    {0x030F,0x030F},
    {0x0311,0x0313},
    {0x0316,0x0321},
    {0x0323,0x032D},
    {0x032F,0x0332},
    {0x0334,0x0336},
    {0x0339,0x033D},
    {0x0342,0x0342},
    {0x0345,0x0345},
    {0x035C,0x035C},
    {0x0361,0x0361},
    {0x0370,0x0377},
    {0x037A,0x037F},
    {0x0384,0x038A},
    {0x038C,0x038C},
    {0x038E,0x03A1},
    {0x03A3,0x03E1},
    {0x03F0,0x0479},
    {0x048A,0x052F},
    {0x0E3F,0x0E3F},
    {0x1D4A,0x1D4A},
    {0x1D6C,0x1D76},
    {0x1D7B,0x1D7B},
    {0x1D91,0x1D91},
    {0x1DBF,0x1DBF},
    {0x1DC4,0x1DC9},
    {0x1E02,0x1E05},
    {0x1E0A,0x1E0F},
    {0x1E12,0x1E13},
    {0x1E1E,0x1E1F},
    {0x1E24,0x1E25},
    {0x1E2E,0x1E2F},
    {0x1E36,0x1E37},
    {0x1E3C,0x1E41},
    {0x1E44,0x1E47},
    {0x1E4A,0x1E4D},
    {0x1E50,0x1E57},
    {0x1E5A,0x1E5B},
    {0x1E60,0x1E63},
    {0x1E6A,0x1E71},
    {0x1E78,0x1E79},
    {0x1E80,0x1E85},
    {0x1E92,0x1E93},
    {0x1E9E,0x1E9E},
    {0x1EA0,0x1EF9},
    {0x1F00,0x1F15},
    {0x1F18,0x1F1D},
    {0x1F20,0x1F45},
    {0x1F48,0x1F4D},
    {0x1F50,0x1F57},
    {0x1F59,0x1F59},
    {0x1F5B,0x1F5B},
    {0x1F5D,0x1F5D},
    {0x1F5F,0x1F7D},
    {0x1F80,0x1FB4},
    {0x1FB6,0x1FC4},
    {0x1FC6,0x1FD3},
    {0x1FD6,0x1FDB},
    {0x1FDD,0x1FEF},
    {0x1FF2,0x1FF4},
    {0x1FF6,0x1FFE},
    {0x2007,0x2008},
    {0x2010,0x2016},
    {0x2018,0x201A},
    {0x201C,0x201E},
    {0x2020,0x2022},
    {0x2026,0x2026},
    {0x2030,0x2030},
    {0x2039,0x203A},
    {0x203F,0x203F},
    {0x2044,0x2044},
    {0x204A,0x204A},
    {0x2070,0x2070},
    {0x2074,0x208E},
    {0x20A1,0x20A1},
    {0x20A6,0x20A6},
    {0x20A9,0x20AC},
    {0x20AF,0x20AF},
    {0x20B4,0x20B4},
    {0x20B9,0x20BA},
    {0x20BD,0x20BD},
    {0x210A,0x210A},
    {0x2113,0x2113},
    {0x2116,0x2116},
    {0x2122,0x2122},
    {0x2126,0x2126},
    {0x212E,0x212E},
    {0x2153,0x215F},
    {0x2190,0x2199},
    {0x21E6,0x21EA},
    {0x2202,0x2202},
    {0x2205,0x2206},
    {0x220F,0x220F},
    {0x2211,0x2212},
    {0x2215,0x2215},
    {0x2219,0x221A},
    {0x221E,0x221E},
    {0x222B,0x222B},
    {0x2248,0x2248},
    {0x2260,0x2260},
    {0x2264,0x2265},
    {0x22C5,0x22C5},
    {0x2326,0x2328},
    {0x232B,0x232B},
    {0x23CE,0x23CE},
    {0x23FB,0x23FE},
    {0x25AF,0x25AF},
    {0x25B2,0x25B2},
    {0x25B4,0x25B4},
    {0x25B6,0x25B6},
    {0x25B8,0x25B8},
    {0x25BA,0x25BA},
    {0x25BC,0x25BC},
    {0x25BE,0x25BE},
    {0x25C0,0x25C0},
    {0x25C2,0x25C2},
    {0x25C4,0x25C4},
    {0x25CA,0x25CA},
    {0x25CF,0x25CF},
    {0x27A1,0x27A1},
    {0x2981,0x2981},
    {0x2B05,0x2B07},
    {0x2B58,0x2B58},
    {0x2C64,0x2C66},
    {0x2C6D,0x2C6D},
    {0x2C71,0x2C73},
    {0xA789,0xA78D},
    {0xA7AA,0xA7AA},
    {0xA7AD,0xA7AE},
    {0xA7B2,0xA7B7},
    {0xAB53,0xAB53},
    {0xFB01,0xFB02},
    {0x01F310,0x01F310},
  },
  header = {
    {0x0020,0x007E},
    {0x00A0,0x00AC},
    {0x00AE,0x00FF},
    {0x0131,0x0131},
    {0x0152,0x0153},
    {0x0160,0x0161},
    {0x0178,0x0178},
    {0x017D,0x017E},
    {0x0192,0x0192},
    {0x02C6,0x02C7},
    {0x02C9,0x02C9},
    {0x02D0,0x02D0},
    {0x02D8,0x02DD},
    {0x0300,0x0304},
    {0x0307,0x0308},
    {0x030B,0x030C},
    {0x030F,0x030F},
    {0x034F,0x034F},
    {0x03C0,0x03C0},
    {0x1200,0x1248},
    {0x124A,0x124D},
    {0x1250,0x1256},
    {0x1258,0x1258},
    {0x125A,0x125D},
    {0x1260,0x1288},
    {0x128A,0x128D},
    {0x1290,0x12B0},
    {0x12B2,0x12B5},
    {0x12B8,0x12BE},
    {0x12C0,0x12C0},
    {0x12C2,0x12C5},
    {0x12C8,0x12D6},
    {0x12D8,0x1310},
    {0x1312,0x1315},
    {0x1318,0x135A},
    {0x135D,0x137C},
    {0x1380,0x1399},
    {0x2000,0x200A},
    {0x2010,0x2015},
    {0x2018,0x201A},
    {0x201C,0x201E},
    {0x2020,0x2022},
    {0x2026,0x2029},
    {0x202F,0x2030},
    {0x2039,0x203B},
    {0x2044,0x2044},
    {0x2070,0x2070},
    {0x2074,0x2079},
    {0x2080,0x2089},
    {0x20AC,0x20AC},
    {0x2122,0x2122},
    {0x2126,0x2126},
    {0x2202,0x2202},
    {0x2205,0x2206},
    {0x220F,0x220F},
    {0x2211,0x2212},
    {0x2219,0x221A},
    {0x221E,0x221E},
    {0x222B,0x222B},
    {0x2248,0x2248},
    {0x2260,0x2260},
    {0x2264,0x2265},
    {0x2423,0x2423},
    {0x2460,0x2468},
    {0x25CA,0x25CA},
    {0x25CC,0x25CC},
    {0x2713,0x2713},
    {0x2D80,0x2D96},
    {0x2DA0,0x2DA6},
    {0x2DA8,0x2DAE},
    {0x2DB0,0x2DB6},
    {0x2DB8,0x2DBE},
    {0x2DC0,0x2DC6},
    {0x2DC8,0x2DCE},
    {0x2DD0,0x2DD6},
    {0x2DD8,0x2DDE},
    {0xAB01,0xAB06},
    {0xAB09,0xAB0E},
    {0xAB11,0xAB16},
    {0xAB20,0xAB26},
    {0xAB28,0xAB2E},
    {0xE494,0xE494},
    {0xE496,0xE496},
    {0xFB01,0xFB02},
    {0xFE00,0xFE0F},
    {0xFFFC,0xFFFD},
    {0x01E7E0,0x01E7E6},
    {0x01E7E8,0x01E7EB},
    {0x01E7ED,0x01E7EE},
    {0x01E7F0,0x01E7FE},
  },
  mono = {
    {0x0020,0x007E},
    {0x00A0,0x00AC},
    {0x00AE,0x024F},
    {0x0292,0x0292},
    {0x02BC,0x02BC},
    {0x02C6,0x02C7},
    {0x02C9,0x02C9},
    {0x02D8,0x02DD},
    {0x0311,0x0311},
    {0x0384,0x0386},
    {0x0388,0x038A},
    {0x038C,0x038C},
    {0x038E,0x03A1},
    {0x03A3,0x03CE},
    {0x0400,0x045F},
    {0x0462,0x0463},
    {0x0472,0x0475},
    {0x048A,0x04F9},
    {0x1E80,0x1E85},
    {0x1EF2,0x1EF3},
    {0x1F00,0x1F15},
    {0x1F18,0x1F1D},
    {0x1F20,0x1F45},
    {0x1F48,0x1F4D},
    {0x1F50,0x1F57},
    {0x1F59,0x1F59},
    {0x1F5B,0x1F5B},
    {0x1F5D,0x1F5D},
    {0x1F5F,0x1F7D},
    {0x1F80,0x1FB4},
    {0x1FB6,0x1FC4},
    {0x1FC6,0x1FD3},
    {0x1FD6,0x1FDB},
    {0x1FDD,0x1FEF},
    {0x1FF2,0x1FF4},
    {0x1FF6,0x1FFE},
    {0x2013,0x2015},
    {0x2018,0x201A},
    {0x201C,0x201E},
    {0x2020,0x2022},
    {0x2026,0x2026},
    {0x2030,0x2030},
    {0x2039,0x203A},
    {0x2044,0x2044},
    {0x2070,0x2070},
    {0x2074,0x2079},
    {0x2080,0x2089},
    {0x20AC,0x20AC},
    {0x20AE,0x20AE},
    {0x20B4,0x20B4},
    {0x20B9,0x20B9},
    {0x2113,0x2113},
    {0x2116,0x2116},
    {0x2122,0x2122},
    {0x2126,0x2126},
    {0x212E,0x212E},
    {0x2153,0x215E},
    {0x2202,0x2202},
    {0x2206,0x2206},
    {0x220F,0x220F},
    {0x2211,0x2212},
    {0x2215,0x2215},
    {0x2219,0x221A},
    {0x221E,0x221E},
    {0x222B,0x222B},
    {0x2248,0x2248},
    {0x2260,0x2260},
    {0x2264,0x2265},
    {0x2500,0x2500},
    {0x2502,0x2502},
    {0x250C,0x250C},
    {0x2510,0x2510},
    {0x2514,0x2514},
    {0x2518,0x2518},
    {0x251C,0x251C},
    {0x2524,0x2524},
    {0x252C,0x252C},
    {0x2534,0x2534},
    {0x253C,0x253C},
    {0x2550,0x256C},
    {0x2588,0x2588},
    {0x2591,0x2593},
    {0x25CA,0x25CA},
    {0xE0FF,0xE0FF},
    {0xEFFD,0xEFFD},
    {0xF000,0xF002},
    {0xF506,0xF511},
    {0xF80A,0xF81D},
    {0xFB01,0xFB02},
    {0xFFFD,0xFFFD},
  },
  emojifont = {
    {0x0020,0x0020},
    {0x0023,0x0023},
    {0x002A,0x002A},
    {0x002D,0x002D},
    {0x0030,0x0039},
    {0x00A9,0x00A9},
    {0x00AE,0x00AE},
    {0x203C,0x203C},
    {0x2049,0x2049},
    {0x20E3,0x20E3},
    {0x2117,0x2117},
    {0x2120,0x2120},
    {0x2122,0x2122},
    {0x2139,0x2139},
    {0x2194,0x2199},
    {0x21A9,0x21AA},
    {0x229C,0x229C},
    {0x231A,0x231B},
    {0x2328,0x2328},
    {0x23CF,0x23CF},
    {0x23E9,0x23F3},
    {0x23F8,0x23FE},
    {0x24C2,0x24C2},
    {0x25A1,0x25A1},
    {0x25AA,0x25AE},
    {0x25B6,0x25B6},
    {0x25C0,0x25C0},
    {0x25C9,0x25C9},
    {0x25D0,0x25D1},
    {0x25E7,0x25EA},
    {0x25ED,0x25EE},
    {0x25FB,0x25FE},
    {0x2600,0x2605},
    {0x260E,0x260E},
    {0x2611,0x2611},
    {0x2614,0x2615},
    {0x2618,0x2618},
    {0x261D,0x261D},
    {0x2620,0x2620},
    {0x2622,0x2623},
    {0x2626,0x2626},
    {0x262A,0x262A},
    {0x262E,0x262F},
    {0x2638,0x263A},
    {0x2640,0x2640},
    {0x2642,0x2642},
    {0x2648,0x2660},
    {0x2663,0x2663},
    {0x2665,0x2666},
    {0x2668,0x2668},
    {0x267B,0x267B},
    {0x267E,0x267F},
    {0x2692,0x2697},
    {0x2699,0x2699},
    {0x269B,0x269C},
    {0x26A0,0x26A1},
    {0x26A7,0x26A7},
    {0x26AA,0x26AB},
    {0x26B0,0x26B1},
    {0x26BD,0x26BE},
    {0x26C4,0x26C5},
    {0x26C8,0x26C8},
    {0x26CE,0x26CF},
    {0x26D1,0x26D1},
    {0x26D3,0x26D4},
    {0x26E9,0x26EA},
    {0x26F0,0x26F5},
    {0x26F7,0x26FA},
    {0x26FD,0x26FD},
    {0x2702,0x2702},
    {0x2705,0x2705},
    {0x2708,0x270D},
    {0x270F,0x270F},
    {0x2712,0x2712},
    {0x2714,0x2714},
    {0x2716,0x2716},
    {0x271D,0x271D},
    {0x2721,0x2721},
    {0x2728,0x2728},
    {0x2733,0x2734},
    {0x2744,0x2744},
    {0x2747,0x2747},
    {0x274C,0x274C},
    {0x274E,0x274E},
    {0x2753,0x2755},
    {0x2757,0x2757},
    {0x2763,0x2764},
    {0x2795,0x2797},
    {0x27A1,0x27A1},
    {0x27B0,0x27B0},
    {0x27BF,0x27BF},
    {0x2934,0x2935},
    {0x2B05,0x2B07},
    {0x2B0C,0x2B0D},
    {0x2B1B,0x2B1C},
    {0x2B1F,0x2B24},
    {0x2B2E,0x2B2F},
    {0x2B50,0x2B50},
    {0x2B55,0x2B55},
    {0x2B58,0x2B58},
    {0x2B8F,0x2B8F},
    {0x2BBA,0x2BBC},
    {0x2BC3,0x2BC4},
    {0x2BEA,0x2BEB},
    {0x3030,0x3030},
    {0x303D,0x303D},
    {0x3297,0x3297},
    {0x3299,0x3299},
    {0xE000,0xE004},
    {0xE006,0xE009},
    {0xE010,0xE011},
    {0xE040,0xE070},
    {0xE080,0xE09C},
    {0xE09E,0xE0B4},
    {0xE0C0,0xE0CC},
    {0xE0FF,0xE10D},
    {0xE140,0xE14A},
    {0xE150,0xE157},
    {0xE181,0xE189},
    {0xE1C0,0xE1C4},
    {0xE1C6,0xE1DA},
    {0xE200,0xE216},
    {0xE240,0xE269},
    {0xE280,0xE283},
    {0xE2C0,0xE2C4},
    {0xE2C6,0xE2DA},
    {0xE300,0xE303},
    {0xE305,0xE30F},
    {0xE312,0xE316},
    {0xE318,0xE322},
    {0xE324,0xE329},
    {0xE32B,0xE32B},
    {0xE340,0xE348},
    {0xE380,0xE381},
    {0xE420,0xE435},
    {0xF000,0xF000},
    {0xF77A,0xF77A},
    {0xF8FF,0xF8FF},
    {0xFE0F,0xFE0F},
    {0x01F004,0x01F004},
    {0x01F0CF,0x01F0CF},
    {0x01F10D,0x01F10F},
    {0x01F12F,0x01F12F},
    {0x01F16D,0x01F171},
    {0x01F17E,0x01F17F},
    {0x01F18E,0x01F18E},
    {0x01F191,0x01F19A},
    {0x01F1E6,0x01F1FF},
    {0x01F201,0x01F202},
    {0x01F21A,0x01F21A},
    {0x01F22F,0x01F22F},
    {0x01F232,0x01F23A},
    {0x01F250,0x01F251},
    {0x01F260,0x01F265},
    {0x01F300,0x01F321},
    {0x01F324,0x01F393},
    {0x01F396,0x01F397},
    {0x01F399,0x01F39B},
    {0x01F39E,0x01F3F0},
    {0x01F3F3,0x01F3F5},
    {0x01F3F7,0x01F4FD},
    {0x01F4FF,0x01F53D},
    {0x01F549,0x01F54E},
    {0x01F550,0x01F567},
    {0x01F56F,0x01F570},
    {0x01F573,0x01F57A},
    {0x01F587,0x01F587},
    {0x01F58A,0x01F58D},
    {0x01F590,0x01F590},
    {0x01F595,0x01F596},
    {0x01F5A4,0x01F5A5},
    {0x01F5A8,0x01F5A8},
    {0x01F5B1,0x01F5B2},
    {0x01F5BC,0x01F5BC},
    {0x01F5C2,0x01F5C4},
    {0x01F5D1,0x01F5D3},
    {0x01F5DC,0x01F5DE},
    {0x01F5E1,0x01F5E1},
    {0x01F5E3,0x01F5E3},
    {0x01F5E8,0x01F5E8},
    {0x01F5EF,0x01F5EF},
    {0x01F5F3,0x01F5F3},
    {0x01F5FA,0x01F64F},
    {0x01F680,0x01F6C5},
    {0x01F6CB,0x01F6D2},
    {0x01F6D5,0x01F6D8},
    {0x01F6DC,0x01F6E5},
    {0x01F6E9,0x01F6E9},
    {0x01F6EB,0x01F6EC},
    {0x01F6F0,0x01F6F0},
    {0x01F6F3,0x01F6FC},
    {0x01F7E0,0x01F7EB},
    {0x01F7F0,0x01F7F0},
    {0x01F90C,0x01F93A},
    {0x01F93C,0x01F945},
    {0x01F947,0x01F9FF},
    {0x01FA70,0x01FA7C},
    {0x01FA80,0x01FA8A},
    {0x01FA8E,0x01FAC6},
    {0x01FAC8,0x01FAC8},
    {0x01FACD,0x01FADC},
    {0x01FADF,0x01FAEA},
    {0x01FAEF,0x01FAF8},
    {0x01FBC5,0x01FBC9},
  },
  fallback = {{0x0000,0x10FFFF}},
}
  -- Las viñetas reutilizan la tabla font_ranges y la cascada del cuerpo.
  -- Generar las definiciones antes de compilar, sin comprobaciones de glifos en TeX.
  local function md_write_bullet_fonts()
    local path = os.getenv("MD_BULLET_TEX_FILE")
    if not path or path == "" then return end
    local names = {"One", "Two", "Three", "Four", "Five", "Six"}
    local fonts = {main="\\rmfamily", header="\\MDHOneFont",
                   emojifont="\\EmojiTextFont", fallback="\\MDFallbackFont"}
    local chain = {"main", "header", "emojifont", "fallback"}
    local f = assert(io.open(path, "wb"))
    for i, name in ipairs(names) do
      local hex = assert(os.getenv("MD_BULLET_" .. i), "Falta MD_BULLET_" .. i)
      local cp = assert(tonumber(hex, 16), "Viñeta Unicode incorrecta")
      local chosen = "fallback"
      for _, role in ipairs(chain) do
        for _, range in ipairs(font_ranges[role] or {}) do
          if cp >= range[1] and cp <= range[2] then chosen = role; break end
        end
        if chosen == role then break end
      end
      f:write("\\expandafter\\def\\csname MDListBullet", name,
              "\\endcsname{{", fonts[chosen], [[\char"]], hex, "}}\n")
    end
    f:close()
  end
  md_write_bullet_fonts()
font_ranges.h1 = font_ranges.header
font_ranges.h2 = font_ranges.main
font_ranges.h3 = font_ranges.header
font_ranges.h4 = font_ranges.main
font_ranges.h5 = font_ranges.header
font_ranges.h6 = font_ranges.main
local function has_class(el, name)
  for _, cls in ipairs(el.classes or {}) do
    if cls == name then return true end
  end
  return false
end

local function normalize_newlines(text)
  return text:gsub("\r\n", "\n"):gsub("\r", "\n")
end

local function latex_escape(s)
  -- U+E000: marcador temporal en Private Use Area.
  -- Sirve para proteger las contrabarras reales del texto mientras escapamos
  -- los caracteres especiales de LaTeX.
  local BACKSLASH_SENTINEL = utf8.char(0xE000)

  -- 1. Proteger contrabarras literales del texto original.
  s = s:gsub("\\", BACKSLASH_SENTINEL)

  -- 2. Escapar caracteres especiales reales del texto original.
  s = s:gsub("([%%#%$&_{}])", "\\%1")
  s = s:gsub("~", "\\textasciitilde{}")
  s = s:gsub("%^", "\\textasciicircum{}")

  -- 3. Restaurar contrabarras como macro LaTeX segura.
  -- Importante: esto va al final para que las llaves de \textbackslash{}
  -- no sean escapadas por la regla anterior.
  s = s:gsub(BACKSLASH_SENTINEL, "\\textbackslash{}")

  return s
end
-- Contextual font fallback -------------------------------------------------

local fallback_policy = os.getenv("MD_FONT_FALLBACK_POLICY") or "off"

local function split_csv(s)
  local out = {}
  for item in tostring(s or ""):gmatch("[^,%s]+") do
    table.insert(out, item)
  end
  return out
end

local font_chains = {
  h1 = split_csv(os.getenv("MD_H1_FONT_CHAIN") or "h1,header_sans,emojifont,fallback"),
  h2 = split_csv(os.getenv("MD_H2_FONT_CHAIN") or "h2,header_serif,emojifont,fallback"),
  h3 = split_csv(os.getenv("MD_H3_FONT_CHAIN") or "h3,header_sans,emojifont,fallback"),
  h4 = split_csv(os.getenv("MD_H4_FONT_CHAIN") or "h4,header_serif,emojifont,fallback"),
  h5 = split_csv(os.getenv("MD_H5_FONT_CHAIN") or "h5,header_sans,emojifont,fallback"),
  h6 = split_csv(os.getenv("MD_H6_FONT_CHAIN") or "h6,header_serif,emojifont,fallback"),

--  header_serif = split_csv(os.getenv("MD_HEADER_SERIF_FONT_CHAIN")
--      or os.getenv("MD_HEADER_FONT_CHAIN")
--      or "header,main,emojifont,fallback"),
--
--  header_sans = split_csv(os.getenv("MD_HEADER_SANS_FONT_CHAIN")
--      or "main,header,emojifont,fallback"),

  quote = split_csv(os.getenv("MD_BODY_FONT_CHAIN")
      or "main,header,emojifont,fallback"),

  body = split_csv(os.getenv("MD_BODY_FONT_CHAIN")
      or "main,header,emojifont,fallback"),

  code = split_csv(os.getenv("MD_CODE_FONT_CHAIN")
      or "mono,emojifont,fallback"),

}

local function cp_in_ranges(cp, ranges)
  for _, r in ipairs(ranges or {}) do
    if cp >= r[1] and cp <= r[2] then return true end
  end
  return false
end

local function is_combining_for_fallback(cp)
  return (cp >= 0x0300 and cp <= 0x036F)
      or (cp >= 0x1AB0 and cp <= 0x1AFF)
      or (cp >= 0x1DC0 and cp <= 0x1DFF)
      or (cp >= 0x20D0 and cp <= 0x20FF)
      or (cp >= 0xFE20 and cp <= 0xFE2F)
      or cp == 0x0E31
      or (cp >= 0x0E34 and cp <= 0x0E3A)
      or (cp >= 0x0E47 and cp <= 0x0E4E)
end

local function logical_font_supports_cluster(logical_font, cluster)
  -- openmoji queda reservado para un renderer especial futuro.
  -- emojifont sí es una fuente real y puede participar en la cascada.
  if logical_font == "openmoji" then return false end

  local ranges = font_ranges[logical_font]
  if not ranges then return false end

  for _, cp in utf8.codes(cluster) do
    if cp ~= 0xFE0E
        and cp ~= 0xFE0F
        and cp ~= 0x200D then
      if not cp_in_ranges(cp, ranges) then
        return false
      end
    end
  end

  return true
end

local function cluster_label(text)
  local parts = {}
  for _, cp in utf8.codes(text) do
    table.insert(parts, string.format("U+%04X", cp))
  end
  return "MDMissingGlyph: " .. table.concat(parts, " ")
end

local function font_macro_for(logical_font)
  if logical_font == "header" then return "MDUseHeaderFont" end
  if logical_font == "h1" then return "MDUseHOneFont" end
  if logical_font == "h2" then return "MDUseHTwoFont" end
  if logical_font == "h3" then return "MDUseHThreeFont" end
  if logical_font == "h4" then return "MDUseHFourFont" end
  if logical_font == "h5" then return "MDUseHFiveFont" end
  if logical_font == "h6" then return "MDUseHSixFont" end
  if logical_font == "main" then return "MDUseMainFont" end
  if logical_font == "mono" then return "MDUseMonoFont" end
  if logical_font == "emojifont" then return "EmojiTextFont" end
  if logical_font == "fallback" then return "MDUseFallbackFont" end
  return nil
end

local function is_regional_indicator(cp)
  return cp >= 0x1F1E6 and cp <= 0x1F1FF
end

local function split_clusters(text)
  local clusters = {}
  local current = nil
  local prev_was_zwj = false
  local regional_count = 0

  for _, cp in utf8.codes(text) do
    local ch = utf8.char(cp)
    local is_ri = is_regional_indicator(cp)

    if current and (
        is_combining_for_fallback(cp)
        or cp == 0xFE0E
        or cp == 0xFE0F
        or cp == 0x200D
        or prev_was_zwj
        or (is_ri and regional_count == 1)
      ) then

      current = current .. ch

      if is_ri then
        regional_count = regional_count + 1
      end
    else
      if current then
        table.insert(clusters, current)
      end

      current = ch

      if is_ri then
        regional_count = 1
      else
        regional_count = 0
      end
    end

    if not is_ri and cp ~= 0x200D then
      regional_count = 0
    end

    if regional_count >= 2 then
      regional_count = 0
    end

    prev_was_zwj = (cp == 0x200D)
  end

  if current then
    table.insert(clusters, current)
  end

  return clusters
end

local function header_context_for_level(level)
  -- v3: cada nivel tiene contexto propio para preservar su familia completa
  -- regular/bold/italic/bolditalic cuando Pandoc genera * / ** / ***.
  if level == 1 then return "h1" end
  if level == 2 then return "h2" end
  if level == 3 then return "h3" end
  if level == 4 then return "h4" end
  if level == 5 then return "h5" end
  if level == 6 then return "h6" end
  return "body"
end

local function primary_font_for_context(context)
  local chain = font_chains[context] or font_chains.body

  for _, name in ipairs(chain) do
    if name ~= "emojifont" and name ~= "openmoji" then
      return name
    end
  end

  return "fallback"
end

local function is_special_joiner_or_variation(cp)
  return cp == 0xFE0E or cp == 0xFE0F or cp == 0x200D
end

local function cp_supported_by_logical_font(logical_font, cp)
  -- openmoji queda reservado para un renderer PNG/color futuro.
  -- emojifont es fuente real y sí puede cubrir codepoints.
  if logical_font == "openmoji" then
    return false
  end

  -- ZWJ / variation selectors no deben decidir cobertura de fuente.
  if is_special_joiner_or_variation(cp) then
    return true
  end

  local ranges = font_ranges[logical_font]
  if not ranges then return false end

  return cp_in_ranges(cp, ranges)
end

local function cluster_supported_exactly_by(logical_font, cluster)
  -- Cobertura estricta del cluster completo:
  -- base + combinantes. Solo se ignoran ZWJ/VS.
  for _, cp in utf8.codes(cluster) do
    if not is_special_joiner_or_variation(cp) then
      if not cp_supported_by_logical_font(logical_font, cp) then
        return false
      end
    end
  end

  return true
end

local function find_exact_cluster_font(cluster, context)
  local chain = font_chains[context] or font_chains.body

  for _, logical_font in ipairs(chain) do
    if logical_font ~= "openmoji"
        and cluster_supported_exactly_by(logical_font, cluster) then
      return logical_font
    end
  end

  return nil
end

-- Color emoji v5.1 -----------------------------------------------------------
-- El color no decide si algo es emoji: primero decide la cascada tipográfica.
-- Sólo si el cluster ha sido seleccionado por emojifont, y no estamos en código,
-- se intenta promocionar visualmente a OpenMoji PDF color. Si no hay PDF, queda
-- el glifo normal de OpenMoji Black / EmojiTextFont.
local color_emoji_enabled = (os.getenv("MD_COLOR_EMOJI") or "1") == "1"
local openmoji_dir = os.getenv("OPENMOJI_IMG_DIR") or ""
openmoji_dir = openmoji_dir:gsub("[\\/]+$", "")
local emoji_list_path = os.getenv("EMOJI_LIST") or ""
local used_openmoji_assets = {}

-- PDF/A-1 no admite transparencia: los pocos dibujos que la tienen (los lista
-- transparentes.txt, junto a los PDF) se ponen con la fuente negra.
local excluded_openmoji = {}
if os.getenv("PDF_A_MODE") == "1" and (os.getenv("PDF_A_STANDARD") or ""):match("^a%-1") then
  local list = io.open(openmoji_dir .. "/transparentes.txt", "r")
  if list then
    for name in list:lines() do excluded_openmoji[name] = true end
    list:close()
  end
end

local function strip_variation_selectors_hex(hex)
  local out = {}

  for part in tostring(hex):gmatch("[^%-]+") do
    local up = string.upper(part)

    if up ~= "FE0F" and up ~= "FE0E" then
      table.insert(out, up)
    end
  end

  return table.concat(out, "-")
end

local function pad_low_codepoints_4_hex(hex)
  local out = {}
  for part in tostring(hex):gmatch("[^%-]+") do
    local cp = tonumber(part, 16)
    if cp and cp < 0x10000 then
      table.insert(out, string.format("%04X", cp))
    else
      table.insert(out, string.upper(part))
    end
  end
  return table.concat(out, "-")
end

local function file_exists(path)
  local f = io.open(path, "rb")
  if f then f:close(); return true end
  return false
end

local function emoji_hex_name(cluster)
  local parts = {}
  for _, cp in utf8.codes(cluster) do
    table.insert(parts, string.format("%X", cp))
  end
  return table.concat(parts, "-")
end

local function openmoji_asset_hex_for_cluster(cluster)
  if not color_emoji_enabled then return nil end
  if openmoji_dir == "" then return nil end

  local hex = emoji_hex_name(cluster)
  local padded = pad_low_codepoints_4_hex(hex)
  local candidates = {
    hex,
    strip_variation_selectors_hex(hex),
    padded,
    strip_variation_selectors_hex(padded),
  }

  local tried = {}
  for _, candidate in ipairs(candidates) do
    if candidate ~= "" and not tried[candidate] then
      tried[candidate] = true
      if file_exists(openmoji_dir .. "/" .. candidate .. ".pdf") then
        if excluded_openmoji[candidate] then return nil end
        return candidate
      end
    end
  end

  return nil
end

local function emoji_asset_name_from_hex(asset_hex)
  return "emj" .. asset_hex:gsub("%-", "x") .. ".pdf"
end

local function utf16be_hex_with_bom(text)
  local out = {"FEFF"}
  for _, cp in utf8.codes(text) do
    if cp <= 0xFFFF then
      table.insert(out, string.format("%04X", cp))
    else
      cp = cp - 0x10000
      local hi = 0xD800 + math.floor(cp / 0x400)
      local lo = 0xDC00 + (cp % 0x400)
      table.insert(out, string.format("%04X%04X", hi, lo))
    end
  end
  return table.concat(out)
end

local function emoji_chars_latex(text)
  local out = {}
  for _, cp in utf8.codes(text) do
    -- El portador invisible de ActualText necesita glifos reales (PDF/A
    -- prohibe .notdef incluso en modo 3 Tr). La cobertura del cluster, que
    -- admite VS15/VS16/ZWJ sin comprobarlos, no sirve para emitir caracteres.
    -- Se reutiliza el rango bruto de OpenMoji Black; ZWJ se conserva si la
    -- fuente activa lo cubre, aunque la tabla no lo enumere.
    if cp_in_ranges(cp, font_ranges.emojifont) or cp == 0x200D then
      table.insert(out, string.format("\\iffontchar\\font\"%X\\relax\\char\"%X{}\\fi", cp, cp))
    end
  end
  return table.concat(out)
end

local function render_color_emoji(run)
  local asset_hex = run.asset_hex
  local file = emoji_asset_name_from_hex(asset_hex)
  used_openmoji_assets[asset_hex] = file

  local actual = utf16be_hex_with_bom(run.text)
  local chars = emoji_chars_latex(run.text)
  return "\\texorpdfstring{\\EmojiImage{" .. file .. "}{" .. actual .. "}{" .. chars .. "}}{" .. latex_escape(run.text) .. "}"
end

local function write_used_openmoji_assets()
  if not color_emoji_enabled then return end
  if emoji_list_path == "" then return end

  local f = io.open(emoji_list_path, "wb")
  if not f then return end

  local keys = {}
  for asset_hex, _ in pairs(used_openmoji_assets) do
    table.insert(keys, asset_hex)
  end
  table.sort(keys)

  for _, asset_hex in ipairs(keys) do
    f:write(asset_hex, "\t", used_openmoji_assets[asset_hex], "\n")
  end

  f:close()
end


local function render_with_logical_font(logical_font, raw_text)
  local escaped = latex_escape(raw_text)
  local macro = font_macro_for(logical_font)

  if not macro then
    return escaped
  end

  return "\\" .. macro .. "{" .. escaped .. "}"
end

local function wrap_font_run_latex(visual_latex)
  return "\\MDWrapFontRun{" .. visual_latex .. "}"
end

-- Run grouping --------------------------------------------------------------
--
-- Cada run representa una secuencia consecutiva de clusters con:
--   * la misma fuente efectiva
--   * el mismo tipo lógico de salida
--
-- En resilient:
--   - primary    => fuente explícita, sin envoltorio
--   - secundaria => fuente explícita + MDWrapFontRun
--   - sin fuente => plain, sin envoltorio
--
-- En strict:
--   - primary    => fuente explícita, sin diagnóstico
--   - secundaria => MDMissingGlyph{label}{fuente explícita}
--   - sin fuente => MDMissingGlyph{label}{plain}
--
-- El envoltorio MDWrapFontRun se aplica solo en resilient y solo cuando
-- el run no usa la fuente primaria del contexto.

local function classify_cluster(cluster, context)
  local primary = primary_font_for_context(context)
  local selected = find_exact_cluster_font(cluster, context)

  if selected == "emojifont"
      and context ~= "code"
      and color_emoji_enabled then
    local asset_hex = openmoji_asset_hex_for_cluster(cluster)
    if asset_hex then
      return {
        kind = "emoji_color",
        font = "emojifont",
        asset_hex = asset_hex,
        primary = primary,
        context = context,
        text = cluster,
      }
    end
  end

  if fallback_policy == "resilient" then
    if selected then
      return {
        kind = "font",
        font = selected,
        primary = primary,
        context = context,
        text = cluster,
      }
    end

    return {
      kind = "plain",
      font = nil,
      primary = primary,
      context = context,
      text = cluster,
    }
  end

  if fallback_policy == "strict" then
    if selected then
      if selected == primary then
        return {
          kind = "font",
          font = selected,
          primary = primary,
          context = context,
          text = cluster,
        }
      end

      return {
        kind = "diagnostic",
        font = selected,
        primary = primary,
        context = context,
        text = cluster,
      }
    end

    return {
      kind = "diagnostic",
      font = nil,
      primary = primary,
      context = context,
      text = cluster,
    }
  end

  return {
    kind = "plain",
    font = nil,
    primary = primary,
    context = context,
    text = cluster,
  }
end

local function run_needs_wrap(run)
  return fallback_policy == "resilient"
      and run.kind == "font"
      and run.font ~= nil
      and run.font ~= run.primary
end

local function same_run_style(a, b)
  if not a or not b then return false end
  if a.kind == "emoji_color" or b.kind == "emoji_color" then return false end

  return a.kind == b.kind
     and a.font == b.font
     and a.primary == b.primary
     and a.context == b.context
     and run_needs_wrap(a) == run_needs_wrap(b)
end

local function append_or_merge_run(runs, run)
  local last = runs[#runs]

  if same_run_style(last, run) then
    last.text = last.text .. run.text
  else
    table.insert(runs, run)
  end
end

local function render_run(run)
  if run.kind == "emoji_color" then
    return render_color_emoji(run)
  end

  if run.kind == "plain" then
    return latex_escape(run.text)
  end

  if run.kind == "font" then
    local visual = render_with_logical_font(run.font, run.text)
    if run.context == "quote" and run.font == "main" then
      visual = "\\MDUseQuoteFont{" .. latex_escape(run.text) .. "}"
    end

    if run_needs_wrap(run) then
      return wrap_font_run_latex(visual)
    end

    return visual
  end

  if run.kind == "diagnostic" then
    local visual

    if run.font then
      visual = render_with_logical_font(run.font, run.text)
    else
      visual = latex_escape(run.text)
    end

    return "\\MDMissingGlyph{"
        .. latex_escape(cluster_label(run.text))
        .. "}{"
        .. visual
        .. "}"
  end

  return latex_escape(run.text or "")
end

local function render_text_with_policy(text, context)
  if fallback_policy == "off" then
    return latex_escape(text)
  end

  local runs = {}

  for _, cluster in ipairs(split_clusters(text)) do
    local run = classify_cluster(cluster, context)
    append_or_merge_run(runs, run)
  end

  local out = {}
  for _, run in ipairs(runs) do
    table.insert(out, render_run(run))
  end

  return table.concat(out)
end

local transform_blocks_with_policy

local function transform_inlines_with_policy(inlines, context)
  if fallback_policy == "off" then return inlines end

  local out = {}

  for _, inline in ipairs(inlines) do
    if inline.t == "Str" then
      table.insert(
        out,
        pandoc.RawInline("latex", render_text_with_policy(inline.text, context))
      )

    elseif inline.t == "Emph"
        or inline.t == "Strong"
        or inline.t == "SmallCaps"
        or inline.t == "Span"
        or inline.t == "Quoted"
        or inline.t == "Link" then
      inline.content = transform_inlines_with_policy(inline.content, context)
      table.insert(out, inline)

    elseif inline.t == "Note" then
      -- El texto de la nota es cuerpo, esté donde esté su marca.
      inline.content = transform_blocks_with_policy(inline.content, "body")
      table.insert(out, inline)

    else
      table.insert(out, inline)
    end
  end

  return out
end

-- Tablas rectangulares de celdas de texto: las complejas se conservan
-- en el escritor nativo de Pandoc, sin perder spans, pies ni bloques.
local editorial_tables = os.getenv("MD_TABLE_EDITORIAL") == "1"
local function editorial_table_ok(t)
  if not editorial_tables or #t.colspecs == 0 then return false end
  if t.caption and t.caption.long then
    if #t.caption.long>1 then return false end
    if #t.caption.long==1 and t.caption.long[1].t~="Plain" and t.caption.long[1].t~="Para" then return false end
  end
  if t.foot and #t.foot.rows>0 then return false end
  local function rows_ok(rows)
    for _,r in ipairs(rows or {}) do
      if #r.cells ~= #t.colspecs then return false end
      for _,c in ipairs(r.cells) do
        if c.row_span~=1 or c.col_span~=1 or #c.contents>1 then return false end
        if #c.contents==1 then
          if c.contents[1].t~="Plain" and c.contents[1].t~="Para" then return false end
          local unsafe=false
          c.contents[1]:walk({LineBreak=function() unsafe=true end,Note=function() unsafe=true end,
            Image=function() unsafe=true end})
          if unsafe then return false end
        end
      end
    end
    return true
  end
  if t.head and not rows_ok(t.head.rows) then return false end
  for _,b in ipairs(t.bodies) do
    if #b.head>0 or b.row_head_columns>0 or not rows_ok(b.body) then return false end
  end
  return true
end
function transform_blocks_with_policy(blocks, context)
  if fallback_policy == "off" then return blocks end

  local function transform_table_rows(rows, role)
    for _, row in ipairs(rows or {}) do
      for _, cell in ipairs(row.cells or {}) do
        cell.contents = transform_blocks_with_policy(cell.contents, role or "body")
      end
    end
  end

  for _, block in ipairs(blocks) do
    if block.t == "Para" or block.t == "Plain" then
      block.content = transform_inlines_with_policy(block.content, context or "body")

    elseif block.t == "Header" then
      -- Headers are handled by Header(el) so visual fallback can be separated
      -- from bookmark text, which must stay equivalent to off mode.

    elseif block.t == "BulletList" or block.t == "OrderedList" then
      for _, item in ipairs(block.content) do
        transform_blocks_with_policy(item, context)
      end

    elseif block.t == "BlockQuote" or block.t == "Div" then
      block.content = transform_blocks_with_policy(block.content, block.t == "BlockQuote" and "quote" or context)

    elseif block.t == "Table" then
      -- Cabecera, cuerpos (incluidas cabeceras intermedias) y pie.
      if block.head then transform_table_rows(block.head.rows, editorial_table_ok(block) and "h1" or "body") end
      for _, body in ipairs(block.bodies or {}) do
        transform_table_rows(body.head)
        transform_table_rows(body.body)
      end
      if block.foot then transform_table_rows(block.foot.rows) end
      -- La leyenda tambien puede contener Unicode y formato Markdown.
      if block.caption then
        if block.caption.short then
          block.caption.short = transform_inlines_with_policy(block.caption.short, "body")
        end
        if block.caption.long then
          block.caption.long = transform_blocks_with_policy(block.caption.long, "body")
        end
      end

    elseif block.t == "DefinitionList" then
      for _, def in ipairs(block.content) do
        def[1] = transform_inlines_with_policy(def[1], "body")
        for _, blocks2 in ipairs(def[2]) do
          transform_blocks_with_policy(blocks2)
        end
      end
    end
  end

  return blocks
end

local function is_combining(cp)
  return (cp >= 0x0300 and cp <= 0x036F)
      or (cp >= 0x1AB0 and cp <= 0x1AFF)
      or (cp >= 0x1DC0 and cp <= 0x1DFF)
      or (cp >= 0x20D0 and cp <= 0x20FF)
      or (cp >= 0xFE20 and cp <= 0xFE2F)
      or cp == 0x0E31
      or (cp >= 0x0E34 and cp <= 0x0E3A)
      or (cp >= 0x0E47 and cp <= 0x0E4E)
end

local function is_wide(cp)
  return (cp >= 0x1100 and cp <= 0x115F)
      or cp == 0x2329 or cp == 0x232A
      or (cp >= 0x2E80 and cp <= 0xA4CF)
      or (cp >= 0xAC00 and cp <= 0xD7A3)
      or (cp >= 0xF900 and cp <= 0xFAFF)
      or (cp >= 0xFE10 and cp <= 0xFE19)
      or (cp >= 0xFE30 and cp <= 0xFE6F)
      or (cp >= 0xFF00 and cp <= 0xFF60)
      or (cp >= 0xFFE0 and cp <= 0xFFE6)
      or (cp >= 0x1F300 and cp <= 0x1FAFF)
end

local function cluster_display_width(cluster)
  local width = 0
  local has_vs16 = false
  local has_zwj = false

  for _, cp in utf8.codes(cluster) do
    if cp == 0xFE0F then
      has_vs16 = true

    elseif cp == 0x200D then
      has_zwj = true

    elseif cp == 0xFE0E or is_combining(cp) then
      -- Variation selector text y combinantes no añaden columna.

    else
      width = width + (is_wide(cp) and 2 or 1)
    end
  end

  -- Secuencias ZWJ se comportan visualmente como un único emoji.
  if has_zwj then
    return 2
  end

  -- Símbolos con VS16 fuerzan presentación emoji; en grid conviene reservar 2.
  if has_vs16 then
    return math.max(width, 2)
  end

  return width
end

-- Experimento: solo estilo visual de celdas, nunca modifica el texto de copia.
-- Se reutiliza el lexer de Pandoc/Skylighting mediante su writer HTML interno.
local function code_styles(text, classes, old_terminal)
  if os.getenv("MD_CODE_HIGHLIGHT") ~= "mono" or #classes == 0 then return nil end
  local doc = pandoc.Pandoc({pandoc.CodeBlock(text, pandoc.Attr("", classes, {}))})
  local ok, html = pcall(pandoc.write, doc, "html", {wrap_text = "wrap-none"})
  if not ok then return nil end
  local body = html:match("<pre[^>]*>%s*<code[^>]*>(.-)</code>%s*</pre>")
  if not body then return nil end

  local styles, chunks, stack, offset = {}, {}, {""}, 1
  local map
  if old_terminal then
    -- Paleta compartida con Chromium: sólo color.
    map = {
      ["kw"]="244B9B", ["cf"]="244B9B", ["dt"]="244B9B", ["im"]="244B9B",
      ["co"]="526B45", ["do"]="526B45", ["an"]="526B45", ["cv"]="526B45", ["re"]="526B45",
      ["st"]="8B2525", ["ch"]="8B2525", ["sc"]="8B2525", ["ss"]="8B2525", ["vs"]="8B2525",
      ["dv"]="7A3E8D", ["bn"]="7A3E8D", ["fl"]="7A3E8D", ["cn"]="7A3E8D", ["bo"]="7A3E8D",
      ["fu"]="006B72", ["bu"]="006B72",
    }
  else
    map = {kw="b", cf="b", dt="b", co="i", ["do"]="i", an="i", cv="i"}
  end
  local entities = {amp="&", lt="<", gt=">", quot='"', apos="'", nbsp=utf8.char(160)}
  local function append(s)
    s = s:gsub("&([#%w]+);", function(e)
      if entities[e] then return entities[e] end
      local n = e:match("^#x(%x+)$")
      n = n and tonumber(n, 16) or tonumber(e:match("^#(%d+)$"))
      if n then
        local valid, c = pcall(utf8.char, n)
        if valid then return c end
      end
      return "&" .. e .. ";"
    end)
    chunks[#chunks+1] = s
    local style = stack[#stack]
    if style ~= "" then
      for i=0,#s-1 do styles[offset+i] = style end
    end
    offset = offset + #s
  end
  local pos = 1
  while pos <= #body do
    local a,b,tag = body:find("<([^>]+)>", pos)
    if not a then append(body:sub(pos)); break end
    append(body:sub(pos,a-1))
    if tag:match("^span%s") or tag == "span" then
      local cls = tag:match('class="([^"]*)"') or ""
      stack[#stack+1] = map[cls] or stack[#stack]
    elseif tag == "/span" then
      if #stack == 1 then return nil end
      table.remove(stack)
    elseif tag:match("^a%s") or tag == "a" or tag == "/a" then
      -- Anclas vacías que Skylighting genera para las líneas.
    else
      return nil
    end
    pos = b + 1
  end

  -- Skylighting puede omitir el último salto de línea al escribir HTML.
  -- No altera las posiciones anteriores ni las celdas (el salto no es glifo).
  -- Cualquier otra diferencia desactiva el resaltado: el texto original
  -- sigue siendo la única fuente para dibujar y para ActualText.
  local decoded = table.concat(chunks)
  if #stack ~= 1 or (decoded ~= text and decoded .. "\n" ~= text) then return nil end
  return styles
end

-- Glifos directos de la cara activa, sin macros de sustitución de fuentes.
local function old_terminal_text(text)
  local glyphs = {}
  for _, cp in utf8.codes(text) do
    glyphs[#glyphs+1] = string.format("\\MDOldTerminalChar{%X}", cp)
  end
  return table.concat(glyphs)
end

local function line_to_grid_cells(line, tabstop, font_context, styles, line_offset, ansi)
  -- font_context controla selección de fuente.
  -- La rejilla solo controla presentación.
  font_context = font_context or "code"

  local cells = {}
  local col = 0
  local offset = line_offset or 1

  for _, cluster in ipairs(split_clusters(line)) do
    local style = styles and styles[offset]
    offset = offset + #cluster
    if cluster == "\t" then
      local n = tabstop - (col % tabstop)

      for _ = 1, n do
        table.insert(cells, { text = " ", width = 1, style = type(style) == "table" and style or nil })
      end

      col = col + n

    else
      local w = cluster_display_width(cluster)

      if w > 0 then
        table.insert(cells, { text = cluster, width = w, style = style })
        col = col + w
      end
    end
  end

  local out = {}
  local indent, leading = 0, true

  for _, cell in ipairs(cells) do
    -- Los espacios con fondo son parte del dibujo, no sangría descartable.
    if leading and cell.text == " " and not (type(cell.style) == "table" and cell.style.bg) then
      indent = indent + 1
    else
      leading = false
    end
    local visual
    if font_context == "old-terminal" then
      visual = old_terminal_text(cell.text)
      if type(cell.style) == "string" then
        visual = "\\textcolor[HTML]{" .. cell.style .. "}{" .. visual .. "}"
      end
    else
      visual = render_text_with_policy(cell.text, font_context)
      if cell.style == "b" then visual = "\\textbf{" .. visual .. "}" end
      -- No introducir la corrección itálica de \textit dentro de la celda.
      if cell.style == "i" then visual = "{\\itshape " .. visual .. "}" end
    end
    if ansi then
      local style = cell.style or {}
      table.insert(out, string.format("\\MDAnsiGridCell[%d]{%s}{%s}{%s}",
        cell.width, style.fg or "", style.bg or "", visual))
    else
      table.insert(out, "\\MDGridCell[" .. tostring(cell.width) .. "]{" .. visual .. "}")
    end
  end

  -- La sangría es el número de columnas en blanco al principio: ahí se alinea la marca de continuación.
  return table.concat(out), indent
end

-- Extrae los bloques de código cercados del Markdown original para obtener
-- el texto exacto (con tabs y espacios sin normalizar) para el ActualText.
local original_code_blocks = {}

local function parse_fence(line)
  local spaces = line:match("^( *)")
  if #spaces > 3 then return nil end
  local rest = line:sub(#spaces + 1)
  local char = rest:sub(1, 1)
  if char ~= "`" and char ~= "~" then return nil end
  local count = 0
  for i = 1, #rest do
    if rest:sub(i, i) == char then count = count + 1 else break end
  end
  if count < 3 then return nil end
  return { char = char, len = count, indent = #spaces }
end

local function is_closing_fence(line, fence)
  local trimmed = line:match("^%s*(.-)%s*$")
  if #trimmed < fence.len then return false end
  local count = 0
  for i = 1, #trimmed do
    if trimmed:sub(i, i) == fence.char then count = count + 1 else break end
  end
  if count < fence.len then return false end
  return trimmed:sub(count + 1):match("^[ \t]*$") ~= nil
end

local function drop_fence_indent(line, amount)
  local i = 1
  while i <= #line and amount > 0 and line:sub(i, i) == " " do
    i = i + 1
    amount = amount - 1
  end
  return line:sub(i)
end

local function load_original_code_blocks()
  local path = os.getenv("MD_SOURCE_MD")
  if not path or path == "" then return end
  local file = io.open(path, "rb")
  if not file then return end
  local content = file:read("*a")
  file:close()
  content = content:gsub("\r\n", "\n"):gsub("\r", "\n")
  local lines = {}
  for line in (content .. "\n"):gmatch("(.-)\n") do
    lines[#lines + 1] = line
  end
  local i = 1
  while i <= #lines do
    local fence = parse_fence(lines[i])
    if fence then
      local raw_lines = {}
      local stripped_lines = {}
      i = i + 1
      while i <= #lines and not is_closing_fence(lines[i], fence) do
        raw_lines[#raw_lines + 1] = lines[i]
        stripped_lines[#stripped_lines + 1] = drop_fence_indent(lines[i], fence.indent)
        i = i + 1
      end
      if i <= #lines then
        original_code_blocks[#original_code_blocks + 1] = {
          raw = table.concat(raw_lines, "\n"),
          stripped = table.concat(stripped_lines, "\n"),
          used = false,
        }
      end
    end
    i = i + 1
  end
end

if os.getenv("MD_CODE_COPY") == "1" then
  load_original_code_blocks()
end

local function expand_tabs(text, tabstop)
  local out = {}
  local col = 0
  for _, cp in utf8.codes(text) do
    if cp == 9 then
      local n = tabstop - (col % tabstop)
      for _ = 1, n do out[#out + 1] = " " end
      col = col + n
    else
      out[#out + 1] = utf8.char(cp)
      if cp == 10 then col = 0 else col = col + 1 end
    end
  end
  return table.concat(out)
end

local function take_original_code_block(el)
  local normalized = normalize_newlines(el.text)
  for _, block in ipairs(original_code_blocks) do
    if not block.used then
      local raw = normalize_newlines(block.raw)
      local stripped = normalize_newlines(block.stripped)
      if normalized == raw
          or normalized == stripped
          or normalized == expand_tabs(raw, 4)
          or normalized == expand_tabs(stripped, 4) then
        block.used = true
        return block.raw
      end
    end
  end
  return nil
end

local function render_grid_block(text, font_context, original_text, styles, ansi)
  -- font_context controla selección de fuente.
  -- MDTextGrid solo controla presentación.
  font_context = font_context or "code"

  local tabstop = tonumber(os.getenv("MD_GRID_TABSIZE") or "4") or 4
  text = normalize_newlines(text)

  if text:sub(-1) ~= "\n" then
    text = text .. "\n"
  end

  local out = {"\\SmartBeforeCodeBlock", "\\begin{MDTextGrid}"}
  if font_context == "old-terminal" then
    table.insert(out, "\\MDOldTerminalFont\\mdseries\\upshape%")
  end
  if ansi then table.insert(out, "\\MDAnsiGridSetup%") end
  -- Marca de continuación de las líneas largas, con la misma selección de fuente que el resto del bloque.
  local mark = os.getenv("MD_CODE_WRAP_MARK") or "↳"
  if mark ~= "" then
    local visual = font_context == "old-terminal" and old_terminal_text(mark)
        or render_text_with_policy(mark, font_context)
    table.insert(out, "\\renewcommand{\\MDContCell}{\\MDGridCell[1]{" .. visual .. "}}%")
  end

  local lines = {}
  for line in text:gmatch("(.-)\n") do lines[#lines+1] = line end

  -- Si se proporciona el texto original del .md, se usa para el ActualText
  -- (conserva tabs y espacios exactos, sin normalizar por Pandoc).
  local original_lines = nil
  if original_text then
    original_text = normalize_newlines(original_text)
    if original_text:sub(-1) ~= "\n" then original_text = original_text .. "\n" end
    original_lines = {}
    for line in original_text:gmatch("(.-)\n") do original_lines[#original_lines+1] = line end
  end

  local smart = (os.getenv("MD_CODE_SMART_BREAKS") or "1") == "1"
  -- Con margen (ancla de copia o números de línea) la línea en blanco es una fila más y no desaparece al
  -- principio de página: el corte natural pasa de "antes" a "después" del blanco.
  local blank_rows = ansi or (os.getenv("MD_GUTTER_ON") or "0") == "1"
  -- El texto de copia (ActualText) solo existe con ancla, es decir, con el código como forma.
  local anchor_on = (os.getenv("MD_ANCHOR_ON") or "0") == "1"
  local base  = tonumber(os.getenv("MD_BREAK_BASE") or "300") or 300
  local boxp  = tonumber(os.getenv("MD_BREAK_BOX") or "5000") or 5000

  local function is_blank(l)
    if ansi then return l == "" end -- espacios de fondo pintados son celdas
    return l ~= nil and l:match("^%s*$") ~= nil
  end
  -- U+2500..U+259F (trazos de caja y bloques): E2 94..96 xx
  local function has_box(l) return l ~= nil and l:find("\226[\148-\150][\128-\191]") ~= nil end

  -- Penalización entre la fila i y la i+1.
  local function gap_penalty(i)
    local a, b = lines[i], lines[i+1]
    if is_blank(a) and is_blank(b) then return 10000 end
    if blank_rows then
      if is_blank(b) then
        local single = (i == 1 or is_blank(lines[i-1]))
        if single or a:match(":%s*$") then return 10000 end
        -- Preferir después del blanco (penalización 0), pero si esa fila
        -- con margen ya no cabe, cortar antes es mejor que partir el
        -- párrafo o dejar un hueco grande. La fila vacía sigue existiendo.
        return math.max(1, math.floor(base / 2))
      end
      if is_blank(a) then
        if i == 1 then return 10000 end
        -- Párrafo anterior de una sola fila o que termina en ":" (rótulo): pegado al siguiente.
        local single = (i == 2 or is_blank(lines[i-2]))
        if single or lines[i-1]:match(":%s*$") then return 10000 end
        return 0                            -- corte natural: después del blanco, que queda al pie
      end
    else
      if is_blank(b) then
        local single = (i == 1 or is_blank(lines[i-1]))
        if single or a:match(":%s*$") then return 10000 end
        return 0                            -- corte natural: antes del blanco
      end
      if is_blank(a) then return 10000 end  -- no cortar justo después del blanco
    end
    local p = base
    -- huérfana: i es la primera fila de su párrafo
    if i == 1 or is_blank(lines[i-1]) then p = 10000 end
    -- viuda: i+1 es la última fila de su párrafo
    if i + 1 == #lines or is_blank(lines[i+2]) then p = 10000 end
    if has_box(a) and has_box(b) and p < boxp then p = boxp end
    return p
  end

  -- Texto de la fila para el ancla de copia (UTF-16 BE en hexadecimal). El salto de línea que antecede
  -- a una línea en blanco va en la fila anterior; una fila en blanco con ancla propia lleva el suyo.
  local function utf16_hex(str)
    local h = { "FEFF" }
    for _, cp in utf8.codes(str) do
      if cp >= 0x10000 then
        cp = cp - 0x10000
        h[#h + 1] = string.format("%04X%04X", 0xD800 + (cp >> 10), 0xDC00 + (cp & 0x3FF))
      else
        h[#h + 1] = string.format("%04X", cp)
      end
    end
    return table.concat(h)
  end

  local line_offset = 1
  for i, line in ipairs(lines) do
    if smart and is_blank(line) and not blank_rows then
      table.insert(out, "\\MDGridBlank%")
    else
      -- La fila con texto lleva un salto por cada línea en blanco que le sigue; las anclas de las líneas en
      -- blanco van vacías: los visores no seleccionan una ancla cuyo texto es solo un salto, y los
      -- blancos seguidos se perdían. Medido: poppler da 1, 2 y 4 blancos para rachas de 1, 2 y 3.
      local copy = ""
      if anchor_on and not is_blank(line) then
        local source_line = line
        if original_lines and original_lines[i] then source_line = original_lines[i] end
        local following, j = 0, i + 1
        while is_blank(lines[j]) do following, j = following + 1, j + 1 end
        copy = source_line .. string.rep("\n", following)
      end
      local cells, indent = line_to_grid_cells(line, tabstop, font_context, styles, line_offset, ansi)
      table.insert(out, "\\MDGridRow[" .. utf16_hex(copy) .. "]{" .. indent .. "}{" .. cells .. "}%")
    end
    line_offset = line_offset + #line + 1
    if smart and i < #lines then
      -- Elasticidad finita (5% de una fila por hueco): los cortes naturales
      -- cercanos al pie siguen ganando, pero el badness aumenta si se deja
      -- demasiado papel vacío. raggedbottom (fil) absorbe todo el sobrante
      -- en el pie al componer la página, sin estirar la rejilla.
      table.insert(out, "\\penalty" .. gap_penalty(i) .. "\\vskip0pt plus.05\\MDGridCellHeight\\relax%")
    end
  end

  table.insert(out, "\\end{MDTextGrid}")
  table.insert(out, "\\SmartAfterCodeBlock")

  return table.concat(out, "\n")
end

-- MD_LINK_COPY=1: al copiar el enlace se pega [texto](url). /ActualText en la primera y la ultima palabra
-- (cajas indivisibles: no cruzan linea ni pagina); lo visible y seleccionable es solo el texto.
-- Fuera quedan los autoenlaces (texto igual al destino), los correos y los enlaces internos (#...).
local link_copy = os.getenv("MD_LINK_COPY") == "1"
-- Pandoc recorre primero los hijos: cuando Link() corre, el Code ya es un RawInline. Guardamos su texto original.
local code_source = {}

local function utf16_hex(text)
  local h = {"FEFF"}
  for _, cp in utf8.codes(text) do
    if cp >= 0x10000 then
      cp = cp - 0x10000
      h[#h + 1] = string.format("%04X%04X", 0xD800 + (cp >> 10), 0xDC00 + (cp & 0x3FF))
    else
      h[#h + 1] = string.format("%04X", cp)
    end
  end
  return table.concat(h)
end

-- pandoc.utils.stringify no incluye el texto de Code (ni de Math); lo recorremos nosotros.
local function plain_text(inlines)
  local out = {}
  for _, inline in ipairs(inlines) do
    if inline.t == "Note" then
      -- El texto de una nota al pie no forma parte del texto que se copia ni de las marcas.
    elseif inline.t == "RawInline" and code_source[inline.text] then
      out[#out + 1] = code_source[inline.text]
    elseif inline.t == "Code" or inline.t == "Math" then
      out[#out + 1] = inline.text
    elseif inline.t == "Quoted" then
      local single = inline.quotetype == "SingleQuote"
      out[#out + 1] = (single and "‘" or "“") .. plain_text(inline.content) .. (single and "’" or "”")
    elseif inline.content and type(inline.content) == "table" and inline.t ~= "Link" and inline.t ~= "Image" then
      out[#out + 1] = plain_text(inline.content)
    elseif inline.t == "Link" then
      out[#out + 1] = plain_text(inline.content)
    else
      out[#out + 1] = pandoc.utils.stringify(inline)
    end
  end
  return table.concat(out)
end

local function is_word_break(inline)
  return inline.t == "Space" or inline.t == "SoftBreak" or inline.t == "LineBreak"
end

local function copy_wrapped_content(el)
  local target = el.target
  if target == "" or target:sub(1, 1) == "#" then return nil end
  if el.classes:includes("uri") or el.classes:includes("email") then return nil end
  local plain = plain_text(el.content)
  if plain == "" or plain == target or "mailto:" .. plain == target then return nil end

  local first_break, last_break
  for i, inline in ipairs(el.content) do
    if is_word_break(inline) then
      first_break = first_break or i
      last_break = i
    end
  end

  local function slice(a, b)
    local part = {}
    for i = a, b do part[#part + 1] = el.content[i] end
    return part
  end
  local function word(inlines, pre, post)
    -- pre, texto y post por separado (UTF-16BE hexadecimal, sin BOM): linkcopy.wrap los compone.
    local function hex(text) return utf16_hex(text):sub(5) end
    local out = {pandoc.RawInline("latex", "\\MDLinkWordBegin{" .. hex(pre) .. "}{" .. hex(plain_text(inlines)) .. "}{" .. hex(post) .. "}")}
    -- La palabra se compone dentro de una caja: un \footnote ahí dentro se pierde
    -- (LaTeX no migra los insertos de una caja interior). Las notas se colocan
    -- justo después de la caja, donde caen en la práctica (al final de la palabra).
    local notes = {}
    for _, inline in ipairs(inlines) do
      if inline.t == "Note" then notes[#notes + 1] = inline else out[#out + 1] = inline end
    end
    out[#out + 1] = pandoc.RawInline("latex", "\\MDLinkWordEnd{}")
    for _, note in ipairs(notes) do out[#out + 1] = note end
    return out
  end

  local close = "](" .. target .. ")"
  local content = {}
  local function append(list) for _, inline in ipairs(list) do content[#content + 1] = inline end end
  if not first_break then
    append(word(el.content, "[", close))
  else
    append(word(slice(1, first_break - 1), "[", ""))
    append(slice(first_break, last_break))
    append(word(slice(last_break + 1, #el.content), "", close))
  end
  return content
end

function Link(el)
  if link_copy then
    local content = copy_wrapped_content(el)
    if content then el.content = content end
  end
  return {pandoc.RawInline("latex", "\\MDLinkBegin{}"), el,
          pandoc.RawInline("latex", "\\MDLinkEnd{}")}
end

function Code(el)
  if fallback_policy == "off" then
    return nil
  end

  local pieces = {"\\MDInlineBegin{}"}
  local tokens = {}
  -- Separar por blancos ASCII: %S puede fragmentar UTF-8 segun locale.
  for token in el.text:gmatch("[^ \t\r\n\f\v]+") do tokens[#tokens+1] = token end
  for i, token in ipairs(tokens) do
    if i > 1 then pieces[#pieces+1] = "\\penalty0\\hskip0pt plus 0pt " end
    pieces[#pieces+1] = "\\MDInlineWord{" .. render_text_with_policy(token, "code") .. "}"
  end
  pieces[#pieces+1] = "\\MDInlineEnd{}"
  local raw = table.concat(pieces)
  code_source[raw] = el.text
  return pandoc.RawInline("latex", raw)
end

local ansi_art = dofile(pandoc.path.join({pandoc.path.directory(PANDOC_SCRIPT_FILE), "ansi-art.lua"}))

function CodeBlock(el)
  -- Todos usan la misma rejilla. Sólo old-terminal cambia la fuente y el estilo del lexer.
  local original = take_original_code_block(el)
  local old_terminal = has_class(el, "old-terminal")
  if old_terminal and has_class(el, "ascii-art") then
    local plain, styles = ansi_art.parse(el.text)
    -- Copiar la obra visible, no secuencias de control del terminal. Conserva
    -- los espacios y tabs del Markdown original cuando está disponible.
    local copy = original and ansi_art.parse(original) or plain
    return pandoc.RawBlock("latex", render_grid_block(plain, "old-terminal", copy, styles, true))
  end
  local styles = code_styles(normalize_newlines(el.text), el.classes, old_terminal)
  return pandoc.RawBlock("latex", render_grid_block(el.text,
    old_terminal and "old-terminal" or "code", original, styles))
end

-- Salto de pagina editorial: solo div vacio con clase pagebreak.
function Div(el)
  if has_class(el, "pagebreak") and #el.content == 0 then
    return pandoc.RawBlock("latex", "\\newpage")
  end
  return nil
end

function HorizontalRule(_)
  return pandoc.RawBlock("latex", "\\SmartHorizontalRule")
end

local function md_latex_inlines(inlines)
  local doc = pandoc.Pandoc({ pandoc.Plain(inlines) })
  local s = pandoc.write(doc, "latex")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  return s
end

-- Nivel de cada título ya convertido a LaTeX, por su texto: los que llevan notas no
-- empiezan por \section{...}, y quien reparte espacios y cortes necesita reconocerlos.
local heading_levels = {}

local header_commands = {
  [1] = "section",
  [2] = "subsection",
  [3] = "subsubsection",
  [4] = "paragraph",
  [5] = "subparagraph",
  [6] = "subsubparagraph",
}

local function bookmark_text_from_inlines(inlines)
  -- Bookmark text must reflect the original Markdown header, independently of
  -- visual font fallback policy. This is intentionally equivalent to off mode.
  return latex_escape((plain_text(inlines):gsub("%s+", " ")))
end

function Header(el)
  local cmd = header_commands[el.level]

  if not cmd then
    return nil
  end

  local running = ""
  if os.getenv("MD_RUNNING_MARKS") == "1" and el.level <= 2 then
    local text = latex_escape(plain_text(el.content):gsub("%s+", " "))
    running = "\n\\MDRunningH" .. (el.level == 1 and "One" or "Two") .. "{" .. text .. "}"
  end

  -- H1-H5 in off mode are best left to Pandoc's stock writer.
  -- H6 still needs the custom KOMA command introduced by the cleanroom script.
  local has_note = false
  el:walk({Note = function() has_note = true end})
  if fallback_policy == "off" and el.level ~= 6 and not has_note then
    if running == "" then return nil end
    local raw = pandoc.write(pandoc.Pandoc({el}), "latex") .. running
    heading_levels[raw] = el.level
    return pandoc.RawBlock("latex", raw)
  end

  local bookmark_title = bookmark_text_from_inlines(el.content)
  local header_context = header_context_for_level(el.level)

  local visual_inlines

  if fallback_policy == "off" then
    visual_inlines = el.content
  else
    visual_inlines = transform_inlines_with_policy(el.content, header_context)
  end

  local visual_title = md_latex_inlines(visual_inlines)

  local label = ""
  if el.identifier and el.identifier ~= "" then
    label = "\\label{" .. tostring(el.identifier) .. "}"
  end

  local function with_bookmark(title)
    return "{\\texorpdfstring{" .. title .. "}{" .. bookmark_title .. "}}"
  end

  -- Una nota dentro de \texorpdfstring rompe la compilación, y en el argumento único iría
  -- también al índice y al marcador: el título sin notas va en el argumento opcional.
  -- El texto de cada nota se define antes, porque \section no admite varios párrafos.
  local notes, title = {}, nil
  local clean = pandoc.Span(visual_inlines):walk({Note = function() return {} end})
  local marked = pandoc.Span(visual_inlines):walk({Note = function(note)
    local text = pandoc.write(pandoc.Pandoc(note.content), "latex"):gsub("%s+$", "")
    notes[#notes + 1] = "\\MDHeadingNoteText{" .. #notes + 1 .. "}{" .. text .. "}%\n"
    return pandoc.RawInline("latex", "\\MDHeadingNote{" .. #notes .. "}")
  end})
  if #notes > 0 then
    title = "[" .. with_bookmark(md_latex_inlines(clean.content)) .. "]{" ..
      md_latex_inlines(marked.content) .. "}"
  else
    title = with_bookmark(visual_title)
  end

  local raw = table.concat(notes) .. "\\" .. cmd .. title .. label .. running
  heading_levels[raw] = el.level
  return pandoc.RawBlock("latex", raw)
end

-- Smart tables: proteger el inicio de longtable contra encabezados huerfanos.
-- Si un titulo H1-H6 precede inmediatamente a la tabla, reservar antes del titulo.
-- No encerrar la tabla: longtable sigue pudiendo dividirse entre paginas.
local function smart_table_guards(blocks)
  local out = {}
  local keep = tonumber(os.getenv("SMART_TABLE_KEEP_LINES") or "8") or 8
  keep = math.max(1, math.min(keep, 100))
  local guard = "\\Needspace{" .. tostring(math.floor(keep)) .. "\\baselineskip}"
  for _, block in ipairs(blocks) do
    if block.t == "Table" then
      local previous = out[#out]
      local heading = previous and (
        previous.t == "Header" or
        (previous.t == "RawBlock" and previous.format == "latex" and
         (heading_levels[previous.text] ~= nil or previous.text:match("^\\[%a]+%s*%{") ~= nil))
      )
      if heading then
        table.insert(out, #out, pandoc.RawBlock("latex", guard))
      else
        table.insert(out, pandoc.RawBlock("latex", guard))
      end
    end
    table.insert(out, block)
  end
  return out
end
-- Conservar TeX nativo y sus enlaces: medir y componer cada celda una
-- vez, con longtable para la paginación y cabecera repetida.
local function editorial_table(t, limit)
  if not editorial_table_ok(t) then return nil end
  local n=#t.colspecs
  local headers,bodies={},{}
  local function convert(rows,dest)
    for _,row in ipairs(rows or {}) do
      local cells={}
      for i,c in ipairs(row.cells) do
        local inlines=#c.contents>0 and c.contents[1].content or {}
        cells[i]=md_latex_inlines(inlines)
      end
      dest[#dest+1]=cells
    end
  end
  if t.head then convert(t.head.rows,headers) end
  for _,b in ipairs(t.bodies) do convert(b.body,bodies) end
  if #headers+#bodies==0 then return nil end
  local out={"\\MDTableBegin{"..n.."}"}
  local function measure(rows,role)
    for _,row in ipairs(rows) do for i,cell in ipairs(row) do
      out[#out+1]="\\MDTableMeasure{"..i.."}{"..role.."}{"..cell.."}"
    end end
  end
  measure(headers,1); measure(bodies,0)
  out[#out+1]="\\MDTableWidths"
  local columns={}
  for i,col in ipairs(t.colspecs) do
    local align=col[1]=="AlignRight" and "\\raggedleft" or col[1]=="AlignCenter" and "\\centering" or "\\raggedright"
    columns[i]=">{"..align.."\\arraybackslash}p{\\csname MDTableWidth"..i.."\\endcsname}"
  end
  local specs=table.concat(columns,"")
  local caption=t.caption and t.caption.long and #t.caption.long==1 and md_latex_inlines(t.caption.long[1].content) or ""
  local atomic=#bodies<=limit and caption==""
  if atomic then out[#out+1]="\\noindent\\hbox to\\linewidth{\\hfil\\begin{tabular}{"..specs.."}"
  else out[#out+1]="\\begin{longtable}[]{"..specs.."}" end
  if caption~="" then
    local short=t.caption.short and #t.caption.short>0 and "["..md_latex_inlines(t.caption.short).."]" or ""
    local label=t.identifier and t.identifier~="" and "\\label{"..t.identifier.."}" or ""
    out[#out+1]="\\caption"..short.."{"..caption.."}"..label.." \\\\"
  elseif t.identifier and t.identifier~="" then
    -- El identificador de tabla sin leyenda conserva un destino de enlace.
    table.insert(out,2,"\\phantomsection\\label{"..t.identifier.."}")
  end
  local function emit(rows,is_header)
    for i,row in ipairs(rows) do
      local cells={}
      for j,c in ipairs(row) do
        local prefix=is_header and "\\MDTableHeaderFont " or ""
        if j==1 then prefix=prefix.."\\MDTableMark{"..(is_header and 0 or i).."}" end
        cells[j]=prefix..c
      end
      out[#out+1]=table.concat(cells," & ").." \\\\"
    end
  end
  emit(headers,true)
  if not atomic then
    out[#out+1]="\\endfirsthead"
    emit(headers,true)
    out[#out+1]="\\endhead"
    out[#out+1]="\\endfoot"
    out[#out+1]="\\endlastfoot"
  end
  emit(bodies,false)
  if atomic then out[#out+1]="\\end{tabular}\\hfil}\\par"
  else out[#out+1]="\\end{longtable}" end
  out[#out+1]="\\MDTableEnd"
  return pandoc.RawBlock("latex",table.concat(out,"\n"))
end

-- Tablas sencillas de hasta cinco filas: una sola caja, sin salto de pagina.
local function smart_atomic_tables(blocks)
  local limit = tonumber(os.getenv("SMART_TABLE_MAX_ATOMIC_ROWS") or "5") or 5
  limit = math.max(0, math.floor(limit))
  for i, block in ipairs(blocks) do
    if block.t == "Table" then
      local styled=editorial_table(block,limit)
      if styled then
        blocks[i]=styled
        goto next_table
      end
      local count = 0
      for _, body in ipairs(block.bodies or {}) do
        count = count + #(body.head or {}) + #(body.body or {})
      end
      local simple = not block.caption or
        ((not block.caption.short or #block.caption.short == 0) and
         (not block.caption.long or #block.caption.long == 0))
      for _, body in ipairs(block.bodies or {}) do
        if #(body.head or {}) > 0 or (body.row_head_columns or 0) > 0 then simple = false end
      end
      if simple and count <= limit then
        local tex = pandoc.write(pandoc.Pandoc({block}), "latex")
        local a, b
        tex, a = tex:gsub("\\begin{longtable}%[%]%s*{", "\\begin{tabular}{")
        tex, b = tex:gsub("\\end{longtable}", "\\end{tabular}")
        if a == 1 and b == 1 and not tex:find("\\caption", 1, true)
           and not tex:find("\\multirow", 1, true) then
          tex = tex:gsub("\\endfirsthead%s*", "")
          tex = tex:gsub("\\endhead%s*", "")
          local rule = tex:match("(\\bottomrule\\noalign%s*%{%})%s*\\endlastfoot")
          if rule then
            tex = tex:gsub("\\bottomrule\\noalign%s*%{%}%s*\\endlastfoot", "")
            tex = tex:gsub("\\end{tabular}", rule .. "\\end{tabular}")
          end
          tex = tex:gsub("\\endfirstfoot%s*", "")
          tex = tex:gsub("\\endlastfoot%s*", "")
          tex = tex:gsub("\\endfoot%s*", "")
          -- Una nota dentro de tabular pierde su texto; savenotes (footnotehyper) lo
          -- lleva al pie.
          if tex:find("\\footnote", 1, true) then
            tex = "\\begin{savenotes}" .. tex .. "\\end{savenotes}"
          end
          blocks[i] = pandoc.RawBlock("latex", "\\par\\begingroup\\centering\n" .. tex .. "\n\\par\\endgroup")
        end
      end
    end
    ::next_table::
  end
  return blocks
end
-- Smart quotes: proteger la introduccion breve y el comienzo de la cita.
-- Cuenta caracteres Unicode del texto original, antes del fallback tipografico.
-- No encierra la cita: las citas largas pueden seguir en la pagina siguiente.
local function smart_heading_level(block)
  if not block then return nil end
  if block.t == "Header" then return block.level end
  if block.t ~= "RawBlock" or block.format ~= "latex" then return nil end
  if heading_levels[block.text] then return heading_levels[block.text] end
  local cmd = block.text:match("^\\([%a]+)%s*%{")
  local levels = {section=1, subsection=2, subsubsection=3,
                  paragraph=4, subparagraph=5, subsubparagraph=6}
  return levels[cmd]
end
local function smart_quote_guards(blocks)
  local max_chars = tonumber(os.getenv("SMART_QUOTE_MAX_CHARS") or "150") or 150
  local keep = tonumber(os.getenv("SMART_QUOTE_KEEP_LINES") or "6") or 6
  max_chars = math.max(0, math.floor(max_chars))
  keep = math.max(1, math.min(100, math.floor(keep)))
  local guards = {}
  for i, block in ipairs(blocks) do
    local following = blocks[i + 1]
    if block.t == "Para" and following and following.t == "BlockQuote" then
      local text = pandoc.utils.stringify(block.content)
      local length = utf8.len(text)
      if length and length > 0 and length < max_chars then
        local start, count, level = i, 0, 7
        while start > 1 do
          local previous = smart_heading_level(blocks[start - 1])
          if not previous or previous >= level then break end
          start, count, level = start - 1, count + 1, previous
        end
        -- Reservar antes de los encabezados; nunca entre encabezado y texto.
        -- Solo el caso combinado requiere margen adicional.
        local lines = math.min(100, keep + 2 * count)
        guards[start] = math.max(guards[start] or 0, lines)
      end
    end
  end
  local out = {}
  for i, block in ipairs(blocks) do
    if guards[i] then
      table.insert(out, pandoc.RawBlock("latex",
        "\\Needspace{" .. tostring(guards[i]) .. "\\baselineskip}"))
    end
    table.insert(out, block)
  end
  return out
end
-- Smart headings v2.4.3: KOMA-Script impide el salto tras el encabezado.
-- La proteccion de las dos primeras lineas de cualquier parrafo
-- corresponde a \clubpenalty=10000 (en el header LaTeX).
-- No insertar Needspace fijo: provocaba saltos anticipados.
-- MATRIZ EDITORIAL ESTATICA: 14 roles, 193 transiciones explicitas en pt.
-- Primera calibracion tipografica: separacion de secciones, afinidad titulo/contenido,
-- y ritmo moderado para codigo, listas, citas y tablas. Sin calculos en tiempo de ejecucion.
-- UL->UL, OL->OL, DL->DL omitidas: Pandoc fusiona listas consecutivas iguales.
local vertical_matrix = {
  P = {P="7pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="4pt", OL="4pt", DL="5pt", CODE="5pt", TABLE="7pt", QUOTE="5pt", HR="10pt"},
  H1 = {P="8pt", H1="20pt", H2="6pt", H3="13pt", H4="11pt", H5="9pt", H6="8pt", UL="8pt", OL="8pt", DL="8pt", CODE="9pt", TABLE="9pt", QUOTE="8pt", HR="9pt"},
  H2 = {P="6pt", H1="20pt", H2="16pt", H3="4pt", H4="11pt", H5="9pt", H6="7pt", UL="6pt", OL="6pt", DL="6pt", CODE="7pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  H3 = {P="5pt", H1="20pt", H2="16pt", H3="13pt", H4="5pt", H5="9pt", H6="7pt", UL="5pt", OL="5pt", DL="5pt", CODE="6pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  H4 = {P="4pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="4pt", H6="7pt", UL="5pt", OL="5pt", DL="5pt", CODE="5pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  H5 = {P="3pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="3pt", UL="5pt", OL="5pt", DL="5pt", CODE="4pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  H6 = {P="4pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="5pt", OL="5pt", DL="5pt", CODE="4pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  UL = {P="6pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", OL="5pt", DL="5pt", CODE="6pt", TABLE="9pt", QUOTE="7pt", HR="9pt"}, -- listas consecutivas fusionadas
  OL = {P="6pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="5pt", DL="5pt", CODE="6pt", TABLE="9pt", QUOTE="7pt", HR="9pt"}, -- listas consecutivas fusionadas
  DL = {P="6pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="5pt", OL="5pt", CODE="6pt", TABLE="9pt", QUOTE="7pt", HR="9pt"}, -- listas consecutivas fusionadas
  CODE = {P="6pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="6pt", OL="6pt", DL="5pt", CODE="7pt", TABLE="10pt", QUOTE="7pt", HR="9pt"},
  TABLE = {P="6pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="7pt", OL="7pt", DL="7pt", CODE="9pt", TABLE="11pt", QUOTE="7pt", HR="9pt"},
  QUOTE = {P="7pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="6pt", OL="6pt", DL="6pt", CODE="6pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  HR = {P="8pt", H1="13pt", H2="10pt", H3="8pt", H4="11pt", H5="9pt", H6="7pt", UL="7pt", OL="7pt", DL="7pt", CODE="7pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
}
-- Sin espacio extra al inicio del documento.
local vertical_initial = { P="0pt", H1="0pt", H2="0pt", H3="0pt", H4="0pt", H5="0pt", H6="0pt", UL="0pt", OL="0pt", DL="0pt", CODE="0pt", TABLE="0pt", QUOTE="0pt", HR="0pt" }
local function vertical_kind(block)
  if block.t == "Para" or block.t == "Plain" then return "P" end
  if block.t == "Header" then return "H" .. tostring(block.level) end
  if block.t == "BulletList" then return "UL" end
  if block.t == "OrderedList" then return "OL" end
  if block.t == "DefinitionList" then return "DL" end
  if block.t == "BlockQuote" then return "QUOTE" end
  if block.t == "Table" then return "TABLE" end
  if block.t == "CodeBlock" then return "CODE" end
  if block.t == "RawBlock" and block.format == "latex" then
    if heading_levels[block.text] then return "H" .. heading_levels[block.text] end
    if block.text:find("\\SmartHorizontalRule",1,true) then return "HR" end
    if block.text:find("\\begin{tabular}",1,true) or block.text:find("\\begin{longtable}",1,true) then return "TABLE" end
    if block.text:find("\\begin{MDTextGrid}",1,true) then return "CODE" end
    if block.text:find("\\begin{quote}",1,true) then return "QUOTE" end
    if block.text:find("\\begin{description}",1,true) then return "DL" end
    if block.text:find("\\section{",1,true) then return "H1" end
    if block.text:find("\\subsection{",1,true) then return "H2" end
    if block.text:find("\\subsubsection{",1,true) then return "H3" end
    if block.text:find("\\subsubparagraph{",1,true) then return "H6" end
    if block.text:find("\\subparagraph{",1,true) then return "H5" end
    if block.text:find("\\paragraph{",1,true) then return "H4" end
  end
  return nil
end
-- Campos de formulario: [[___]] -> \MDField{n}, con n = número de guiones bajos.
-- El código y las fórmulas no son Str, así que no se tocan. Tampoco los títulos
-- (se copian en marcadores y cabeceras) ni los enlaces (un campo no cabe dentro).
local function form_fields(blocks)
  local function keep(el) return el, false end
  return blocks:walk({
    traverse = "topdown",
    Header = keep,
    Link = keep,
    Str = function(el)
      local out, pos = {}, 1
      while true do
        local first, last, marks = el.text:find("%[%[(_+)%]%]", pos)
        if not first then break end
        if first > pos then out[#out + 1] = pandoc.Str(el.text:sub(pos, first - 1)) end
        out[#out + 1] = pandoc.RawInline("latex", "\\MDField{" .. #marks .. "}")
        pos = last + 1
      end
      if pos == 1 then return nil end
      if pos <= #el.text then out[#out + 1] = pandoc.Str(el.text:sub(pos)) end
      return out
    end,
  })
end

function Pandoc(doc)
  doc.blocks = form_fields(doc.blocks)
  doc.blocks = smart_quote_guards(doc.blocks)
  doc.blocks = smart_table_guards(doc.blocks)
  doc.blocks = transform_blocks_with_policy(doc.blocks)
    doc.blocks = smart_atomic_tables(doc.blocks)
    local spaced = {}
    local previous_kind = nil
    for _,block in ipairs(doc.blocks) do
      local kind = vertical_kind(block)
      if kind then
        local points
        if previous_kind then
          points = vertical_matrix[previous_kind] and vertical_matrix[previous_kind][kind]
          if not points then
            error("Transicion vertical sin definir: " .. previous_kind .. " -> " .. kind)
          end
        else
          points = vertical_initial[kind]
        end
        table.insert(spaced,pandoc.RawBlock("latex","\\MDTransitionSpace{" .. points .. "}"))
        previous_kind = kind
      end
      table.insert(spaced,block)
    end
    doc.blocks = spaced
    write_used_openmoji_assets()
  return doc
end
