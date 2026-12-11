# Vídeo de apresentação do Kumbu

Gera `store_assets/video/kumbu-apresentacao.mp4` a partir da gravação `store_assets/ios/demo.mp4`
(feita por `scripts/store_screenshots.sh`). Só precisa do Xcode (Swift + AVFoundation).

- `roteiro.json`: cenas (trecho `a`–`b` da gravação, em segundos; título e texto). Cada cena dura
  o trecho ou o tempo de leitura do texto, se for maior (fica no último fotograma).
- `musica.swift`: sintetiza a trilha original (instrumental, 104 BPM) com a duração exata do vídeo.
- `montar.swift`: compõe 1920×1080 (telemóvel, textos, logótipo, barra de progresso) com a trilha.
- `comprimir.swift`: recomprime para H.264 a ~5 Mbps.

```bash
cd scripts/video
swiftc -O montar.swift -o /tmp/montar && swiftc -O musica.swift -o /tmp/musica && swiftc -O comprimir.swift -o /tmp/comprimir
V=../../store_assets/ios/demo.mp4; LOGO=../../assets/brand/kumbu-logo-claro.png
D=$(/tmp/montar $V roteiro.json $LOGO /tmp/x.mp4 --dry | grep -oE '[0-9.]+')
/tmp/musica $D /tmp/trilha.wav
/tmp/montar $V roteiro.json $LOGO /tmp/kumbu.mp4 /tmp/trilha.wav
/tmp/comprimir /tmp/kumbu.mp4 ../../store_assets/video/kumbu-apresentacao.mp4 5000
```

Se a gravação mudar, ajuste os trechos `a`/`b` para cairem dentro de ecrãs estáveis.
