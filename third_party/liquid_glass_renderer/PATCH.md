# Modifica locale

Copia di `liquid_glass_renderer` 1.0.0-dev.3 (licenza Apache 2.0, vedi
LICENSE), presa da pub.dev senza esempi, test e documentazione.

Unica modifica: in `lib/src/rendering/liquid_glass_layer.dart`,
`_currentCoordinateMapping()` usa `Matrix4.tryInvert` invece di
`Matrix4.inverted`. Cambiando pagina con la barra in basso, il vetro della
pagina che esce dallo schermo poteva ridisegnarsi con una trasformazione
nulla (il PageView la dà alle pagine tenute in memoria ma non visibili) e
la libreria lanciava "Matrix cannot be inverted". Nel resto della libreria
lo stesso caso è già gestito con tryInvert.
