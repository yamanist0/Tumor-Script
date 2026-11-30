-- Run from the repository root: lua tests/gpt_tmq_regression.lua
-- Exercise the example's real TMQ genes with the normal, mutating interpreter.
local lexer = require("src.lexer")
local parser = require("src.parser")
local interpreter = require("src.interpreter")
local json = require("src.json")

local source_file = assert(io.open("examples/gpt/llama2.tmq", "rb"))
local source = source_file:read("*a")
source_file:close()
local tokens, lex_error = lexer.tokenize(source, "examples/gpt/llama2.tmq")
assert(tokens, lex_error)
local ast, parse_error = parser.parse(tokens, source)
assert(ast, parse_error)

local fixture = "tests/.gpt_bf16_fixture.tmp"
local existing = io.open(fixture, "rb")
if existing then
    existing:close()
    error("refusing to overwrite existing fixture: " .. fixture)
end

local created = false
local ok, failure = xpcall(function()
    local bits = {0x3f80, 0x4000, 0x4040, 0x4080, 0xbf80, 0x3f00, 0x3e80, 0x3e00,
                  0x4100, 0x4120, 0x4140, 0x4160, 0xc000, 0xc040, 0xc080, 0xc0a0}
    local parts = {}
    for _, value in ipairs(bits) do parts[#parts + 1] = string.pack("<I2", value) end
    local raw = table.concat(parts)
    local file = assert(io.open(fixture, "wb"))
    created = true
    assert(file:write(raw))
    assert(file:close())

    math.randomseed(1234)
    local runtime = interpreter.new(ast, source, "examples/gpt/llama2.tmq")
    runtime:register_definitions(ast.body)
    runtime.mem:declare("MODEL_FILE", fixture, "rna")
    local spec = {__type = "membrane", receptors = {
        offset = 0, bytes = #raw, format = "<8f", rows = 4, cols = 4,
    }}

    local weights = runtime:call_gene("read_bf16", {spec})
    for i = 1, #bits do
        local exact = string.unpack("<f", string.pack("<I4", bits[i] << 16))
        local group = i % 2 == 1 and weights.receptors.even or weights.receptors.odd
        local actual = group.elements[math.floor((i + 1) / 2)]
        assert(math.abs(actual - exact) <= math.abs(exact) / 128,
            "BF16 decode differs by more than one BF16 step")
    end

    local x = assert(json.express("[1,2,3,4]"))
    local product = runtime:call_gene("linear", {x, spec})
    assert(product.__type == "tumor" and #product.elements == 4, "matrix output shape")
    local observed = 0
    for _, reads in ipairs(x.reads) do observed = observed + reads end
    assert(observed > 0, "matrix input must receive normal tumor observations")

    local vocab = {__type = "membrane", receptors = {a = 1, b = 2, ab = 3}}
    local encoder = {__type = "membrane", receptors = {a = "a", b = "b"}}
    math.randomseed(6)
    local encoded = runtime:call_gene("encode", {"ab", vocab, encoder})
    assert(#encoded.elements == 1 and encoded.elements[1] == 3, "BPE merge")
    math.randomseed(5)
    assert(runtime:call_gene("decode", {"ab", encoder}) == "ab", "byte-level token decode")

    local function vector(size, value)
        local values = {}
        for i = 1, size do values[i] = tostring(value) end
        return assert(json.express("[" .. table.concat(values, ",") .. "]"))
    end
    math.randomseed(1234)
    local q, k, v = vector(576, 0.01), vector(192, 0.02), vector(192, 0.03)
    local layer = {__type = "membrane", receptors = {cache = assert(json.express("[]"))}}
    local output = runtime:call_gene("attention", {q, k, v, layer})
    assert(output.__type == "tumor" and #output.elements == 576, "attention output shape")
    assert(#layer.receptors.cache.elements == 1, "attention stores its key and value")
    local cache_entry = layer.receptors.cache.elements[1].receptors
    assert(cache_entry.key.__type == "tumor" and cache_entry.value == v)
    assert(q.reads[1] > 0, "attention must observe and mutate its input tumor")
end, debug.traceback)

if created then assert(os.remove(fixture)) end
assert(ok, failure)
print("GPT TMQ binary, matrix and attention regression checks passed")
