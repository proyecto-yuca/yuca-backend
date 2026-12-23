# bin/rails runner 'load Rails.root.join("db/seeds/fincas_multiples.rb")'
#
# 4 Fincas (Finca 1, Finca 2, Finca 3, Finca 4) para andres.torres@yuca.com
# Basadas en la información de Finca bertel, con estación meteorológica,
# 4 nodos de suelo y 1 controlador de riego.
# Incluye variable adicional "Carga" con unidad "voltio"

puts "🏡 Creando 4 Fincas multiples..."

# ─── Datos base de las fincas ─────────────────────────────────────────────────

FINCAS_DATA = [
  {
    nombre:                 "Finca 1",
    descripcion:            "Finca de cultivo con estación meteorológica, 4 nodos de suelo y controlador de riego.",
    area:                   10.0,
    departamento:           "Atlántico",
    municipio:              "Campo de la Cruz",
    vereda:                 "Vereda por confirmar",
    coordenadas:            "10.6° N, 74.9° W",
    direccion_ubicacion:    "Dirección por confirmar",
    dueno_nombre:           "Dueño Finca 1",
    dueno_tipo_documento:   "CC",
    dueno_numero_documento: "00000001",
    dueno_email:            "dueno1@example.com",
    dueno_telefono:         "3000000001",
    dueno_direccion:        "Dirección del dueño por confirmar"
  },
  {
    nombre:                 "Finca 2",
    descripcion:            "Finca de cultivo con estación meteorológica, 4 nodos de suelo y controlador de riego.",
    area:                   10.0,
    departamento:           "Atlántico",
    municipio:              "Campo de la Cruz",
    vereda:                 "Vereda por confirmar",
    coordenadas:            "10.65° N, 74.85° W",
    direccion_ubicacion:    "Dirección por confirmar",
    dueno_nombre:           "Dueño Finca 2",
    dueno_tipo_documento:   "CC",
    dueno_numero_documento: "00000002",
    dueno_email:            "dueno2@example.com",
    dueno_telefono:         "3000000002",
    dueno_direccion:        "Dirección del dueño por confirmar"
  },
  {
    nombre:                 "Finca 3",
    descripcion:            "Finca de cultivo con estación meteorológica, 4 nodos de suelo y controlador de riego.",
    area:                   10.0,
    departamento:           "Atlántico",
    municipio:              "Campo de la Cruz",
    vereda:                 "Vereda por confirmar",
    coordenadas:            "10.55° N, 74.95° W",
    direccion_ubicacion:    "Dirección por confirmar",
    dueno_nombre:           "Dueño Finca 3",
    dueno_tipo_documento:   "CC",
    dueno_numero_documento: "00000003",
    dueno_email:            "dueno3@example.com",
    dueno_telefono:         "3000000003",
    dueno_direccion:        "Dirección del dueño por confirmar"
  },
  {
    nombre:                 "Finca 4",
    descripcion:            "Finca de cultivo con estación meteorológica, 4 nodos de suelo y controlador de riego.",
    area:                   10.0,
    departamento:           "Atlántico",
    municipio:              "Campo de la Cruz",
    vereda:                 "Vereda por confirmar",
    coordenadas:            "10.65° N, 74.95° W",
    direccion_ubicacion:    "Dirección por confirmar",
    dueno_nombre:           "Dueño Finca 4",
    dueno_tipo_documento:   "CC",
    dueno_numero_documento: "00000004",
    dueno_email:            "dueno4@example.com",
    dueno_telefono:         "3000000004",
    dueno_direccion:        "Dirección del dueño por confirmar"
  }
].freeze

user = User.find_by!(email: "andres.torres@yuca.com")

FINCAS_DATA.each_with_index do |finca_attrs, index|
  # SUPUESTO: polígono de la finca (4 puntos, ~350 m de lado) centrado en las coordenadas.
  base_lat = 10.6 + (index * 0.05 - 0.075)
  base_lng = -74.9 + (index % 2 * 0.1 - 0.05)

  FINCA_POLIGONO = [
    { "lat" => (base_lat + 0.0016).to_s, "lng" => (base_lng - 0.0016).to_s },
    { "lat" => (base_lat + 0.0016).to_s, "lng" => (base_lng + 0.0016).to_s },
    { "lat" => (base_lat - 0.0016).to_s, "lng" => (base_lng + 0.0016).to_s },
    { "lat" => (base_lat - 0.0016).to_s, "lng" => (base_lng - 0.0016).to_s }
  ].freeze

  finca = Finca.find_or_initialize_by(user: user, nombre: finca_attrs[:nombre])
  finca.assign_attributes(finca_attrs.merge(estado: "activo", puntos_ubicacion: FINCA_POLIGONO))
  finca.save!
  puts "   ✓ #{finca.nombre} (id #{finca.id}) asociada a #{user.email}"

  # ─── Cultivos ───────────────────────────────────────────────────────────────
  CULTIVO_POLIGONO = [
    { "lat" => (base_lat + 0.0010).to_s, "lng" => (base_lng - 0.0010).to_s },
    { "lat" => (base_lat + 0.0010).to_s, "lng" => (base_lng + 0.0010).to_s },
    { "lat" => (base_lat - 0.0010).to_s, "lng" => (base_lng + 0.0010).to_s },
    { "lat" => (base_lat - 0.0010).to_s, "lng" => (base_lng - 0.0010).to_s }
  ].freeze

  cultivo = Cultivo.find_or_initialize_by(finca: finca, nombre: "Cultivo principal")
  cultivo.assign_attributes(
    descripcion:       "Cultivo principal de la finca",
    puntos_ubicacion:  CULTIVO_POLIGONO
  )
  cultivo.save!
  puts "      ✓ Cultivo: #{cultivo.nombre}"

  # ─── Variables ──────────────────────────────────────────────────────────────
  # Humedad, Temperatura y Luminosidad ya existen en la base (find_or_create).
  # Variable adicional "Carga" con unidad "voltio"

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
    "Estado salida DO1"  => { unidad: "0 / 1",      decimales: 0, descripcion: "Estado de la salida DO1 del UC300 (0 = cerrada, 1 = abierta)" },
    "Carga"              => { unidad: "voltio",     decimales: 1, descripcion: "Voltaje de carga del sistema" }
  }

  variables = variables_data.to_h do |nombre, attrs|
    variable = Variable.find_or_create_by!(nombre: nombre) do |v|
      v.unidad      = attrs[:unidad]
      v.decimales   = attrs[:decimales]
      v.descripcion = attrs[:descripcion]
    end
    [ nombre, variable ]
  end
  puts "      ✓ #{variables.size} variables disponibles"

  # ─── Sensores ───────────────────────────────────────────────────────────────

  EM500_VARS = %w[Humedad Temperatura Conductividad].freeze
  WSC2_VARS  = [ "Humedad", "Temperatura", "Luminosidad", "Presion", "Velocidad viento",
                 "Direccion viento", "Lluvia", "Ruido", "PM2.5", "PM10", "PAR" ].freeze

  sensores_data = [
    { codigo: "F#{index + 1}-EM500-01", nombre: "Nodo suelo 1", descripcion: "Milesight EM500-SMTC", variables: EM500_VARS, lat: base_lat + 0.0005, lng: base_lng - 0.0005 },
    { codigo: "F#{index + 1}-EM500-02", nombre: "Nodo suelo 2", descripcion: "Milesight EM500-SMTC", variables: EM500_VARS, lat: base_lat + 0.0005, lng: base_lng + 0.0005 },
    { codigo: "F#{index + 1}-EM500-03", nombre: "Nodo suelo 3", descripcion: "Milesight EM500-SMTC", variables: EM500_VARS, lat: base_lat - 0.0005, lng: base_lng - 0.0005 },
    { codigo: "F#{index + 1}-EM500-04", nombre: "Nodo suelo 4", descripcion: "Milesight EM500-SMTC", variables: EM500_VARS, lat: base_lat - 0.0005, lng: base_lng + 0.0005 },
    { codigo: "F#{index + 1}-WSC2-01",  nombre: "Estación meteorológica", descripcion: "Dragino WSC2-L con WSS-09, WSS-08 y WSS-27", variables: WSC2_VARS, lat: base_lat, lng: base_lng + 0.0010 },
    { codigo: "F#{index + 1}-UC300-01", nombre: "Controlador de riego",   descripcion: "Milesight UC300 (actuador, salida DO1)", variables: [ "Estado salida DO1", "Carga" ], lat: base_lat, lng: base_lng - 0.0010 }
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

    puts "      ✓ #{sensor.codigo} (#{data[:variables].size} variables)"
  end

  puts ""
end

puts "✅ 4 Fincas multiples listas:"
puts "   • Finca 1 - #{Finca.find_by(nombre: 'Finca 1').sensores.count} sensores"
puts "   • Finca 2 - #{Finca.find_by(nombre: 'Finca 2').sensores.count} sensores"
puts "   • Finca 3 - #{Finca.find_by(nombre: 'Finca 3').sensores.count} sensores"
puts "   • Finca 4 - #{Finca.find_by(nombre: 'Finca 4').sensores.count} sensores"
puts "   • Variable 'Carga' creada con unidad 'voltio'"
puts ""
