# Saf TumorScript ile Llama örneği

Proje kök dizininde, bu klasördeki `model.safetensors`, `config.json` ve
`vocab.json` dosyalarıyla çalıştırın:

```powershell
lua main.lua examples/gpt/llama2.tmq
```

Derlenmiş yorumlayıcı kullanılıyorsa:

```powershell
bin/tumorscript.exe examples/gpt/llama2.tmq
```

İstenen metni yazıp Enter'a basın. Boş metin başlangıç token'ını kullanır.
Program 30 katmanı sırayla gösterir ve en fazla dört yeni token üretir; token'lar
ayrı satırlara yazılır. Bu, yerel matris hızlandırması kullanmayan yorumlanan
bir uygulamadır: tek bir token bile uzun sürebilir ve her girdi token'ı için
model yeniden çalışır.

Uygulama bu klasördeki 576 boyutlu, 30 katmanlı BF16 modele özeldir. Tensor
konumları bu `model.safetensors` dosyasının başlığından alınarak örneğe
yerleştirilmiştir; başka bir checkpoint için konumlar ve boyutlar değiştirilmelidir.
`pytorch_model.bin` gerekli değildir. BF16 ağırlıklar doğrudan dosyadan okunur;
okumada komşu BF16 değerinin düşük bitlerini kullanan küçük bir float32
yaklaşımı vardır. Tokenizer, sözlükteki BPE sırasını kullanır ancak Hugging Face
tokenizer'ının bütün ön işlem ve özel token kurallarını uygulamaz.

Aktivasyonlar, ara ağırlık dizileri ve attention belleği sıradan TumorScript
değerleridir. Okumalar mutasyona uğrayabilir; sonuçlar, token'lar veya çalışma
zamanı hataları değişebilir. Model dosyası diske yazılmaz; her matris işlemi
ağırlıkları dosyadan tekrar okur, attention belleği ise üretim boyunca yaşar.
