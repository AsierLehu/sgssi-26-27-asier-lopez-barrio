# Laboratorio: Bitcoin

## Requisitos previos

- Máquina GNU/Linux: portátil, máquina virtual, o PC laboratorio (Entrar con credencial LDAP, solo usar usuario `lsi` si es necesario, mediante el comando `su - lsi`).
- Editor de código. En Visual Studio Code, pulsando ctrl+mayus+v renderiza este archivo de manera amigable (Sobre todo para imágenes).
- Repositorio GitHub de asignatura: puedes subir los programas desarrollados en el laboratorio.
- Docker y Docker Compose instalados y funcionando (Ver [laboratorio Docker](../Docker/Docker.md)).
- `openssl` y `xxd` instalados (`sudo apt install openssl xxd`).

## Introducción

[Bitcoin](https://bitcoin.org/bitcoin.pdf) es una red peer-to-peer y un protocolo que permite transferir valor entre dos partes sin necesidad de un intermediario de confianza (banco, pasarela de pago, etc.). Fue descrito en 2008 por Satoshi Nakamoto en el artículo [Bitcoin: A Peer-to-Peer Electronic Cash System](s70423-290181-707862.pdf), que combina herramientas que ya hemos visto en la asignatura (funciones resumen, cifrado asimétrico, firmas digitales) para resolver el problema del "doble gasto" sin un servidor central.

Los elementos principales del protocolo son:

- **Blockchain**: una cadena de bloques donde cada bloque contiene un conjunto de transacciones. Cada bloque incluye el hash (SHA-256) del bloque anterior, de modo que los bloques quedan encadenados: modificar un bloque antiguo obligaría a recalcular todos los bloques posteriores.
- **Prueba de trabajo (Proof of Work)**: para añadir un bloque nuevo a la cadena, los mineros tienen que encontrar un valor tal que el hash del bloque sea menor que un objetivo (`target`) determinado por la dificultad de la red. Encontrar ese valor requiere mucho cómputo, pero comprobar que es válido es inmediato.
- **Monederos, claves y direcciones**: cada usuario genera un par de claves asimétricas. La clave privada permite firmar transacciones (demostrar propiedad de los fondos) y la dirección pública se deriva de la clave pública aplicando funciones resumen (SHA-256 y RIPEMD-160).
- **Transacciones y UTXO**: en vez de un balance de cuenta, Bitcoin utiliza un modelo de "salidas de transacción no gastadas" (UTXO). Cada transacción consume una o varias salidas de transacciones anteriores (entradas) y genera nuevas salidas, algunas para el destinatario y otra, opcionalmente, como "cambio" de vuelta al emisor.

Montar un nodo completo de Bitcoin conectado a la red real (*mainnet*) requiere descargar y validar toda la blockchain (cientos de GB) y esperar tiempos de bloque reales (~10 minutos). Para este laboratorio usaremos **regtest**, un modo de Bitcoin Core pensado para desarrollo y pruebas locales: funciona de manera totalmente aislada, sin conectarse a ningún otro nodo, y permite minar bloques de forma instantánea bajo demanda. Esto nos permite experimentar con monederos, minado y transacciones sin usar dinero real ni esperar.

## Instalación y configuración

En vez de compilar o instalar Bitcoin Core directamente en el sistema, vamos a ejecutar un nodo `bitcoind` dentro de un contenedor, usando la imagen [`ruimarinho/bitcoin-core`](https://hub.docker.com/r/ruimarinho/bitcoin-core).

Descarga la imagen:

```bash
docker pull ruimarinho/bitcoin-core
```

Ejecuta un contenedor con el nodo en modo `regtest`:

```bash
docker run -d --name bitcoind-regtest ruimarinho/bitcoin-core -regtest=1 -server=1 -fallbackfee=0.0002
```

> ¿Qué hacen los parámetros `-regtest=1` y `-server=1`?
**Respuesta**:
`-regtest=1` inicia Bitcoin Core en modo de pruebas local (`regtest`), aislado de la red Bitcoin real y con bloques que se pueden minar bajo demanda. `-server=1` habilita el servidor JSON-RPC de `bitcoind`, para que clientes como `bitcoin-cli` puedan enviarle comandos.


El parámetro `-fallbackfee` fija una comisión por defecto para las transacciones: en una red real la comisión se estima a partir de la actividad reciente de la red, pero en nuestra `regtest` local, recién creada, todavía no hay datos suficientes para hacer esa estimación.

Comprueba que el contenedor está funcionando:

```bash
docker ps
```

El cliente de línea de comandos `bitcoin-cli` ya viene instalado en la imagen. Como el proceso `bitcoind` se ejecuta dentro del contenedor con el usuario `bitcoin`, hay que indicarlo al ejecutar comandos mediante `docker exec`:

```bash
docker exec -u bitcoin bitcoind-regtest bitcoin-cli -regtest getblockchaininfo
```

> En el resultado anterior, ¿Cuántos bloques tiene la cadena? ¿Por qué?
**Respuesta**:
El campo `blocks` indica `0`: el nodo recién iniciado todavía no ha minado ningún bloque después del génesis. La cadena está en la altura 0, que corresponde al bloque génesis.

Para no repetir `docker exec -u bitcoin bitcoind-regtest bitcoin-cli` en cada comando, puedes definir un alias en la terminal (sólo dura mientras la terminal esté abierta):

```bash
alias bitcoin-cli="docker exec -u bitcoin bitcoind-regtest bitcoin-cli -regtest"
bitcoin-cli getblockchaininfo
```

## Monederos y direcciones

Crea un monedero (wallet) en el nodo:

```bash
bitcoin-cli createwallet "labw"
```

Genera una dirección nueva dentro del monedero:

```bash
bitcoin-cli getnewaddress
```

Guarda la dirección en una variable para reutilizarla:

```bash
ADDR=$(bitcoin-cli getnewaddress)
echo $ADDR
```

Cada dirección tiene detrás un par de claves. Para verlo:

```bash
bitcoin-cli getaddressinfo $ADDR
```

> ¿Qué campo contiene la clave pública?
**Respuesta**: El campo `pubkey`.

> ¿Qué campo contiene el resultado de aplicar funciones resumen a la clave pública?
**Respuesta**: El campo `witness_program`. En esta dirección SegWit, contiene el resultado de aplicar SHA-256 y después RIPEMD-160 a la clave pública.

Vamos a comprobar manualmente que esa dirección realmente se obtiene aplicando un resumen hash a la clave pública. Sustituye `PUBKEY` por el valor del campo `pubkey` obtenido arriba:

```bash
echo -n "PUBKEY" | xxd -r -p | openssl dgst -sha256 -binary | openssl dgst -rmd160
```

> ¿Coincide el resultado con el campo `witness_program` de `getaddressinfo`? ¿Qué pasaría con la dirección si cambiase un solo carácter de la clave pública?
**Respuesta**: Para comprobarlo, hay que sustituir `PUBKEY` por el valor hexadecimal real del campo `pubkey`. Con la clave de este ejemplo (`0398d5a7cec2489b360c576bfeb161568e2f25dbf14e33796530765c082a83b4ac`), el resultado es `2f4407770a24288f9d3e936a03284156e7732093`, que coincide con `witness_program`. 

Tus claves privadas nunca deberían salir de tu monedero. Por defecto, un monedero de Bitcoin Core es un monedero "HD" (jerárquico determinista): a partir de una única clave privada maestra se derivan todas las direcciones. Para verla (**Sólo en este entorno de pruebas, nunca en un monedero real**):

```bash
bitcoin-cli listdescriptors true
```

> En el campo `desc`, ¿Qué parte corresponde a la clave privada maestra (empieza por `tprv`)? Si alguien obtiene esa clave, ¿Qué puede hacer con los fondos asociados a todas las direcciones del monedero?
**Respuesta**: Es la clave privada extendida: la cadena que empieza por `tprv` dentro de `desc` (el sufijo como `/0/*` o `/1/*` indica cómo derivar direcciones). Quien la obtenga puede derivar las claves privadas correspondientes, firmar transacciones y gastar los fondos de las direcciones derivadas de ella. Por eso nunca debe compartirse ni exponerse fuera de este laboratorio.

## Mineria y prueba de trabajo

En `regtest` no hay otros mineros con los que competir, así que podemos pedirle directamente al nodo que mine bloques y que la recompensa de cada bloque vaya a una dirección concreta:

```bash
bitcoin-cli generatetoaddress 101 $ADDR
```

> ¿Por qué pedimos 101 bloques en vez de 1 (Pista: `bitcoin-cli getbalance`, y busca información sobre el "periodo de madurez" de las recompensas de minado)?
**Respuesta**: La recompensa de cada bloque se incluye en una transacción coinbase y no se puede gastar hasta tener 100 confirmaciones. Al minar 101 bloques, la recompensa del primero ya alcanza esa madurez y aparece como saldo disponible; con solo 1 bloque, seguiría inmadura.

Comprueba el saldo del monedero:

```bash
bitcoin-cli getbalance
```

Inspecciona el último bloque minado:

```bash
HASH_BLOCK=$(bitcoin-cli getbestblockhash)
bitcoin-cli getblock $HASH_BLOCK
```

> ¿Qué campo contiene el hash del bloque anterior (`previousblockhash`)? ¿Para qué sirve este campo?
**Respuesta**: El campo es `previousblockhash`; en este bloque vale `1394ab8cb8af4de754833890042a9b9ee3e19082f18e853951439a11bc94f4e9`. Enlaza el bloque con el anterior y hace que cualquier cambio en un bloque previo altere los hashes de los bloques posteriores.

> ¿Qué campo contiene el `nonce`? ¿Para qué se usa en la prueba de trabajo?
**Respuesta**: El campo `nonce` contiene `0`. Es un valor que se cambia al buscar un hash de bloque que cumpla el objetivo de prueba de trabajo. En `regtest`, la dificultad es tan baja que este valor ya resulta válido.

> ¿Qué campos reflejan la dificultad de minado (`bits`, `difficulty`)? ¿Por qué en `regtest` la dificultad es tan baja?
**Respuesta**: Los campos son `bits` (`207fffff`), que codifica el objetivo de prueba de trabajo, y `difficulty` (`4.656542373906925e-10`), que expresa la dificultad relativa. En `regtest` se usa un objetivo muy fácil para poder generar bloques al instante durante las pruebas, sin competir con mineros de una red real.

Siguiendo el campo `previousblockhash` de bloque en bloque, ¿A qué bloque se llega al final? Puedes automatizar el recorrido con un script, o hacerlo a mano varias veces.
**Respuesta**: Se llega al bloque génesis, el bloque de altura `0` del que parte toda la cadena. En `regtest`.

## Transacciones y UTXOs

Genera una segunda dirección, que representará a otro usuario (Por ejemplo un compañero o compañera de clase):

```bash
ADDR_2=$(bitcoin-cli getnewaddress "destiny")
```

Envía una cantidad desde el monedero a la nueva dirección:

```bash
TXID=$(bitcoin-cli sendtoaddress $ADDR_2 1.5)
echo $TXID
```

La transacción está ahora en la mempool, es decir, en espera de ser incluida en un bloque:

```bash
bitcoin-cli getmempoolentry $TXID
```

> ¿Qué pasaría si, antes de confirmar esta transacción, intentásemos gastar las mismas monedas en otra transacción diferente (Doble gasto)? ¿Quién lo evita en una red real, donde sí hay varios mineros compitiendo?
**Respuesta**: Las dos transacciones gastarían la misma UTXO, por lo que son incompatibles. Los nodos validan las transacciones y, por lo general, no mantienen ambas en su mempool; un minero puede incluir una de ellas en un bloque, pero no las dos en la misma cadena válida. No hay una autoridad central: los nodos aplican las reglas de consenso y la prueba de trabajo determina qué cadena válida prevalece. Una vez confirmada una de las transacciones, la otra ya no puede gastar esa UTXO.

Mina un bloque para confirmar la transacción:

```bash
bitcoin-cli generatetoaddress 1 $ADDR
```

Consulta la transacción ya confirmada:

```bash
bitcoin-cli gettransaction $TXID
```

Para ver el detalle completo de entradas y salidas (modelo UTXO) necesitamos también el hash del bloque que la confirma:

```bash
HASH_BLOCK=$(bitcoin-cli getbestblockhash)
bitcoin-cli getrawtransaction $TXID true $HASH_BLOCK
```

> ¿Cuántas entradas (`vin`) y cuántas salidas (`vout`) tiene la transacción?
**Respuesta**: Tiene 1 entrada (`vin`) y 2 salidas (`vout`).

> Una de las salidas va a `$ADDR_2`. ¿A qué dirección va la otra salida, y qué representa?
**Respuesta**: La salida de 1.5 BTC va a `$ADDR_2` (`bcrt1qjx5vepl7ljcvxyd4gnn296nxlagn7thck8svj6`). La otra salida, de 48.49997180 BTC, va a `bcrt1qphuckcja76fqhq7gyy5qcmz22xnlly47srqjhz` y representa el cambio que vuelve al monedero emisor.

> Calcula la diferencia entre el valor total de las entradas y el valor total de las salidas. ¿A qué corresponde esa diferencia?
**Respuesta**: La entrada suma 50 BTC y las salidas suman 49.99997180 BTC; la diferencia es `0.00002820 BTC` (2,820 satoshis), que corresponde a la comisión pagada al minero.

Una UTXO (Unspent Transaction Output, o salida de transacción no gastada) es la cantidad de bitcoin que queda disponible tras una transacción y que aún no se ha gastado. El saldo de una billetera no es un número único en una cuenta, sino la suma de todas las UTXO asociadas a sus direcciones.

## Explorando la red con un explorador de bloques

Para visualizar la blockchain de manera más cómoda que con `bitcoin-cli`, vamos a desplegar un explorador de bloques web conectado a nuestro nodo, usando Docker Compose. Primero para los contenedores anteriores y borra todo lo necesario.

Sitúa la terminal en un directorio nuevo y crea un archivo `docker-compose.yml` con el siguiente contenido:

```yaml
services:
  bitcoind:
    image: ruimarinho/bitcoin-core
    container_name: bitcoind-explorer
    command:
      - -regtest=1
      - -server=1
      - -rpcallowip=0.0.0.0/0
      - -rpcbind=0.0.0.0
      - -rpcuser=labw
      - -rpcpassword=labw
      - -fallbackfee=0.0002

  explorer:
    image: getumbrel/btc-rpc-explorer:v3.5.1
    depends_on:
      - bitcoind
    environment:
      BTCEXP_HOST: 0.0.0.0
      BTCEXP_BITCOIND_HOST: bitcoind
      BTCEXP_BITCOIND_PORT: 18443
      BTCEXP_BITCOIND_USER: labw
      BTCEXP_BITCOIND_PASS: labw
      BTCEXP_NETWORK: regtest
    ports:
      - "3002:3002"
```

Este archivo define dos servicios: `bitcoind`, con un nuevo nodo en `regtest` (independiente del contenedor `bitcoind-regtest` de los apartados anteriores), y `explorer`, la aplicación web [btc-rpc-explorer](https://github.com/janoside/btc-rpc-explorer), que se conecta al servicio `bitcoind` usando su nombre de servicio como host (Docker Compose crea una red donde los contenedores se resuelven entre sí por nombre).

Despliega los servicios:

```bash
docker compose up -d
```

Mina algunos bloques y realiza alguna transacción en este nuevo nodo, repitiendo los pasos de los apartados 3, 4 y 5. Sustituye el comando principal:

```bash
alias bitcoin-cli="docker exec -u bitcoin bitcoind-explorer bitcoin-cli -regtest -rpcuser=labw -rpcpassword=labw"
```

Después visita el explorador en <http://localhost:3002>.

Esta parte me ha ido regular, veia la transaccion pero salia error en la web

> Busca en el explorador un bloque y una transacción que hayas creado. ¿Coincide la información con la que obtenías mediante `bitcoin-cli`?
**Respuesta**: Sí. El explorador consulta el mismo nodo, así que los datos del bloque y de la transacción (por ejemplo, altura, hash, entradas y salidas) deben coincidir con los mostrados por `bitcoin-cli`.

> Navega hacia atrás, bloque a bloque, hasta llegar al bloque de altura 0. ¿Cómo se llama ese bloque especial?
**Respuesta**: Se llama bloque génesis; es el primer bloque de la cadena.

![Bitcoin explorer](bitcoin_explorer_inicio.png)

![Bitcoin explorer tx](bitcoin_explorer_tx.png)

Para parar los servicios:

```bash
docker compose down
```