-- scratch test for safetensors and bin reading
local capsid = require("src.capsid")
local json = require("src.json")

print("--- 1. Testing Binary File Handle (.bin) ---")
-- create a mock llama2 config header (7 ints: dim, hidden_dim, n_layers, n_heads, n_kv_heads, vocab_size, seq_len)
local config_bytes = capsid.condense("<7i", 288, 768, 6, 6, 6, 32000, 256)
-- append 10 float weights
local float_bytes = capsid.condense("<10f", 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0)
local test_bin = "scratch/test_model.bin"

local f = io.open(test_bin, "wb")
f:write(config_bytes)
f:write(float_bytes)
f:close()

print("Created test_model.bin with size:", #config_bytes + #float_bytes)

-- test reading with capsid.open_binary
local handle = capsid.open_binary(test_bin)
print("Handle file size:", handle.size())
local cfg = handle.read_struct("<7i")
print("Unpacked config ints:", #cfg.elements)
print("  dim:", cfg.elements[1])
print("  hidden_dim:", cfg.elements[2])
print("  n_layers:", cfg.elements[3])
print("  vocab_size:", cfg.elements[6])

local weights = handle.read_floats(10)
print("Unpacked floats count:", #weights.elements)
print("  weights[1]:", weights.elements[1])
print("  weights[10]:", weights.elements[10])
handle.close()

print("\n--- 2. Testing Safetensors Header & Data ---")
-- create a minimal valid .safetensors file
-- 1. JSON metadata
local header_json = json.transcribe({
    __metadata__ = { format = "pt" },
    ["model.embed_tokens.weight"] = {
        dtype = "F32",
        shape = { 4, 2 },
        data_offsets = { 0, 32 },
    },
    ["model.norm.weight"] = {
        dtype = "F32",
        shape = { 2 },
        data_offsets = { 32, 40 },
    },
})

-- Safetensors requires 8-byte uint64 header length at the beginning
local header_len = #header_json
local len_bytes = capsid.condense("<Q", header_len)

-- tensor data (8 floats = 32 bytes for embed_tokens, 2 floats = 8 bytes for norm)
local tensor1_data = capsid.condense("<8f", 1.1, 1.2, 2.1, 2.2, 3.1, 3.2, 4.1, 4.2)
local tensor2_data = capsid.condense("<2f", 0.5, 0.5)

local test_safetensors = "scratch/test_model.safetensors"
local sf = io.open(test_safetensors, "wb")
sf:write(len_bytes)
sf:write(header_json)
sf:write(tensor1_data)
sf:write(tensor2_data)
sf:close()

print("Created test_model.safetensors, header_len:", header_len)

-- read safetensors header with capsid
local st_meta = capsid.read_safetensors_header(test_safetensors)
print("Safetensors header size:", st_meta.receptors.header_size)
print("Data offset starts at byte:", st_meta.receptors.data_offset)
print("Tensors found:", #st_meta.receptors.tensors.elements)

for i, name in ipairs(st_meta.receptors.tensors.elements) do
    print("  Tensor:", name)
end

-- read tensor 1
local t1 = capsid.read_tensor(test_safetensors, st_meta, "model.embed_tokens.weight")
print("Tensor 1 shape:", #t1.elements)
print("  values:", t1.elements[1], t1.elements[2], t1.elements[8])

-- read tensor 2
local t2 = capsid.read_tensor(test_safetensors, st_meta, "model.norm.weight")
print("Tensor 2 shape:", #t2.elements)
print("  values:", t2.elements[1], t2.elements[2])
