-- Text Tools: each command is a global function that returns rows, text or fields.

local function input(text)
  if text ~= "" then return text end
  return clipboard_read()
end

local function words(text)
  local out = {}
  for w in text:gmatch("[%w\128-\255]+") do out[#out + 1] = w end
  return out
end

local function map(list, f)
  local out = {}
  for i, v in ipairs(list) do out[i] = f(v, i) end
  return out
end

local function capital(w) return w:sub(1, 1):upper() .. w:sub(2):lower() end

function change_case(text)
  text = input(text)
  if text == "" then return { hint = "Type some text, or copy it first" } end
  local w = words(text)
  local lower = map(w, string.lower)
  return {
    items = {
      { title = text:upper(), subtitle = "UPPER CASE" },
      { title = text:lower(), subtitle = "lower case" },
      { title = table.concat(map(w, capital), " "), subtitle = "Title Case" },
      { title = table.concat(map(w, function(x, i) return i == 1 and x:lower() or capital(x) end)), subtitle = "camelCase" },
      { title = table.concat(lower, "_"), subtitle = "snake_case" },
      { title = table.concat(lower, "-"), subtitle = "kebab-case" },
    },
  }
end

function count(text)
  text = input(text)
  local _, lines = text:gsub("\n", "\n")
  local _, tails = text:gsub("[\128-\191]", "")
  return {
    items = {
      { title = tostring(#words(text)), subtitle = "Words" },
      { title = tostring(#text - tails), subtitle = "Characters" },
      { title = tostring(text == "" and 0 or lines + 1), subtitle = "Lines" },
    },
  }
end
