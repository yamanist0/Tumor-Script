-- Optional integration smoke test using the locally supplied real model.
-- Run from the repository root: lua tests/gpt_model_smoke.lua
-- It executes the example's own TMQ genes with the normal mutation rules.
-- One layer and the first 128 vocabulary rows keep this test reasonably short;
-- it is not a substitute for generating with all 30 layers and the full head.
local lexer = require("src.lexer")
local parser = require("src.parser")
local interpreter = require("src.interpreter")
local json = require("src.json")

local model = io.open("examples/gpt/model.safetensors", "rb")
if not model then
    print("GPT model smoke test skipped: local model.safetensors is unavailable")
    return
end
model:close()
local file = assert(io.open("examples/gpt/llama2.tmq", "rb"))
local source = file:read("*a")
file:close()
local substitutions
source, substitutions = source:gsub("for batch in range%(0, 384%):", "for batch in range(0, 1):")
assert(substitutions == 1, "could not select the reduced vocabulary for the smoke test")
local tokens, lex_error = lexer.tokenize(source, "examples/gpt/llama2.tmq")
assert(tokens, lex_error)
local ast, parse_error = parser.parse(tokens, source)
assert(ast, parse_error)
local runtime = interpreter.new(ast, source, "examples/gpt/llama2.tmq")
runtime:register_definitions(ast.body)
runtime.mem:declare("MODEL_FILE", "examples/gpt/model.safetensors", "rna")
runtime.mem:declare("DATA_START", 30536, "rna")

math.randomseed(1234)
local layers = assert(json.express('[{"number":1,"base":56623104,"cache":[]}]'))
local hidden = runtime:call_gene("transformer", {0, layers})
assert(hidden.__type == "tumor" and #hidden.elements == 576, "transformer output shape")
local token = runtime:call_gene("next_token", {hidden})
assert(type(token) == "number" and token == token, "classifier did not select a token")

local vocabulary = assert(json.ingest_json("examples/gpt/vocab.json"))
local piece
for text, id in pairs(vocabulary.receptors) do
    if id == math.floor(token) then piece = text; break end
end
assert(piece, "selected token is absent from the vocabulary")
local byte_decoder = {__type = "membrane", receptors = {}}
local direct = {}
for byte = 33, 126 do direct[byte] = true end
for byte = 161, 172 do direct[byte] = true end
for byte = 174, 255 do direct[byte] = true end
local extra = 0
for byte = 0, 255 do
    local codepoint = byte
    if not direct[byte] then codepoint = 256 + extra; extra = extra + 1 end
    byte_decoder.receptors[utf8.char(codepoint)] = string.char(byte)
end
local rendered = runtime:call_gene("decode", {piece, byte_decoder})
assert(type(rendered) == "string", "token decode")
print("One real model layer and a 128-token output head selected token", math.floor(token), string.format("%q", rendered))
