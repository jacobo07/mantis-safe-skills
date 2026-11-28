# mantis-safe-skills

Un regalo para las comunidades en las que aprendo. Gratis, sin truco y sin nada que comprar.
Si el instalador te falla, abre una incidencia en este repositorio y lo arreglo para todos.

Google ha publicado una herramienta de seguridad de código abierto que se llama Mantis
([github.com/google/mantis](https://github.com/google/mantis), licencia Apache-2.0). Sus
habilidades enseñan a una IA a revisar un proyecto como lo haría un investigador de
seguridad: entiende cómo está montado, piensa por dónde le podrían atacar, busca fallos
reales y discute sus propios hallazgos.

Mantis también puede escribir código de ataque y ejecutarlo para demostrar que un fallo es
real. El propio README de Google dice que eso solo se haga en entornos aislados, nunca en
un ordenador con datos sensibles. La mayoría usamos Claude Code en el mismo portátil donde
guardamos los ficheros de los clientes.

Por eso este paquete instala solo la parte que lee y razona, en tu propio Claude Code.
La historia completa de por qué y cómo (en inglés): [Run Google Mantis safely](https://jacobolopezcortijo.com/en/blog/run-google-mantis-safely).
Versión en inglés: [README.md](README.md).

Es un paquete de la comunidad. No lo ha hecho ni lo respalda Google ni Anthropic.

## Qué se instala

Ocho de las 19 habilidades de Google, descargadas de su repositorio en una versión fija
(commit `f21cd11`), y cada fichero se comprueba con su hash SHA-256 antes de copiar nada:

architecture, threat-model, plan, researcher, dedupe, review, critic, chain

Y una habilidad que he escrito yo, `mantis-safe-summary`. Te enseña lo que encontró la
revisión, ordenado por lo grave que le pareció cada hallazgo al investigador y por lo que
dijo el crítico, bajo un título que dice SIN VERIFICAR, SIN REPRODUCIR en grande, porque
nada de lo que hay ahí está demostrado.

## Qué se queda fuera, y por qué

| Habilidad | Por qué no se instala |
|---|---|
| reproduce, patch, meta-agent | escriben y ejecutan código de ataque o de parche |
| history, structural-index, summarize | ejecutan scripts sobre tu código o llaman a una API de IA desde un script |
| advise, reflect, pipeline-adapter | sin el arnés completo de Google no hacen nada |
| calibrate, report | sin reproduce ponen todo hallazgo en LOW y el informe lo descarta, así que siempre sale vacío |

Esto último lo medí antes de quitarlas: las reglas de puntuación de Google dejan en LOW
todo hallazgo que no se ha reproducido, y el informe deja fuera lo no reproducido y lo LOW.

Si lo quieres todo, lee antes [FULL-MODE.md](FULL-MODE.md) (en inglés).

## Instalar

Descarga este repositorio (botón verde «Code» y después «Download ZIP») y descomprímelo.

En Windows, con PowerShell dentro de la carpeta:

```
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

En macOS, Linux o WSL, con una terminal dentro de la carpeta:

```
bash install.sh
```

El instalador nunca pisa una carpeta que ya tengas. Si un fichero no coincide con su hash,
se para y no instala nada. Para quitarlo todo: `install.ps1 -Uninstall` o
`bash install.sh --uninstall`. Solo borra las carpetas que instaló y que no has tocado.

## Usarlo

1. Abre el proyecto que quieres revisar, mejor una copia o un checkout limpio de git.
2. Añade `workspace/` a tu `.gitignore`. Las habilidades escriben ahí todas sus notas.
3. Crea un fichero vacío `workspace/learnings.jsonl` (la habilidad architecture lo necesita).
4. En una sesión nueva de Claude Code, pide los pasos en orden:
   architecture, threat-model, plan, researcher, dedupe, review, critic,
   y al final mantis-safe-summary.
5. Lee `workspace/report/safe-summary-latest.md`.

Lo que cuesta: lo pasé entero por un proyecto web real de 339 ficheros. Tardó unos 25
minutos y gastó unos 400.000 tokens. Mira los límites de tu plan antes de lanzarlo sobre
algo más grande.

Dos avisos sinceros:

- Algunas de estas habilidades le piden a Claude que escriba un pequeño script de Python
  para juntar ficheros JSON. Ese código lo escribe la IA, no sale de tu proyecto. Claude
  Code te pregunta antes de ejecutar cualquier comando. Léelo antes de decir que sí.
- Los hallazgos son hipótesis. Algunas serán falsas. Revísalas con alguien que conozca el
  código antes de actuar, y nunca se las mandes a nadie como si fueran hechos.

## Si algo no va bien

Si el instalador te falla, abre una incidencia en este repositorio o escríbeme, aunque nunca
me vayas a contratar nada. Te contesto yo y lo arreglo para todos.

Lo que no hago es juzgar tus hallazgos. Si un hallazgo es real o no, lo tiene que decir un
especialista en seguridad que conozca tu código.

Un abrazo, Jacobo López-Cortijo ([jacobolopezcortijo.com](https://jacobolopezcortijo.com))

## Créditos y licencia

Las ocho habilidades de Mantis son de Google, con licencia Apache-2.0. Este paquete no las
copia ni las cambia: el instalador las descarga de Google. Mira [NOTICE](NOTICE).
Mis ficheros (instaladores, manifiesto, mantis-safe-summary, documentación) también van con
Apache-2.0, mira [LICENSE](LICENSE).
