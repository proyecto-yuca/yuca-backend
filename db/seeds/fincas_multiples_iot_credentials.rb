# bin/rails runner 'load Rails.root.join("db/seeds/fincas_multiples_iot_credentials.rb")'
#
# Genera credenciales IoT para las 4 fincas: Finca 1, Finca 2, Finca 3, Finca 4

puts "🔌 Generando credenciales IoT para fincas multiples..."

fincas_names = ["Finca 1", "Finca 2", "Finca 3", "Finca 4"]

fincas_names.each_with_index do |nombre, idx|
  finca = Finca.find_by(nombre: nombre)

  unless finca
    puts "   ✗ #{nombre} no encontrada"
    next
  end

  client_id = "iot-finca-#{idx + 1}"
  secret_id = "iot-secret-finca-#{idx + 1}"

  credential = finca.iot_credential || finca.build_iot_credential
  credential.client_id = client_id
  credential.secret_id = secret_id
  credential.active = true
  credential.save!

  puts "   ✓ #{nombre} (id #{finca.id}): #{client_id} / #{secret_id}"
end

puts ""
puts "✅ Credenciales IoT generadas para #{fincas_names.size} fincas"
puts ""
