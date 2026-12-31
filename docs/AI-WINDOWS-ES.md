# Cómo usar Bloodcast AI en Windows 11

**Bloodcast** es el lanzador. **Ollama** ejecuta los modelos en tu PC. **Qwen3** es la familia de modelos que genera las respuestas. Bloodcast incluye la integración y tiene seleccionado Qwen3 1.7B por defecto. Los pesos del modelo se descargan una vez, separados del ejecutable.

## Preparación

1. Descargá [Ollama para Windows](https://ollama.com/download/windows), ejecutá OllamaSetup.exe y abrí Ollama. Puede quedar en segundo plano.
2. Abrí una ventana nueva de PowerShell como usuario normal. Ejecutá cada línea por separado.

```powershell
ollama --version
ollama pull qwen3:1.7b
ollama list
```

3. Esperá a que termine la descarga y buscá qwen3:1.7b en la lista. Si ya está instalado, podés omitir el segundo comando.
4. Descargá el ZIP de Windows x64 desde [Releases](https://github.com/facuuurz/Bloodcast/releases/latest) (versión 0.2.0 o posterior). Extraé todo el ZIP. Si ya tenés el programa abierto, cerralo con Ctrl+Q antes de ejecutar bloodcast.exe. La compilación no tiene firma digital.
5. El programa arranca oculto. Presioná Alt+Espacio, escribí Settings y pulsá Enter. Buscá AI, abrilo y activá Enable AI con Enter. Bajá a Test Connection y pulsá Enter. El mensaje Ollama connected indica que se conectó. Es normal que cuente cero modelos en memoria antes de la primera pregunta.
6. Verificá que Selected Model muestre el mismo nombre que devolvió ollama list. Si ya coincide, dejalo así. Cada Enter sobre esa opción pasa al siguiente modelo compatible.
7. Elegí Open Bloodcast AI. Escribí tu pregunta, revisá el texto y presioná Enter. La primera respuesta puede tardar más mientras se carga el modelo. Durante la generación Enter cancela. Una vez terminada, Enter copia la respuesta. Escape vuelve al listado.

## Uso cotidiano

Desde la búsqueda principal probá `translate to Spanish Good morning` o `ai Explicame qué es Docker en español`. El primer Enter muestra la vista previa y el segundo envía. No pegues contraseñas. El historial general del portapapeles puede guardar texto sin cifrar.

No hace falta repetir la descarga cada vez. Si no conecta, comprobá que Ollama siga abierto y repetí Test Connection. Para desactivar la IA volvé a Settings → AI → Enable AI.

## Espacio en disco

[Ollama para Windows](https://docs.ollama.com/windows) pide al menos 4 GB para su instalación. Sumá solo los [modelos](https://ollama.com/library/qwen3) que quieras usar. No necesitás los cuatro.

| Modelo | Descarga aproximada |
|---|---:|
| qwen3:0.6b | 523 MB |
| qwen3:1.7b | 1,4 GB |
| qwen3:4b-instruct | 2,5 GB |
| qwen3:8b | 5,2 GB |

La memoria RAM necesaria varía según el modelo, el contexto y el equipo. En equipos con poca memoria probá 0.6B o reducí Context Length. El modelo pequeño puede equivocarse, incluso en preguntas simples.

Si querés probar la variante de 4B, usá `ollama pull qwen3:4b-instruct`. Volvé a Test Connection y elegí ese modelo. La etiqueta genérica qwen3:4b puede incluir una plantilla que obliga a generar razonamiento antes de contestar. Bloodcast omite esa variante si detecta la incompatibilidad. Nunca cambia de modelo ni inicia otra descarga sin tu intervención.

## Nube con clave propia desde v0.3.0

1. Abrí Settings → AI, activá Enable AI y usá Provider para elegir OpenAI, Anthropic o Google. Para volver al modo local elegí Ollama.
2. Elegí Set / Replace API Key para guardar la clave en el sistema o Use Temporary Key para usarla hasta cerrar Bloodcast. Copiá solo la clave y confirmá la importación. Se eliminan las entradas idénticas del historial de Bloodcast, incluidas las fijadas. Limpiá también el portapapeles del sistema. Si falla el guardado, una clave anterior puede volver al reiniciar.
3. Usá Test Connection / Refresh Models y Select Model. Escribí para filtrar. Ajustá Output Budget y Request Timeout si lo necesitás.
4. Revisá el destino antes de confirmar cada envío. La API puede cobrarte por separado. Esc cancela la revisión y Enter detiene una respuesta en curso. Delete API Key elimina la clave de Bloodcast. Para revocarla entrá al panel del proveedor.
