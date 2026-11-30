-- test f16 and bf16 decoding
local function decode_f16(u16)
    local sign = (u16 >> 15) & 1
    local exp = (u16 >> 10) & 0x1F
    local mant = u16 & 0x3FF
    local val = 0.0
    if exp == 0 then
        if mant == 0 then
            val = 0.0
        else
            val = (mant / 1024) * (2 ^ -14)
        end
    elseif exp == 31 then
        if mant == 0 then
            val = math.huge
        else
            val = 0 / 0
        end
    else
        val = (1 + mant / 1024) * (2 ^ (exp - 15))
    end
    return (sign == 1) and -val or val
end

local function decode_bf16(u16)
    local b0 = u16 & 0xFF
    local b1 = (u16 >> 8) & 0xFF
    return string.unpack("<f", string.char(0, 0, b0, b1))
end

-- 1.0 in f16: sign=0, exp=15 (0b01111), mant=0 -> 0x3C00 = 15360
print("f16(1.0):", decode_f16(0x3C00))
-- -2.0 in f16: sign=1, exp=16 (0b10000), mant=0 -> 0xC000 = 49152
print("f16(-2.0):", decode_f16(0xC000))
-- 1.5 in f16: sign=0, exp=15, mant=512 -> 0x3E00
print("f16(1.5):", decode_f16(0x3E00))

-- 1.0 in bf16: top 16 bits of float 1.0 (0x3F80)
print("bf16(1.0):", decode_bf16(0x3F80))
-- 2.5 in bf16: float 2.5 is 0x40200000 -> top 16 bits is 0x4020
print("bf16(2.5):", decode_bf16(0x4020))
