# Ejecución del endpoint IoT de sincronización de lecturas

Guía para enviar lecturas de sensores a `POST /api/v1/iot/lecturas_sensor/sync` de forma segura.

> **Nunca pegues el `secret_id` en chats, correos, tickets ni en la línea de comandos.** Si ya fue expuesto, rótalo antes de continuar (ver sección 1).

---

## 0. Requisitos previos

- [ ] La finca tiene una credencial IoT activa (`iot_credentials`).
- [ ] El sensor (`sensor_codigo`) existe y pertenece a esa finca.
- [ ] La variable (`variable_nombre`) existe en el catálogo `variables`.
- [ ] El endpoint está detrás de **HTTPS** (ver sección 2).
- [ ] El `secret_id` fue entregado por un canal seguro.

---

## 0.1 Obtener el JWT

La rotación de credenciales (sección 1) requiere un JWT de un usuario con acceso a la finca. Se obtiene con login:

```bash
export BASE_URL='https://TU_DOMINIO'
read -rp "Email: " EMAIL
read -rsp "Password: " PASSWORD; echo

email:    "andres.torres@yuca.com",
password: "password123"

curl -sS -i -X POST "$BASE_URL/api/v1/auth/sign_in" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d "$(printf '{"user":{"email":"%s","password":"%s"}}' "$EMAIL" "$PASSWORD")"

unset PASSWORD
```

- Respuesta `200`: el cuerpo JSON trae `token` (y `user`, `permisos`). El token también llega en el header `Authorization: Bearer ...`.
- Copia solo el valor de `token` a la variable:

```bash
export JWT='eyJ...'   # valor del campo "token"
```

- Respuesta `401`: credenciales de usuario incorrectas.
- El token vence a los **30 días**. Si expira, vuelve a iniciar sesión.
- Para cerrar sesión y revocarlo: `curl -X DELETE "$BASE_URL/api/v1/auth/sign_out" -H "Authorization: Bearer $JWT"`.

> El body con la contraseña se pasa como argumento a `curl`, así que es visible brevemente en `ps` en la misma máquina. Para evitarlo en un equipo compartido, guarda el body en un archivo `chmod 600` y usa `-d @archivo.json` (y bórralo después). Usa una cuenta de servicio, no la de una persona, si es posible.

---

## 1. Rotar el secret si fue expuesto

La rotación genera un secret nuevo y **invalida el anterior de inmediato**. Requiere un JWT de un usuario con acceso a la finca.

```bash
export BASE_URL='https://TU_DOMINIO'
export JWT='eyJ...'        # POST /api/v1/auth/sign_in
export FINCA_ID=26

curl -sS -X POST "$BASE_URL/api/v1/fincas/$FINCA_ID/iot/credential" \
  -H "Authorization: Bearer $JWT" \
  -H "Accept: application/json"
```

- Respuesta `201`: contiene `clientId` y `secretId`. El `secretId` **no vuelve a mostrarse**; guárdalo en un gestor de secretos o en un archivo `chmod 600` fuera del repo.
- Después de rotar, actualiza el gateway del sensor. Mientras no lo hagas, sus envíos fallarán con `401`.

---

## 1.1 Seed de la credencial de Finca bertel (Andrés)

El archivo `db/seeds/finca_bertel_credencial.rb` crea la credencial IoT de la **Finca bertel** para el usuario `andres.torres@yuca.com`.

Comportamiento:
- Busca al usuario por email y la finca por nombre (`Finca bertel`). Si no existen, el seed falla (`find_by!`).
- **Si la finca ya tiene credencial, no hace nada.** No la regenera, para no invalidar la actual.
- Si no tiene credencial, genera un `secret_id` nuevo (`sec_` + 48 caracteres hex), guarda solo su digest en la base y escribe el secret en claro en `~/.yuca/finca_bertel_credencial.txt` con permisos `600`.
- El secret **no se imprime en consola**.

Ejecución (desde `yuca-backend`):

```bash
bin/rails runner 'load Rails.root.join("db/seeds/finca_bertel_credencial.rb")'
```

Después de correrlo:
1. Lee el archivo solo en tu máquina: `cat ~/.yuca/finca_bertel_credencial.txt` (no lo pegues en chats ni tickets).
2. Entrega el `secret_id` por canal seguro al responsable de la finca.
3. Borra el archivo cuando ya no lo necesites: `rm ~/.yuca/finca_bertel_credencial.txt`.

Limitaciones que debes conocer:
- Como el seed **no regenera**, si el secret se expuso no sirve para rotarlo. Para eso usa la sección 1 (endpoint de credencial, que sí genera uno nuevo e invalida el anterior).
- El seed está atado a un email y un nombre de finca fijos. Si cambian en la base, hay que editar el archivo.

---

## 2. Requisito de transporte: HTTPS

- **No** enviar credenciales a `http://` ni a una IP directa.
- Producción debe tener `config.force_ssl = true` (hoy está comentado en `config/environments/production.rb`).
- Verifica que la URL empiece por `https://` antes de cada envío:

```bash
case "$BASE_URL" in https://*) echo "OK: HTTPS";; *) echo "ALTO: no es HTTPS"; exit 1;; esac
```

---

## 3. Cargar credenciales sin exponerlas

Usa variables de entorno leídas de forma silenciosa. No escribas el secret en el comando:

```bash
export BASE_URL='https://TU_DOMINIO'
export CLIENT_ID='iot_...'
read -rs SECRET_ID && export SECRET_ID   # pega el secret y presiona Enter
```

Limpia las variables al terminar:

```bash
unset SECRET_ID
```

---

## 4. Validar credenciales sin escribir datos

Una lectura con sensor y variable **inexistentes** no crea registros:

- Credenciales válidas → `207` con `failed: 1` ("sensor_codigo desconocido").
- Credenciales inválidas → `401`.

```bash
curl -sS -w '\nHTTP %{http_code}\n' -X POST "$BASE_URL/api/v1/iot/lecturas_sensor/sync" \
  -H "Content-Type: application/json" \
  -H "X-Client-Id: $CLIENT_ID" \
  -H "X-Secret-Id: $SECRET_ID" \
  -d '{"lecturas":[{"sensor_codigo":"NO_EXISTE","variable_nombre":"NO_EXISTE","fecha":"2026-12-02","hora_registro":"00:00:00","valor":0}]}'
```

> Nota: `{"lecturas":[]}` responde `400` (el parámetro se considera faltante). No sirve para validar credenciales.

---

## 5. Enviar lecturas reales

Antes de enviar, confirma:

1. `sensor_codigo` existe en la finca.
2. `variable_nombre` existe (nombre exacto, con acentos).
3. `fecha` es la fecha real de la medición (formato `YYYY-MM-DD`).
4. `hora_registro` en formato `HH:MM:SS`.
5. `valor` es numérico.

```bash
curl -sS -w '\nHTTP %{http_code}\n' -X POST "$BASE_URL/api/v1/iot/lecturas_sensor/sync" \
  -H "Content-Type: application/json" \
  -H "X-Client-Id: $CLIENT_ID" \
  -H "X-Secret-Id: $SECRET_ID" \
  -d '{
    "lecturas": [
      {
        "sensor_codigo": "LN-SHT-01",
        "variable_nombre": "Humedad",
        "fecha": "2026-12-02",
        "hora_registro": "10:00:00",
        "valor": 65.5
      }
    ]
  }'
```

### Ejemplo: lectura de humedad del sensor LN-SHT-01

Lectura enviada con fecha 17/11/2026 a las 10:00. Usa las variables de la sección 3 (no pegues el secret en el comando):

```bash
curl -sS -w '\nHTTP %{http_code}\n' -X POST "$BASE_URL/api/v1/iot/lecturas_sensor/sync" \
  -H "Content-Type: application/json" \
  -H "X-Client-Id: $CLIENT_ID" \
  -H "X-Secret-Id: $SECRET_ID" \
  -d '{
    "lecturas": [
      {
        "sensor_codigo": "LN-SHT-01",
        "variable_nombre": "Humedad",
        "fecha": "2026-11-17",
        "hora_registro": "10:00",
        "valor": 65.5
      }
    ]
  }'
```

Notas sobre este envío:
- `hora_registro` se envió como `"10:00"`. La guía (sección 5) pide `HH:MM:SS`; confirma que el parser acepte ambos antes de volver a usar ese formato.
- La fecha `2026-11-17` es anterior a la fecha de hoy. El endpoint no la rechaza; confirma que es la fecha real de la medición.
- Este envío **escribe datos** si el sensor y la variable existen en la finca. Si se repite con la misma fecha y hora, queda como `duplicated`.
- Resultado: no tengo la respuesta de ese envío. Anota aquí el `HTTP` y el `stats` que devolvió.

### Interpretar la respuesta

| HTTP | Significado | Acción |
|------|-------------|--------|
| `201` | Todas las lecturas se crearon | Ninguna |
| `207` | Algunas lecturas fallaron (ver `errors`) | Corrige el `index` indicado y reenvía solo esas |
| `400` | Payload mal formado o `lecturas` vacío | Revisa el JSON |
| `401` | Credenciales inválidas o credencial inactiva | Verifica o rota (sección 1) |

**Duplicados:** si ya existe una lectura con el mismo sensor, variable, fecha y hora, se cuenta en `duplicated` y no se vuelve a crear. Es seguro reenviar.

---

## 6. Qué no hacer

- No enviar lecturas de prueba a la finca de producción sin confirmar con el responsable.
- No usar el secret como parámetro de URL (`?secret_id=`). Aunque el código lo acepta, queda en logs. Usa solo headers.
- No reutilizar un secret que haya aparecido en un chat, ticket o log: rótalo.
- No ejecutar la rotación (sección 1) sin avisar al equipo de la finca: corta los envíos del gateway.

---

## 7. Checklist final

- [ ] HTTPS confirmado
- [ ] Secret rotado si hubo exposición
- [ ] Secret cargado con `read -rs`, no en la línea de comando
- [ ] Prueba sin escritura devolvió `207` (no `401`)
- [ ] Lectura real revisada (sensor, variable, fecha, hora, valor)
- [ ] Respuesta `201` o `207` revisada
- [ ] Variables de entorno limpiadas con `unset SECRET_ID`
