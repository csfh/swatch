-- A Lua 5.1 lexer for the lints (tools/test_views_lint.lua, brassware/scripts/tests/test_mvc.lua): source text in, a list
-- of tokens out, comments left out and strings read as the values they are, so a lint judges code and not text (a number
-- in a comment, a word inside a string, a "--" inside a string are what they are).
--   local lex = dofile(here .. "/lex.lua")
--   for _, t in ipairs(lex(text)) do ... t.type ("name", "number", "string", "op"), t.value, t.line ... end
-- A malformed file (a string or a long comment left open) raises, naming the line.

local OPS3 = { ["..."] = true }
local OPS2 = { ["=="] = true, ["~="] = true, ["<="] = true, [">="] = true, [".."] = true }
local ESCAPES = { n = "\n", t = "\t", r = "\r", a = "\a", b = "\b", f = "\f", v = "\v", ["\\"] = "\\", ['"'] = '"',
    ["'"] = "'", ["\n"] = "\n" }

local function newlines(s)
    local _, n = s:gsub("\n", "")
    return n
end

return function(text)
    local tokens, i, line, n = {}, 1, 1, #text
    local function add(kind, value) tokens[#tokens + 1] = { type = kind, value = value, line = line } end
    while i <= n do
        local c = text:sub(i, i)
        if c == "\n" then
            line = line + 1
            i = i + 1
        elseif c:find("^%s") then
            i = i + 1
        elseif text:sub(i, i + 1) == "--" then
            local eq = text:match("^%[(=*)%[", i + 2)
            if eq then -- a long comment
                local _, e = text:find("]" .. eq .. "]", i + 4 + #eq, true)
                if not e then error("a long comment left open at line " .. line) end
                line = line + newlines(text:sub(i, e))
                i = e + 1
            else
                i = text:find("\n", i, true) or n + 1
            end
        elseif c == '"' or c == "'" then
            local j, parts, start = i + 1, {}, line
            while true do
                if j > n then error("a string left open at line " .. start) end
                local d = text:sub(j, j)
                if d == c then break end
                if d == "\n" then error("a string left open at line " .. start) end
                if d == "\\" then
                    local e = text:sub(j + 1, j + 1)
                    local digits = text:match("^%d%d?%d?", j + 1)
                    if digits then
                        if tonumber(digits) > 255 then error("an escape past \\255 at line " .. line) end
                        parts[#parts + 1] = string.char(tonumber(digits))
                        j = j + 1 + #digits
                    elseif e == "\r" and text:sub(j + 2, j + 2) == "\n" then -- (a line continued in a CRLF file)
                        parts[#parts + 1] = "\n"
                        line = line + 1
                        j = j + 3
                    else
                        parts[#parts + 1] = ESCAPES[e] or e
                        if e == "\n" then line = line + 1 end
                        j = j + 2
                    end
                else
                    parts[#parts + 1] = d
                    j = j + 1
                end
            end
            add("string", table.concat(parts))
            i = j + 1
        elseif c == "[" and text:find("^%[=*%[", i) then -- a long string
            local eq = text:match("^%[(=*)%[", i)
            local from = i + 2 + #eq
            local s, e = text:find("]" .. eq .. "]", from, true)
            if not s then error("a long string left open at line " .. line) end
            local body = text:sub(from, s - 1)
            add("string", (body:gsub("^\r?\n", "")))
            line = line + newlines(text:sub(i, e))
            i = e + 1
        elseif c:find("^%d") or (c == "." and text:find("^%.%d", i)) then
            local s = text:match("^0[xX]%x+", i) or text:match("^%d*%.?%d*[eE][%+%-]?%d+", i) or text:match("^%d*%.?%d*", i)
            add("number", tonumber(s))
            i = i + #s
        elseif c:find("^[%a_]") then
            local s = text:match("^[%a_][%w_]*", i)
            add("name", s)
            i = i + #s
        else
            local s = text:sub(i, i + 2)
            if OPS3[s] then
                add("op", s)
                i = i + 3
            elseif OPS2[text:sub(i, i + 1)] then
                add("op", text:sub(i, i + 1))
                i = i + 2
            else
                add("op", c)
                i = i + 1
            end
        end
    end
    return tokens
end
