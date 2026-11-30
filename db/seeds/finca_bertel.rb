# bin/rails runner 'load Rails.root.join("db/seeds/finca_bertel.rb")'
#
# Finca "Finca bertel" para andres.torres@yuca.com, con estación meteorológica,
# 4 nodos de suelo y 1 controlador de riego.
# Fuente: SOLICITUD_FINCA_4_ESTACION_NODOS_CONTROLADOR.md y dispositivos_variables_rangos.txt

puts "🏡 Creando Finca bertel..."

# ─── Datos de la finca (pendientes de confirmar) ─────────────────────────────
# Completar antes de ejecutar: son obligatorios en el modelo Finca.

FINCA_BERTEL = {
  nombre:                 "Finca bertel",
  descripcion:            "Finca de cultivo con estación meteorológica, 4 nodos de suelo y controlador de riego.",
  area:                   10.0,                     # SUPUESTO: hectáreas
  departamento:           "Atlántico",              # INFORME_GLOBAL_YUCA.md (Anexo 5)
  municipio:              "Campo de la Cruz",       # INFORME_GLOBAL_YUCA.md (Anexo 5)
  vereda:                 "Vereda por confirmar",
  coordenadas:            "10.6° N, 74.9° W", # coordenadas aproximadas de Campo de la Cruz
  direccion_ubicacion:    "Dirección por confirmar",
  dueno_nombre:           "Dueño Finca bertel",
  dueno_tipo_documento:   "CC",                     # SUPUESTO
  dueno_numero_documento: "00000000",               # SUPUESTO
  dueno_email:            "dueno.bertel@example.com", # SUPUESTO (dominio reservado)
  dueno_telefono:         "3000000000",             # SUPUESTO
  dueno_direccion:        "Dirección del dueño por confirmar"
}.freeze

faltantes = FINCA_BERTEL.select { |_, v| v.nil? }.keys
raise "Faltan datos en db/seeds/finca_bertel.rb: #{faltantes.join(', ')}" if faltantes.any?

# SUPUESTO: polígono de la finca (4 puntos, ~350 m de lado) centrado en 10.6, -74.9.
# Los puntos del cultivo y de los sensores deben quedar dentro de este polígono.
FINCA_POLIGONO = [
  { "lat" => "10.6016", "lng" => "-74.9016" },
  { "lat" => "10.6016", "lng" => "-74.8984" },
  { "lat" => "10.5984", "lng" => "-74.8984" },
  { "lat" => "10.5984", "lng" => "-74.9016" }
].freeze

user = User.find_by!(email: "andres.torres@yuca.com")

finca = Finca.find_or_initialize_by(user: user, nombre: FINCA_BERTEL[:nombre])
finca.assign_attributes(FINCA_BERTEL.merge(estado: "activo", puntos_ubicacion: FINCA_POLIGONO))
finca.save!
puts "   ✓ #{finca.nombre} (id #{finca.id}) asociada a #{user.email}"

# ─── Cultivos ─────────────────────────────────────────────────────────────────
# Nombre y polígono pendientes de confirmar. Los sensores se asignan a este cultivo.
# Si el polígono queda vacío, la validación de cultivos dentro del área no aplica.

# SUPUESTO: polígono del cultivo (~220 m de lado), dentro del polígono de la finca.
CULTIVO_POLIGONO = [
  { "lat" => "10.6010", "lng" => "-74.9010" },
  { "lat" => "10.6010", "lng" => "-74.8990" },
  { "lat" => "10.5990", "lng" => "-74.8990" },
  { "lat" => "10.5990", "lng" => "-74.9010" }
].freeze

cultivo = Cultivo.find_or_initialize_by(finca: finca, nombre: "Cultivo principal")
cultivo.assign_attributes(
  descripcion:       "Cultivo principal de la finca",
  puntos_ubicacion:  CULTIVO_POLIGONO
)
cultivo.save!
puts "   ✓ Cultivo: #{cultivo.nombre}"

# ─── Variables ────────────────────────────────────────────────────────────────
# Humedad, Temperatura y Luminosidad ya existen en la base (find_or_create).
# Sin eventos de alerta por ahora (pendiente de definir rangos).

variables_data = {
  "Humedad"            => { unidad: "%",          decimales: 1, descripcion: "Humedad relativa (suelo y aire)" },
  "Temperatura"        => { unidad: "°C",         decimales: 1, descripcion: "Temperatura" },
  "Luminosidad"        => { unidad: "lux",        decimales: 0, descripcion: "Intensidad de luz" },
  "Conductividad"      => { unidad: "µS/cm",      decimales: 0, descripcion: "Conductividad eléctrica del suelo (EM500-SMTC, 0–20 000)" },
  "Presion"            => { unidad: "kPa",        decimales: 1, descripcion: "Presión atmosférica (WSS-09, 0–120)" },
  "Velocidad viento"   => { unidad: "m/s",        decimales: 1, descripcion: "Velocidad del viento (WSS-09, 0–60)" },
  "Direccion viento"   => { unidad: "°",          decimales: 0, descripcion: "Dirección del viento (WSS-09, 0–359)" },
  "Lluvia"             => { unidad: "mm",         decimales: 1, descripcion: "Lluvia acumulada (WSS-08, 0,1 mm por pulso)" },
  "Ruido"              => { unidad: "dB",         decimales: 1, descripcion: "Nivel de ruido (WSS-09, 30–120)" },
  "PM2.5"              => { unidad: "µg/m3",      decimales: 0, descripcion: "Material particulado PM2.5 (WSS-09, 0–1000)" },
  "PM10"               => { unidad: "µg/m3",      decimales: 0, descripcion: "Material particulado PM10 (WSS-09, 0–1000)" },
  "PAR"                => { unidad: "µmol/m2·s",  decimales: 0, descripcion: "Radiación fotosintéticamente activa (WSS-27, 0–2500)" },
  "Estado salida DO1"  => { unidad: "0 / 1",      decimales: 0, descripcion: "Estado de la salida DO1 del UC300 (0 = cerrada, 1 = abierta)" }
}

variables = variables_data.to_h do |nombre, attrs|
  variable = Variable.find_or_create_by!(nombre: nombre) do |v|
    v.unidad      = attrs[:unidad]
    v.decimales   = attrs[:decimales]
    v.descripcion = attrs[:descripcion]
  end
  [ nombre, variable ]
end
puts "   ✓ #{variables.size} variables disponibles"

# ─── Sensores ─────────────────────────────────────────────────────────────────
# Códigos propuestos en la solicitud; cultivo pendiente de confirmar (nil).

EM500_VARS = %w[Humedad Temperatura Conductividad].freeze
WSC2_VARS  = [ "Humedad", "Temperatura", "Luminosidad", "Presion", "Velocidad viento",
               "Direccion viento", "Lluvia", "Ruido", "PM2.5", "PM10", "PAR" ].freeze

# SUPUESTO: posiciones de cada equipo, todas dentro del polígono del cultivo.
sensores_data = [
  { codigo: "F4-EM500-01", nombre: "Nodo suelo 1", descripcion: "Milesight EM500-SMTC", variables: EM500_VARS, lat: 10.6005, lng: -74.9005 },
  { codigo: "F4-EM500-02", nombre: "Nodo suelo 2", descripcion: "Milesight EM500-SMTC", variables: EM500_VARS, lat: 10.6005, lng: -74.8995 },
  { codigo: "F4-EM500-03", nombre: "Nodo suelo 3", descripcion: "Milesight EM500-SMTC", variables: EM500_VARS, lat: 10.5995, lng: -74.9005 },
  { codigo: "F4-EM500-04", nombre: "Nodo suelo 4", descripcion: "Milesight EM500-SMTC", variables: EM500_VARS, lat: 10.5995, lng: -74.8995 },
  { codigo: "F4-WSC2-01",  nombre: "Estación meteorológica", descripcion: "Dragino WSC2-L con WSS-09, WSS-08 y WSS-27", variables: WSC2_VARS, lat: 10.6000, lng: -74.8990 },
  { codigo: "F4-UC300-01", nombre: "Controlador de riego",   descripcion: "Milesight UC300 (actuador, salida DO1)", variables: [ "Estado salida DO1" ], lat: 10.6000, lng: -74.9010 }
]

sensores_data.each do |data|
  sensor = Sensor.find_or_initialize_by(finca: finca, codigo: data[:codigo])
  sensor.assign_attributes(
    nombre:      data[:nombre],
    descripcion: data[:descripcion],
    activo:      true,
    cultivo:     cultivo,
    lat:         data[:lat],
    lng:         data[:lng]
  )
  sensor.save!

  data[:variables].each do |nombre|
    SensorVariable.find_or_create_by!(sensor: sensor, variable: variables.fetch(nombre))
  end

  puts "   ✓ #{sensor.codigo} (#{data[:variables].size} variables)"
end

puts ""
puts "✅ Finca bertel lista: #{finca.sensores.count} sensores, #{finca.sensores.joins(:sensor_variables).count} relaciones sensor-variable"
puts "   Credencial IoT: pendiente (se genera con POST /api/v1/fincas/#{finca.id}/iot/credential)"
puts ""
