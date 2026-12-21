class_name Crc32
extends RefCounted

## CRC32 estándar (polinomio 0xEDB88320). Se implementa aquí porque
## HashingContext solo ofrece MD5, SHA1 y SHA256. Determinista y portable.


static func of(data: PackedByteArray) -> int:
	var crc: int = 0xFFFFFFFF
	for byte: int in data:
		crc ^= byte
		for _bit: int in range(8):
			if crc & 1:
				crc = (crc >> 1) ^ 0xEDB88320
			else:
				crc >>= 1
	return crc ^ 0xFFFFFFFF
