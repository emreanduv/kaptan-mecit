# JSON okuma: tam sayılı değerler int olarak gelir (3.0 değil 3).
# Neden: Godot JSON'daki her sayıyı float okur. 4.3'e kadar str(3.0) "3" yazıyordu; 4.4'ten beri "3.0" yazıyor.
# Kayıt ve veri dosyalarındaki sayılar metne, anahtara ve hash'e girdiği için "3.0" ekranı ve eski kayıtları bozar.
# Yeni kurulan kariyer bellekte zaten int tutar; yüklenen kayıt da böylece onunla aynı olur.
class_name JsonOku

static func metin(s: String) -> Variant: return tam(JSON.parse_string(s))

static func dosya(yol: String) -> Variant: return metin(FileAccess.get_file_as_string(yol))

static func tam(v: Variant) -> Variant:   # sözlük ve diziler yerinde çevrilir
	match typeof(v):
		TYPE_FLOAT:
			if v == floorf(v) and absf(v) < 9.0e15: return int(v)
		TYPE_ARRAY:
			for i in v.size(): v[i] = tam(v[i])
		TYPE_DICTIONARY:
			for k in v: v[k] = tam(v[k])
	return v
