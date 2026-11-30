-- Run from the repository root with: lua tests/json_binary_regression.lua
local json = require("src.json")
local lexer = require("src.lexer")
local parser = require("src.parser")
local interpreter = require("src.interpreter")

local function run_tmq(source)
    local tokens, lex_err = lexer.tokenize(source, "<regression>")
    assert(not lex_err, lex_err)
    local ast, parse_err = parser.parse(tokens, source)
    assert(not parse_err, parse_err)
    return interpreter.new(ast, source, "<regression>"):execute()
end

-- Null must retain its object key and every array position, including when
-- the JSON document itself is null. False must also remain a valid document.
local doc, err = json.express('{"a":null,"b":1,"items":[null,false,3,null]}')
assert(not err, err)
assert(doc.receptors.a == json.null and doc.receptors.b == 1)
assert(#doc.receptors.items.elements == 4)
assert(doc.receptors.items.elements[1] == json.null)
assert(doc.receptors.items.elements[2] == false)
assert(doc.receptors.items.elements[4] == json.null)
assert(json.transcribe(doc) == '{"a":null,"b":1,"items":[null,false,3,null]}')
assert(json.transcribe(assert(json.express("null"))) == "null")
assert(json.karyotype("null").receptors.valid == true)
assert(json.karyotype("false").receptors.valid == true)
local _, invalid_err = json.express('{"a":')
assert(invalid_err)

local path = string.format("tests/.json_binary_%d_%d.tmp", os.time(), math.random(1, 1000000000))
local existing = io.open(path, "rb")
if existing then
    existing:close()
    error("refusing to overwrite existing test fixture: " .. path)
end

local created = false
local ok, failure = xpcall(function()
    local file = assert(io.open(path, "wb"))
    created = true
    assert(file:write(string.char(65, 13, 10, 66, 26, 0, 67, 255)))
    assert(file:close())

    local source = [=[
gene check(condition, label):
    if condition == false:
        print("FAILED: ", label)
        dna failure = 1 / 0

gene check_arguments(first, middle, last):
    check(first == 1 and middle == nil and last == 3, "nil function argument")

gene bf16_le(buffer, offset):
    rna bits = biopsy(biopsy_from("<H", buffer, offset), 0)
    apoptosis biopsy(decondense("<f", condense("<2H", 0, bits)), 0)

gene run_checks():
    rna doc = json.loads("{\"a\":null,\"b\":1,\"items\":[null,false,3,null]}")
    check(doc.a == nil, "object null")
    check(doc.b == 1, "field after null")
    check(contains(doc, "a"), "null key remains present")
    check(mass(doc.items) == 4, "array null positions")
    check(doc.items[0] == nil, "indexed null")
    check(biopsy(doc.items, 1) == false, "false after null")
    check(biopsy(doc.items, 3) == nil, "trailing null")
    check(contains(doc.items, nil), "array contains null")
    check(json.dumps(doc) == "{\"a\":null,\"b\":1,\"items\":[null,false,3,null]}", "json round trip")
    check(express("null") == nil, "root null")
    check(express("false") == false, "root false")
    check(karyotype("null").valid == true, "null diagnostics")
    check(karyotype("false").valid == true, "false diagnostics")
    rna made = membrane("a", nil, "b", 2)
    made.c = nil
    made["d"] = nil
    bind(made, "e", nil)
    check(json.dumps(made) == "{\"a\":null,\"b\":2,\"c\":null,\"d\":null,\"e\":null}", "create null object values")
    rna list = tumor(1, nil, 3)
    rna literal = [nil, false, nil]
    check(json.dumps(list) == "[1,null,3]", "create null array values")
    check(json.dumps(literal) == "[null,false,null]", "null array literal")
    rna spliced = tumor()
    transduce(spliced, "null")
    transduce(spliced, "false")
    check(json.dumps(spliced) == "[null,false]", "splice scalar JSON values")
    check_arguments(1, nil, 3)
    doc.items[2] = nil
    spread(doc.items, nil)
    check(mass(doc.items) == 5, "assign and append null")
    check(join(doc.items, ",") == "nil,false,nil,nil,nil", "join nulls")
    dna count = 0
    for item in doc.items:
        count = count + 1
    check(count == 5, "iterate across nulls")
    check(excise(doc.items, 0) == nil, "remove null")
    check(unbind(doc, "a") == nil, "remove null key")
    check(contains(doc, "a") == false, "key removed")

    rna bytes = ingest_binary("__FIXTURE__")
    check(mass(bytes) == 8, "full binary read")
    rna values = decondense("<8B", bytes)
    check(biopsy(values, 0) == 65, "binary first byte")
    check(biopsy(values, 1) == 13, "binary carriage return")
    check(biopsy(values, 2) == 10, "binary line feed")
    check(biopsy(values, 4) == 26, "binary control-z")
    check(biopsy(values, 5) == 0, "binary zero byte")
    check(biopsy(values, 7) == 255, "binary high byte")
    rna part = fs.read_bytes("__FIXTURE__", 2, 4)
    rna part_values = decondense("<4B", part)
    check(mass(part) == 4, "range length")
    check(biopsy(part_values, 0) == 10, "range start")
    check(biopsy(part_values, 3) == 0, "range end")
    check(mass(read_binary("__FIXTURE__", 5)) == 3, "offset to end")
    check(mass(read_bytes("__FIXTURE__", nil, 2)) == 2, "default offset with length")
    check(read_bytes("__FIXTURE__", 20, 2) == "", "read beyond end")
    check(read_bytes("__FIXTURE__", 20, 0) == "", "zero length")
    check(ingest_binary("__FIXTURE__.missing") == nil, "missing file")
    rna bf16 = condense("<3H", 16256, 49184, 15821)
    check(bf16_le(bf16, 0) == 1.0, "positive BF16")
    check(bf16_le(bf16, 2) == -2.5, "negative BF16")
    check(bf16_le(bf16, 4) == 0.10009765625, "fractional BF16")

gene main():
    quarantine {
        run_checks()
    }
]=]
    source = source:gsub("__FIXTURE__", path)
    local success, runtime_err = run_tmq(source)
    assert(success, runtime_err)

    for _, arguments in ipairs({"-1, 1", "1.5, 1", "0, -1"}) do
        local bad_source = 'gene main():\n    read_bytes("' .. path .. '", ' .. arguments .. ')\n'
        local valid, runtime_err = run_tmq(bad_source)
        assert(not valid and runtime_err:find("non%-negative integer"), tostring(runtime_err))
    end
end, debug.traceback)

if created then assert(os.remove(path)) end
assert(ok, failure)
print("JSON null and binary I/O regression checks passed")
